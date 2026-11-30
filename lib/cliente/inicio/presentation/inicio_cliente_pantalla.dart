import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/notificaciones/bandeja/presentation/bandeja_notificaciones_pantalla.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../calificar/domain/calificacion_repositorio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import '../../cultivos/domain/grupo_cultivo.dart';
import '../../cultivos/presentation/cultivos_pantalla.dart';
import '../../seguimiento/presentation/seguimiento_pantalla.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/presentation/solicitud_detalle_pantalla.dart';
import '../domain/inicio_cliente_repositorio.dart';
import 'inicio_cliente_cubit.dart';

/// Inicio del cliente (diseño 1b, fotográfico): saludo con la campana y el
/// avatar, la tarjeta con foto de la solicitud destacada (la que está en
/// ejecución o, si no hay, la activa más relevante), «Mis campos» por
/// cultivo, cuatro accesos con su contador y, anclada al pie, la acción
/// principal «Publicar solicitud». Lee el `InicioClienteCubit` que provee la
/// navegación principal.
///
/// Los accesos llevan a destinos que ya existen (pestañas y páginas): no los
/// duplican. La acción principal sigue a la vista mientras carga o si falla
/// la carga; con la cuenta sin aprobar queda bloqueada con un aviso (lo
/// decide el servidor, que responde `403 cuenta_no_aprobada`).
class InicioClientePantalla extends StatelessWidget {
  const InicioClientePantalla({
    required this.alSolicitar,
    this.alVerServicios,
    this.alVerLotes,
    this.alVerPerfil,
    super.key,
  });

  final VoidCallback alSolicitar;

  /// Abre la pestaña de perfil (toque en el avatar).
  final VoidCallback? alVerPerfil;

  /// Abre la pestaña de solicitudes.
  final VoidCallback? alVerServicios;

  /// Abre la pestaña de propiedades.
  final VoidCallback? alVerLotes;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InicioClienteCubit>();
    return BlocBuilder<InicioClienteCubit, InicioClienteEstado>(
      builder: (context, estado) {
        final cuerpo = switch (estado) {
          InicioClienteCargando() => const _Cargando(key: ValueKey('carga')),
          InicioClienteFallido(:final sinConexion) => _Fallo(
            key: const ValueKey('fallo'),
            sinConexion: sinConexion,
            alReintentar: cubit.cargar,
          ),
          InicioClienteListo(:final resumen) => RefreshIndicator(
            key: const ValueKey('listo'),
            color: context.paleta.acentoTexto,
            backgroundColor: context.paleta.superficieElevada,
            onRefresh: cubit.actualizar,
            child: _Contenido(
              resumen: resumen,
              alVerServicios: alVerServicios,
              alVerLotes: alVerLotes,
              alVerPerfil: alVerPerfil,
            ),
          ),
        };
        final cuenta = switch (estado) {
          InicioClienteListo(:final resumen) => resumen.estadoCuenta,
          _ => EstadoCuentaCliente.aprobado,
        };
        return Column(
          children: [
            Expanded(
              // El esqueleto se funde con el contenido: el cambio no es un
              // salto.
              child: AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                switchInCurve: MovimientoCampo.entrada,
                switchOutCurve: MovimientoCampo.salida,
                layoutBuilder: (actual, anteriores) => Stack(
                  fit: StackFit.expand,
                  children: [...anteriores, ?actual],
                ),
                child: cuerpo,
              ),
            ),
            _Pie(
              cuenta: cuenta,
              alSolicitar: alSolicitar,
              alVerPerfil: alVerPerfil,
            ),
          ],
        );
      },
    );
  }
}

/// Margen del contenido: 20 a los lados en teléfono, 24 en tableta.
EdgeInsets _margen(double ancho) {
  final lado = ancho >= 600 ? EspaciadoCampo.xl : EspaciadoCampo.margenCliente;
  return EdgeInsets.fromLTRB(lado, EspaciadoCampo.l, lado, EspaciadoCampo.l);
}

/// La acción principal, anclada al final del contenido. Con la cuenta sin
/// aprobar, un aviso dice por qué no se puede publicar y el botón queda
/// bloqueado. Con la cuenta rechazada el aviso lleva una salida al perfil:
/// el cliente todavía no tiene una pantalla de verificación propia y el
/// perfil es lo más cercano a su cuenta.
class _Pie extends StatelessWidget {
  const _Pie({
    required this.cuenta,
    required this.alSolicitar,
    this.alVerPerfil,
  });

  final EstadoCuentaCliente cuenta;
  final VoidCallback alSolicitar;
  final VoidCallback? alVerPerfil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aviso = switch (cuenta) {
      EstadoCuentaCliente.aprobado => null,
      EstadoCuentaCliente.pendiente => l10n.inicioCuentaPendiente,
      EstadoCuentaCliente.rechazado => l10n.inicioCuentaRechazada,
      EstadoCuentaCliente.suspendido => l10n.inicioCuentaSuspendida,
    };
    return LayoutBuilder(
      builder: (context, c) {
        final margen = _margen(c.maxWidth);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            margen.left,
            EspaciadoCampo.s,
            margen.right,
            EspaciadoCampo.m,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (aviso != null) ...[
                AvisoMarketplace(
                  key: const ValueKey('inicio-aviso-cuenta'),
                  mensaje: aviso,
                  tono: TonoAviso.alerta,
                  icono: Icons.verified_user_outlined,
                ),
                if (cuenta == EstadoCuentaCliente.rechazado &&
                    alVerPerfil != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('inicio-aviso-cuenta-perfil'),
                      onPressed: alVerPerfil,
                      style: TextButton.styleFrom(
                        foregroundColor: context.paleta.acentoTexto,
                        minimumSize: const Size(
                          ObjetivoTactilCampo.minimo,
                          ObjetivoTactilCampo.minimo,
                        ),
                        textStyle: TipografiaCampo.etiquetaCampo,
                      ),
                      child: Text(l10n.inicioCuentaIrAPerfil),
                    ),
                  ),
                const SizedBox(height: EspaciadoCampo.s),
              ],
              BotonPrimarioCampo(
                key: const Key('inicio-solicitar'),
                texto: l10n.inicioPublicarSolicitud,
                icono: Icons.add_rounded,
                anchoCompleto: true,
                onPressed: cuenta.aprobada ? alSolicitar : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.resumen,
    required this.alVerServicios,
    required this.alVerLotes,
    required this.alVerPerfil,
  });

  final ResumenInicio resumen;
  final VoidCallback? alVerPerfil;
  final VoidCallback? alVerServicios;
  final VoidCallback? alVerLotes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _margen(c.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Saludo(resumen: resumen, alVerPerfil: alVerPerfil),
            const SizedBox(height: EspaciadoCampo.l),
            _TarjetaDestacada(solicitud: resumen.destacada),
            if (resumen.campos.isNotEmpty) ...[
              const SizedBox(height: EspaciadoCampo.bloque),
              _MisCampos(resumen: resumen),
            ],
            const SizedBox(height: EspaciadoCampo.bloque),
            _Accesos(
              accesos: [
                AccesoRapidoCampo(
                  key: const Key('inicio-acceso-propiedades'),
                  icono: Icons.location_on_outlined,
                  etiqueta: l10n.menuMisPropiedades,
                  onTap: alVerLotes,
                ),
                AccesoRapidoCampo(
                  key: const Key('inicio-acceso-servicios'),
                  icono: Icons.list_alt_outlined,
                  etiqueta: l10n.menuMisServicios,
                  contador: resumen.activas,
                  onTap: alVerServicios,
                ),
                AccesoRapidoCampo(
                  key: const Key('inicio-acceso-calificaciones'),
                  icono: Icons.star_outline_rounded,
                  etiqueta: l10n.menuMisCalificaciones,
                  contador: resumen.porCalificar.length,
                  onTap: () => _abrirCalificaciones(context),
                ),
                AccesoRapidoCampo(
                  key: const Key('inicio-acceso-cultivos'),
                  icono: Icons.eco_outlined,
                  etiqueta: l10n.menuMisCultivos,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CultivosPantalla(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// «Mis calificaciones»: las que recibió el cliente.
  static Future<void> _abrirCalificaciones(BuildContext context) async {
    final navegador = Navigator.of(context);
    final CalificacionRepositorio repo;
    try {
      repo = context.read<CalificacionRepositorio>();
    } on ProviderNotFoundException {
      return;
    }
    final resumen = await repo.recibidas();
    unawaited(
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => CalificacionesPantalla(resumen: resumen),
        ),
      ),
    );
  }
}

/// «Buenos días» y «Hola, Hugo» (el nombre en el acento), la campana con
/// el contador ámbar de no leídas y el avatar, que lleva al perfil.
class _Saludo extends StatelessWidget {
  const _Saludo({required this.resumen, this.alVerPerfil});

  final ResumenInicio resumen;
  final VoidCallback? alVerPerfil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = resumen.nombre;
    final hola = l10n.inicioHola(nombre);
    final corte = nombre.isEmpty ? hola.length : hola.lastIndexOf(nombre);
    final franja = switch (resumen.franja) {
      FranjaDelDia.manana => l10n.inicioBuenosDias,
      FranjaDelDia.tarde => l10n.inicioBuenasTardes,
      FranjaDelDia.noche => l10n.inicioBuenasNoches,
    };
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            label: '$franja. $hola',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  franja,
                  style: TipografiaCampo.etiquetaCampo.copyWith(
                    fontWeight: FontWeight.w500,
                    color: paleta.textoSecundario,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    text: hola.substring(0, corte),
                    children: [
                      TextSpan(
                        text: hola.substring(corte),
                        style: TextStyle(color: paleta.acentoTexto),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TipografiaCampo.saludo.copyWith(color: paleta.texto),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: EspaciadoCampo.m),
        BotonIconoContadorCampo(
          key: const Key('inicio-notificaciones'),
          icono: Icons.notifications_none_rounded,
          etiqueta: l10n.inicioNotificacionesAcceso,
          contador: resumen.notificacionesSinLeer,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const BandejaNotificacionesPantalla(),
            ),
          ),
        ),
        const SizedBox(width: EspaciadoCampo.rejilla),
        Semantics(
          button: true,
          child: GestureDetector(
            key: const Key('inicio-avatar'),
            onTap: alVerPerfil,
            child: AvatarFoto(
              iniciales: nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
              etiqueta: l10n.inicioPerfil,
              url: resumen.fotoUrl,
            ),
          ),
        ),
      ],
    );
  }
}

/// La tarjeta con foto: avance de la solicitud en ejecución; si no hay,
/// la activa más relevante; si no hay ninguna, orienta hacia la primera.
class _TarjetaDestacada extends StatelessWidget {
  const _TarjetaDestacada({required this.solicitud});

  final Solicitud? solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    if (s == null) {
      return TarjetaFotoProgresoCampo(
        key: const Key('inicio-destacada'),
        foto: ImagenesCampo.dronMontana,
        titulo: l10n.inicioTienesSolicitudesCurso,
        descripcion: l10n.inicioTocaPublicarLoteMarca,
      );
    }
    final titulo = '${s.cultivo} · ${s.lote.nombre}';
    final pastilla = ChipEstadoMarketplace(
      etiqueta: s.estado.etiqueta,
      tono: TonoEstado.sobreFoto,
      icono: _iconoDe(s.estado),
    );
    if (s.estado == EstadoSolicitud.enEjecucion) {
      final porcentaje = s.porcentajeAvance;
      final ejecutadas = s.hectareasEjecutadas;
      final detalle = ejecutadas == null
          ? null
          : l10n.inicioHectareasDe(
              FormatoMarketplace.hectareasNumero(ejecutadas),
              FormatoMarketplace.hectareas(s.hectareas),
            );
      return TarjetaFotoProgresoCampo(
        key: const Key('inicio-destacada'),
        foto: ImagenesCampo.dronMontana,
        pastilla: pastilla,
        titulo: titulo,
        cifra: porcentaje == null
            ? null
            : l10n.inicioPorcentaje(
                FormatoMarketplace.numero(porcentaje, decimales: 0),
              ),
        progreso: porcentaje == null ? null : s.progreso,
        etiquetaProgreso: detalle,
        detalle: detalle,
        accion: l10n.inicioVerSeguimiento,
        onAccion: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SeguimientoPantalla(solicitudId: s.id),
          ),
        ),
      );
    }
    return TarjetaFotoProgresoCampo(
      key: const Key('inicio-destacada'),
      foto: ImagenesCampo.dronMontana,
      pastilla: pastilla,
      titulo: titulo,
      detalle: l10n.inicioDetalleSolicitud(
        FormatoMarketplace.hectareas(s.hectareas),
        FormatoMarketplace.bs(s.precioHaVigente),
      ),
      accion: l10n.inicioVerSolicitud,
      onAccion: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SolicitudDetallePantalla(solicitudId: s.id),
        ),
      ),
    );
  }

  static IconData _iconoDe(EstadoSolicitud e) => switch (e) {
    EstadoSolicitud.enEjecucion => Icons.flight_rounded,
    EstadoSolicitud.conOfertas => Icons.local_offer_rounded,
    EstadoSolicitud.abierta => Icons.travel_explore_rounded,
    EstadoSolicitud.adjudicada => Icons.how_to_reg_rounded,
    EstadoSolicitud.finalizada => Icons.task_alt_rounded,
    EstadoSolicitud.disputada => Icons.gavel_rounded,
    _ => Icons.info_outline_rounded,
  };
}

/// «Mis campos»: superficie por cultivo (las tres con más hectáreas), con
/// el resumen de propiedades y hectáreas. Es informativo: «Mis
/// propiedades» y «Mis cultivos» viven en los accesos.
class _MisCampos extends StatelessWidget {
  const _MisCampos({required this.resumen});

  final ResumenInicio resumen;

  static const int maximo = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = resumen.hectareasTotales;
    final campos = resumen.campos.take(maximo).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: EspaciadoCampo.s,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.inicioMisCampos,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
            if (total != null)
              Text(
                l10n.inicioResumenCampos(
                  resumen.propiedades,
                  FormatoMarketplace.hectareas(total),
                ),
                style: TipografiaCampo.cifraSecundaria.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.rejilla),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < maximo; i++) ...[
                if (i > 0) const SizedBox(width: EspaciadoCampo.rejilla),
                Expanded(
                  child: i < campos.length
                      ? _Campo(grupo: campos[i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({required this.grupo});

  final GrupoCultivo grupo;

  @override
  Widget build(BuildContext context) {
    return TarjetaMiniaturaFotoCampo(
      key: ValueKey('inicio-campo-${grupo.nombre}'),
      foto: ImagenesCampo.deCultivo(grupo.nombre),
      titulo: grupo.nombre,
      dato: FormatoMarketplace.hectareas(grupo.hectareas),
    );
  }
}

/// Rejilla de 2 × 2 con separación de 10; cada fila iguala el alto de sus
/// dos accesos. Ícono y etiqueta van en fila mientras cada palabra quepa
/// junto al ícono; si no (texto muy grande), la etiqueta se apila.
class _Accesos extends StatelessWidget {
  const _Accesos({required this.accesos});

  final List<AccesoRapidoCampo> accesos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final apilado = !AccesoRapidoCampo.cabenEnFila(
          context,
          (c.maxWidth - EspaciadoCampo.rejilla) / 2,
          [for (final a in accesos) a.etiqueta],
        );
        return _rejilla([
          for (final a in accesos)
            AccesoRapidoCampo(
              key: a.key,
              icono: a.icono,
              etiqueta: a.etiqueta,
              contador: a.contador,
              onTap: a.onTap,
              apilado: apilado,
            ),
        ]);
      },
    );
  }

  Widget _rejilla(List<Widget> accesos) {
    return Column(
      children: [
        for (var i = 0; i < accesos.length; i += 2) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.rejilla),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: accesos[i]),
                const SizedBox(width: EspaciadoCampo.rejilla),
                Expanded(
                  child: i + 1 < accesos.length
                      ? accesos[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Esqueleto con la forma del inicio (saludo, tarjeta con foto, «Mis
/// campos» y accesos) y el texto «Cargando tus solicitudes…». Sin brillo con
/// «reducir movimiento» (`EsqueletoCampo`).
class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    Widget fila(double alto, double radio) => Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: EspaciadoCampo.rejilla),
          Expanded(
            child: EsqueletoCampo(alto: alto, radio: radio),
          ),
        ],
      ],
    );
    Widget par() => Row(
      children: [
        const Expanded(
          child: EsqueletoCampo(
            alto: EsqueletoMedidasCampo.altoAccesoRapido,
            radio: RadioCampo.tarjetaCompacta,
          ),
        ),
        const SizedBox(width: EspaciadoCampo.rejilla),
        const Expanded(
          child: EsqueletoCampo(
            alto: EsqueletoMedidasCampo.altoAccesoRapido,
            radio: RadioCampo.tarjetaCompacta,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _margen(c.maxWidth),
        child: Semantics(
          label: l10n.inicioCargandoSolicitudes,
          liveRegion: true,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EsqueletoCampo(
                          ancho: EsqueletoMedidasCampo.anchoLineaChica,
                          alto: EsqueletoMedidasCampo.altoLineaChica,
                        ),
                        SizedBox(height: EspaciadoCampo.s),
                        EsqueletoCampo(
                          ancho: EsqueletoMedidasCampo.anchoLineaTitulo,
                          alto: EsqueletoMedidasCampo.altoLineaTitulo,
                        ),
                      ],
                    ),
                  ),
                  EsqueletoCampo(
                    ancho: ObjetivoTactilCampo.minimo,
                    alto: ObjetivoTactilCampo.minimo,
                    radio: RadioCampo.capsula,
                  ),
                  SizedBox(width: EspaciadoCampo.rejilla),
                  EsqueletoCampo(
                    ancho: ObjetivoTactilCampo.minimo,
                    alto: ObjetivoTactilCampo.minimo,
                    radio: RadioCampo.capsula,
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.l),
              const EsqueletoCampo(
                alto: TarjetaFotoProgresoCampo.altoPredeterminado,
                radio: RadioCampo.tarjetaFoto,
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.inicioCargandoSolicitudes,
                style: TipografiaCampo.ayuda.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.l),
              fila(
                EsqueletoMedidasCampo.altoMiniaturaFoto,
                RadioCampo.tarjetaCompacta,
              ),
              const SizedBox(height: EspaciadoCampo.bloque),
              par(),
              const SizedBox(height: EspaciadoCampo.rejilla),
              par(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Error al cargar el inicio, con salida: reintentar. Sin red lo dice y
/// recuerda que publicar también la necesita.
class _Fallo extends StatelessWidget {
  const _Fallo({
    required this.sinConexion,
    required this.alReintentar,
    super.key,
  });

  final bool sinConexion;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: _margen(c.maxWidth),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: c.maxHeight - _margen(c.maxWidth).vertical,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EstadoVacioMarketplace(
                icono: sinConexion
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded,
                titulo: sinConexion
                    ? l10n.inicioSinConexion
                    : l10n.inicioPudimosCargarInicio,
                detalle: sinConexion
                    ? l10n.inicioRevisaSenalIntentaNuevo
                    : l10n.inicioIntentaNuevoMomento,
              ),
              BotonSecundarioCampo(
                key: const Key('inicio-reintentar'),
                texto: l10n.inicioReintentar,
                icono: Icons.refresh_rounded,
                onPressed: alReintentar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
