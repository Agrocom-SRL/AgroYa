import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart' show Lote;
import '../../../nucleo/marketplace/precio/justificacion_precio.dart';
import '../../../nucleo/marketplace/terrenos/presentation/galeria_fotos_terreno.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tema_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/reglas_solicitud.dart';
import '../domain/solicitud_repositorio.dart'
    show CatalogoProductos, MotivoUrgencia, TipoProducto, TipoTerreno;
import 'solicitar_cubit.dart';
import 'solicitar_estado.dart';
import 'textos_errores_solicitud.dart';

/// Margen de cada paso: 20 a los lados (handoff «DronAgro Cliente»).
const _margen = EdgeInsets.fromLTRB(
  EspaciadoCampo.margenCliente,
  EspaciadoCampo.l,
  EspaciadoCampo.margenCliente,
  EspaciadoCampo.xl,
);

/// Separación entre bloques de un paso.
const _entreBloques = SizedBox(height: EspaciadoCampo.l);

/// «420 ha · Soya»: la superficie y el cultivo de una propiedad.
String detalleDePropiedad(Lote lote) => [
  FormatoMarketplace.hectareas(lote.hectareas),
  if (lote.cultivo.trim().isNotEmpty) lote.cultivo,
].join(' · ');

/// La foto decorativa de una propiedad: la de su cultivo, como en el
/// inicio y en Propiedades.
String fotoDePropiedad(Lote lote) => ImagenesCampo.deCultivo(lote.cultivo);

/// La propiedad elegida, arriba de los pasos 2 y 3: miniatura de su cultivo,
/// nombre y «85,5 ha · Maíz» a la derecha. Informativa.
class _ResumenPropiedad extends StatelessWidget {
  const _ResumenPropiedad({required this.lote, super.key});

  final Lote lote;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.l),
      child: FilaSeleccionableCampo(
        foto: fotoDePropiedad(lote),
        titulo: lote.nombre,
        detalle: detalleDePropiedad(lote),
        detalleAlLado: true,
      ),
    );
  }
}

/// Etiqueta de un bloque (14/700), con «(opcional)» o un apoyo en el tono
/// secundario si hace falta.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, {this.apoyo});

  final String texto;
  final String? apoyo;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: texto,
            children: [
              if (apoyo != null)
                TextSpan(
                  text: ' $apoyo',
                  style: TextStyle(
                    color: paleta.textoSecundario,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          style: TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
        ),
      ),
    );
  }
}

/// Texto de ayuda o de error bajo un bloque, 13.
class _Ayuda extends StatelessWidget {
  const _Ayuda(this.texto, {this.error = false});

  final String texto;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.s - 2),
      child: Text(
        texto,
        style: TipografiaCampo.ayuda.copyWith(
          color: error ? paleta.error : paleta.textoSecundario,
          fontWeight: error ? FontWeight.w600 : null,
        ),
      ),
    );
  }
}

/// Caja de superficie de radio 18 que agrupa un control con su rótulo.
class _Caja extends StatelessWidget {
  const _Caja({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        EspaciadoCampo.rejilla,
        EspaciadoCampo.rejilla,
        EspaciadoCampo.rejilla,
      ),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        border: Border.all(color: paleta.borde),
      ),
      child: child,
    );
  }
}

// ── Paso 1: propiedad ──────────────────────────────────────────────────

/// Las propiedades guardadas para elegir una, cada una con la foto de su
/// cultivo (la nueva, si se agregó, va primero), y la acción secundaria
/// «Agregar propiedad» (contorno green-700: la principal, ámbar, es
/// «Continuar»). El mapa queda arriba, fuera de esta lista.
class PasoPropiedad extends StatelessWidget {
  const PasoPropiedad({
    required this.estado,
    required this.alAgregar,
    super.key,
  });

  final SolicitarEstado estado;
  final VoidCallback alAgregar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final nueva = estado.modoLote == ModoLote.nueva ? estado.loteNuevo : null;
    return ListView(
      padding: _margen,
      children: [
        _Etiqueta(l10n.solicitarQueLoteFumigamos),
        if (nueva == null && estado.lotes.isEmpty)
          EstadoVacioMarketplace(
            icono: Icons.landscape_outlined,
            titulo: l10n.solicitarSinPropiedadesTitulo,
            detalle: l10n.solicitarSinPropiedadesDetalle,
          )
        else ...[
          if (nueva != null) ...[
            FilaSeleccionableCampo(
              key: const ValueKey('propiedad-nueva'),
              foto: fotoDePropiedad(nueva),
              titulo: nueva.nombre,
              detalle: l10n.solicitarPropiedadNueva,
              seleccionada: true,
              onTap: () {},
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          for (final lote in estado.lotes) ...[
            FilaSeleccionableCampo(
              key: ValueKey('propiedad-${lote.id}'),
              foto: fotoDePropiedad(lote),
              titulo: lote.nombre,
              detalle: detalleDePropiedad(lote),
              seleccionada:
                  estado.modoLote == ModoLote.guardado &&
                  lote.id == estado.loteGuardado?.id,
              onTap: () {
                HapticaCampo.seleccion();
                cubit.elegirLote(lote);
              },
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
        ],
        const SizedBox(height: EspaciadoCampo.xs),
        BotonSecundarioCampo(
          key: const ValueKey('solicitar-agregar-propiedad'),
          texto: l10n.solicitarAgregarPropiedad,
          icono: Icons.add_rounded,
          anchoCompleto: true,
          onPressed: alAgregar,
        ),
        if (estado.lote != null) ...[
          const SizedBox(height: EspaciadoCampo.xl),
          const GaleriaFotosTerreno(),
        ],
      ],
    );
  }
}

// ── Paso 2: aplicación ─────────────────────────────────────────────────

/// La propiedad elegida (con su foto), las hectáreas a fumigar, el cultivo
/// si la propiedad no lo trae, el número de aplicaciones (1 a 3), la
/// presentación del producto (líquido o sólido) y, según ella, los productos
/// a marcar. Una propiedad guardada pide además el estado del terreno y la
/// distancia (una nueva ya los declaró al agregarla).
class PasoAplicacion extends StatefulWidget {
  const PasoAplicacion({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  State<PasoAplicacion> createState() => _PasoAplicacionState();
}

/// Ícono de cada producto del catálogo (los productos no llevan foto).
IconData _iconoProducto(String producto) => switch (producto) {
  CatalogoProductos.insecticida => Icons.bug_report_rounded,
  CatalogoProductos.herbicida => Icons.grass_rounded,
  CatalogoProductos.fungicida => Icons.spa_rounded,
  CatalogoProductos.fertilizante => Icons.eco_rounded,
  CatalogoProductos.coadyuvante => Icons.science_rounded,
  CatalogoProductos.antiespumante => Icons.bubble_chart_rounded,
  CatalogoProductos.semillaDePasto => Icons.yard_rounded,
  _ => Icons.local_florist_rounded,
};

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final e = widget.estado;
    final lote = e.lote;
    final guardado = e.modoLote == ModoLote.guardado;
    // El cultivo es de la propiedad: solo se pide si la propiedad no lo trae.
    final sinCultivo = lote != null && lote.cultivo.trim().isEmpty;
    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (lote != null)
          _ResumenPropiedad(
            key: const ValueKey('aplicacion-propiedad'),
            lote: lote,
          ),
        _Etiqueta(l10n.solicitarHectareasFumigar),
        _CampoHectareas(
          controller: _hectareas,
          tope: e.hectareasCalculadas,
          error: e.errorHectareas?.texto(
            l10n,
            tope: e.loteGuardado?.hectareas.toString() ?? '',
          ),
          onChanged: cubit.cambiarHectareas,
        ),
        if (sinCultivo) ...[
          _entreBloques,
          _Etiqueta(l10n.solicitarCultivo),
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              for (final c in e.cultivos)
                OpcionSeleccionableCampo(
                  key: ValueKey('cultivo-$c'),
                  etiqueta: c,
                  seleccionada: c == e.cultivo,
                  onTap: () {
                    HapticaCampo.seleccion();
                    cubit.elegirCultivo(c);
                  },
                ),
            ],
          ),
        ],
        _entreBloques,
        _Caja(
          child: _FilaConControl(
            titulo: l10n.solicitarNumeroAplicaciones,
            apoyo: l10n.publicarAplicacionesRango,
            control: SelectorCantidadCampo(
              key: const ValueKey('solicitar-aplicaciones'),
              valor: Decimal.fromInt(e.aplicaciones),
              etiqueta: l10n.solicitarNumeroAplicaciones,
              minimo: Decimal.fromInt(ReglasSolicitud.aplicacionesMinimas),
              maximo: Decimal.fromInt(ReglasSolicitud.aplicacionesMaximas),
              onCambio: (v) => cubit.cambiarAplicaciones(v.toBigInt().toInt()),
            ),
          ),
        ),
        _entreBloques,
        _Etiqueta(l10n.solicitarTipoProducto),
        GrupoOpcionesCampo<TipoProducto>.segmentado(
          opciones: [
            OpcionCampo(
              TipoProducto.liquido,
              l10n.solicitarProductoLiquido,
              icono: Icons.water_drop_rounded,
            ),
            OpcionCampo(
              TipoProducto.solido,
              l10n.solicitarProductoSolido,
              icono: Icons.grain_rounded,
            ),
          ],
          seleccionado: e.tipoProducto,
          onSeleccionar: (t) {
            if (t != e.tipoProducto) HapticaCampo.seleccion();
            cubit.elegirTipoProducto(t);
          },
        ),
        _entreBloques,
        _Etiqueta(l10n.solicitarProducto, apoyo: l10n.publicarProductosVarios),
        GrupoOpcionesCampo<String>.chips(
          // Una clave por presentación: al cambiarla no se reutilizan las
          // casillas de la otra.
          key: ValueKey('productos-${e.tipoProducto.name}'),
          opciones: [
            for (final p in e.productos)
              OpcionCampo(p, p, icono: _iconoProducto(p)),
          ],
          seleccionados: e.productosElegidos.toSet(),
          onCambiar: (nuevos) {
            HapticaCampo.seleccion();
            // Un toque cambia una sola casilla: la que entra o la que sale.
            final cambio = {
              ...nuevos.difference(e.productosElegidos.toSet()),
              ...e.productosElegidos.toSet().difference(nuevos),
            };
            cambio.forEach(cubit.alternarProducto);
          },
        ),
        if (guardado) ...[
          _entreBloques,
          _Etiqueta(l10n.solicitarTipoTerreno),
          GrupoOpcionesCampo<TipoTerreno>.segmentado(
            opciones: [
              OpcionCampo(
                TipoTerreno.limpio,
                l10n.solicitarTerrenoLimpio,
                icono: Icons.check_circle_rounded,
              ),
              OpcionCampo(
                TipoTerreno.algunosObstaculos,
                l10n.solicitarTerrenoAlgunos,
                icono: Icons.warning_amber_rounded,
              ),
              OpcionCampo(
                TipoTerreno.muchosObstaculos,
                l10n.solicitarTerrenoMuchos,
                icono: Icons.warning_rounded,
              ),
            ],
            seleccionado: e.tipoTerreno,
            onSeleccionar: (t) {
              if (t != e.tipoTerreno) HapticaCampo.seleccion();
              cubit.elegirTipoTerreno(t);
            },
          ),
          _entreBloques,
          CampoFormularioMarketplace(
            key: const ValueKey('solicitar-distancia'),
            etiqueta: l10n.solicitarDistanciaHacienda,
            opcional: true,
            controller: _distancia,
            onChanged: cubit.cambiarDistancia,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              LengthLimitingTextInputFormatter(6),
            ],
            ayuda: e.errorDistancia
                ? null
                : '${l10n.solicitarKm} · ${l10n.solicitarDistanciaAyuda}',
            errorServidor: e.errorDistancia
                ? l10n.solicitarDistanciaError
                : null,
          ),
        ],
      ],
    );
  }
}

/// Un rótulo con su apoyo a la izquierda y un control a la derecha; con el
/// texto muy ampliado el control baja a su propia línea.
class _FilaConControl extends StatelessWidget {
  const _FilaConControl({
    required this.titulo,
    required this.apoyo,
    required this.control,
  });

  final String titulo;
  final String apoyo;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final rotulo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TipografiaCampo.etiquetaCampo.copyWith(color: paleta.texto),
        ),
        Text(
          apoyo,
          style: TipografiaCampo.ayuda.copyWith(color: paleta.textoSecundario),
        ),
      ],
    );
    if (ampliado) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rotulo,
          const SizedBox(height: EspaciadoCampo.s),
          control,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: rotulo),
        const SizedBox(width: EspaciadoCampo.s),
        control,
      ],
    );
  }
}

/// El campo de hectáreas: 56 de alto, cifra en mono 20/700 y, a la derecha,
/// «de 420 ha» cuando la propiedad trae su superficie.
class _CampoHectareas extends StatelessWidget {
  const _CampoHectareas({
    required this.controller,
    required this.tope,
    required this.error,
    required this.onChanged,
  });

  final TextEditingController controller;
  final Decimal? tope;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = context.temaCampo;
    OutlineInputBorder borde(Color color, [double ancho = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(tema.radioCampoFormulario),
          borderSide: BorderSide(color: color, width: ancho),
        );
    final estilo = TipografiaCampo.cifraMedia.copyWith(color: paleta.texto);
    return Semantics(
      label: l10n.solicitarHectareasFumigar,
      child: TextField(
        key: const ValueKey('solicitar-hectareas'),
        controller: controller,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
          LengthLimitingTextInputFormatter(8),
        ],
        style: estilo,
        cursorColor: paleta.acentoTexto,
        decoration: InputDecoration(
          filled: true,
          fillColor: paleta.superficie,
          hintText: '0',
          hintStyle: estilo.copyWith(color: paleta.bordeFuerte),
          suffixText: tope == null
              ? l10n.solicitarHa
              : l10n.publicarHectareasDe(FormatoMarketplace.hectareas(tope!)),
          suffixStyle: TipografiaCampo.etiquetaCampo.copyWith(
            color: paleta.textoSecundario,
            fontWeight: FontWeight.w500,
          ),
          errorText: error,
          errorMaxLines: 4,
          errorStyle: TipografiaCampo.ayuda.copyWith(
            color: paleta.error,
            fontWeight: FontWeight.w600,
          ),
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.l,
            vertical: EspaciadoCampo.l,
          ),
          enabledBorder: borde(paleta.bordeFuerte),
          focusedBorder: borde(paleta.acentoTexto, tema.bordeFocoCampo),
          errorBorder: borde(paleta.error, 1.5),
          focusedErrorBorder: borde(paleta.error, 2),
        ),
      ),
    );
  }
}

// ── Paso 3: cuándo ─────────────────────────────────────────────────────

/// La propiedad elegida (con su foto), la fecha deseada en un calendario de
/// año, mes y día (se puede pedir con meses de anticipación) que se pliega
/// a una fila «fecha · Cambiar» al elegir el día (igual la fecha límite),
/// la urgencia (interruptor, fecha límite y motivo), el contacto de
/// referencia de una empresa y las observaciones para los pilotos. La app solo sugiere
/// marcarla urgente: nunca la marca sola (ADR 0023).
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

  String _motivo(AppLocalizations l10n, MotivoUrgencia m) => switch (m) {
    MotivoUrgencia.plaga => l10n.publicarMotivoPlaga,
    MotivoUrgencia.siembra => l10n.publicarMotivoSiembra,
    MotivoUrgencia.cosecha => l10n.publicarMotivoCosecha,
    MotivoUrgencia.clima => l10n.publicarMotivoClima,
    MotivoUrgencia.otro => l10n.publicarMotivoOtro,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final paleta = context.paleta;
    final e = widget.estado;
    final errorLimite = e.urgente && e.fechaLimite != null
        ? e.errorFechaLimite?.texto(l10n)
        : null;
    final lote = e.lote;
    // La fecha límite va de hoy al tope y nunca antes de la fecha deseada.
    final limiteDesde = e.fechasLimite.isEmpty
        ? null
        : e.fecha != null && e.fecha!.isAfter(e.fechasLimite.first)
        ? e.fecha!
        : e.fechasLimite.first;
    final limiteHasta = e.fechasLimite.isEmpty ? null : e.fechasLimite.last;
    final sinLimitePosible =
        limiteDesde == null || limiteDesde.isAfter(limiteHasta!);
    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (lote != null)
          _ResumenPropiedad(
            key: const ValueKey('cuando-propiedad'),
            lote: lote,
          ),
        _Etiqueta(l10n.publicarFechaDeseada),
        if (e.fechas.isNotEmpty)
          _CajaCalendario(
            child: CalendarioBloquesCampo(
              key: const ValueKey('publicar-calendario-fecha'),
              primerDia: e.fechas.first,
              ultimoDia: e.fechas.last,
              seleccionado: e.fecha,
              alElegir: (dia) {
                if (dia != e.fecha) HapticaCampo.seleccion();
                cubit.elegirFecha(dia);
              },
              claveDia: (dia) =>
                  ValueKey('fecha-${_diasEntre(e.fechas.first, dia)}'),
              plegableAlElegir: true,
              etiquetaResumen: l10n.publicarFechaDeseada,
            ),
          ),
        if (e.errorFecha != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(mensaje: e.errorFecha!, tono: TonoAviso.error),
        ],
        if (cubit.sugerirUrgente) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            key: const ValueKey('publicar-sugerencia-urgente'),
            mensaje: l10n.publicarSugerenciaUrgente,
            icono: Icons.bolt_rounded,
          ),
          const SizedBox(height: EspaciadoCampo.s),
          BotonSecundarioCampo(
            key: const ValueKey('publicar-marcar-urgente'),
            texto: l10n.publicarMarcarUrgente,
            icono: Icons.bolt_rounded,
            anchoCompleto: true,
            onPressed: () => cubit.cambiarUrgente(true),
          ),
        ],
        _entreBloques,
        Material(
          color: paleta.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
            side: BorderSide(
              color: e.urgente ? paleta.acento : paleta.borde,
              width: e.urgente ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            key: const ValueKey('publicar-urgente'),
            value: e.urgente,
            onChanged: (v) {
              HapticaCampo.seleccion();
              cubit.cambiarUrgente(v);
            },
            contentPadding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.xs,
            ),
            title: Text(
              l10n.publicarEsUrgente,
              style: TipografiaCampo.etiquetaCampo.copyWith(
                color: paleta.texto,
              ),
            ),
            subtitle: Text(
              l10n.publicarUrgenteAyuda,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
        ),
        if (e.urgente) ...[
          _entreBloques,
          _Etiqueta(l10n.publicarFechaLimite),
          if (sinLimitePosible)
            _Ayuda(
              l10n.publicarFechaLimiteSinOpciones(
                ReglasSolicitud.topeFechaLimiteDias,
              ),
              error: true,
            )
          else ...[
            _CajaCalendario(
              child: CalendarioBloquesCampo(
                key: const ValueKey('publicar-calendario-limite'),
                primerDia: limiteDesde,
                ultimoDia: limiteHasta,
                seleccionado: e.fechaLimite,
                alElegir: (dia) {
                  if (dia != e.fechaLimite) HapticaCampo.seleccion();
                  cubit.elegirFechaLimite(dia);
                },
                claveDia: (dia) => dia.isBefore(limiteDesde)
                    ? null
                    : ValueKey(
                        'fecha-limite-'
                        '${_diasEntre(e.fechasLimite.first, dia)}',
                      ),
                plegableAlElegir: true,
                etiquetaResumen: l10n.publicarFechaLimite,
              ),
            ),
            _Ayuda(
              errorLimite ??
                  (e.fechaLimite == null
                      ? ErrorFechaLimite.requerida.texto(l10n)
                      : l10n.publicarFechaLimiteAyuda),
              error: errorLimite != null,
            ),
          ],
          _entreBloques,
          _Etiqueta(l10n.publicarMotivo, apoyo: l10n.uiOpcional),
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              for (final m in MotivoUrgencia.values)
                OpcionSeleccionableCampo(
                  key: ValueKey('motivo-${m.name}'),
                  etiqueta: _motivo(l10n, m),
                  seleccionada: e.motivoUrgencia == m,
                  onTap: () {
                    HapticaCampo.seleccion();
                    cubit.elegirMotivoUrgencia(m);
                  },
                ),
            ],
          ),
        ],
        if (e.contactos.isNotEmpty) ...[
          _entreBloques,
          _Etiqueta(l10n.contactosEmpresaPublicar),
          Text(
            l10n.contactosEmpresaPublicarAyuda,
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          for (final c in e.contactos) ...[
            FilaSeleccionableCampo(
              key: ValueKey('solicitar-contacto-${c.id}'),
              icono: Icons.person_outline_rounded,
              titulo: c.nombre,
              detalle: [?c.cargo, c.telefono].join(' · '),
              seleccionada: c.id == e.contactoId,
              onTap: () {
                HapticaCampo.seleccion();
                cubit.elegirContacto(c.id);
              },
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
        ],
        _entreBloques,
        CampoFormularioMarketplace(
          key: const ValueKey('solicitar-observaciones'),
          etiqueta: l10n.publicarObservaciones,
          opcional: true,
          controller: _observaciones,
          onChanged: cubit.cambiarObservaciones,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ayuda: l10n.solicitarCultivosVecinosLineasElectricas,
        ),
      ],
    );
  }
}

/// Días entre dos fechas sin hora; redondea por los cambios de horario.
int _diasEntre(DateTime desde, DateTime hasta) =>
    (DateTime(
              hasta.year,
              hasta.month,
              hasta.day,
            ).difference(DateTime(desde.year, desde.month, desde.day)).inHours /
            24)
        .round();

/// El calendario sobre una superficie de radio 18 con borde.
class _CajaCalendario extends StatelessWidget {
  const _CajaCalendario({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      decoration: BoxDecoration(
        color: paleta.superficie,
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        border: Border.all(color: paleta.borde),
      ),
      child: child,
    );
  }
}

// ── Paso 4: precio ─────────────────────────────────────────────────────

/// El precio por hectárea que propone el cliente (−/+ o escrito), la
/// justificación opcional, el total estimado en vivo y el resumen, con la
/// foto de la propiedad en su encabezado. El precio
/// no es una tarifa: los pilotos aceptan o contraofertan. El total es solo
/// una estimación: el precio final lo calcula el servidor con las hectáreas
/// ejecutadas.
class PasoPrecio extends StatefulWidget {
  const PasoPrecio({required this.estado, super.key});

  final SolicitarEstado estado;

  @override
  State<PasoPrecio> createState() => _PasoPrecioState();
}

class _PasoPrecioState extends State<PasoPrecio> {
  late final _justificacion = TextEditingController(
    text: widget.estado.justificacion,
  );

  @override
  void dispose() {
    _justificacion.dispose();
    super.dispose();
  }

  /// Cómo se reescribe el precio tras − o +: «119,4».
  static String _textoPrecio(Decimal v) => v.toString().replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitarCubit>();
    final paleta = context.paleta;
    final e = widget.estado;
    final lote = e.lote;
    final hectareas = e.hectareas;
    if (lote == null || hectareas == null) return const SizedBox.shrink();
    final total = e.total;
    final precio = e.precio;

    return ListView(
      padding: _margen,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _Etiqueta(l10n.publicarPrecioPregunta),
        Container(
          padding: const EdgeInsets.all(EspaciadoCampo.m),
          decoration: BoxDecoration(
            color: paleta.superficie,
            borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
            border: Border.all(
              color: e.errorPrecio == null ? paleta.borde : paleta.error,
            ),
          ),
          child: SelectorCantidadCampo(
            key: const ValueKey('solicitar-selector-precio'),
            valor: precio,
            etiqueta: l10n.solicitarPrecioPorHectarea,
            minimo: Decimal.one,
            prefijo: 'Bs',
            unidad: l10n.publicarPorHectarea,
            lado: SelectorCantidadCampo.ladoPrecio,
            estiloValor: TipografiaCampo.cifraHeroe,
            expandido: true,
            editable: true,
            textoInicial: e.precioTexto,
            claveCampo: const ValueKey('solicitar-precio'),
            formato: FormatoMarketplace.bsNumero,
            formatoEdicion: _textoPrecio,
            onTexto: cubit.cambiarPrecio,
            onCambio: (v) => cubit.cambiarPrecio(_textoPrecio(v)),
          ),
        ),
        if (e.errorPrecio != null)
          _Ayuda(e.errorPrecio!.texto(l10n), error: true)
        else
          _Ayuda(l10n.publicarPrecioAyuda),
        _entreBloques,
        CampoFormularioMarketplace(
          key: const ValueKey('campo-justificacion-precio'),
          etiqueta: l10n.publicarJustificacion,
          opcional: true,
          controller: _justificacion,
          onChanged: cubit.cambiarJustificacion,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
            LengthLimitingTextInputFormatter(JustificacionPrecio.maximo),
          ],
          ayuda: l10n.precioJustificacionAyuda,
        ),
        _entreBloques,
        TarjetaTotalCampo(
          key: const ValueKey('publicar-total'),
          titulo: l10n.solicitarTotalEstimado,
          claveCifra: const ValueKey('resumen-precio'),
          cifra: total == null
              ? l10n.solicitarBs2
              : FormatoMarketplace.bs(total),
          detalle: total == null || precio == null
              ? l10n.solicitarEscribePrecioParaVer
              : l10n.publicarTotalDetalle(
                  FormatoMarketplace.hectareas(hectareas),
                  FormatoMarketplace.bs(precio),
                ),
          nota: l10n.publicarNotaPago,
        ),
        _entreBloques,
        TarjetaResumenCampo(
          key: const ValueKey('publicar-resumen'),
          titulo: lote.nombre,
          subtitulo: [
            FormatoMarketplace.hectareas(hectareas),
            if ((e.cultivo ?? '').isNotEmpty) e.cultivo!,
          ].join(' · '),
          foto: ImagenesCampo.deCultivo(e.cultivo ?? lote.cultivo),
          filas: [
            FilaResumenCampo(
              etiqueta: l10n.publicarResumenAplicacion,
              valor: l10n.publicarAplicacionVeces(
                e.producto ?? '',
                e.aplicaciones,
              ),
            ),
            if (e.fecha != null)
              FilaResumenCampo(
                etiqueta: l10n.publicarResumenCuando,
                valor: e.urgente && e.fechaLimite != null
                    ? l10n.publicarCuandoUrgente(
                        FormatoMarketplace.fechaCorta(e.fecha!),
                        FormatoMarketplace.fechaCorta(e.fechaLimite!),
                      )
                    : FormatoMarketplace.fechaCorta(e.fecha!),
              ),
          ],
        ),
      ],
    );
  }
}
