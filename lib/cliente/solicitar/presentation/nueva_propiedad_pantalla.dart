import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/ambito_mapa_campo.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/mapa_con_hoja_campo.dart';
import '../../../nucleo/marketplace/ui/mapa_expandible_campo.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/marketplace/ui/mapa_punto_central_campo.dart';
import '../../../nucleo/marketplace/ui/mapa_puntos_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart';
import '../../propiedades/domain/propiedad.dart';
import '../../propiedades/presentation/nueva_propiedad_cubit.dart';
import '../domain/solicitud_repositorio.dart';

/// Página «Agregar propiedad» (diseño 1e), sin barra inferior: el buscador
/// de lugares («San Matías» centra el mapa en el pueblo), el mapa con el pin
/// fijo en el centro (la persona mueve el mapa hasta dejarlo sobre la
/// entrada del campo), sus coordenadas y los botones de zoom, y debajo el
/// nombre, las hectáreas y el cultivo (con su foto o su ícono), el tipo de
/// terreno, la distancia desde la hacienda y cómo se llega. La acción
/// principal, al pie, es «Guardar propiedad».
///
/// El mapa se abre a pantalla completa para ubicar el punto con precisión:
/// arriba el buscador y el mapa con el pin central y el zoom, y abajo, en la
/// hoja de dos alturas (`MapaConHojaCampo`), las coordenadas y el mismo
/// formulario, con «Confirmar ubicación» al pie. Al volver, el mapa chico
/// abre en el punto elegido.
///
/// Con [alGuardar] la registra en el servidor antes de cerrar y muestra sus
/// errores en el formulario (pestaña Propiedades); sin él la devuelve sin
/// guardarla y la registra quien la pidió (el flujo de publicar, al
/// publicar). En los dos casos devuelve la [PropiedadNueva].
///
/// No pide la ubicación del dispositivo: el cliente no la necesita para
/// marcar su campo (`CLAUDE.md`, privacidad de ubicación).
class NuevaPropiedadPantalla extends StatelessWidget {
  const NuevaPropiedadPantalla({this.alGuardar, super.key});

  final Future<Propiedad> Function(PropiedadNueva nueva)? alGuardar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    SolicitudRepositorio? solicitudes;
    try {
      solicitudes = context.read<SolicitudRepositorio>();
    } on ProviderNotFoundException {
      solicitudes = null;
    }
    return BlocProvider(
      create: (_) => NuevaPropiedadCubit(
        cultivos:
            solicitudes?.cultivosSugeridos ?? () async => const <String>[],
        inicial: MapaPuntosCampo.centroPorDefecto,
        zonaMarcada: l10n.nuevaPropiedadZonaMarcada,
        guardar: alGuardar,
      )..cargarCultivos(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista();

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _nombre = TextEditingController();
  final _hectareas = TextEditingController();
  final _distancia = TextEditingController();
  final _accesos = TextEditingController();

  /// Cambia al volver de la pantalla completa: el mapa chico se vuelve a
  /// armar centrado en el punto elegido allí.
  int _versionMapa = 0;

  @override
  void dispose() {
    _nombre.dispose();
    _hectareas.dispose();
    _distancia.dispose();
    _accesos.dispose();
    super.dispose();
  }

  Future<void> _elegirCultivo(NuevaPropiedadEstado estado) async {
    final cubit = context.read<NuevaPropiedadCubit>();
    final l10n = AppLocalizations.of(context);
    final elegido = await mostrarSelectorOpcionesCampo<String>(
      context: context,
      titulo: l10n.nuevaPropiedadCultivoPregunta,
      seleccionado: estado.cultivo,
      opciones: [
        for (final c in estado.cultivos)
          OpcionHojaCampo(
            valor: c,
            texto: c,
            miniatura: MiniaturaCultivoCampo(
              cultivo: c,
              lado: FilaSeleccionableCampo.ladoFoto,
            ),
          ),
      ],
    );
    if (elegido != null) cubit.elegirCultivo(elegido);
  }

  /// Los campos del formulario, en la página y en la hoja del mapa a
  /// pantalla completa (comparten controladores y cubit).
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
      cifra: true,
      sufijo: l10n.nuevaPropiedadHa,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: numero,
      onChanged: cubit.cambiarHectareas,
      errorServidor:
          estado.errores[CampoPropiedad.hectareas] ??
          (estado.hectareasInvalidas
              ? l10n.nuevaPropiedadHectareasInvalidas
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
      error: estado.errores[CampoPropiedad.cultivo],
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
        errorServidor: estado.errores[CampoPropiedad.nombre],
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
      _Terreno(elegido: estado.terreno, alElegir: cubit.elegirTerreno),
      const SizedBox(height: EspaciadoCampo.l),
      CampoFormularioMarketplace(
        key: const ValueKey('propiedad-distancia'),
        etiqueta: l10n.nuevaPropiedadDistancia,
        opcional: true,
        controller: _distancia,
        cifra: true,
        marcador: '0',
        sufijo: l10n.nuevaPropiedadKm,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: numero,
        onChanged: cubit.cambiarDistancia,
        errorServidor: estado.distanciaInvalida
            ? l10n.nuevaPropiedadDistanciaInvalida
            : null,
      ),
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

  /// El mapa a pantalla completa: el pin central arriba y, en la hoja, las
  /// coordenadas y el formulario; «Confirmar ubicación» vuelve a la página
  /// con el punto elegido.
  Future<void> _abrirMapa() async {
    final cubit = context.read<NuevaPropiedadCubit>();
    final l10n = AppLocalizations.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    await MapaConHojaCampo.abrir<void>(
      context,
      (contexto) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<NuevaPropiedadCubit, NuevaPropiedadEstado>(
          builder: (contexto, estado) => MapaConHojaCampo(
            key: const ValueKey('nueva-propiedad-mapa-completo'),
            titulo: l10n.nuevaPropiedadUbicarTitulo,
            alCerrar: () => Navigator.of(contexto).maybePop(),
            buscador: const BuscadorLugaresMapaCampo(
              key: ValueKey('nueva-propiedad-buscador-completo'),
            ),
            mapa: MapaPuntoCentralCampo(
              key: const ValueKey('nueva-propiedad-mapa-grande'),
              inicial: cubit.state.ubicacion,
              alMover: cubit.moverMapa,
              etiqueta: l10n.nuevaPropiedadMapaAccesible,
            ),
            hoja: [
              _PuntoElegido(ubicacion: estado.ubicacion),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.nuevaPropiedadAyudaMapa,
                style: TipografiaCampo.ayuda.copyWith(
                  color: contexto.paleta.textoSecundario,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.l),
              ..._campos(
                contexto,
                estado,
                MediaQuery.sizeOf(contexto).width -
                    EspaciadoCampo.margenCliente * 2,
              ),
            ],
            pie: BotonPrimarioCampo(
              key: const ValueKey('nueva-propiedad-confirmar-ubicacion'),
              texto: l10n.nuevaPropiedadConfirmarUbicacion,
              icono: Icons.check_rounded,
              anchoCompleto: true,
              onPressed: () => Navigator.of(contexto).maybePop(),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() => _versionMapa++);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NuevaPropiedadCubit>();
    return BlocConsumer<NuevaPropiedadCubit, NuevaPropiedadEstado>(
      listenWhen: (a, b) => a.resultado == null && b.resultado != null,
      listener: (context, estado) =>
          Navigator.of(context).pop(estado.resultado),
      builder: (context, estado) {
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: ObjetivoTactilCampo.minimo + EspaciadoCampo.s,
            titleSpacing: 0,
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              l10n.nuevaPropiedadTitulo,
              style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
            ),
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, c) {
                final lado = c.maxWidth >= 600
                    ? EspaciadoCampo.xl
                    : EspaciadoCampo.margenCliente;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(lado, 0, lado, 0),
                      // El buscador mueve el mapa de su mismo ámbito.
                      child: AmbitoMapaCampo(
                        key: ValueKey('mapa-$_versionMapa'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const BuscadorLugaresMapaCampo(
                              key: ValueKey('nueva-propiedad-buscador'),
                              sobreMapa: false,
                            ),
                            const SizedBox(height: EspaciadoCampo.s),
                            _Mapa(
                              ubicacion: estado.ubicacion,
                              alAmpliar: _abrirMapa,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          lado,
                          EspaciadoCampo.m,
                          lado,
                          EspaciadoCampo.l,
                        ),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          Text(
                            l10n.nuevaPropiedadAyudaMapa,
                            style: TipografiaCampo.ayuda.copyWith(
                              color: paleta.textoSecundario,
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.l),
                          ..._campos(context, estado, c.maxWidth),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        lado,
                        EspaciadoCampo.s,
                        lado,
                        EspaciadoCampo.m,
                      ),
                      child: _Pie(estado: estado, alGuardar: cubit.enviar),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Lado de la miniatura del cultivo elegido dentro del campo.
const double _ladoMiniaturaCultivo = 32;

/// Coordenadas del punto con cuatro decimales («-17.2000, -62.6500»).
String _coordenadas(GeoPunto p) =>
    '${p.latitud.toStringAsFixed(4)}, ${p.longitud.toStringAsFixed(4)}';

/// El mapa de 170 con el pin central, las coordenadas en mono abajo a la
/// izquierda, «Alejar» y «Acercar» abajo a la derecha y, arriba a la
/// derecha, el botón que lo abre a pantalla completa.
class _Mapa extends StatelessWidget {
  const _Mapa({required this.ubicacion, required this.alAmpliar});

  final GeoPunto ubicacion;
  final VoidCallback alAmpliar;

  static const double alto = 170;

  /// Con el texto muy ampliado el mapa se achica para dejar lugar al
  /// formulario.
  static const double altoTextoGrande = 120;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<NuevaPropiedadCubit>();
    final coordenadas = _coordenadas(ubicacion);
    return ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(16) > 24
            ? altoTextoGrande
            : alto,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MapaPuntoCentralCampo(
              key: const ValueKey('nueva-propiedad-mapa'),
              inicial: cubit.state.ubicacion,
              alMover: cubit.moverMapa,
              etiqueta: l10n.nuevaPropiedadMapaAccesible,
            ),
            Positioned(
              left: EspaciadoCampo.m,
              bottom: EspaciadoCampo.rejilla,
              child: IgnorePointer(
                child: Semantics(
                  label: l10n.nuevaPropiedadCoordenadasAccesible(coordenadas),
                  excludeSemantics: true,
                  child: Container(
                    key: const ValueKey('nueva-propiedad-coordenadas'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.s,
                      vertical: EspaciadoCampo.xs / 2,
                    ),
                    decoration: BoxDecoration(
                      color: paleta.superficie.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(RadioCampo.xs),
                    ),
                    // Hasta 1,2: más grandes chocan con «Alejar» en un
                    // teléfono de 360; a pantalla completa van en grande.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.2,
                      child: Text(
                        coordenadas,
                        style: TipografiaCampo.datoMono.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              right: EspaciadoCampo.s,
              bottom: EspaciadoCampo.s,
              child: ControlesZoomMapaCampo(direccion: Axis.horizontal),
            ),
            Positioned(
              top: EspaciadoCampo.s,
              right: EspaciadoCampo.s,
              child: ControlMapaCampo(
                key: const ValueKey('nueva-propiedad-pantalla-completa'),
                icono: Icons.open_in_full_rounded,
                tooltip: l10n.mapaExpandibleAbrir,
                onPressed: alAmpliar,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Punto elegido» y sus coordenadas en mono, en la hoja del mapa a
/// pantalla completa; cambian mientras se mueve el mapa.
class _PuntoElegido extends StatelessWidget {
  const _PuntoElegido({required this.ubicacion});

  final GeoPunto ubicacion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final coordenadas = _coordenadas(ubicacion);
    return Semantics(
      label: l10n.nuevaPropiedadCoordenadasAccesible(coordenadas),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.nuevaPropiedadUbicacionElegida,
            style: TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            coordenadas,
            key: const ValueKey('nueva-propiedad-coordenadas-completo'),
            style: TipografiaCampo.cifraDato.copyWith(color: paleta.texto),
          ),
        ],
      ),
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

/// La acción principal y, encima, lo que falta o por qué no se guardó.
class _Pie extends StatelessWidget {
  const _Pie({required this.estado, required this.alGuardar});

  final NuevaPropiedadEstado estado;
  final VoidCallback alGuardar;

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
    return Column(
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
        ] else if (!estado.completa) ...[
          Text(
            l10n.nuevaPropiedadCompletar,
            textAlign: TextAlign.center,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        BotonPrimarioCampo(
          key: const ValueKey('propiedad-guardar'),
          texto: l10n.nuevaPropiedadGuardar,
          anchoCompleto: true,
          cargando: estado.enviando,
          onPressed: estado.completa ? alGuardar : null,
        ),
      ],
    );
  }
}
