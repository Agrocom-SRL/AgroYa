import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart'
    show FallaMarketplace, Lote;
import '../../../nucleo/marketplace/foto_preparador.dart';

import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/cliente/propiedades/presentation/fotos_terreno_cubit.dart';

import '../../../nucleo/marketplace/ui/mapa_expandible_campo.dart'
    show ControlMapaCampo;
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../cuenta/domain/cuenta_repositorio.dart' show EstadoCuentaCliente;
import '../../propiedades/domain/propiedad.dart';
import '../../solicitudes/domain/solicitud.dart';

import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';

import '../domain/solicitud_repositorio.dart';
import 'confirmacion_publicada.dart';
import 'mapa_propiedades_solicitud.dart';
import 'mapa_solicitud.dart';
import 'nueva_propiedad_pantalla.dart';
import 'ofrecer_notificaciones.dart';
import 'pasos_solicitud.dart';
import 'solicitar_cubit.dart';
import 'solicitar_estado.dart';
import 'textos_errores_solicitud.dart';

/// Ancho del panel del formulario cuando la pantalla se divide en dos.
const _anchoPanel = 420.0;

/// Publicar una solicitud de fumigación, un paso por pantalla (handoff
/// «AgroYa Cliente», 1f a 1h): propiedad (con el mapa), aplicación
/// (hectáreas, productos, tipo y aplicaciones), cuándo (fecha deseada,
/// urgencia y observaciones) y precio por hectárea. Al publicar,
/// la confirmación a pantalla completa. En iPad horizontal el mapa queda
/// fijo a la izquierda y el formulario a la derecha.
///
/// Publicar es en línea, con confirmación del servidor y sin outbox. La
/// clave de idempotencia nace con el cubit, al abrir el formulario, y se
/// reutiliza en cada reintento: un doble toque no crea dos solicitudes
/// (ADR 0009).
class SolicitarPantalla extends StatelessWidget {
  const SolicitarPantalla({
    required this.alSolicitado,
    this.alVolverAlInicio,
    this.estadoCuenta = EstadoCuentaCliente.aprobado,
    this.loteInicial,
    super.key,
  });

  /// La propiedad que llega elegida (desde su vista); sin ella, se elige en
  /// el primer paso.
  final Lote? loteInicial;

  /// «Ver mi solicitud» en la confirmación, con la solicitud publicada.
  final ValueChanged<Solicitud> alSolicitado;

  /// «Volver al inicio» en la confirmación; por defecto cierra la ruta.
  final ValueChanged<Solicitud>? alVolverAlInicio;

  /// Lo que la app ya sabe de la aprobación de la cuenta. Sin aprobar,
  /// «Publicar solicitud» queda bloqueado con su aviso.
  final EstadoCuentaCliente estadoCuenta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            final cubit = SolicitarCubit(
              context.read<SolicitudRepositorio>(),
              estadoCuenta: estadoCuenta,
            );
            final lote = loteInicial;
            unawaited(
              cubit.cargar().then((_) {
                if (lote != null && !cubit.isClosed) cubit.elegirLote(lote);
              }),
            );
            return cubit;
          },
        ),
        BlocProvider(
          create: (context) => FotosTerrenoCubit(
            context.read<FotosTerrenoRepositorio>(),
            context.read<PreparadorFoto>(),
            l10n,
          ),
        ),
      ],
      child: SolicitarVista(
        alSolicitado: alSolicitado,
        alVolverAlInicio: alVolverAlInicio,
      ),
    );
  }
}

/// La interfaz del flujo sobre un [SolicitarCubit] ya provisto.
class SolicitarVista extends StatelessWidget {
  const SolicitarVista({
    required this.alSolicitado,
    this.alVolverAlInicio,
    super.key,
  });

  final ValueChanged<Solicitud> alSolicitado;
  final ValueChanged<Solicitud>? alVolverAlInicio;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SolicitarCubit, SolicitarEstado>(
      // Las fotos siguen al terreno elegido: uno guardado o el contorno nuevo.
      listenWhen: (antes, ahora) =>
          antes.modoLote != ahora.modoLote ||
          antes.loteGuardado?.id != ahora.loteGuardado?.id,
      listener: (context, estado) {
        final Lote? lote = estado.modoLote == ModoLote.guardado
            ? estado.loteGuardado
            : null;
        context.read<FotosTerrenoCubit>().usarTerreno(
          lote?.terrenoId,
          lote?.fotos ?? const [],
        );
      },
      child: BlocListener<FotosTerrenoCubit, FotosTerrenoEstado>(
        listenWhen: (antes, ahora) =>
            antes.bloqueo == null && ahora.bloqueo != null,
        listener: (context, fotos) =>
            unawaited(mostrarCuentaBloqueada(context, fotos.bloqueo!)),
        child: BlocListener<FotosTerrenoCubit, FotosTerrenoEstado>(
          // Las fotos son de la propiedad: su fila muestra las de ahora.
          listenWhen: (antes, ahora) => antes.cambios != ahora.cambios,
          listener: (context, fotos) {
            final cubit = context.read<SolicitarCubit>();
            final lote = cubit.state.loteGuardado;
            if (lote == null || lote.terrenoId != fotos.terrenoId) return;
            cubit.propiedadCorregida(lote.conFotos(fotos.guardadas));
          },
          child: _VistaSolicitar(
            alSolicitado: alSolicitado,
            alVolverAlInicio: alVolverAlInicio,
          ),
        ),
      ),
    );
  }
}

class _VistaSolicitar extends StatelessWidget {
  const _VistaSolicitar({
    required this.alSolicitado,
    required this.alVolverAlInicio,
  });

  final ValueChanged<Solicitud> alSolicitado;
  final ValueChanged<Solicitud>? alVolverAlInicio;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SolicitarCubit, SolicitarEstado>(
      listenWhen: (antes, ahora) =>
          (antes.solicitud == null && ahora.solicitud != null) ||
          (antes.bloqueo == null && ahora.bloqueo != null),
      listener: (context, estado) async {
        if (estado.bloqueo case final mensaje?) {
          await mostrarCuentaBloqueada(context, mensaje);
          return;
        }
        HapticaCampo.confirmacion();
        final fotos = context.read<FotosTerrenoCubit>();
        // Un terreno nuevo ya existe en el servidor: las fotos que se
        // eligieron antes salen ahora.
        if (estado.modoLote == ModoLote.nueva && fotos.pendientes > 0) {
          await fotos.subirPendientes(estado.solicitud!.lote.terrenoId);
        }
        // Con la solicitud publicada llegan las ofertas: es el momento de
        // ofrecer las notificaciones del sistema (una sola vez).
        if (context.mounted) await ofrecerNotificacionesTrasPublicar(context);
      },
      builder: (context, estado) {
        final publicada = estado.solicitud;
        if (publicada != null) {
          return ConfirmacionPublicada(
            solicitud: publicada,
            alVerSolicitud: () => alSolicitado(publicada),
            alVolverAlInicio: alVolverAlInicio == null
                ? () => Navigator.of(context).maybePop()
                : () => alVolverAlInicio!(publicada),
          );
        }
        // Un envío que falla es una pantalla propia (patrón del estado 21):
        // dice qué quedó guardado y deja reintentar o volver a editar. La
        // cuenta sin aprobar no es un fallo: el formulario la explica.
        final fallo = estado.falloEnvio;
        if (fallo != null &&
            fallo != FalloEnvio.cuentaNoAprobada &&
            !estado.enviando) {
          final t = AppLocalizations.of(context);
          final cubit = context.read<SolicitarCubit>();
          return SafeArea(
            child: EstadoErrorMarketplace(
              key: const ValueKey('solicitar-error-envio'),
              sinConexion: fallo == FalloEnvio.sinConexion,
              titulo: fallo == FalloEnvio.terrenoSinUbicacion
                  ? t.envioErrorUbicacionTitulo
                  : t.envioErrorTitulo,
              detalle: switch (fallo) {
                FalloEnvio.sinConexion => t.envioErrorDetalleSinRed,
                FalloEnvio.terrenoSinUbicacion => t.envioErrorUbicacionDetalle,
                FalloEnvio.rechazado =>
                  estado.mensajeRechazo ?? t.envioErrorDetalleRechazo,
                FalloEnvio.cuentaNoAprobada ||
                FalloEnvio.desconocido => t.envioErrorDetalleRechazo,
              },
              etiquetaReintentar: fallo == FalloEnvio.terrenoSinUbicacion
                  ? t.envioErrorUbicacionAccion
                  : null,
              onReintentar: fallo == FalloEnvio.terrenoSinUbicacion
                  ? () => _completarUbicacion(context, estado)
                  : cubit.publicar,
              etiquetaSecundaria: t.envioErrorVolver,
              onSecundaria: cubit.descartarFallo,
            ),
          );
        }
        // Arriba no hay área segura: la banda de pasto pinta bajo la barra
        // de estado y suma su margen.
        return PantallaEnviandoCampo(
          key: const ValueKey('solicitar-enviando'),
          enviando: estado.enviando,
          mensaje: AppLocalizations.of(context).envioPublicandoSolicitud,
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, limites) {
                final dividido =
                    ClasePantallaCampo.deAncho(limites.maxWidth) ==
                    ClasePantallaCampo.expandido;
                Widget conBanda(Widget cuerpo) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Encabezado(estado: estado, conPaso: false),
                    Expanded(child: cuerpo),
                  ],
                );
                return switch (estado.carga) {
                  CargaSolicitud.cargando => conBanda(
                    _Cargando(dividido: dividido),
                  ),
                  CargaSolicitud.error => conBanda(
                    _ErrorDeCarga(
                      alReintentar: context.read<SolicitarCubit>().cargar,
                    ),
                  ),
                  CargaSolicitud.lista =>
                    dividido
                        ? _Dividido(estado: estado)
                        : Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 720),
                              child: _Columna(estado: estado, conMapa: true),
                            ),
                          ),
                };
              },
            ),
          ),
        );
      },
    );
  }
}

Widget _mapa(
  BuildContext context,
  SolicitarEstado e, {
  required bool editable,
}) {
  final cubit = context.read<SolicitarCubit>();
  final superficie = e.hectareas ?? e.hectareasCalculadas;
  return MapaSolicitud(
    key: const ValueKey('solicitar-mapa'),
    lotes: e.lotes,
    seleccionado: e.lote,
    superficie: e.lote == null || superficie == null
        ? null
        : FormatoMarketplace.hectareas(superficie),
    editable: editable,
    alSeleccionar: cubit.elegirLote,
  );
}

/// El servidor pidió la ubicación de la propiedad elegida: abre «Editar
/// propiedad» con sus datos. Al guardar, la propiedad queda elegida con su
/// ubicación y se vuelve al formulario para publicar.
Future<void> _completarUbicacion(
  BuildContext context,
  SolicitarEstado estado,
) async {
  final lote = estado.lote;
  if (lote == null) return;
  final cubit = context.read<SolicitarCubit>();
  final repositorio = context.read<PropiedadesRepositorio>();
  final navegador = Navigator.of(context);
  final mensajes = ScaffoldMessenger.of(context);
  final mensajeError = AppLocalizations.of(
    context,
  ).envioErrorUbicacionNoEncontrada;
  final Propiedad propiedad;
  try {
    propiedad = await repositorio.propiedad(lote.id);
  } on FallaMarketplace {
    mensajes.showSnackBar(SnackBar(content: Text(mensajeError)));
    return;
  }
  Propiedad? guardada;
  final datos = await navegador.push<PropiedadNueva>(
    MaterialPageRoute<PropiedadNueva>(
      builder: (_) => NuevaPropiedadPantalla(
        editar: propiedad,
        alGuardar: (n) async =>
            guardada = await repositorio.actualizar(propiedad.id, n),
      ),
    ),
  );
  final nueva = guardada;
  if (datos == null || nueva == null || cubit.isClosed) return;
  cubit.propiedadCorregida(nueva.lote);
}

/// Abre «Agregar propiedad» en su página y deja elegida la que se guarde.
Future<void> _agregarPropiedad(BuildContext context) async {
  final cubit = context.read<SolicitarCubit>();
  final nueva = await Navigator.of(context).push<PropiedadNueva>(
    MaterialPageRoute<PropiedadNueva>(
      fullscreenDialog: true,
      builder: (_) => const NuevaPropiedadPantalla(),
    ),
  );
  if (nueva != null) cubit.usarPropiedadNueva(nueva);
}

/// iPad horizontal: el mapa siempre a la vista, el formulario al costado.
class _Dividido extends StatelessWidget {
  const _Dividido({required this.estado});

  final SolicitarEstado estado;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _mapa(
            context,
            estado,
            editable: estado.paso == PasoSolicitud.lote,
          ),
        ),
        VerticalDivider(width: 1, color: context.paleta.borde),
        SizedBox(
          width: _anchoPanel,
          child: _Columna(estado: estado, conMapa: false),
        ),
      ],
    );
  }
}

/// Cabecera con el progreso, el paso actual y la acción principal al pie.
class _Columna extends StatelessWidget {
  const _Columna({required this.estado, required this.conMapa});

  final SolicitarEstado estado;

  /// En una sola columna el paso «Propiedad» lleva el mapa arriba.
  final bool conMapa;

  @override
  Widget build(BuildContext context) {
    final e = estado;
    final propiedad = PasoPropiedad(
      estado: e,
      alAgregar: () => _agregarPropiedad(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Encabezado(estado: e),
        Expanded(
          child: _CambioDePaso(
            paso: e.paso,
            avanza: e.avanza,
            child: switch (e.paso) {
              PasoSolicitud.lote =>
                conMapa
                    ? _PropiedadConMapa(estado: e, lista: propiedad)
                    : propiedad,
              PasoSolicitud.aplicacion => PasoAplicacion(estado: e),
              PasoSolicitud.cuando => PasoCuando(estado: e),
              PasoSolicitud.precio => PasoPrecio(estado: e),
            },
          ),
        ),
        _BarraAccion(estado: e),
      ],
    );
  }
}

/// El paso «Propiedad» en teléfono: el mapa arriba, con margen y esquinas
/// redondeadas, y la lista de propiedades debajo. El botón de arriba a la
/// derecha del mapa lo abre a pantalla completa con la lista en la hoja.
class _PropiedadConMapa extends StatelessWidget {
  const _PropiedadConMapa({required this.estado, required this.lista});

  final SolicitarEstado estado;
  final Widget lista;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, limites) {
        // El mapa ayuda a ubicar, pero la lista es la que decide: se queda
        // con un tercio del alto y la lista se desplaza debajo. Si no hay
        // lugar para los dos (texto muy ampliado en un teléfono chico), solo
        // la lista: los pines no reemplazan a las filas.
        // Sin propiedades guardadas el mapa no tiene nada que mostrar: el
        // estado vacío y «Agregar propiedad» suben a la vista.
        final conMapa = limites.maxHeight >= 300 && estado.lotes.isNotEmpty;
        final alto = (limites.maxHeight * 0.34).clamp(120.0, 320.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (conMapa)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.l,
                  EspaciadoCampo.margenCliente,
                  0,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
                  child: SizedBox(
                    height: alto,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _mapa(context, estado, editable: true),
                        // Con propiedades, el mapa se abre a pantalla
                        // completa con la lista en la hoja.
                        if (estado.lotes.isNotEmpty)
                          Positioned(
                            top: EspaciadoCampo.s,
                            right: EspaciadoCampo.s,
                            child: ControlMapaCampo(
                              key: const ValueKey('solicitar-mapa-completo'),
                              icono: Icons.open_in_full_rounded,
                              tooltip: l10n.mapaExpandibleAbrir,
                              onPressed: () => abrirMapaDePropiedades(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: lista),
          ],
        );
      },
    );
  }
}

/// La cabecera del flujo: la banda verde con el pasto de las páginas de
/// información (como Datos personales), con la flecha que vuelve al paso
/// anterior (desde el paso 2; en el 1 no hay paso anterior), el título y la
/// ✕ que cierra el flujo en una fila y, debajo del título, «N de 4» en
/// blanco: nada queda apretado en la esquina. Bajo la banda, sobre el fondo,
/// el indicador de los cuatro pasos. Con el texto muy ampliado «N de 4»
/// suma el nombre del paso y el indicador muestra solo las barras.
///
/// Sin [conPaso] (mientras carga o si no cargó) solo el título y la ✕.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.estado, this.conPaso = true});

  final SolicitarEstado estado;
  final bool conPaso;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = PasoSolicitud.values.length;
    final indice = estado.paso.index;
    final cubit = context.read<SolicitarCubit>();
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final arriba = MediaQuery.paddingOf(context).top;
    const tamano = BoxConstraints.tightFor(
      width: ObjetivoTactilCampo.minimo,
      height: ObjetivoTactilCampo.minimo,
    );
    final atras = !conPaso || indice == 0
        ? null
        : IconButton(
            key: const ValueKey('solicitar-atras'),
            tooltip: l10n.solicitarPasoAnterior,
            constraints: tamano,
            color: paleta.sobreCabecera,
            onPressed: estado.enviando ? null : cubit.retroceder,
            icon: const Icon(Icons.arrow_back_rounded),
          );
    final cerrar = IconButton(
      key: const ValueKey('solicitar-cerrar'),
      tooltip: l10n.publicarLoteCerrar,
      constraints: tamano,
      color: paleta.sobreCabecera,
      onPressed: estado.enviando
          ? null
          : () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.close_rounded),
    );
    final titulo = Semantics(
      header: true,
      child: Text(
        l10n.solicitarPublicarSolicitud,
        style: TipografiaCampo.tituloPagina.copyWith(
          color: paleta.sobreCabecera,
        ),
      ),
    );
    final cuenta = l10n.publicarPasoDe(indice + 1, total);
    // El blanco pleno (no el secundario de la cabecera): sobre el pasto,
    // solo el blanco llega a 4,5:1.
    final pasoDe = ExcludeSemantics(
      child: Text(
        ampliado ? '$cuenta · ${estado.paso.etiquetaL10n(l10n)}' : cuenta,
        key: const ValueKey('solicitar-paso-de'),
        style: TipografiaCampo.metadato.copyWith(
          color: paleta.sobreCabecera,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    // Sin flecha, el título alinea con el margen del contenido.
    final sangria = atras == null
        ? EspaciadoCampo.margenCliente - EspaciadoCampo.s
        : ObjetivoTactilCampo.minimo + EspaciadoCampo.xs;
    const forma = BorderRadius.vertical(
      bottom: Radius.circular(CabeceraVerdeCampo.radio),
    );
    final contenido = Padding(
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.s,
        arriba + EspaciadoCampo.s,
        EspaciadoCampo.s,
        EspaciadoCampo.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              atras ?? SizedBox(width: sangria),
              if (atras != null) const SizedBox(width: EspaciadoCampo.xs),
              Expanded(child: titulo),
              const SizedBox(width: EspaciadoCampo.xs),
              cerrar,
            ],
          ),
          if (conPaso)
            Padding(
              padding: EdgeInsetsDirectional.only(start: sangria),
              child: pasoDe,
            ),
        ],
      ),
    );
    final banda = AnnotatedRegion<SystemUiOverlayStyle>(
      value: BarrasSistemaCampo.sobreBanda(paleta.brillo),
      child: Container(
        decoration: BoxDecoration(color: paleta.cabecera, borderRadius: forma),
        child: ClipRRect(
          borderRadius: forma,
          child: Stack(
            children: [
              const Positioned.fill(child: FondoPastoCampo()),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: CabeceraVerdeCampo.veloPasto(paleta),
                  ),
                ),
              ),
              contenido,
            ],
          ),
        ),
      ),
    );
    if (!conPaso) return banda;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        banda,
        Padding(
          padding: const EdgeInsets.fromLTRB(
            EspaciadoCampo.margenCliente,
            EspaciadoCampo.m,
            EspaciadoCampo.margenCliente,
            0,
          ),
          child: IndicadorPasosCampo(
            pasos: [for (final p in PasoSolicitud.values) p.etiquetaL10n(l10n)],
            actual: indice,
            soloBarras: ampliado,
          ),
        ),
      ],
    );
  }
}

/// Transición entre pasos: el paso nuevo entra desde el lado hacia el que
/// se avanza, de modo que «Continuar» y «Paso anterior» se sienten opuestos.
/// Con movimiento reducido el cambio es instantáneo.
class _CambioDePaso extends StatelessWidget {
  const _CambioDePaso({
    required this.paso,
    required this.avanza,
    required this.child,
  });

  final PasoSolicitud paso;
  final bool avanza;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final desplazamiento = Offset(avanza ? 0.04 : -0.04, 0);
    return AnimatedSwitcher(
      duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
      switchInCurve: MovimientoCampo.entrada,
      switchOutCurve: MovimientoCampo.salida,
      layoutBuilder: (actual, anteriores) =>
          Stack(fit: StackFit.expand, children: [...anteriores, ?actual]),
      transitionBuilder: (hijo, animacion) {
        final entra = hijo.key == ValueKey(paso);
        return FadeTransition(
          opacity: animacion,
          child: SlideTransition(
            position: Tween(
              begin: entra ? desplazamiento : -desplazamiento,
              end: Offset.zero,
            ).animate(animacion),
            child: hijo,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(paso), child: child),
    );
  }
}

/// La única acción principal de cada paso, anclada al pie. En el último,
/// «Publicar solicitud»; con la cuenta sin aprobar queda bloqueada y un
/// aviso dice por qué (lo decide el servidor).
class _BarraAccion extends StatelessWidget {
  const _BarraAccion({required this.estado});

  final SolicitarEstado estado;

  String? _avisoCuenta(AppLocalizations l10n) {
    if (estado.falloEnvio == FalloEnvio.cuentaNoAprobada) {
      if (estado.cuentaEnEspera) return l10n.publicarCuentaEnEspera;
      return estado.mensajeRechazo ?? l10n.publicarCuentaNoAprobada;
    }
    return switch (estado.estadoCuenta) {
      EstadoCuentaCliente.aprobado => null,
      EstadoCuentaCliente.pendiente => l10n.inicioCuentaPendiente,
      EstadoCuentaCliente.rechazado => l10n.inicioCuentaRechazada,
      EstadoCuentaCliente.suspendido => l10n.inicioCuentaSuspendida,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = estado;
    final ultimo = e.paso == PasoSolicitud.precio;
    final aviso = ultimo ? _avisoCuenta(l10n) : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        EspaciadoCampo.margenCliente,
        EspaciadoCampo.s,
        EspaciadoCampo.margenCliente,
        EspaciadoCampo.margenCliente,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (aviso != null) ...[
            AvisoMarketplace(
              key: const ValueKey('publicar-aviso-cuenta'),
              mensaje: aviso,
              tono: TonoAviso.alerta,
              icono: Icons.verified_user_outlined,
            ),
            if (estado.estadoCuenta.puedeVerificar ||
                estado.falloEnvio == FalloEnvio.cuentaNoAprobada)
              const BotonVerificarIdentidad(),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          BotonPrimarioCampo(
            key: const ValueKey('solicitar-continuar'),
            texto: ultimo
                ? l10n.solicitarPublicarSolicitud
                : l10n.solicitarContinuar,
            iconoDespues: ultimo ? null : Icons.arrow_forward_rounded,
            anchoCompleto: true,
            enviando: e.enviando,
            textoEnviando: l10n.envioPublicando,
            onPressed: e.puedeAvanzar
                ? context.read<SolicitarCubit>().avanzar
                : null,
          ),
        ],
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({required this.dividido});

  final bool dividido;

  @override
  Widget build(BuildContext context) {
    const lineas = Padding(
      padding: EdgeInsets.all(EspaciadoCampo.margenCliente),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EsqueletoCampo(ancho: 200, alto: 22),
          SizedBox(height: EspaciadoCampo.l),
          EsqueletoCampo(alto: 56, radio: RadioCampo.tarjetaCompacta),
          SizedBox(height: EspaciadoCampo.m),
          EsqueletoCampo(alto: 56, radio: RadioCampo.tarjetaCompacta),
          SizedBox(height: EspaciadoCampo.m),
          EsqueletoCampo(alto: 56, radio: RadioCampo.tarjetaCompacta),
        ],
      ),
    );
    if (dividido) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: EsqueletoCampo(alto: double.infinity, radio: 0)),
          SizedBox(width: _anchoPanel, child: lineas),
        ],
      );
    }
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              EspaciadoCampo.margenCliente,
              EspaciadoCampo.l,
              EspaciadoCampo.margenCliente,
              0,
            ),
            child: EsqueletoCampo(alto: 200, radio: RadioCampo.tarjeta),
          ),
          lineas,
        ],
      ),
    );
  }
}

class _ErrorDeCarga extends StatelessWidget {
  const _ErrorDeCarga({required this.alReintentar});

  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.margenCliente,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EstadoVacioMarketplace(
              icono: Icons.cloud_off_rounded,
              ilustracion: IlustracionCampo.error,
              titulo: l10n.solicitarPudimosCargarTusLotes,
              detalle: l10n.solicitarPublicarUnaSolicitudNecesita,
            ),
            BotonPrimarioCampo(
              key: const ValueKey('solicitar-reintentar-carga'),
              texto: l10n.solicitarReintentar,
              icono: Icons.refresh_rounded,
              onPressed: alReintentar,
            ),
            const SizedBox(height: EspaciadoCampo.xl),
          ],
        ),
      ),
    );
  }
}
