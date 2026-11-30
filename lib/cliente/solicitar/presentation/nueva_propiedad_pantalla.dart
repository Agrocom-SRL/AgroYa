import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/reglas_solicitud.dart';
import '../domain/solicitud_repositorio.dart';
import 'mapa_solicitud.dart';
import 'opcion_solicitud.dart';

/// Página «Nueva propiedad»: el mapa arriba para marcar la ubicación con un
/// punto (no se dibuja ningún contorno) y debajo todo lo que describe el
/// terreno: nombre, hectáreas, estado (limpio o con obstáculos), distancia
/// desde la hacienda y cómo se llega. La acción principal, al pie, devuelve
/// la [PropiedadNueva] a quien la abrió.
class NuevaPropiedadPantalla extends StatefulWidget {
  const NuevaPropiedadPantalla({super.key});

  @override
  State<NuevaPropiedadPantalla> createState() => _NuevaPropiedadPantallaState();
}

class _NuevaPropiedadPantallaState extends State<NuevaPropiedadPantalla> {
  final _nombre = TextEditingController();
  final _hectareas = TextEditingController();
  final _distancia = TextEditingController();
  final _accesos = TextEditingController();
  GeoPunto? _ubicacion;
  TipoTerreno _tipo = TipoTerreno.limpio;

  @override
  void initState() {
    super.initState();
    for (final c in [_nombre, _hectareas, _distancia, _accesos]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _hectareas.dispose();
    _distancia.dispose();
    _accesos.dispose();
    super.dispose();
  }

  Decimal? get _ha => ReglasSolicitud.errorDeHectareas(_hectareas.text) == null
      ? ReglasSolicitud.parsearHectareas(_hectareas.text)
      : null;

  Decimal? get _km {
    final t = _distancia.text.trim().replaceAll(',', '.');
    if (t.isEmpty) return null;
    final v = Decimal.tryParse(t);
    return v == null || v < Decimal.zero ? null : v;
  }

  bool get _kmInvalido => _distancia.text.trim().isNotEmpty && _km == null;

  bool get _completa =>
      _ubicacion != null &&
      _nombre.text.trim().isNotEmpty &&
      _ha != null &&
      !_kmInvalido;

  void _guardar() {
    final ubicacion = _ubicacion;
    final ha = _ha;
    if (!_completa || ubicacion == null || ha == null) return;
    final accesos = _accesos.text.trim();
    Navigator.of(context).pop(
      PropiedadNueva(
        lote: Lote(
          id: 'lote-${DateTime.now().microsecondsSinceEpoch}',
          nombre: _nombre.text.trim(),
          zona: 'Ubicación marcada',
          cultivo: '',
          hectareas: ha,
          poligono: [ubicacion],
        ),
        tipoTerreno: _tipo,
        distanciaKm: _km,
        accesos: accesos.isEmpty ? null : accesos,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: ObjetivoTactilCampo.minimo,
        title: Text(l10n.solicitarNuevaPropiedad),
        leading: IconButton(
          tooltip: l10n.publicarLoteCerrar,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: (c.maxHeight * 0.34).clamp(140.0, 360.0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MapaSolicitud(
                      key: const ValueKey('nueva-propiedad-mapa'),
                      lotes: const [],
                      ubicacion: _ubicacion,
                      marcando: true,
                      alMarcar: (p) => setState(() => _ubicacion = p),
                    ),
                    Positioned(
                      left: EspaciadoCampo.m,
                      right: EspaciadoCampo.m,
                      bottom: EspaciadoCampo.m,
                      child: _Pista(marcada: _ubicacion != null),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EspaciadoCampo.l,
                    EspaciadoCampo.l,
                    EspaciadoCampo.l,
                    EspaciadoCampo.xl,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    TextField(
                      key: const ValueKey('propiedad-nombre'),
                      controller: _nombre,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.solicitarNombrePropiedad,
                        hintText: l10n.solicitarNombrePropiedadEjemplo,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                    TextField(
                      key: const ValueKey('propiedad-hectareas'),
                      controller: _hectareas,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                        LengthLimitingTextInputFormatter(8),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.solicitarHectareasPropiedad,
                        suffixText: l10n.solicitarHa,
                        errorText:
                            _hectareas.text.trim().isEmpty ||
                                ReglasSolicitud.errorDeHectareas(
                                      _hectareas.text,
                                    ) ==
                                    null
                            ? null
                            : l10n.solicitarHectareasInvalidas,
                      ),
                    ),
                    TituloGrupoSolicitud(l10n.solicitarTipoTerreno),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _OpcionTerreno(
                              clave: const ValueKey('terreno-limpio'),
                              icono: Icons.grass_rounded,
                              titulo: l10n.solicitarTerrenoLimpio,
                              detalle: l10n.solicitarTerrenoLimpioDetalle,
                              elegida: _tipo == TipoTerreno.limpio,
                              alElegir: () =>
                                  setState(() => _tipo = TipoTerreno.limpio),
                            ),
                          ),
                          const SizedBox(width: EspaciadoCampo.s),
                          Expanded(
                            child: _OpcionTerreno(
                              clave: const ValueKey('terreno-obstaculos'),
                              icono: Icons.park_rounded,
                              titulo: l10n.solicitarTerrenoObstaculos,
                              detalle: l10n.solicitarTerrenoObstaculosDetalle,
                              elegida: _tipo == TipoTerreno.conObstaculos,
                              alElegir: () => setState(
                                () => _tipo = TipoTerreno.conObstaculos,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TituloGrupoSolicitud(l10n.solicitarDistanciaHacienda),
                    TextField(
                      key: const ValueKey('solicitar-distancia'),
                      controller: _distancia,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: InputDecoration(
                        hintText: '0',
                        suffixText: l10n.solicitarKm,
                        helperText: l10n.solicitarDistanciaAyuda,
                        helperMaxLines: 3,
                        errorText: _kmInvalido
                            ? l10n.solicitarDistanciaError
                            : null,
                        errorMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                    TextField(
                      key: const ValueKey('solicitar-accesos'),
                      controller: _accesos,
                      maxLength: 300,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.solicitarComoLlegaLoteOpcional,
                        hintText: l10n.solicitarCaminoPortonReferencias,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.l,
                  EspaciadoCampo.s,
                  EspaciadoCampo.l,
                  EspaciadoCampo.l,
                ),
                child: FilledButton(
                  key: const ValueKey('propiedad-guardar'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      ObjetivoTactilCampo.guantes,
                    ),
                  ),
                  onPressed: _completa ? _guardar : null,
                  child: Text(l10n.solicitarGuardarPropiedad),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicación sobre el mapa: qué hacer y, una vez marcado, que ya quedó.
class _Pista extends StatelessWidget {
  const _Pista({required this.marcada});

  final bool marcada;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.m,
          vertical: EspaciadoCampo.s,
        ),
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: BorderRadius.circular(RadioCampo.capsula),
          border: Border.all(color: paleta.borde),
        ),
        child: Row(
          children: [
            Icon(
              marcada ? Icons.check_circle_rounded : Icons.touch_app_outlined,
              size: 20,
              color: marcada ? paleta.exito : paleta.acentoTexto,
            ),
            const SizedBox(width: EspaciadoCampo.s),
            Expanded(
              child: Text(
                marcada
                    ? l10n.solicitarUbicacionMarcada
                    : l10n.solicitarMarcaUbicacionAyuda,
                style: TipografiaCampo.cuerpoSecundario.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dos tarjetas lado a lado; la elegida lleva borde de acento y tilde.
class _OpcionTerreno extends StatelessWidget {
  const _OpcionTerreno({
    required this.clave,
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.elegida,
    required this.alElegir,
  });

  final Key clave;
  final IconData icono;
  final String titulo;
  final String detalle;
  final bool elegida;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: elegida,
      inMutuallyExclusiveGroup: true,
      child: SuperficieMarketplace(
        key: clave,
        resaltada: elegida,
        onTap: () {
          if (!elegida) HapticaCampo.seleccion();
          alElegir();
        },
        padding: const EdgeInsets.all(EspaciadoCampo.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: paleta.acentoContenedor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icono,
                      size: 22,
                      color: paleta.sobreAcentoContenedor,
                    ),
                  ),
                ),
                if (elegida)
                  Icon(Icons.check_circle_rounded, color: paleta.acentoTexto),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Text(titulo, style: texto.titleMedium),
            Text(
              detalle,
              style: texto.bodySmall?.copyWith(color: paleta.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }
}
