import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart' show Lote;
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../red/mapeo_catalogo.dart';
import '../../solicitar/domain/reglas_solicitud.dart';
import '../../solicitar/domain/solicitud_repositorio.dart'
    show DisposicionLotes, MotivoUrgencia, TipoProducto, TipoTerreno;
import '../../solicitar/presentation/opcion_solicitud.dart';
import 'package:agroya/cliente/solicitar/presentation/opciones_disposicion_lotes.dart';
import '../../solicitar/presentation/pasos_solicitud.dart'
    show detalleDePropiedad;
import '../domain/solicitud.dart';

/// Los tipos de aplicación del contrato (`tipo_aplicacion`).
/// Centinela de [BorradorAplicacion.copiarCon]: distingue «no tocar» de
/// «dejar en `null`».
const _sinCambio = Object();

const tiposDeAplicacion = [
  'herbicida',
  'insecticida',
  'fungicida',
  'fertilizante_foliar',
  'desecante',
  'otro',
];

/// Lo que el cliente tiene escrito en los campos de fondo y de detalle de
/// aplicación del formulario de edición. Se precarga de la solicitud.
class BorradorAplicacion {
  const BorradorAplicacion({
    required this.terrenoId,
    required this.tipoAplicacion,
    required this.tipoInsumo,
    required this.productos,
    required this.aplicaciones,
    required this.aporta,
    required this.urgente,
    required this.fechaLimite,
    required this.motivo,
    required this.limpieza,
    this.disposicionLotes,
  });

  factory BorradorAplicacion.de(Solicitud s) => BorradorAplicacion(
    terrenoId: s.lote.id,
    tipoAplicacion: s.tipoAplicacion,
    tipoInsumo: s.tipoInsumo,
    productos: s.productos.toSet(),
    aplicaciones: s.numeroAplicaciones ?? ReglasSolicitud.aplicacionesMinimas,
    aporta: s.aportaProducto,
    urgente: s.urgente,
    fechaLimite: s.fechaLimite,
    motivo: s.motivoUrgencia,
    limpieza: s.limpieza,
    disposicionLotes: s.disposicionLotes,
  );

  final String terrenoId;
  final String tipoAplicacion;
  final String? tipoInsumo;

  /// Códigos del catálogo de productos.
  final Set<String> productos;
  final int aplicaciones;
  final String aporta;
  final bool urgente;
  final DateTime? fechaLimite;
  final String? motivo;
  final String? limpieza;

  /// Código de `disposicion_lotes`; `null` si no se declaró.
  final String? disposicionLotes;

  BorradorAplicacion copiarCon({
    String? terrenoId,
    String? tipoAplicacion,
    String? tipoInsumo,
    Set<String>? productos,
    int? aplicaciones,
    String? aporta,
    bool? urgente,
    DateTime? fechaLimite,
    String? motivo,
    String? limpieza,
    Object? disposicionLotes = _sinCambio,
  }) => BorradorAplicacion(
    terrenoId: terrenoId ?? this.terrenoId,
    tipoAplicacion: tipoAplicacion ?? this.tipoAplicacion,
    tipoInsumo: tipoInsumo ?? this.tipoInsumo,
    productos: productos ?? this.productos,
    aplicaciones: aplicaciones ?? this.aplicaciones,
    aporta: aporta ?? this.aporta,
    urgente: urgente ?? this.urgente,
    fechaLimite: fechaLimite ?? this.fechaLimite,
    motivo: motivo ?? this.motivo,
    limpieza: limpieza ?? this.limpieza,
    disposicionLotes: identical(disposicionLotes, _sinCambio)
        ? this.disposicionLotes
        : disposicionLotes as String?,
  );
}

String _textoAplicacion(AppLocalizations l10n, String codigo) =>
    switch (codigo) {
      'herbicida' => l10n.editarAplicacionHerbicida,
      'insecticida' => l10n.editarAplicacionInsecticida,
      'fungicida' => l10n.editarAplicacionFungicida,
      'fertilizante_foliar' => l10n.editarAplicacionFertilizanteFoliar,
      'desecante' => l10n.editarAplicacionDesecante,
      _ => l10n.editarAplicacionOtro,
    };

String _textoMotivo(AppLocalizations l10n, MotivoUrgencia m) => switch (m) {
  MotivoUrgencia.plaga => l10n.publicarMotivoPlaga,
  MotivoUrgencia.siembra => l10n.publicarMotivoSiembra,
  MotivoUrgencia.cosecha => l10n.publicarMotivoCosecha,
  MotivoUrgencia.clima => l10n.publicarMotivoClima,
  MotivoUrgencia.otro => l10n.publicarMotivoOtro,
};

/// Un bloque del formulario: si el servidor no deja editarlo se ve con su
/// valor, atenuado y sin respuesta al toque (no se oculta).
class BloqueEditable extends StatelessWidget {
  const BloqueEditable({
    required this.habilitado,
    required this.titulo,
    required this.hijo,
    this.apoyo,
    super.key,
  });

  final bool habilitado;
  final String titulo;
  final String? apoyo;
  final Widget hijo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TipografiaCampo.etiqueta.copyWith(color: paleta.texto),
        ),
        if (apoyo != null)
          Text(
            apoyo!,
            style: TipografiaCampo.etiqueta.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        const SizedBox(height: EspaciadoCampo.s),
        hijo,
        if (!habilitado)
          Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
            child: Text(
              l10n.editarNoEditable,
              style: TipografiaCampo.etiqueta.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.l),
      child: habilitado
          ? contenido
          : ExcludeFocus(
              child: IgnorePointer(
                child: Opacity(opacity: 0.55, child: contenido),
              ),
            ),
    );
  }
}

/// Los campos de aplicación del formulario de edición: propiedad, tipo de
/// aplicación, número de aplicaciones, tipo de insumo, productos, quién pone
/// el producto, urgencia y limpieza. Reutiliza los selectores y textos del
/// asistente de solicitar. [edita] dice qué campo del contrato se puede
/// cambiar (`acciones.campos_editables`).
class CamposAplicacionEdicion extends StatelessWidget {
  const CamposAplicacionEdicion({
    required this.borrador,
    required this.onCambio,
    required this.edita,
    required this.terrenos,
    required this.solicitud,
    required this.onElegirFechaLimite,
    super.key,
  });

  final BorradorAplicacion borrador;
  final ValueChanged<BorradorAplicacion> onCambio;
  final bool Function(String campo) edita;
  final List<Lote> terrenos;
  final Solicitud solicitud;
  final VoidCallback onElegirFechaLimite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = borrador;
    final tipo = MapeoCatalogo.tipoProductoDe(b.tipoInsumo);
    final productos = tipo == null
        ? const <String, String>{}
        : CatalogoProductosApi.empaquetado.codigos[tipo] ?? const {};
    final lotes = terrenos.any((t) => t.id == solicitud.lote.id)
        ? terrenos
        : [solicitud.lote, ...terrenos];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BloqueEditable(
          habilitado: edita('terreno_id'),
          titulo: l10n.editarPropiedad,
          hijo: Column(
            children: [
              for (final t in edita('terreno_id') ? lotes : [solicitud.lote])
                Padding(
                  padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                  child: OpcionSolicitud(
                    key: ValueKey('editar-terreno-${t.id}'),
                    titulo: t.nombre,
                    apoyo: detalleDePropiedad(t),
                    elegida: t.id == b.terrenoId,
                    alElegir: () => onCambio(b.copiarCon(terrenoId: t.id)),
                  ),
                ),
            ],
          ),
        ),
        BloqueEditable(
          habilitado: edita('tipo_aplicacion'),
          titulo: l10n.editarTipoAplicacion,
          hijo: Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              for (final t in tiposDeAplicacion)
                OpcionSolicitud(
                  key: ValueKey('editar-aplicacion-$t'),
                  titulo: _textoAplicacion(l10n, t),
                  elegida: t == b.tipoAplicacion,
                  alElegir: () => onCambio(b.copiarCon(tipoAplicacion: t)),
                ),
            ],
          ),
        ),
        BloqueEditable(
          habilitado: edita('numero_aplicaciones'),
          titulo: l10n.solicitarNumeroAplicaciones,
          apoyo: l10n.publicarAplicacionesRango,
          hijo: Align(
            alignment: Alignment.centerLeft,
            child: SelectorCantidadCampo(
              key: const ValueKey('editar-aplicaciones'),
              valor: Decimal.fromInt(b.aplicaciones),
              etiqueta: l10n.solicitarNumeroAplicaciones,
              minimo: Decimal.fromInt(ReglasSolicitud.aplicacionesMinimas),
              maximo: Decimal.fromInt(ReglasSolicitud.aplicacionesMaximas),
              onCambio: (v) =>
                  onCambio(b.copiarCon(aplicaciones: v.toBigInt().toInt())),
            ),
          ),
        ),
        BloqueEditable(
          habilitado: edita('tipo_insumo'),
          titulo: l10n.solicitarTipoProducto,
          hijo: GrupoOpcionesCampo<TipoProducto>.segmentado(
            key: const ValueKey('editar-tipo-insumo'),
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
            seleccionado: tipo,
            onSeleccionar: (t) {
              if (t == tipo) return;
              // Al cambiar de presentación solo quedan los productos que
              // también existen en la nueva.
              final validos =
                  (CatalogoProductosApi.empaquetado.codigos[t] ?? const {})
                      .values
                      .toSet();
              onCambio(
                b.copiarCon(
                  tipoInsumo: MapeoCatalogo.tipoInsumo(t),
                  productos: b.productos.intersection(validos),
                ),
              );
            },
          ),
        ),
        if (productos.isNotEmpty)
          BloqueEditable(
            habilitado: edita('productos'),
            titulo: l10n.solicitarProducto,
            apoyo: l10n.publicarProductosVarios,
            hijo: GrupoOpcionesCampo<String>.chips(
              key: ValueKey('editar-productos-${b.tipoInsumo}'),
              opciones: [
                for (final e in productos.entries) OpcionCampo(e.value, e.key),
              ],
              seleccionados: b.productos,
              onCambiar: (nuevos) => onCambio(b.copiarCon(productos: nuevos)),
            ),
          ),
        BloqueEditable(
          habilitado: edita('aporta_producto'),
          titulo: l10n.editarAportaProducto,
          hijo: GrupoOpcionesCampo<String>.segmentado(
            key: const ValueKey('editar-aporta'),
            opciones: [
              OpcionCampo('cliente', l10n.editarAportaCliente),
              OpcionCampo('proveedor', l10n.editarAportaProveedor),
            ],
            seleccionado: b.aporta,
            onSeleccionar: (v) => onCambio(b.copiarCon(aporta: v)),
          ),
        ),
        BloqueEditable(
          habilitado: edita('urgente'),
          titulo: l10n.publicarEsUrgente,
          apoyo: l10n.publicarUrgenteAyuda,
          hijo: Switch(
            key: const ValueKey('editar-urgente'),
            value: b.urgente,
            onChanged: (v) => onCambio(b.copiarCon(urgente: v)),
          ),
        ),
        if (b.urgente) ...[
          BloqueEditable(
            habilitado: edita('fecha_limite'),
            titulo: l10n.publicarFechaLimite,
            apoyo: l10n.publicarFechaLimiteAyuda,
            hijo: BotonSecundarioCampo(
              key: const ValueKey('editar-fecha-limite'),
              anchoCompleto: true,
              texto: b.fechaLimite == null
                  ? l10n.editarFechaLimiteElegir
                  : MaterialLocalizations.of(
                      context,
                    ).formatShortDate(b.fechaLimite!),
              onPressed: onElegirFechaLimite,
            ),
          ),
          BloqueEditable(
            habilitado: edita('motivo_urgencia'),
            titulo: l10n.publicarMotivo,
            apoyo: l10n.uiOpcional,
            hijo: Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                for (final m in MotivoUrgencia.values)
                  OpcionSolicitud(
                    key: ValueKey('editar-motivo-${m.name}'),
                    titulo: _textoMotivo(l10n, m),
                    elegida: b.motivo == m.name,
                    alElegir: () => onCambio(b.copiarCon(motivo: m.name)),
                  ),
              ],
            ),
          ),
        ],
        BloqueEditable(
          habilitado: edita('limpieza'),
          titulo: l10n.solicitarTipoTerreno,
          hijo: GrupoOpcionesCampo<TipoTerreno>.segmentado(
            key: const ValueKey('editar-limpieza'),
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
            seleccionado: MapeoCatalogo.limpiezaDe(b.limpieza),
            onSeleccionar: (t) =>
                onCambio(b.copiarCon(limpieza: MapeoCatalogo.limpieza(t))),
          ),
        ),
        BloqueEditable(
          habilitado: edita('disposicion_lotes'),
          titulo: l10n.solicitarDisposicionLotes,
          apoyo: l10n.uiOpcional,
          hijo: GrupoOpcionesCampo<DisposicionLotes>.segmentado(
            key: const ValueKey('editar-disposicion-lotes'),
            opciones: opcionesDisposicionLotes(l10n),
            seleccionado: MapeoCatalogo.disposicionLotesDe(b.disposicionLotes),
            // Tocar la opción elegida la quita (es opcional).
            onSeleccionar: (d) {
              final codigo = MapeoCatalogo.disposicionLotes(d);
              onCambio(
                b.copiarCon(
                  disposicionLotes: b.disposicionLotes == codigo
                      ? null
                      : codigo,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
