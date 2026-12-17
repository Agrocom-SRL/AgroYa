import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/ambito_mapa_campo.dart';
import '../../../nucleo/marketplace/ui/boton_mi_ubicacion_campo.dart';
import '../../../nucleo/marketplace/ui/capa_mapa_campo.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/mapa_expandible_campo.dart';

import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo.dart';

import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../cultivos/domain/cultivo_sugerido.dart';
import '../../cultivos/presentation/texto_de_categoria.dart';
import '../../propiedades/domain/propiedad.dart';
import '../../propiedades/presentation/nueva_propiedad_cubit.dart';
import '../domain/solicitud_repositorio.dart';

/// Página «Agregar propiedad» (diseño 1e), sin barra inferior, en dos pasos
/// para que la persona se concentre en una cosa a la vez.
///
/// Paso 1, «Ubica tu propiedad»: el mapa a pantalla completa bajo la barra
/// de estado, con volver y el buscador de lugares («San Matías» centra el
/// mapa en el pueblo) flotando arriba, el pin fijo en el centro (la persona
/// mueve el mapa hasta dejarlo sobre la entrada del campo), el zoom, las
/// coordenadas discretas y, al pie, «Usar este punto».
///
/// Paso 2, «Datos de la propiedad»: una miniatura no interactiva del punto
/// con «Cambiar ubicación» (vuelve al paso 1 sin perder lo escrito) y el
/// nombre, las hectáreas, el cultivo (con su foto o su ícono), los
/// obstáculos y cómo se llega. «Guardar
/// propiedad» marca en su campo lo que falta.
///
/// Volver en el paso 2 regresa al paso 1; en el paso 1 sale, preguntando si
/// ya hay algo escrito. Con [alGuardar] la registra en el servidor antes de
/// cerrar y muestra sus errores en el formulario (pestaña Propiedades); sin
/// él la devuelve sin guardarla y la registra quien la pidió (el flujo de
/// publicar, al publicar). En los dos casos devuelve la [PropiedadNueva].
///
/// Con [editar] es «Editar propiedad» con el mismo flujo de dos pasos: abre
/// en el mapa con el punto de esa propiedad ya puesto («Siguiente» sin mover
/// nada pasa a los datos, ya cargados) y «Guardar cambios» la corrige por
/// [alGuardar] en vez de crear otra.
///
/// No pide la ubicación del dispositivo: el cliente no la necesita para
/// marcar su campo (`CLAUDE.md`, privacidad de ubicación).
class NuevaPropiedadPantalla extends StatelessWidget {
  const NuevaPropiedadPantalla({this.alGuardar, this.editar, super.key});

  final Future<Propiedad> Function(PropiedadNueva nueva)? alGuardar;

  /// La propiedad que se corrige; sin ella se agrega una nueva.
  final Propiedad? editar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    SolicitudRepositorio? solicitudes;
    try {
      solicitudes = context.read<SolicitudRepositorio>();
    } on ProviderNotFoundException {
      solicitudes = null;
    }
    PropiedadesRepositorio? propiedades;
    try {
      propiedades = context.read<PropiedadesRepositorio>();
    } on ProviderNotFoundException {
      propiedades = null;
    }
    return BlocProvider(
      create: (_) =>
          NuevaPropiedadCubit(
              cultivos:
                  solicitudes?.cultivosSugeridos ??
                  () async => const <CultivoSugerido>[],
              ubicaciones: propiedades?.catalogoUbicaciones,
              inicial: MapaPuntosCampo.centroPorDefecto,
              ubicacionMarcada: l10n.nuevaPropiedadUbicacionMarcada,
              guardar: alGuardar,
              editar: editar,
            )
            ..cargarCultivos()
            ..cargarUbicaciones(),
      child: _Vista(editando: editar != null),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista({required this.editando});

  /// Corrige una propiedad que ya existe: mismo flujo, con todo cargado.
  final bool editando;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> with SingleTickerProviderStateMixin {
  static const int _totalPasos = 2;

  final _nombre = TextEditingController();
  final _hectareas = TextEditingController();
  final _accesos = TextEditingController();
  final _municipio = TextEditingController();
  final _lista = ScrollController();

  /// 0 = paso 1 (mapa), 1 = paso 2 (datos): conduce el cambio de página.
  late final AnimationController _paso = AnimationController(vsync: this);

  /// Hacia qué paso va (o en cuál está) la página; el controlador anima.
  bool _enDatos = false;

  /// Lo que traía el formulario al abrirse: al corregir una propiedad,
  /// salir sin cambios no pregunta nada.
  late final NuevaPropiedadEstado _base = context
      .read<NuevaPropiedadCubit>()
      .state;

  @override
  void initState() {
    super.initState();
    if (widget.editando) {
      final e = _base;
      _nombre.text = e.nombre;
      _hectareas.text = e.hectareas;
      _accesos.text = e.accesos;
      _municipio.text = e.municipio;
    }
  }

  /// Ya se intentó guardar: lo que falta se marca en su campo.
  bool _intento = false;

  @override
  void dispose() {
    _paso.dispose();
    _lista.dispose();
    _nombre.dispose();
    _hectareas.dispose();
    _accesos.dispose();
    _municipio.dispose();
    super.dispose();
  }

  /// Cambia de paso con un fundido corto (salto con «reducir movimiento»).
  void _ir({required bool aDatos}) {
    FocusManager.instance.primaryFocus?.unfocus();
    _paso.duration = MovimientoCampo.duracion(context, MovimientoCampo.media);
    if (aDatos) {
      _paso.forward();
    } else {
      _paso.reverse();
    }
    setState(() {
      _enDatos = aDatos;
    });
  }

  bool _cambiado(NuevaPropiedadEstado e) =>
      e.nombre != _base.nombre ||
      e.hectareas != _base.hectareas ||
      e.cultivo != _base.cultivo ||
      e.terreno != _base.terreno ||
      e.accesos != _base.accesos ||
      e.departamentoCodigo != _base.departamentoCodigo ||
      e.provinciaCodigo != _base.provinciaCodigo ||
      e.municipio != _base.municipio ||
      e.ubicacion != _base.ubicacion;

  bool _hayDatos(NuevaPropiedadEstado e) =>
      e.nombre.trim().isNotEmpty ||
      e.hectareas.trim().isNotEmpty ||
      e.cultivo != null ||
      e.accesos.trim().isNotEmpty ||
      e.departamentoCodigo != null ||
      e.municipio.trim().isNotEmpty;

  /// Volver: del paso 2 al 1; del paso 1, salir (confirmando si ya hay algo
  /// escrito).
  Future<void> _atras() async {
    if (_enDatos) {
      _ir(aDatos: false);
      return;
    }
    final estado = context.read<NuevaPropiedadCubit>().state;
    final navegador = Navigator.of(context);
    if (widget.editando ? _cambiado(estado) : _hayDatos(estado)) {
      final l10n = AppLocalizations.of(context);
      final salir = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.nuevaPropiedadSalirPregunta),
          content: Text(l10n.nuevaPropiedadSalirAviso),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.nuevaPropiedadSeguir),
            ),
            TextButton(
              key: const ValueKey('nueva-propiedad-confirmar-salir'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.nuevaPropiedadSalir),
            ),
          ],
        ),
      );
      if (salir != true) return;
    }
    navegador.pop();
  }

  /// Primer campo de la ubicación: a él se lleva a quien intenta guardar sin
  /// elegir departamento o provincia.
  final _claveUbicacion = GlobalKey();

  void _guardar(NuevaPropiedadEstado estado) {
    if (!estado.completa) {
      setState(() => _intento = true);
      final duracion = MovimientoCampo.duracion(
        context,
        MovimientoCampo.rapida,
      );
      // Si ya están nombre, hectáreas y cultivo, lo que falta es la
      // ubicación, más abajo: se lleva a ella en vez de volver arriba.
      final faltaSoloUbicacion =
          estado.nombre.trim().isNotEmpty &&
          estado.hectareasValidas != null &&
          !estado.faltaCultivo;
      final ubicacion = _claveUbicacion.currentContext;
      if (faltaSoloUbicacion && ubicacion != null) {
        Scrollable.ensureVisible(
          ubicacion,
          duration: duracion,
          curve: MovimientoCampo.entrada,
        );
      } else if (_lista.hasClients) {
        // Con «reducir movimiento» la duración es cero y `animateTo` no
        // la admite: se salta.
        if (duracion == Duration.zero) {
          _lista.jumpTo(0);
        } else {
          _lista.animateTo(
            0,
            duration: duracion,
            curve: MovimientoCampo.entrada,
          );
        }
      }
      return;
    }
    context.read<NuevaPropiedadCubit>().enviar();
  }

  Future<void> _elegirCultivo(NuevaPropiedadEstado estado) async {
    final cubit = context.read<NuevaPropiedadCubit>();
    final l10n = AppLocalizations.of(context);
    final grupos = agruparPorCategoria(estado.cultivos);
    final elegido = await mostrarSelectorOpcionesCampo<String>(
      context: context,
      titulo: l10n.nuevaPropiedadCultivoPregunta,
      seleccionado: estado.cultivo,
      opciones: [
        for (final (categoria, cultivos) in grupos)
          for (final c in cultivos)
            OpcionHojaCampo(
              valor: c.nombre,
              texto: c.nombre,
              seccion: grupos.length > 1
                  ? textoDeCategoria(l10n, categoria)
                  : null,
              miniatura: MiniaturaCultivoCampo(
                cultivo: c.nombre,
                lado: FilaSeleccionableCampo.ladoFoto,
              ),
            ),
      ],
    );
    if (elegido != null) cubit.elegirCultivo(elegido);
  }

  Future<void> _elegirDepartamento(NuevaPropiedadEstado estado) async {
    final cubit = context.read<NuevaPropiedadCubit>();
    final l10n = AppLocalizations.of(context);
    final elegido = await mostrarSelectorOpcionesCampo<String>(
      context: context,
      titulo: l10n.nuevaPropiedadDepartamentoPregunta,
      seleccionado: estado.departamentoCodigo,
      opciones: [
        for (final d in estado.catalogo.departamentos.entries)
          OpcionHojaCampo(valor: d.key, texto: d.value),
      ],
    );
    if (elegido != null) cubit.elegirDepartamento(elegido);
  }

  Future<void> _elegirProvincia(NuevaPropiedadEstado estado) async {
    final cubit = context.read<NuevaPropiedadCubit>();
    final l10n = AppLocalizations.of(context);
    final elegido = await mostrarSelectorOpcionesCampo<String>(
      context: context,
      titulo: l10n.nuevaPropiedadProvinciaPregunta,
      seleccionado: estado.provinciaCodigo,
      opciones: [
        for (final p
            in estado.catalogo.provinciasDe(estado.departamentoCodigo).entries)
          OpcionHojaCampo(valor: p.key, texto: p.value),
      ],
    );
    if (elegido != null) cubit.elegirProvincia(elegido);
  }

  /// Departamento y provincia (obligatorios) con municipio
  /// (texto libre): dónde queda la propiedad. Mientras el catálogo carga o
  /// si falla, en su lugar va el estado con su salida.
  List<Widget> _ubicacion(
    BuildContext context,
    NuevaPropiedadEstado estado,
    NuevaPropiedadCubit cubit,
  ) {
    final l10n = AppLocalizations.of(context);
    final selectores = switch (estado.cargaUbicaciones) {
      CargaUbicaciones.cargando => [
        _UbicacionCargando(texto: l10n.nuevaPropiedadUbicacionCargando),
      ],
      CargaUbicaciones.error => [
        _UbicacionError(
          mensaje: l10n.nuevaPropiedadUbicacionError,
          reintentar: l10n.nuevaPropiedadUbicacionReintentar,
          alReintentar: cubit.cargarUbicaciones,
        ),
      ],
      CargaUbicaciones.lista => [
        CampoSelectorCampo(
          key: const ValueKey('propiedad-departamento'),
          etiqueta: l10n.nuevaPropiedadDepartamento,
          valor: estado.catalogo.nombreDepartamento(estado.departamentoCodigo),
          marcador: l10n.nuevaPropiedadDepartamentoElegir,
          error:
              estado.errores[CampoPropiedad.departamento] ??
              (_intento && estado.faltaDepartamento
                  ? l10n.nuevaPropiedadFaltaDepartamento
                  : null),
          onTap: () => _elegirDepartamento(estado),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        CampoSelectorCampo(
          key: const ValueKey('propiedad-provincia'),
          etiqueta: l10n.nuevaPropiedadProvincia,
          valor: estado.catalogo.nombreProvincia(estado.provinciaCodigo),
          marcador: estado.departamentoCodigo == null
              ? l10n.nuevaPropiedadProvinciaPrimero
              : l10n.nuevaPropiedadProvinciaElegir,
          error:
              estado.errores[CampoPropiedad.provincia] ??
              (_intento && !estado.faltaDepartamento && estado.faltaProvincia
                  ? l10n.nuevaPropiedadFaltaProvincia
                  : null),
          onTap: estado.departamentoCodigo == null
              ? null
              : () => _elegirProvincia(estado),
        ),
      ],
    };
    return [
      KeyedSubtree(
        key: _claveUbicacion,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: selectores,
        ),
      ),
      const SizedBox(height: EspaciadoCampo.l),
      CampoFormularioMarketplace(
        key: const ValueKey('propiedad-municipio'),
        etiqueta: l10n.nuevaPropiedadMunicipio,
        opcional: true,
        controller: _municipio,
        marcador: l10n.nuevaPropiedadMunicipioEjemplo,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(100)],
        onChanged: cubit.cambiarMunicipio,
        errorServidor: estado.errores[CampoPropiedad.municipio],
      ),
    ];
  }

  /// Los campos del formulario del paso 2; lo que falta se marca tras el
  /// primer intento de guardar.
  List<Widget> _campos(
    BuildContext context,
    NuevaPropiedadEstado estado,
    double ancho,
  ) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<NuevaPropiedadCubit>();
    final numero = [
      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
      LengthLimitingTextInputFormatter(10),
    ];
    // Con el texto muy ampliado las dos columnas no caben: se apilan.
    final columnas =
        ancho >= 320 && MediaQuery.textScalerOf(context).scale(16) <= 24;
    final hectareas = CampoFormularioMarketplace(
      key: const ValueKey('propiedad-hectareas'),
      etiqueta: l10n.nuevaPropiedadHectareas,
      controller: _hectareas,
      cifraDestacada: true,
      sufijo: l10n.nuevaPropiedadHa,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: numero,
      onChanged: cubit.cambiarHectareas,
      errorServidor:
          estado.errores[CampoPropiedad.hectareas] ??
          (estado.hectareasInvalidas
              ? l10n.nuevaPropiedadHectareasInvalidas
              : _intento && estado.hectareasValidas == null
              ? l10n.nuevaPropiedadFaltaHectareas
              : null),
    );
    final cultivo = CampoSelectorCampo(
      key: const ValueKey('propiedad-cultivo'),
      etiqueta: l10n.nuevaPropiedadCultivo,
      valor: estado.cultivo,
      marcador: l10n.nuevaPropiedadCultivoElegir,
      miniatura: estado.cultivo == null
          ? null
          : MiniaturaCultivoCampo(
              cultivo: estado.cultivo!,
              lado: _ladoMiniaturaCultivo,
            ),
      error:
          estado.errores[CampoPropiedad.cultivo] ??
          (_intento && estado.faltaCultivo
              ? l10n.nuevaPropiedadFaltaCultivo
              : null),
      onTap: estado.cultivos.isEmpty ? null : () => _elegirCultivo(estado),
    );
    return [
      CampoFormularioMarketplace(
        key: const ValueKey('propiedad-nombre'),
        etiqueta: l10n.nuevaPropiedadNombre,
        controller: _nombre,
        marcador: l10n.nuevaPropiedadNombreEjemplo,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(60)],
        onChanged: cubit.cambiarNombre,
        errorServidor:
            estado.errores[CampoPropiedad.nombre] ??
            (_intento && estado.nombre.trim().isEmpty
                ? l10n.nuevaPropiedadFaltaNombre
                : null),
      ),
      const SizedBox(height: EspaciadoCampo.l),
      if (columnas)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: hectareas),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(child: cultivo),
          ],
        )
      else ...[
        hectareas,
        const SizedBox(height: EspaciadoCampo.l),
        cultivo,
      ],
      const SizedBox(height: EspaciadoCampo.l),
      ..._ubicacion(context, estado, cubit),
      const SizedBox(height: EspaciadoCampo.l),
      _Terreno(elegido: estado.terreno, alElegir: cubit.elegirTerreno),
      const SizedBox(height: EspaciadoCampo.l),
      CampoFormularioMarketplace(
        key: const ValueKey('propiedad-accesos'),
        etiqueta: l10n.nuevaPropiedadComoLlegar,
        opcional: true,
        controller: _accesos,
        marcador: l10n.nuevaPropiedadComoLlegarEjemplo,
        textCapitalization: TextCapitalization.sentences,
        minLines: 2,
        maxLines: 4,
        inputFormatters: [LengthLimitingTextInputFormatter(300)],
        onChanged: cubit.cambiarAccesos,
        errorServidor: estado.errores[CampoPropiedad.accesos],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _atras();
      },
      child: BlocConsumer<NuevaPropiedadCubit, NuevaPropiedadEstado>(
        listenWhen: (a, b) => a.resultado == null && b.resultado != null,
        listener: (context, estado) =>
            Navigator.of(context).pop(estado.resultado),
        builder: (context, estado) => Scaffold(
          backgroundColor: paleta.fondo,
          // El teclado lo maneja cada paso: el mapa no se encoge con él.
          resizeToAvoidBottomInset: false,
          body: AnimatedBuilder(
            animation: _paso,
            builder: (context, _) {
              final reducido = MovimientoCampo.reducido(context);
              return Stack(
                fit: StackFit.expand,
                children: [
                  // El mapa sigue montado bajo los datos: al volver conserva
                  // el punto y el zoom.
                  Offstage(
                    offstage: _paso.value >= 1,
                    child: IgnorePointer(
                      ignoring: _enDatos,
                      child: FadeTransition(
                        opacity: ReverseAnimation(_paso),
                        child: _PasoUbicar(
                          ubicacion: estado.ubicacion,
                          marcado: estado.puntoMarcado,
                          alVolver: _atras,
                          editando: widget.editando,
                          alUsar: () => _ir(aDatos: true),
                        ),
                      ),
                    ),
                  ),
                  if (_paso.value > 0)
                    IgnorePointer(
                      ignoring: !_enDatos,
                      child: FadeTransition(
                        opacity: _paso,
                        child: SlideTransition(
                          position:
                              Tween(
                                begin: reducido
                                    ? Offset.zero
                                    : const Offset(0.05, 0),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: _paso,
                                  curve: MovimientoCampo.entrada,
                                ),
                              ),
                          child: _PasoDatos(
                            estado: estado,
                            alVolver: _atras,
                            editando: widget.editando,
                            alCambiarUbicacion: () => _ir(aDatos: false),
                            alGuardar: () => _guardar(estado),
                            lista: _lista,
                            campos: (ancho) => _campos(context, estado, ancho),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Lado de la miniatura del cultivo elegido dentro del campo.
const double _ladoMiniaturaCultivo = 32;

/// Coordenadas del punto con cuatro decimales («-17.2000, -62.6500»).
String _coordenadas(GeoPunto p) =>
    '${p.latitud.toStringAsFixed(4)}, ${p.longitud.toStringAsFixed(4)}';

/// «Paso N de 2», discreto.
class _IndicadorPaso extends StatelessWidget {
  const _IndicadorPaso(this.paso);

  final int paso;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Text(
      l10n.nuevaPropiedadPaso(paso, _VistaState._totalPasos),
      key: ValueKey('nueva-propiedad-paso-$paso'),
      style: TipografiaCampo.ayuda.copyWith(
        color: context.paleta.textoSecundario,
      ),
    );
  }
}

/// Las coordenadas en mono, discretas, sobre un mapa.
class _Coordenadas extends StatelessWidget {
  const _Coordenadas({required this.ubicacion, required this.clave});

  final GeoPunto ubicacion;
  final Key clave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final coordenadas = _coordenadas(ubicacion);
    return Semantics(
      label: l10n.nuevaPropiedadCoordenadasAccesible(coordenadas),
      excludeSemantics: true,
      child: Container(
        key: clave,
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.s,
          vertical: EspaciadoCampo.xs / 2,
        ),
        decoration: BoxDecoration(
          color: paleta.superficie.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(RadioCampo.xs),
        ),
        // Hasta 1,2: más grandes chocan con el zoom en un teléfono de 360.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Text(
            coordenadas,
            style: TipografiaCampo.dato.copyWith(color: paleta.textoSecundario),
          ),
        ),
      ),
    );
  }
}

/// Paso 1: el mapa a pantalla completa con volver y el buscador arriba,
/// «Usar mi ubicación», el zoom y las coordenadas sobre él, y el panel
/// inferior con «Usar este punto». Un solo punto: el pin fijo del centro.
/// La persona mueve el mapa hasta dejarlo sobre la entrada del campo; las
/// coordenadas siguen al pin y «Usar este punto» marca el centro del mapa.
class _PasoUbicar extends StatefulWidget {
  const _PasoUbicar({
    required this.ubicacion,
    required this.marcado,
    required this.alVolver,
    required this.alUsar,
    required this.editando,
  });

  final GeoPunto ubicacion;

  /// La persona ya marcó el punto en el mapa.
  final bool marcado;
  final bool editando;
  final VoidCallback alVolver;
  final VoidCallback alUsar;

  @override
  State<_PasoUbicar> createState() => _PasoUbicarState();
}

class _PasoUbicarState extends State<_PasoUbicar> {
  /// El punto bajo el pin central: el centro del mapa. Con Google Maps hay
  /// pin desde que abre; sin mapa (sin clave, en pruebas) solo si ya había
  /// un punto marcado.
  late final ValueNotifier<GeoPunto?> _centro = ValueNotifier(
    ConfiguracionMapa.usaGoogle() || widget.marcado ? widget.ubicacion : null,
  );

  @override
  void dispose() {
    _centro.dispose();
    super.dispose();
  }

  void _usar() {
    final centro = _centro.value;
    if (centro == null) return;
    context.read<NuevaPropiedadCubit>().marcarPunto(centro);
    widget.alUsar();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NuevaPropiedadCubit>();
    final marcado = widget.marcado;
    final editando = widget.editando;
    final alVolver = widget.alVolver;
    // El buscador y el zoom mueven el mapa de su mismo ámbito.
    return AmbitoMapaCampo(
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MapaPuntoCentralCampo(
                  key: const ValueKey('nueva-propiedad-mapa'),
                  inicial: cubit.state.ubicacion,
                  zoomInicial: marcado ? 16 : 14,
                  alMover: (centro) => _centro.value = centro,
                  etiqueta: l10n.nuevaPropiedadMapaAccesible,
                ),
                // Las coordenadas son siempre las del pin central.
                Positioned(
                  left: EspaciadoCampo.m,
                  bottom: EspaciadoCampo.m,
                  child: IgnorePointer(
                    child: ValueListenableBuilder<GeoPunto?>(
                      valueListenable: _centro,
                      builder: (context, centro, _) => centro == null
                          ? const SizedBox.shrink()
                          : _Coordenadas(
                              ubicacion: centro,
                              clave: const ValueKey(
                                'nueva-propiedad-coordenadas',
                              ),
                            ),
                    ),
                  ),
                ),
                // «Usar mi ubicación» sobre el zoom: centra el mapa (y el
                // pin) en el teléfono.
                const Positioned(
                  right: EspaciadoCampo.s,
                  bottom: EspaciadoCampo.s,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BotonCapaMapaCampo(),
                      SizedBox(height: EspaciadoCampo.s),
                      BotonMiUbicacionCampo(),
                      SizedBox(height: EspaciadoCampo.s),
                      ControlesZoomMapaCampo(sombra: true),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.all(EspaciadoCampo.s),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ControlMapaCampo(
                            key: const ValueKey('nueva-propiedad-volver'),
                            icono: Icons.arrow_back_rounded,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            onPressed: alVolver,
                            sombra: true,
                          ),
                          const SizedBox(width: EspaciadoCampo.s),
                          const Expanded(
                            child: BuscadorLugaresMapaCampo(
                              key: ValueKey('nueva-propiedad-buscador'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: paleta.superficie,
              boxShadow: ElevacionCampo.sombras(paleta, 2),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(EspaciadoCampo.margenCliente),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _IndicadorPaso(1),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.nuevaPropiedadUbicarTitulo,
                        style: TipografiaCampo.tituloPagina.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ),
                    // Con el texto muy ampliado la ayuda se omite para no
                    // tapar el mapa (la etiqueta del mapa ya la dice).
                    if (MediaQuery.textScalerOf(context).scale(16) <= 24) ...[
                      const SizedBox(height: EspaciadoCampo.xs),
                      Text(
                        l10n.nuevaPropiedadAyudaMapa,
                        style: TipografiaCampo.ayuda.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ],
                    const SizedBox(height: EspaciadoCampo.m),
                    ValueListenableBuilder<GeoPunto?>(
                      valueListenable: _centro,
                      builder: (context, centro, _) => BotonPrimarioCampo(
                        key: const ValueKey('nueva-propiedad-usar-punto'),
                        texto: editando
                            ? l10n.nuevaPropiedadSiguiente
                            : l10n.nuevaPropiedadUsarPunto,
                        iconoDespues: Icons.arrow_forward_rounded,
                        anchoCompleto: true,
                        onPressed: centro == null ? null : _usar,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paso 2: la miniatura del punto con «Cambiar ubicación», el formulario y
/// «Guardar propiedad» al pie.
class _PasoDatos extends StatelessWidget {
  const _PasoDatos({
    required this.estado,
    required this.alVolver,
    required this.editando,
    required this.alCambiarUbicacion,
    required this.alGuardar,
    required this.lista,
    required this.campos,
  });

  final NuevaPropiedadEstado estado;
  final VoidCallback alVolver;

  /// Corrige una propiedad: otro título y «Guardar cambios».
  final bool editando;
  final VoidCallback alCambiarUbicacion;
  final VoidCallback alGuardar;
  final ScrollController lista;
  final List<Widget> Function(double ancho) campos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final aviso = switch (estado.aviso) {
      SinRedNuevaPropiedad() => l10n.nuevaPropiedadSinRed,
      RechazoNuevaPropiedad(:final mensaje) =>
        mensaje ?? l10n.nuevaPropiedadErrorGeneral,
      null => null,
    };
    return ColoredBox(
      color: paleta.fondo,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, c) {
              final lado = c.maxWidth >= 600
                  ? EspaciadoCampo.xl
                  : EspaciadoCampo.margenCliente;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ArmazonCabeceraPlanaCampo(
                      cabecera: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          EspaciadoCampo.xs,
                          EspaciadoCampo.s,
                          EspaciadoCampo.m,
                          EspaciadoCampo.xs,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              key: const ValueKey(
                                'nueva-propiedad-volver-datos',
                              ),
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).backButtonTooltip,
                              icon: const Icon(Icons.arrow_back_rounded),
                              onPressed: alVolver,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _IndicadorPaso(2),
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      editando
                                          ? l10n.nuevaPropiedadEditarTitulo
                                          : l10n.nuevaPropiedadDatosTitulo,
                                      style: TipografiaCampo.tituloPagina
                                          .copyWith(color: paleta.texto),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      cuerpo: ListView(
                        controller: lista,
                        padding: EdgeInsets.fromLTRB(
                          lado,
                          EspaciadoCampo.s,
                          lado,
                          EspaciadoCampo.l,
                        ),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          _Miniatura(
                            ubicacion: estado.ubicacion,
                            alCambiar: alCambiarUbicacion,
                          ),
                          const SizedBox(height: EspaciadoCampo.l),
                          ...campos(c.maxWidth),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      lado,
                      EspaciadoCampo.s,
                      lado,
                      EspaciadoCampo.m + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (aviso != null) ...[
                          AvisoMarketplace(
                            key: const ValueKey('nueva-propiedad-aviso'),
                            mensaje: aviso,
                            tono: TonoAviso.alerta,
                            icono: estado.aviso is SinRedNuevaPropiedad
                                ? Icons.wifi_off_rounded
                                : Icons.error_outline_rounded,
                          ),
                          const SizedBox(height: EspaciadoCampo.s),
                        ],
                        BotonPrimarioCampo(
                          key: const ValueKey('propiedad-guardar'),
                          texto: editando
                              ? l10n.nuevaPropiedadGuardarCambios
                              : l10n.nuevaPropiedadGuardar,
                          anchoCompleto: true,
                          enviando: estado.enviando,
                          textoEnviando: l10n.envioGuardando,
                          onPressed: alGuardar,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// El punto elegido en una miniatura que no se mueve, con sus coordenadas y
/// «Cambiar ubicación» debajo.
class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.ubicacion, required this.alCambiar});

  final GeoPunto ubicacion;
  final VoidCallback alCambiar;

  /// Alto de la miniatura del punto.
  static const double alto = 120;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final conMapa = ConfiguracionMapa.usaGoogle();
    const coordenadasClave = ValueKey('nueva-propiedad-coordenadas-datos');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: l10n.nuevaPropiedadMiniaturaAccesible,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
            child: SizedBox(
              height: alto,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: IgnorePointer(
                      child: MapaPuntoCentralCampo(
                        key: const ValueKey('nueva-propiedad-miniatura'),
                        inicial: ubicacion,
                        marcado: ubicacion,
                        zoomInicial: 15,
                        etiqueta: l10n.nuevaPropiedadMiniaturaAccesible,
                      ),
                    ),
                  ),
                  if (conMapa)
                    Positioned(
                      left: EspaciadoCampo.s,
                      bottom: EspaciadoCampo.s,
                      child: _Coordenadas(
                        ubicacion: ubicacion,
                        clave: coordenadasClave,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Sin mapa, la tarjeta «Mapa no disponible» ocupa todo el alto: las
        // coordenadas van debajo, no encima del texto.
        if (!conMapa) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Align(
            alignment: Alignment.centerLeft,
            child: _Coordenadas(ubicacion: ubicacion, clave: coordenadasClave),
          ),
        ],
        const SizedBox(height: EspaciadoCampo.s),
        Align(
          alignment: Alignment.centerLeft,
          child: BotonSecundarioCampo(
            key: const ValueKey('nueva-propiedad-cambiar-ubicacion'),
            texto: l10n.nuevaPropiedadCambiarUbicacion,
            icono: Icons.edit_location_alt_outlined,
            onPressed: alCambiar,
          ),
        ),
      ],
    );
  }
}

/// El catálogo de departamentos y provincias está cargando.
class _UbicacionCargando extends StatelessWidget {
  const _UbicacionCargando({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      liveRegion: true,
      label: texto,
      excludeSemantics: true,
      child: Row(
        key: const ValueKey('propiedad-ubicacion-cargando'),
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Text(
              texto,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// El catálogo no cargó: dice qué pasó y deja reintentar.
class _UbicacionError extends StatelessWidget {
  const _UbicacionError({
    required this.mensaje,
    required this.reintentar,
    required this.alReintentar,
  });

  final String mensaje;
  final String reintentar;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('propiedad-ubicacion-error'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AvisoMarketplace(
          mensaje: mensaje,
          tono: TonoAviso.alerta,
          icono: Icons.wifi_off_rounded,
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Align(
          alignment: Alignment.centerLeft,
          child: BotonSecundarioCampo(
            key: const ValueKey('propiedad-ubicacion-reintentar'),
            texto: reintentar,
            icono: Icons.refresh_rounded,
            onPressed: alReintentar,
          ),
        ),
      ],
    );
  }
}

/// «Obstáculos en el terreno»: Ninguno | Algunos | Muchos, cada uno con su
/// ícono.
class _Terreno extends StatelessWidget {
  const _Terreno({required this.elegido, required this.alElegir});

  final TipoTerreno elegido;
  final ValueChanged<TipoTerreno> alElegir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.nuevaPropiedadTipoTerreno,
            style: TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        GrupoOpcionesCampo<TipoTerreno>.segmentado(
          key: const ValueKey('propiedad-terreno'),
          opciones: [
            OpcionCampo(
              TipoTerreno.limpio,
              l10n.nuevaPropiedadLimpio,
              icono: Icons.check_circle_outline_rounded,
            ),
            OpcionCampo(
              TipoTerreno.algunosObstaculos,
              l10n.nuevaPropiedadAlgunos,
              icono: Icons.warning_amber_rounded,
            ),
            OpcionCampo(
              TipoTerreno.muchosObstaculos,
              l10n.nuevaPropiedadMuchos,
              icono: Icons.warning_rounded,
            ),
          ],
          seleccionado: elegido,
          onSeleccionar: alElegir,
        ),
        const SizedBox(height: EspaciadoCampo.xs),
        Text(
          l10n.nuevaPropiedadTerrenoAyuda,
          style: TipografiaCampo.ayuda.copyWith(color: paleta.textoSecundario),
        ),
      ],
    );
  }
}
