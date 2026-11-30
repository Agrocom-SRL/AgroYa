import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/aparicion_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/notificaciones/bandeja/presentation/bandeja_notificaciones_pantalla.dart';
import '../../../nucleo/ui/colores_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../calificar/domain/calificacion_repositorio.dart';
import '../../cultivos/presentation/cultivos_pantalla.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/presentation/solicitud_detalle_pantalla.dart';
import '../domain/inicio_cliente_repositorio.dart';
import 'inicio_cliente_cubit.dart';

/// Inicio del cliente: una guía de accesos rápidos, no un tablero. Saludo, la
/// acción principal (publicar una solicitud), una grilla de cuatro accesos
/// con su contador (propiedades, solicitudes, calificaciones y
/// notificaciones) y el historial. El detalle de cada cosa vive en su
/// pantalla. Lee el `InicioClienteCubit` que provee la navegación principal.
///
/// En teléfono es una columna; desde 600 px de ancho (iPad) la grilla y el
/// historial se reparten en dos columnas.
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
              alSolicitar: alSolicitar,
              alVerServicios: alVerServicios,
              alVerLotes: alVerLotes,
              alVerPerfil: alVerPerfil,
            ),
          ),
        };
        // El esqueleto se funde con el contenido: el cambio no es un salto.
        return AnimatedSwitcher(
          duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
          switchInCurve: MovimientoCampo.entrada,
          switchOutCurve: MovimientoCampo.salida,
          layoutBuilder: (actual, anteriores) =>
              Stack(fit: StackFit.expand, children: [...anteriores, ?actual]),
          child: cuerpo,
        );
      },
    );
  }
}

/// Ancho desde el que el inicio se parte en dos columnas.
const double _anchoDosColumnas = 600;

EdgeInsets _margen(double ancho) => EdgeInsets.fromLTRB(
  EspaciadoCampo.margenLateral(ancho),
  EspaciadoCampo.xl,
  EspaciadoCampo.margenLateral(ancho),
  EspaciadoCampo.xxxl,
);

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.resumen,
    required this.alSolicitar,
    required this.alVerServicios,
    required this.alVerLotes,
    required this.alVerPerfil,
  });

  final ResumenInicio resumen;
  final VoidCallback? alVerPerfil;
  final VoidCallback alSolicitar;
  final VoidCallback? alVerServicios;
  final VoidCallback? alVerLotes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activas =
        (resumen.solicitudActiva == null ? 0 : 1) + resumen.otrosActivos;

    final accesos = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Seccion(l10n.inicioAccesosRapidos),
        _GrillaAccesos(
          accesos: [
            _DatoAcceso(
              clave: const Key('inicio-acceso-propiedades'),
              icono: Icons.location_on_outlined,
              etiqueta: l10n.menuMisPropiedades,
              alToque: alVerLotes,
            ),
            _DatoAcceso(
              clave: const Key('inicio-acceso-servicios'),
              icono: Icons.list_alt_outlined,
              etiqueta: l10n.menuMisServicios,
              contador: activas,
              alToque: alVerServicios,
            ),
            _DatoAcceso(
              clave: const Key('inicio-acceso-calificaciones'),
              icono: Icons.star_outline_rounded,
              etiqueta: l10n.menuMisCalificaciones,
              contador: resumen.porCalificar.length,
              alToque: () => _abrirCalificaciones(context),
            ),
            _DatoAcceso(
              clave: const Key('inicio-acceso-cultivos'),
              icono: Icons.eco_outlined,
              etiqueta: l10n.menuMisCultivos,
              alToque: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CultivosPantalla(),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final historial = resumen.recientes.isEmpty
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Seccion(
                l10n.inicioHistorial,
                accion: alVerServicios == null ? null : l10n.inicioVerTodo,
                alAccionar: alVerServicios,
              ),
              _ListaRecientes(
                solicitudes: resumen.recientes,
                alAbrir: (s) => _abrirDetalle(context, s),
              ),
            ],
          );

    return LayoutBuilder(
      builder: (context, c) {
        final saludo = _Saludo(
          nombre: resumen.nombre,
          alVerPerfil: alVerPerfil,
        );
        final hero = _HeroPublicar(alSolicitar: alSolicitar);
        final Widget cuerpo;
        if (c.maxWidth >= _anchoDosColumnas) {
          cuerpo = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AparicionMarketplace(child: saludo),
              const SizedBox(height: EspaciadoCampo.l),
              AparicionMarketplace(orden: 1, child: hero),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AparicionMarketplace(orden: 2, child: accesos),
                  ),
                  if (historial != null) ...[
                    const SizedBox(width: EspaciadoCampo.xl),
                    Expanded(
                      child: AparicionMarketplace(orden: 3, child: historial),
                    ),
                  ],
                ],
              ),
            ],
          );
        } else {
          cuerpo = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AparicionMarketplace(child: saludo),
              const SizedBox(height: EspaciadoCampo.l),
              AparicionMarketplace(orden: 1, child: hero),
              AparicionMarketplace(orden: 2, child: accesos),
              if (historial != null)
                AparicionMarketplace(orden: 3, child: historial),
            ],
          );
        }
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: _margen(c.maxWidth),
          child: cuerpo,
        );
      },
    );
  }

  static void _abrirDetalle(BuildContext context, Solicitud s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SolicitudDetallePantalla(solicitudId: s.id),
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

/// Cabecera: «Hola, nombre» con la letra de los títulos de la app (sin la
/// empresa) y la campana de notificaciones, un ícono sin círculo.
class _Saludo extends StatelessWidget {
  const _Saludo({required this.nombre, this.alVerPerfil});

  final String nombre;
  final VoidCallback? alVerPerfil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Row(
      children: [
        GestureDetector(
          key: const Key('inicio-avatar'),
          onTap: alVerPerfil,
          child: AvatarFoto(
            iniciales: nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
            etiqueta: l10n.inicioPerfil,
            tamano: 44,
          ),
        ),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l10n.inicioHola(nombre),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        IconButton(
          key: const Key('inicio-notificaciones'),
          tooltip: l10n.inicioNotificacionesAcceso,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const BandejaNotificacionesPantalla(),
            ),
          ),
          icon: Icon(
            Icons.notifications_none_rounded,
            size: 28,
            color: paleta.texto,
          ),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(ObjetivoTactilCampo.minimo),
          ),
        ),
      ],
    );
  }
}

/// La entrada principal: foto de dron a sangre con degradado grafito (el
/// texto siempre se lee) y el botón ámbar a la derecha, la única acción
/// llena de la pantalla.
class _HeroPublicar extends StatelessWidget {
  const _HeroPublicar({required this.alSolicitar});

  final VoidCallback alSolicitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              ImagenesCampo.dronHero,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.2),
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    paleta.grafito.withValues(alpha: 0.2),
                    paleta.grafito.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: EspaciadoCampo.xl),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.inicioQueQuieresFumigar,
                    style: TipografiaCampo.valorDestacado.copyWith(
                      color: paleta.sobreGrafito,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                Align(
                  alignment: Alignment.centerRight,
                  child: _BotonAmbar(
                    clave: const Key('inicio-solicitar'),
                    icono: Icons.add_rounded,
                    texto: l10n.inicioPublicarSolicitud,
                    alToque: alSolicitar,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón ámbar con texto grafito: resalta sobre la foto oscura. Se hunde un
/// poco al presionar (feedback inmediato, ~100 ms).
class _BotonAmbar extends StatefulWidget {
  const _BotonAmbar({
    required this.clave,
    required this.icono,
    required this.texto,
    required this.alToque,
  });

  final Key clave;
  final IconData icono;
  final String texto;
  final VoidCallback alToque;

  @override
  State<_BotonAmbar> createState() => _BotonAmbarState();
}

class _BotonAmbarState extends State<_BotonAmbar> {
  bool _presionado = false;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return AnimatedScale(
      scale: _presionado ? 0.97 : 1,
      duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
      curve: MovimientoCampo.entrada,
      child: Material(
        key: widget.clave,
        color: paleta.ambar,
        borderRadius: BorderRadius.circular(RadioCampo.capsula),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.alToque,
          onHighlightChanged: (v) => setState(() => _presionado = v),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.guantes,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.icono, color: paleta.sobreAmbar),
                  const SizedBox(width: EspaciadoCampo.s),
                  Flexible(
                    child: Text(
                      widget.texto,
                      overflow: TextOverflow.ellipsis,
                      style: TipografiaCampo.tituloTarjeta.copyWith(
                        color: paleta.sobreAmbar,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DatoAcceso {
  const _DatoAcceso({
    required this.clave,
    required this.icono,
    required this.etiqueta,
    required this.alToque,
    this.contador = 0,
  });

  final Key clave;
  final IconData icono;
  final String etiqueta;
  final VoidCallback? alToque;

  /// Cuántas cosas esperan en ese acceso; con 0 no se muestra insignia.
  final int contador;
}

/// Grilla de 2 columnas con accesos del mismo tamaño.
class _GrillaAccesos extends StatelessWidget {
  const _GrillaAccesos({required this.accesos});

  final List<_DatoAcceso> accesos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < accesos.length; i += 2) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.m),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Acceso(dato: accesos[i])),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: i + 1 < accesos.length
                      ? _Acceso(dato: accesos[i + 1])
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

class _Acceso extends StatelessWidget {
  const _Acceso({required this.dato});

  final _DatoAcceso dato;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final verde = paleta.brillo == Brightness.light
        ? ColoresCampo.verdeHierba
        : paleta.acentoTexto;
    return Semantics(
      button: true,
      label: dato.contador > 0
          ? '${dato.etiqueta}, ${dato.contador}'
          : dato.etiqueta,
      excludeSemantics: true,
      child: SuperficieMarketplace(
        key: dato.clave,
        onTap: dato.alToque,
        padding: const EdgeInsets.all(EspaciadoCampo.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: paleta.acentoContenedor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(dato.icono, size: 22, color: verde),
                ),
                if (dato.contador > 0)
                  Text(
                    '${dato.contador}',
                    key: ValueKey('${dato.clave}-contador'),
                    style: texto.titleLarge?.copyWith(
                      color: paleta.brillo == Brightness.light
                          ? ColoresCampo.ambarTextoClaro
                          : paleta.ambar,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Text(dato.etiqueta, style: texto.titleSmall),
          ],
        ),
      ),
    );
  }
}

/// Título de sección discreto (mismo estilo que los grupos del perfil), con
/// una acción de texto opcional a la derecha.
class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo, {this.accion, this.alAccionar});

  final String titulo;
  final String? accion;
  final VoidCallback? alAccionar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(
        top: EspaciadoCampo.l,
        bottom: EspaciadoCampo.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Padding(
                padding: const EdgeInsets.only(left: EspaciadoCampo.xs),
                child: Text(
                  titulo,
                  style: texto.titleSmall?.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ),
            ),
          ),
          if (accion != null)
            TextButton(
              onPressed: alAccionar,
              style: TextButton.styleFrom(
                minimumSize: const Size(ObjetivoTactilCampo.minimo, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: paleta.acentoTexto,
                textStyle: texto.titleSmall,
              ),
              child: Text(accion!),
            ),
        ],
      ),
    );
  }
}

/// Historial: filas compactas dentro de una sola superficie, con la misma
/// escala de letra que el perfil (título medio, apoyo en mono pequeño).
class _ListaRecientes extends StatelessWidget {
  const _ListaRecientes({required this.solicitudes, required this.alAbrir});

  final List<Solicitud> solicitudes;
  final ValueChanged<Solicitud> alAbrir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return SuperficieMarketplace(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < solicitudes.length; i++) ...[
            if (i > 0) Divider(height: 1, color: paleta.borde),
            InkWell(
              onTap: () => alAbrir(solicitudes[i]),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ObjetivoTactilCampo.guantes,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EspaciadoCampo.l,
                    vertical: EspaciadoCampo.m,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              solicitudes[i].lote.nombre,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${FormatoMarketplace.fechaCorta(solicitudes[i].ventanaDesde)} · '
                              '${FormatoMarketplace.hectareas(solicitudes[i].hectareas)}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: paleta.textoSecundario),
                            ),
                          ],
                        ),
                      ),
                      if (solicitudes[i].puntajeDelCliente != null)
                        Semantics(
                          label: l10n.inicioCalificasteCon(
                            solicitudes[i].puntajeDelCliente!,
                          ),
                          child: ExcludeSemantics(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const EstrellaCampo(tamano: 18),
                                const SizedBox(width: EspaciadoCampo.xs),
                                Text(
                                  '${solicitudes[i].puntajeDelCliente}',
                                  style: TipografiaCampo.cifraUnidad.copyWith(
                                    color: paleta.texto,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(width: EspaciadoCampo.s),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: paleta.textoSecundario,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Esqueleto con la forma del inicio: saludo, tarjeta de la solicitud
/// activa, sección y fila del historial.
class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _margen(c.maxWidth),
        child: const EsqueletoListaCampo(
          separacion: EspaciadoCampo.l,
          bloques: [
            BloqueEsqueleto(alto: 28, ancho: 180),
            BloqueEsqueleto(alto: 200, radio: RadioCampo.tarjeta),
            BloqueEsqueleto(alto: 18, ancho: 120),
            BloqueEsqueleto(alto: 96, radio: RadioCampo.tarjetaCompacta),
            BloqueEsqueleto(alto: 96, radio: RadioCampo.tarjetaCompacta),
          ],
        ),
      ),
    );
  }
}

/// Error al cargar el inicio, con salida: reintentar.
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
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            OutlinedButton.icon(
              key: const Key('inicio-reintentar'),
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.inicioReintentar),
            ),
            const SizedBox(height: EspaciadoCampo.xl),
          ],
        ),
      ),
    );
  }
}
