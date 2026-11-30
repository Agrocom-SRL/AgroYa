import '../../../nucleo/marketplace/precio/presentation/campo_justificacion_precio.dart';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/terrenos/presentation/galeria_fotos_terreno.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/solicitud_repositorio.dart' show TipoProducto, TipoTerreno;
import 'opcion_solicitud.dart';
import 'solicitar_cubit.dart';
import 'solicitar_estado.dart';
import 'textos_errores_solicitud.dart';

const _margen = EdgeInsets.fromLTRB(
  EspaciadoCampo.l,
  EspaciadoCampo.l,
  EspaciadoCampo.l,
  EspaciadoCampo.xl,
);

/// Con el texto muy ampliado, etiqueta y valor no entran lado a lado.
bool _textoAmpliado(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

class _Pregunta extends StatelessWidget {
  const _Pregunta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      texto,
      style: TipografiaCampo.tituloBloque.copyWith(color: context.paleta.texto),
    ),
  );
}

// ── Paso 1: terreno ────────────────────────────────────────────────────

/// Lo que acompaña al mapa en el paso «Terreno»: las propiedades guardadas
/// para elegir una, o el panel para marcar la ubicación de una nueva.
class PanelLote extends StatelessWidget {
  const PanelLote({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final hayNueva = estado.modoLote == ModoLote.nueva && estado.lote != null;
    return ListView(
      padding: _margenConBoton,
      children: [
        _Pregunta(l10n.solicitarQueLoteFumigamos),
        const SizedBox(height: EspaciadoCampo.m),
        if (!hayNueva && estado.lotes.isEmpty)
          EstadoVacioMarketplace(
            icono: Icons.landscape_outlined,
            titulo: l10n.solicitarSinPropiedadesTitulo,
            detalle: l10n.solicitarSinPropiedadesDetalle,
          )
        else ...[
          if (hayNueva) ...[
            _TarjetaPropiedad(
              clave: const ValueKey('propiedad-nueva'),
              nombre: estado.lote!.nombre,
              detalle: l10n.solicitarPropiedadNueva,
              elegida: true,
              alTocar: () {},
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
          for (final lote in estado.lotes) ...[
            _TarjetaPropiedad(
              clave: ValueKey('propiedad-${lote.id}'),
              nombre: lote.nombre,
              detalle:
                  '${lote.zona} · ${lote.cultivo} · '
                  '${FormatoMarketplace.hectareas(lote.hectareas)}',
              elegida:
                  estado.modoLote == ModoLote.guardado &&
                  lote.id == estado.loteGuardado?.id,
              alTocar: () {
                HapticaCampo.seleccion();
                cubit.elegirLote(lote);
              },
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
        ],
        if (estado.lote != null) ...[
          const SizedBox(height: EspaciadoCampo.l),
          const GaleriaFotosTerreno(),
        ],
      ],
    );
  }
}

/// Margen de la lista con espacio al pie para el botón flotante.
const _margenConBoton = EdgeInsets.fromLTRB(
  EspaciadoCampo.l,
  EspaciadoCampo.l,
  EspaciadoCampo.l,
  96,
);

/// Ícono de Material en un círculo tonal verde (el contenedor del primario):
/// el ámbar queda para lo que pide atención.
class _BurbujaTonal extends StatelessWidget {
  const _BurbujaTonal(this.icono);

  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: paleta.acentoContenedor,
          shape: BoxShape.circle,
        ),
        child: Icon(icono, size: 24, color: paleta.sobreAcentoContenedor),
      ),
    );
  }
}

/// Una propiedad en la lista: ícono en burbuja, nombre, detalle y una tilde
/// cuando está elegida (no depende solo del color).
class _TarjetaPropiedad extends StatelessWidget {
  const _TarjetaPropiedad({
    required this.clave,
    required this.nombre,
    required this.detalle,
    required this.elegida,
    required this.alTocar,
  });

  final Key clave;
  final String nombre;
  final String detalle;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return Semantics(
      selected: elegida,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: SuperficieMarketplace(
        key: clave,
        resaltada: elegida,
        onTap: alTocar,
        child: Row(
          children: [
            const _BurbujaTonal(Icons.location_on_rounded),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: texto.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    detalle,
                    style: texto.bodySmall?.copyWith(
                      color: paleta.textoSecundario,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (elegida) ...[
              const SizedBox(width: EspaciadoCampo.s),
              Icon(Icons.check_circle_rounded, color: paleta.acentoTexto),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Paso 2: aplicación ─────────────────────────────────────────────────

/// Hectáreas, cultivo y producto.
class PasoAplicacion extends StatefulWidget {
  const PasoAplicacion({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  State<PasoAplicacion> createState() => _PasoAplicacionState();
}

class _PasoAplicacionState extends State<PasoAplicacion> {
  late final _hectareas = TextEditingController(
    text: widget.estado.hectareasTexto,
  );
  late final _distancia = TextEditingController(
    text: widget.estado.distanciaTexto,
  );

  @override
  void dispose() {
    _hectareas.dispose();
    _distancia.dispose();
    super.dispose();
  }

  OutlineInputBorder _borde(Color color, [double ancho = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioOpcion),
        borderSide: BorderSide(color: color, width: ancho),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final e = widget.estado;
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final calculadas = e.hectareasCalculadas;
    final cultivos = {
      if (e.cultivo != null && e.cultivo!.isNotEmpty) e.cultivo!,
      ...e.cultivos,
    };
    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _Pregunta(l10n.solicitarQueVamosAplicar),
        TituloGrupoSolicitud(l10n.solicitarHectareasFumigar),
        Semantics(
          label: l10n.solicitarHectareasFumigar,
          child: TextField(
            key: const ValueKey('solicitar-hectareas'),
            controller: _hectareas,
            onChanged: cubit.cambiarHectareas,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              LengthLimitingTextInputFormatter(8),
            ],
            style: TipografiaCampo.cifraGrande.copyWith(color: paleta.texto),
            cursorColor: paleta.acentoTexto,
            decoration: InputDecoration(
              filled: true,
              fillColor: paleta.superficie,
              hintText: '0',
              hintStyle: TipografiaCampo.cifraGrande.copyWith(
                color: paleta.bordeFuerte,
              ),
              suffixText: l10n.solicitarHa,
              suffixStyle: texto.titleLarge?.copyWith(
                color: paleta.textoSecundario,
              ),
              helperText: calculadas == null
                  ? null
                  : l10n.solicitarHectareasDelLote(
                      FormatoMarketplace.hectareas(calculadas),
                    ),
              helperMaxLines: 4,
              helperStyle: texto.bodySmall?.copyWith(
                color: paleta.textoSecundario,
              ),
              errorText: e.errorHectareas?.texto(
                l10n,
                tope: e.loteGuardado?.hectareas.toString() ?? '',
              ),
              errorMaxLines: 4,
              errorStyle: texto.bodySmall?.copyWith(color: paleta.error),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.m,
              ),
              enabledBorder: _borde(paleta.bordeFuerte),
              focusedBorder: _borde(paleta.acentoTexto, 2),
              errorBorder: _borde(paleta.error),
              focusedErrorBorder: _borde(paleta.error, 2),
            ),
          ),
        ),
        TituloGrupoSolicitud(l10n.solicitarCultivo),
        Wrap(
          spacing: EspaciadoCampo.s,
          runSpacing: EspaciadoCampo.s,
          children: [
            for (final c in cultivos)
              OpcionSolicitud(
                titulo: c,
                elegida: c == e.cultivo,
                alElegir: () => cubit.elegirCultivo(c),
              ),
          ],
        ),
        TituloGrupoSolicitud(l10n.solicitarProducto),
        for (final p in e.productos)
          CheckboxListTile(
            key: ValueKey('producto-$p'),
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            controlAffinity: ListTileControlAffinity.leading,
            value: e.productosElegidos.contains(p),
            onChanged: (_) {
              HapticaCampo.seleccion();
              cubit.alternarProducto(p);
            },
            title: Text(p, style: texto.bodyLarge),
          ),
        TituloGrupoSolicitud(l10n.solicitarTipoProducto),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TarjetaTipoTerreno(
                  clave: const ValueKey('producto-liquido'),
                  icono: Icons.water_drop_rounded,
                  titulo: l10n.solicitarProductoLiquido,
                  detalle: l10n.solicitarProductoLiquidoDetalle,
                  elegida: e.tipoProducto == TipoProducto.liquido,
                  alElegir: () =>
                      cubit.elegirTipoProducto(TipoProducto.liquido),
                ),
              ),
              const SizedBox(width: EspaciadoCampo.s),
              Expanded(
                child: _TarjetaTipoTerreno(
                  clave: const ValueKey('producto-solido'),
                  icono: Icons.grain_rounded,
                  titulo: l10n.solicitarProductoSolido,
                  detalle: l10n.solicitarProductoSolidoDetalle,
                  elegida: e.tipoProducto == TipoProducto.solido,
                  alElegir: () => cubit.elegirTipoProducto(TipoProducto.solido),
                ),
              ),
            ],
          ),
        ),
        TituloGrupoSolicitud(l10n.solicitarNumeroAplicaciones),
        SuperficieMarketplace(
          child: Center(
            child: StepperCampo(
              valor: e.aplicaciones,
              etiqueta: l10n.solicitarNumeroAplicaciones,
              unidad: l10n.solicitarAplicacionesUnidad,
              minimo: 1,
              maximo: 10,
              onCambio: cubit.cambiarAplicaciones,
            ),
          ),
        ),
        TituloGrupoSolicitud(l10n.solicitarTipoTerreno),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TarjetaTipoTerreno(
                  clave: const ValueKey('terreno-limpio'),
                  icono: Icons.grass_rounded,
                  titulo: l10n.solicitarTerrenoLimpio,
                  detalle: l10n.solicitarTerrenoLimpioDetalle,
                  elegida: e.tipoTerreno == TipoTerreno.limpio,
                  alElegir: () => cubit.elegirTipoTerreno(TipoTerreno.limpio),
                ),
              ),
              const SizedBox(width: EspaciadoCampo.s),
              Expanded(
                child: _TarjetaTipoTerreno(
                  clave: const ValueKey('terreno-obstaculos'),
                  icono: Icons.park_rounded,
                  titulo: l10n.solicitarTerrenoObstaculos,
                  detalle: l10n.solicitarTerrenoObstaculosDetalle,
                  elegida: e.tipoTerreno == TipoTerreno.conObstaculos,
                  alElegir: () =>
                      cubit.elegirTipoTerreno(TipoTerreno.conObstaculos),
                ),
              ),
            ],
          ),
        ),
        TituloGrupoSolicitud(l10n.solicitarDistanciaHacienda),
        TextField(
          key: const ValueKey('solicitar-distancia'),
          controller: _distancia,
          onChanged: cubit.cambiarDistancia,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            hintText: '0',
            suffixText: l10n.solicitarKm,
            helperText: l10n.solicitarDistanciaAyuda,
            helperMaxLines: 3,
            errorText: e.errorDistancia ? l10n.solicitarDistanciaError : null,
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

/// Opción de tipo de terreno: dos tarjetas lado a lado (pauta 7), la elegida
/// con borde de acento y tilde.
class _TarjetaTipoTerreno extends StatelessWidget {
  const _TarjetaTipoTerreno({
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
                _BurbujaTonal(icono),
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

// ── Paso 3: cuándo ─────────────────────────────────────────────────────

/// Fecha deseada, accesos y observaciones: lo que un piloto necesita saber
/// antes de ofertar.
class PasoCuando extends StatefulWidget {
  const PasoCuando({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  State<PasoCuando> createState() => _PasoCuandoState();
}

class _PasoCuandoState extends State<PasoCuando> {
  late final _observaciones = TextEditingController(
    text: widget.estado.observaciones,
  );

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final estado = widget.estado;
    // Un terreno ya registrado trae sus accesos; solo uno nuevo los pide.
    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _Pregunta(l10n.solicitarCuandoNecesitas),
        const SizedBox(height: EspaciadoCampo.l),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, dia) in estado.fechas.indexed) ...[
                  if (i > 0) const SizedBox(width: EspaciadoCampo.s),
                  _TarjetaFecha(
                    key: ValueKey('fecha-$i'),
                    fecha: dia,
                    elegida: dia == estado.fecha,
                    alElegir: () => cubit.elegirFecha(dia),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (estado.errorFecha != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(mensaje: estado.errorFecha!, tono: TonoAviso.error),
        ],
        if (cubit.fechaUrgente) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(mensaje: l10n.solicitarPedirloParaMananaMarca),
        ],
        if (estado.contactos.isNotEmpty) ...[
          TituloGrupoSolicitud(
            AppLocalizations.of(context).contactosEmpresaPublicar,
          ),
          Text(
            AppLocalizations.of(context).contactosEmpresaPublicarAyuda,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          RadioGroup<int>(
            groupValue: estado.contactoId,
            onChanged: (id) {
              if (id != null) cubit.elegirContacto(id);
            },
            child: Column(
              children: [
                for (final c in estado.contactos)
                  RadioListTile<int>(
                    key: ValueKey('solicitar-contacto-${c.id}'),
                    contentPadding: EdgeInsets.zero,
                    value: c.id,
                    title: Text(c.nombre),
                    subtitle: Text([?c.cargo, c.telefono].join(' · ')),
                  ),
              ],
            ),
          ),
        ],
        TituloGrupoSolicitud(l10n.solicitarDatosParaLosPilotos),
        TextField(
          key: const ValueKey('solicitar-observaciones'),
          controller: _observaciones,
          onChanged: cubit.cambiarObservaciones,
          maxLength: 500,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.solicitarObservacionesOpcional,
            hintText: l10n.solicitarCultivosVecinosLineasElectricas,
          ),
        ),
      ],
    );
  }
}

class _TarjetaFecha extends StatelessWidget {
  const _TarjetaFecha({
    required this.fecha,
    required this.elegida,
    required this.alElegir,
    super.key,
  });

  final DateTime fecha;
  final bool elegida;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final forma = BorderRadius.circular(radioOpcion);
    final apoyo = texto.bodySmall?.copyWith(
      color: elegida ? paleta.texto : paleta.textoSecundario,
      fontWeight: elegida ? FontWeight.w700 : FontWeight.w500,
    );
    return Semantics(
      button: true,
      selected: elegida,
      inMutuallyExclusiveGroup: true,
      label: FormatoMarketplace.fechaConDia(fecha),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
        constraints: const BoxConstraints(minWidth: 64, minHeight: 80),
        decoration: BoxDecoration(
          color: elegida ? paleta.acentoContenedor : paleta.superficie,
          borderRadius: forma,
          border: Border.all(
            color: elegida ? paleta.acentoTexto : paleta.bordeFuerte,
            width: elegida ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: forma,
            onTap: () {
              if (!elegida) HapticaCampo.seleccion();
              alElegir();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.m,
                vertical: EspaciadoCampo.s,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(FormatoMarketplace.diaSemana(fecha), style: apoyo),
                  Text('${fecha.day}', style: texto.headlineSmall),
                  Text(
                    FormatoMarketplace.fechaCorta(fecha).split(' ').last,
                    style: apoyo,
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

// ── Paso 4: precio ─────────────────────────────────────────────────────

/// El precio por hectárea que propone el cliente, con el total estimado y un
/// resumen de lo que se va a publicar. El precio no es una tarifa: los
/// pilotos aceptan o contraofertan.
class PasoPrecio extends StatefulWidget {
  const PasoPrecio({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  State<PasoPrecio> createState() => _PasoPrecioState();
}

class _PasoPrecioState extends State<PasoPrecio> {
  /// La parte entera del precio escrito, para el stepper de ±1 Bs.
  static int _precioEntero(Decimal? precio) =>
      precio == null ? 1 : precio.truncate().toBigInt().toInt().clamp(1, 99999);

  late final _precio = TextEditingController(text: widget.estado.precioTexto);
  late final _justificacion = TextEditingController(
    text: widget.estado.justificacion,
  );

  @override
  void dispose() {
    _precio.dispose();
    _justificacion.dispose();
    super.dispose();
  }

  OutlineInputBorder _borde(Color color, [double ancho = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioOpcion),
        borderSide: BorderSide(color: color, width: ancho),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final e = widget.estado;
    final lote = e.lote;
    final hectareas = e.hectareas;
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    if (lote == null || hectareas == null) return const SizedBox.shrink();
    final total = e.total;

    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _Pregunta(l10n.solicitarCuantoPagasPorHectarea),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          l10n.solicitarLosPilotosPuedenAceptar,
          style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        // Con ±1 se ajusta de a un boliviano; el campo de abajo admite el
        // precio exacto (con decimales) y es el que valida el cubit.
        SuperficieMarketplace(
          child: Center(
            child: StepperCampo(
              valor: _precioEntero(e.precio),
              etiqueta: l10n.solicitarPrecioPorHectarea,
              unidad: 'Bs/ha',
              minimo: 1,
              maximo: 99999,
              onCambio: (v) {
                final escrito = '$v';
                _precio.value = TextEditingValue(
                  text: escrito,
                  selection: TextSelection.collapsed(offset: escrito.length),
                );
                cubit.cambiarPrecio(escrito);
              },
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        Semantics(
          label: l10n.solicitarPrecioExactoPorHectarea,
          child: TextField(
            key: const ValueKey('solicitar-precio'),
            controller: _precio,
            onChanged: cubit.cambiarPrecio,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              LengthLimitingTextInputFormatter(8),
            ],
            style: TipografiaCampo.cifraMedia.copyWith(color: paleta.texto),
            cursorColor: paleta.acentoTexto,
            decoration: InputDecoration(
              filled: true,
              fillColor: paleta.superficie,
              hintText: '0',
              hintStyle: TipografiaCampo.cifraMedia.copyWith(
                color: paleta.bordeFuerte,
              ),
              labelText: l10n.solicitarPrecioExacto,
              prefixText: l10n.solicitarBs,
              prefixStyle: TipografiaCampo.cifraMedia.copyWith(
                color: paleta.textoSecundario,
              ),
              suffixText: l10n.solicitarPor,
              suffixStyle: texto.titleMedium?.copyWith(
                color: paleta.textoSecundario,
              ),
              errorText: e.errorPrecio?.texto(l10n),
              errorMaxLines: 3,
              errorStyle: texto.bodySmall?.copyWith(color: paleta.error),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.m,
              ),
              enabledBorder: _borde(paleta.bordeFuerte),
              focusedBorder: _borde(paleta.acentoTexto, 2),
              errorBorder: _borde(paleta.error),
              focusedErrorBorder: _borde(paleta.error, 2),
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        SuperficieMarketplace(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.solicitarTotalEstimado,
                style: texto.bodyMedium?.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: total == null
                    ? Text(
                        l10n.solicitarBs2,
                        key: const ValueKey('resumen-precio'),
                        style: TipografiaCampo.cifraGrande.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      )
                    : CifraCampo(
                        key: const ValueKey('resumen-precio'),
                        valor: FormatoMarketplace.bsNumero(total),
                        unidad: 'Bs',
                        estilo: TipografiaCampo.cifraGrande,
                      ),
              ),
              Text(
                total == null
                    ? l10n.solicitarEscribePrecioParaVer
                    : l10n.solicitarHa2(
                        FormatoMarketplace.bs(e.precio!),
                        FormatoMarketplace.hectareas(hectareas),
                      ),
                style: texto.bodySmall?.copyWith(color: paleta.textoSecundario),
              ),
              Divider(height: EspaciadoCampo.xl, color: paleta.borde),
              Text(
                l10n.solicitarPrecioFinalCalculaCon,
                style: texto.bodySmall?.copyWith(color: paleta.textoSecundario),
              ),
            ],
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        CampoJustificacionPrecio(
          controller: _justificacion,
          onChanged: cubit.cambiarJustificacion,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        SuperficieMarketplace(
          child: Column(
            children: [
              _FilaResumen(l10n.solicitarLote, '${lote.nombre}, ${lote.zona}'),
              _FilaResumen(
                l10n.solicitarSuperficie2,
                FormatoMarketplace.hectareas(hectareas),
              ),
              _FilaResumen(l10n.solicitarCultivo, e.cultivo ?? ''),
              _FilaResumen(l10n.solicitarProducto, e.producto ?? ''),
              _FilaResumen(
                l10n.solicitarTipoTerreno,
                e.tipoTerreno == TipoTerreno.limpio
                    ? l10n.solicitarTerrenoLimpio
                    : l10n.solicitarTerrenoObstaculos,
              ),
              _FilaResumen(
                l10n.solicitarTipoProducto,
                e.tipoProducto == TipoProducto.liquido
                    ? l10n.solicitarProductoLiquido
                    : l10n.solicitarProductoSolido,
              ),
              _FilaResumen(
                l10n.solicitarNumeroAplicaciones,
                '${e.aplicaciones}',
              ),
              if (e.distanciaKm != null)
                _FilaResumen(
                  l10n.solicitarDistanciaHacienda,
                  '${e.distanciaKm} ${l10n.solicitarKm}',
                ),
              if (e.fecha != null)
                _FilaResumen(
                  l10n.solicitarFecha,
                  FormatoMarketplace.fechaConDia(e.fecha!),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaResumen extends StatelessWidget {
  const _FilaResumen(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final nombre = Text(
      etiqueta,
      style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
    );
    final dato = Text(
      valor,
      textAlign: _textoAmpliado(context) ? TextAlign.start : TextAlign.end,
      style: texto.bodyMedium?.copyWith(
        color: paleta.texto,
        fontWeight: FontWeight.w800,
      ),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.xs),
        child: _textoAmpliado(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [nombre, dato],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: nombre,
                  ),
                  const SizedBox(width: EspaciadoCampo.m),
                  Expanded(child: dato),
                ],
              ),
      ),
    );
  }
}
