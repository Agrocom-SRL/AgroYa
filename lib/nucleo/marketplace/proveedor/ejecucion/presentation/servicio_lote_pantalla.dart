import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../../ui/transiciones_campo.dart';
import '../../../pago/presentation/tarjetas_pago.dart';
import '../../../ui/boton_principal_marketplace.dart';
import '../../../ui/campo_formulario_marketplace.dart';
import '../../../ui/mapa_expandible_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../../negociacion/presentation/chat_pantalla.dart';
import '../../negociacion/presentation/pedir_precio_hoja.dart' show leerPrecio;
import '../di/dependencias_ejecucion.dart';
import '../domain/ejecucion.dart';
import 'ejecucion_cubits.dart';
import 'servicios_lote_pantalla.dart';
import '../../../../permisos/permiso_app.dart';
import '../../../../permisos/presentation/asegurar_permiso.dart';

/// Un servicio adjudicado en el lote. Todo lo que se hace aquí se guarda en
/// el dispositivo y se sube cuando hay señal; la pantalla nunca espera al
/// servidor. Lo operativo (cómo trabajar el lote) se acuerda en persona: la
/// app solo sube fotos de avance, marca el progreso y muestra el precio.
class ServicioLotePantalla extends StatelessWidget {
  const ServicioLotePantalla({required this.servicioId, super.key});

  final int servicioId;

  @override
  Widget build(BuildContext context) {
    final deps = context.read<DependenciasEjecucion>();
    final l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ServicioLoteCubit(
            deps.repositorio,
            servicioId,
            l10n,
            selector: deps.selectorFoto,
          )..iniciar(),
        ),
        BlocProvider(
          create: (context) =>
              UbicacionCubit(deps.ubicacion, deps.publicador, servicioId),
        ),
      ],
      child: const ServicioLoteVista(),
    );
  }
}

/// Cabecera verde con pasto y el lote; las hectáreas con el cultivo, el
/// estado y lo que falta subir; el mapa
/// compacto que se abre a pantalla completa; el avance; las acciones del
/// lote (una principal anclada al pie según el estado y las demás como
/// secundarias en verde); la ubicación, el cliente y los datos del servicio.
class ServicioLoteVista extends StatelessWidget {
  const ServicioLoteVista({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ServicioLoteCubit, ServicioLoteEstado>(
      // Solo se comparte la ubicación con el servicio en ejecución.
      listenWhen: (a, b) => a.servicio?.estado != b.servicio?.estado,
      listener: (context, estado) {
        final ubicacion = context.read<UbicacionCubit>();
        if (!context.read<DependenciasEjecucion>().compartirUbicacion) return;
        if (estado.servicio?.estado == EstadoServicioLote.enEjecucion) {
          ubicacion.iniciar();
        } else {
          ubicacion.detener();
        }
      },
      builder: (context, estado) {
        final s = estado.servicio;
        return Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // La cabecera de pasto de las páginas del perfil (sólida en el
              // oscuro de campo): en la banda solo va el título blanco; las
              // hectáreas y el cultivo bajan al cuerpo.
              CabeceraVerdeCampo(
                titulo: s?.terreno?.nombre ?? l10n.proveedorEjecucionServicio,
                alVolver: () => Navigator.of(context).maybePop(),
                ladoVolver: ObjetivoTactilCampo.guantes,
                conPasto: true,
              ),
              // Lo posterior a la adjudicación es offline-first: con algo
              // por subir, el banner lo dice y no se pierde nada.
              if (s != null && s.pendientes > 0 && s.rechazos == 0)
                BannerSinSenalCampo(
                  mensaje: l10n.proveedorEjecucionTusFotosAvancesQuedan,
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.media,
                  ),
                  switchInCurve: MovimientoCampo.entrada,
                  child: estado.cargando
                      ? const _Cargando(key: ValueKey('servicio-cargando'))
                      : s == null
                      ? EstadoVacioMarketplace(
                          key: const ValueKey('servicio-no-encontrado'),
                          icono: Icons.search_off_rounded,
                          titulo:
                              l10n.proveedorEjecucionEncontramosEsteServicio,
                          detalle: l10n.proveedorEjecucionPuedeQueClienteHaya,
                        )
                      : _Contenido(
                          key: const ValueKey('servicio-contenido'),
                          servicio: s,
                          estado: estado,
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.trabajoCargandoServicio,
      liveRegion: true,
      child: const ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.all(EspaciadoCampo.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EsqueletoCampo(ancho: 200, alto: 32, radio: RadioCampo.capsula),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoCampo(alto: 160, radio: RadioCampo.tarjetaCompacta),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoCampo(alto: 120, radio: RadioCampo.tarjetaCompacta),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.servicio, required this.estado, super.key});

  final ServicioEnLote servicio;
  final ServicioLoteEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final paleta = context.paleta;
    final (tono, icono) = estiloEstado(s.estado);
    final compartir = context.read<DependenciasEjecucion>().compartirUbicacion;
    final lista = ListView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      children: [
        // Lo que se trabaja: la cifra que orienta, antes del estado.
        Text(
          hectareasYCultivo(s),
          key: const ValueKey('servicio-hectareas-cultivo'),
          style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        // El estado del servicio y el de lo guardado en el teléfono, con
        // texto e ícono: «Por subir» o «Todo enviado», sin jerga técnica.
        Wrap(
          spacing: EspaciadoCampo.s,
          runSpacing: EspaciadoCampo.s,
          children: [
            ChipEstadoMarketplace(
              etiqueta: s.estado.etiqueta,
              tono: tono,
              icono: icono,
            ),
            ChipPendientes(servicio: s, mostrarEnviado: true),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          s.rechazos > 0
              ? l10n.proveedorEjecucionServidorAceptoAlgoQue
              : s.pendientes > 0
              ? l10n.proveedorEjecucionEstaGuardadoEsteCelular
              : l10n.trabajoSyncTodoEnviadoDetalle,
          style: EscalaPaginaCampo.secundario(context),
        ),
        if (estado.aviso != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              mensaje: estado.aviso!,
              tono: estado.avisoEsError ? TonoAviso.error : TonoAviso.info,
              icono: estado.avisoEsError ? null : Icons.check_circle_rounded,
            ),
          ),
        ],
        if (s.terreno != null) ...[
          const SizedBox(height: EspaciadoCampo.l),
          MapaExpandibleCampo(
            lotes: [s.terreno!],
            seleccionado: s.terreno,
            altoMiniatura: _altoMapa,
            radio: RadioCampo.tarjetaCompacta,
          ),
        ],
        if (s.estado == EstadoServicioLote.enEjecucion) ...[
          const SizedBox(height: EspaciadoCampo.l),
          _Avance(servicio: s),
          const SizedBox(height: EspaciadoCampo.m),
          _AccionesSecundarias(servicio: s, ocupado: estado.ocupado),
          if (compartir) ...[
            const SizedBox(height: EspaciadoCampo.l),
            const _TarjetaUbicacion(),
          ],
        ],
        if (s.estado == EstadoServicioLote.finalizada) ...[
          const SizedBox(height: EspaciadoCampo.l),
          _PrecioFinal(servicio: s),
          const SizedBox(height: EspaciadoCampo.l),
          TarjetaConfirmarPago(solicitudId: s.id),
        ],
        const SizedBox(height: EspaciadoCampo.l),
        _Contacto(servicio: s),
        const SizedBox(height: EspaciadoCampo.l),
        _Datos(servicio: s),
      ],
    );
    // La acción principal queda anclada abajo, visible sin desplazarse: con
    // guantes y al sol no se busca el botón.
    final principal = _accionPrincipal(context, s, estado.ocupado);
    if (principal == null) return lista;
    return Column(
      children: [
        Expanded(child: lista),
        DecoratedBox(
          decoration: BoxDecoration(
            color: paleta.fondo,
            border: Border(top: BorderSide(color: paleta.borde)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(EspaciadoCampo.l),
              child: principal,
            ),
          ),
        ),
      ],
    );
  }

  /// Alto del mapa compacto: se ve el lote sin tapar el avance.
  static const double _altoMapa = 160;
}

/// El avance en el lote: el porcentaje en mono, la barra, las hectáreas
/// ejecutadas de las del servicio y las fotos guardadas.
class _Avance extends StatelessWidget {
  const _Avance({required this.servicio});

  final ServicioEnLote servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final paleta = context.paleta;
    final porcentaje = FormatoMarketplace.numero(
      s.porcentaje ?? Decimal.zero,
      decimales: 0,
    );
    final resumen = s.hectareasEjecutadas == null
        ? l10n.proveedorEjecucionTodaviaMarcasteAvance
        : l10n.proveedorEjecucionDeTotal(
            FormatoMarketplace.hectareas(s.hectareasEjecutadas!),
            FormatoMarketplace.hectareas(s.hectareas),
          );
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.proveedorEjecucionAvance,
                    style: EscalaPaginaCampo.tituloSeccion(context),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  l10n.trabajoPorciento(porcentaje),
                  style: TipografiaCampo.cifraGrande.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          // La misma barra que la tarjeta con foto: pista green-100 y
          // relleno en el acento (los dos de la paleta, AAA en el piloto).
          Semantics(
            label: l10n.proveedorEjecucionAvancePorCiento(porcentaje),
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(RadioCampo.capsula),
                child: LinearProgressIndicator(
                  value: s.progreso.clamp(0.0, 1.0),
                  minHeight: EspaciadoCampo.m,
                  backgroundColor: paleta.acentoContenedor,
                  color: paleta.acento,
                ),
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            resumen,
            style: TipografiaCampo.cifraSecundaria.copyWith(
              color: paleta.texto,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Row(
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 16,
                color: paleta.textoSecundario,
              ),
              const SizedBox(width: EspaciadoCampo.s),
              Expanded(
                child: Text(
                  s.fotosTotal == 0
                      ? l10n.proveedorEjecucionSinFotosAvance
                      : s.fotosTotal == 1
                      ? l10n.proveedorEjecucionFotoAvance
                      : l10n.proveedorEjecucionFotosAvance(s.fotosTotal),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// La única acción principal de la pantalla, según el estado del servicio.
Widget? _accionPrincipal(BuildContext context, ServicioEnLote s, bool ocupado) {
  final l10n = AppLocalizations.of(context);
  final cubit = context.read<ServicioLoteCubit>();
  return switch (s.estado) {
    EstadoServicioLote.adjudicada => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonPrimarioCampo(
          texto: l10n.proveedorEjecucionMarcarEjecucion,
          icono: Icons.flight_takeoff_rounded,
          cargando: ocupado,
          anchoCompleto: true,
          onPressed: cubit.iniciarServicio,
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          l10n.proveedorEjecucionMarcaloCuandoEmpiecesLote,
          style: EscalaPaginaCampo.secundario(context),
          textAlign: TextAlign.center,
        ),
      ],
    ),
    EstadoServicioLote.enEjecucion => BotonPrimarioCampo(
      texto: l10n.proveedorEjecucionSubirFotoAvance,
      icono: Icons.photo_camera_rounded,
      cargando: ocupado,
      anchoCompleto: true,
      onPressed: () async {
        if (await asegurarPermiso(context, PermisoApp.camara)) {
          cubit.tomarFotoDeAvance();
        }
      },
    ),
    EstadoServicioLote.finalizada => null,
  };
}

/// Marcar el avance y finalizar: importantes, pero no la acción principal.
/// Van en verde (secundarias del trabajo en el lote) y a todo el ancho.
class _AccionesSecundarias extends StatelessWidget {
  const _AccionesSecundarias({required this.servicio, required this.ocupado});

  final ServicioEnLote servicio;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonSecundarioCampo(
          texto: l10n.proveedorEjecucionMarcarAvance,
          icono: Icons.trending_up_rounded,
          enAcento: true,
          anchoCompleto: true,
          onPressed: ocupado ? null : () => _marcarAvance(context, s),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        BotonSecundarioCampo(
          texto: l10n.proveedorEjecucionFinalizarServicio,
          icono: Icons.flag_outlined,
          enAcento: true,
          anchoCompleto: true,
          onPressed: ocupado ? null : () => _finalizar(context, s),
        ),
      ],
    );
  }

  Future<void> _marcarAvance(BuildContext context, ServicioEnLote s) async {
    final cubit = context.read<ServicioLoteCubit>();
    final r = await showModalBottomSheet<_AvanceEscrito>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HojaAvance(servicio: s),
    );
    if (r == null) return;
    await cubit.marcarAvance(
      hectareas: r.enHectareas ? r.valor : null,
      porcentaje: r.enHectareas ? null : r.valor,
      nota: r.nota,
      motivoCorreccion: r.motivoCorreccion,
    );
  }

  Future<void> _finalizar(BuildContext context, ServicioEnLote s) async {
    final cubit = context.read<ServicioLoteCubit>();
    final r = await showModalBottomSheet<Decimal>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HojaFinalizar(servicio: s),
    );
    if (r != null) await cubit.finalizar(hectareasEjecutadas: r);
  }
}

class _AvanceEscrito {
  const _AvanceEscrito(
    this.enHectareas,
    this.valor, {
    this.nota,
    this.motivoCorreccion,
  });

  final bool enHectareas;
  final Decimal valor;
  final String? nota;
  final String? motivoCorreccion;
}

class _HojaAvance extends StatefulWidget {
  const _HojaAvance({required this.servicio});

  final ServicioEnLote servicio;

  @override
  State<_HojaAvance> createState() => _HojaAvanceState();
}

class _HojaAvanceState extends State<_HojaAvance> {
  final _clave = GlobalKey<FormState>();
  final _valor = TextEditingController();
  final _nota = TextEditingController();
  final _motivo = TextEditingController();
  bool _enHectareas = true;

  @override
  void dispose() {
    _valor.dispose();
    _nota.dispose();
    _motivo.dispose();
    super.dispose();
  }

  /// El valor escrito baja respecto del último avance: el servidor exige un
  /// motivo de corrección.
  bool get _esCorreccion {
    final v = leerPrecio(_valor.text);
    if (v == null) return false;
    final s = widget.servicio;
    final previo = _enHectareas ? s.hectareasEjecutadas : s.porcentaje;
    return previo != null && v < previo;
  }

  String? _validar(String? t) {
    final l10n = AppLocalizations.of(context);
    final v = leerPrecio(t ?? '');
    if (v == null) return l10n.proveedorEjecucionEscribeNumeroMayorCero;
    final tope = _enHectareas
        ? widget.servicio.hectareas
        : Decimal.fromInt(100);
    if (v > tope) {
      return _enHectareas
          ? l10n.proveedorEjecucionPuedePasarLasHectareas
          : l10n.proveedorEjecucionPuedePasar100;
    }
    return null;
  }

  void _guardar() {
    if (!(_clave.currentState?.validate() ?? false)) return;
    final nota = _nota.text.trim();
    final motivo = _motivo.text.trim();
    if (_esCorreccion && motivo.isEmpty) {
      setState(() {});
      return;
    }
    Navigator.pop(
      context,
      _AvanceEscrito(
        _enHectareas,
        leerPrecio(_valor.text)!,
        nota: nota.isEmpty ? null : nota,
        motivoCorreccion: _esCorreccion ? motivo : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          EspaciadoCampo.l,
          0,
          EspaciadoCampo.l,
          EspaciadoCampo.l + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _clave,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.proveedorEjecucionMarcarAvance,
                  style: EscalaPaginaCampo.tituloEstado(context),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(l10n.proveedorEjecucionHectareas),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(l10n.proveedorEjecucionPorcentaje),
                  ),
                ],
                selected: {_enHectareas},
                onSelectionChanged: (v) => setState(() {
                  _enHectareas = v.first;
                  _valor.clear();
                }),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              CampoFormularioMarketplace(
                etiqueta: _enHectareas
                    ? l10n.proveedorEjecucionHectareasEjecutadasTotal
                    : l10n.proveedorEjecucionPorcentajeEjecutadoTotal,
                controller: _valor,
                validator: _validar,
                cifra: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              if (_esCorreccion) ...[
                AvisoMarketplace(
                  mensaje: l10n.proveedorEjecucionMenosQueUltimoAvance,
                  tono: TonoAviso.alerta,
                ),
                const SizedBox(height: EspaciadoCampo.m),
                CampoFormularioMarketplace(
                  etiqueta: l10n.proveedorEjecucionMotivoCorreccion,
                  controller: _motivo,
                  errorServidor: _motivo.text.trim().isEmpty
                      ? l10n.proveedorEjecucionMotivoObligatorio
                      : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: EspaciadoCampo.m),
              ],
              CampoFormularioMarketplace(
                etiqueta: l10n.proveedorEjecucionNotaOpcional,
                controller: _nota,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: EspaciadoCampo.l),
              BotonPrincipalMarketplace(
                texto: l10n.proveedorEjecucionGuardarAvance,
                alto: ObjetivoTactilCampo.guantes,
                onPressed: _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HojaFinalizar extends StatefulWidget {
  const _HojaFinalizar({required this.servicio});

  final ServicioEnLote servicio;

  @override
  State<_HojaFinalizar> createState() => _HojaFinalizarState();
}

class _HojaFinalizarState extends State<_HojaFinalizar> {
  final _clave = GlobalKey<FormState>();
  late final _ha = TextEditingController(
    text: (widget.servicio.hectareasEjecutadas ?? widget.servicio.hectareas)
        .toString(),
  );

  @override
  void dispose() {
    _ha.dispose();
    super.dispose();
  }

  String? _validar(String? t) {
    final l10n = AppLocalizations.of(context);
    final v = leerPrecio(t ?? '');
    if (v == null) return l10n.proveedorEjecucionEscribeLasHectareasRealmente;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = widget.servicio;
    final ha = leerPrecio(_ha.text);
    final monto = ha == null || s.precioHaAcordado == null
        ? null
        : ha * s.precioHaAcordado!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          EspaciadoCampo.l,
          0,
          EspaciadoCampo.l,
          EspaciadoCampo.l + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _clave,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.proveedorEjecucionFinalizarServicio2,
                  style: EscalaPaginaCampo.tituloEstado(context),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.proveedorEjecucionConfirmaLasHectareasQue,
                style: EscalaPaginaCampo.cuerpo(context),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              CampoFormularioMarketplace(
                etiqueta: l10n.proveedorEjecucionHectareasEjecutadas,
                controller: _ha,
                validator: _validar,
                cifra: true,
                sufijo: 'ha',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (_) => setState(() {}),
              ),
              if (monto != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.proveedorEjecucionPagar(
                      FormatoMarketplace.bs(monto),
                      FormatoMarketplace.hectareas(ha!),
                      FormatoMarketplace.bs(s.precioHaAcordado!),
                    ),
                    style: TipografiaCampo.cifraDato.copyWith(
                      color: context.paleta.texto,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: EspaciadoCampo.l),
              BotonPrincipalMarketplace(
                texto: l10n.proveedorEjecucionFinalizar,
                alto: ObjetivoTactilCampo.guantes,
                onPressed: () {
                  if (_clave.currentState?.validate() ?? false) {
                    Navigator.pop(context, leerPrecio(_ha.text));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Con el servicio finalizado: el monto a pagar fuera de la app, en una
/// tarjeta blanca de la página (sin el bloque verde profundo): el rótulo
/// pequeño, la cifra protagonista en mono, el cálculo en mono secundario y,
/// tras un divisor, quién lo confirmó y que se paga fuera de la app.
class _PrecioFinal extends StatelessWidget {
  const _PrecioFinal({required this.servicio});

  final ServicioEnLote servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = servicio;
    final monto = s.montoAPagar;
    return MergeSemantics(
      child: TarjetaPaginaCampo(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.montoConfirmado
                  ? l10n.proveedorEjecucionPrecioFinalPagar
                  : l10n.proveedorEjecucionPrecioEstimado,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              monto == null
                  ? l10n.proveedorEjecucionCalculando
                  : FormatoMarketplace.bs(monto),
              key: const ValueKey('servicio-precio-final'),
              style: TipografiaCampo.cifraGrande.copyWith(color: paleta.texto),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              s.hectareasEjecutadas == null || s.precioHaAcordado == null
                  ? l10n.proveedorEjecucionHectareasEjecutadasPorPrecio
                  : l10n.proveedorEjecucionHectareasPorPrecio(
                      FormatoMarketplace.hectareas(s.hectareasEjecutadas!),
                      FormatoMarketplace.bs(s.precioHaAcordado!),
                    ),
              style: TipografiaCampo.cifraSecundaria.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            Divider(height: EspaciadoCampo.xl, color: paleta.borde),
            Text(
              s.montoConfirmado
                  ? l10n.proveedorEjecucionClientePagaDirectamenteApp
                  : l10n.proveedorEjecucionUnaEstimacionHechaEste,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compartir la última posición con el cliente, solo con el servicio en
/// ejecución. Explica el motivo antes del permiso y se puede apagar.
class _TarjetaUbicacion extends StatelessWidget {
  const _TarjetaUbicacion();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<UbicacionCubit, UbicacionEstado>(
      builder: (context, u) {
        final cubit = context.read<UbicacionCubit>();
        final compartiendo = u.fase == FaseUbicacion.compartiendo;
        final (titulo, detalle, boton) = switch (u.fase) {
          FaseUbicacion.compartiendo => (
            l10n.proveedorEjecucionCompartiendoUbicacion,
            u.sinRed
                ? l10n.proveedorEjecucionSinSenalReanudaSola
                : l10n.proveedorEjecucionClienteUltimaPosicionMapa,
            null,
          ),
          FaseUbicacion.denegadaParaSiempre => (
            l10n.proveedorEjecucionUbicacionBloqueada,
            l10n.proveedorEjecucionActivalaDesdeLosAjustes,
            null,
          ),
          FaseUbicacion.servicioApagado => (
            l10n.proveedorEjecucionUbicacionDelTelefonoEsta,
            l10n.proveedorEjecucionEnciendelaParaQueCliente,
            null,
          ),
          FaseUbicacion.denegada || FaseUbicacion.sinPedir => (
            l10n.proveedorEjecucionDileClienteDondeEstas,
            l10n.proveedorEjecucionAceptasCompartimosUltimaPosicion,
            l10n.proveedorEjecucionCompartirUbicacion,
          ),
        };
        return TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconoBurbujaCampo(
                    compartiendo
                        ? Icons.my_location_rounded
                        : Icons.location_searching_rounded,
                  ),
                  const SizedBox(width: EspaciadoCampo.m),
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        titulo,
                        style: EscalaPaginaCampo.tituloSeccion(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(detalle, style: EscalaPaginaCampo.cuerpo(context)),
              if (u.ultimaEn != null)
                Padding(
                  padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
                  child: Text(
                    l10n.proveedorEjecucionUltimaVez(
                      FormatoMarketplace.hora(u.ultimaEn!),
                    ),
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                ),
              if (boton != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                BotonSecundarioCampo(
                  texto: boton,
                  icono: Icons.my_location_rounded,
                  enAcento: true,
                  anchoCompleto: true,
                  onPressed: cubit.compartir,
                ),
              ] else if (compartiendo) ...[
                const SizedBox(height: EspaciadoCampo.m),
                // El piloto puede dejar de compartir cuando quiera.
                BotonSecundarioCampo(
                  key: const ValueKey('ubicacion-dejar'),
                  texto: l10n.trabajoDejarDeCompartir,
                  icono: Icons.location_disabled_rounded,
                  enAcento: true,
                  anchoCompleto: true,
                  onPressed: cubit.detener,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// La persona de contacto del cliente (solo tras la adjudicación: el
/// servidor no la entrega antes) y el chat, mientras el servicio no cerró.
class _Contacto extends StatelessWidget {
  const _Contacto({required this.servicio});

  final ServicioEnLote servicio;

  @override
  Widget build(BuildContext context) {
    final s = servicio;
    final conChat = s.estado != EstadoServicioLote.finalizada;
    if (s.contactoNombre == null && !conChat) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final puesto = [?s.contactoCargo, ?s.contactoEmpresa].join(' · ');
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.contactoNombre == null
                  ? l10n.trabajoClienteTitulo
                  : l10n.contactoPilotoTitulo,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
          ),
          if (s.contactoNombre != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              s.contactoNombre!,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
            if (puesto.isNotEmpty)
              Text(
                puesto,
                key: const Key('contacto-cargo-empresa'),
                style: EscalaPaginaCampo.secundario(context),
              ),
            if (s.contactoTelefono != null) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                s.contactoTelefono!,
                style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
              ),
            ],
          ],
          if (conChat) ...[
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const ValueKey('servicio-chat'),
              texto: l10n.trabajoEscribirAlCliente,
              icono: Icons.chat_bubble_outline_rounded,
              enAcento: true,
              anchoCompleto: true,
              onPressed: () => Navigator.of(context).push(
                TransicionesCampo.detalle<void>(
                  (_) => ChatPantalla(
                    solicitudId: s.id,
                    subtitulo: s.terreno?.nombre,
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

/// Lo acordado y lo que hay que saber del terreno, en filas «rótulo / dato».
class _Datos extends StatelessWidget {
  const _Datos({required this.servicio});

  final ServicioEnLote servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = servicio;
    final paleta = context.paleta;
    // (rótulo, valor, ¿es cifra?): el precio y la fecha van en mono.
    final filas = <(String, String, bool)>[
      if (s.precioHaAcordado != null)
        (
          l10n.proveedorEjecucionPrecioAcordado,
          l10n.proveedorEjecucionPor(
            FormatoMarketplace.bs(s.precioHaAcordado!),
          ),
          true,
        ),
      if (s.ventanaDesde != null && s.ventanaHasta != null)
        (
          l10n.proveedorEjecucionFecha,
          l10n.proveedorEjecucionAl(
            FormatoMarketplace.fechaCorta(s.ventanaDesde!),
            FormatoMarketplace.fechaCorta(s.ventanaHasta!),
          ),
          true,
        ),
      if (s.producto != null && s.producto!.isNotEmpty)
        (l10n.proveedorEjecucionProducto, s.producto!, false),
      if (s.aportaProducto != null)
        (
          l10n.proveedorEjecucionPoneProducto,
          s.aportaProducto == 'cliente'
              ? l10n.proveedorEjecucionCliente
              : l10n.proveedorEjecucionTu,
          false,
        ),
      (
        l10n.proveedorEjecucionEstadoDelTerreno,
        s.accesoDificil
            ? l10n.proveedorEjecucionAccesoDificil
            : l10n.proveedorEjecucionAccesoNormal,
        false,
      ),
      if (s.referenciasAcceso != null)
        (l10n.proveedorEjecucionComoLlegar, s.referenciasAcceso!, false),
      if (s.colindantesSensibles != null)
        (l10n.proveedorEjecucionCuidar, s.colindantesSensibles!, false),
      if (s.observaciones != null)
        (l10n.proveedorEjecucionObservaciones, s.observaciones!, false),
    ];
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.trabajoDatosDelServicio,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
          ),
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0)
              Divider(height: EspaciadoCampo.xl, color: paleta.borde)
            else
              const SizedBox(height: EspaciadoCampo.m),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rótulo pequeño (12) sobre el valor (14/700, o la cifra
                  // en mono): la escala se lee sin que todo mida lo mismo.
                  Text(
                    filas[i].$1,
                    style: EscalaPaginaCampo.rotuloGrupo(context),
                  ),
                  const SizedBox(height: EspaciadoCampo.xs / 2),
                  Text(
                    filas[i].$2,
                    style: filas[i].$3
                        ? TipografiaCampo.cifraDato.copyWith(
                            color: paleta.texto,
                          )
                        : EscalaPaginaCampo.tituloFila(context),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
