import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/fila_seleccionable_campo.dart';
import '../../ui/componentes/hoja_inferior_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/moderacion.dart';
import 'moderacion_cubit.dart';
import 'textos_moderacion.dart';

/// Lo que hace la hoja al enviar: llama al servidor con el motivo y el
/// detalle (el consentimiento ya está marcado) y devuelve cómo terminó.
typedef EnviarReporte =
    Future<ResultadoModeracion> Function(MotivoReporte motivo, String? detalle);

/// Abre la hoja de reporte: motivos, detalle opcional (hasta 280) y el
/// consentimiento obligatorio. Devuelve `true` si el reporte se envió.
Future<bool> mostrarHojaReporte(
  BuildContext context, {
  required String titulo,
  required EnviarReporte enviar,
}) async {
  final r = await mostrarHojaInferiorCampo<bool>(
    context: context,
    builder: (_) => HojaReporte(titulo: titulo, enviar: enviar),
  );
  return r ?? false;
}

class HojaReporte extends StatefulWidget {
  const HojaReporte({required this.titulo, required this.enviar, super.key});

  final String titulo;
  final EnviarReporte enviar;

  @override
  State<HojaReporte> createState() => _HojaReporteState();
}

class _HojaReporteState extends State<HojaReporte> {
  final _detalle = TextEditingController();
  MotivoReporte? _motivo;
  var _consentimiento = false;
  var _enviando = false;
  ResultadoModeracion? _error;

  @override
  void dispose() {
    _detalle.dispose();
    super.dispose();
  }

  bool get _puedeEnviar => _motivo != null && _consentimiento && !_enviando;

  Future<void> _enviar() async {
    final motivo = _motivo;
    if (motivo == null || !_consentimiento) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    final r = await widget.enviar(motivo, _detalle.text);
    if (!mounted) return;
    if (r == ResultadoModeracion.ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _enviando = false;
      _error = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.titulo,
            key: const ValueKey('reporte-titulo'),
            style: TipografiaCampo.tituloBloque.copyWith(color: paleta.texto),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            t.moderacionIntroReporte,
            style: TipografiaCampo.cuerpoSecundario.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          for (final m in MotivoReporte.values) ...[
            FilaSeleccionableCampo(
              key: ValueKey('reporte-motivo-${m.valor}'),
              titulo: textoMotivoReporte(t, m),
              seleccionada: _motivo == m,
              onTap: _enviando ? null : () => setState(() => _motivo = m),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
          ],
          const SizedBox(height: EspaciadoCampo.s),
          TextField(
            key: const ValueKey('reporte-detalle'),
            controller: _detalle,
            enabled: !_enviando,
            minLines: 2,
            maxLines: 4,
            maxLength: largoMaximoDetalleReporte,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: t.moderacionDetalleEtiqueta,
              helperText: t.moderacionDetalleAyuda,
            ),
          ),
          // La hoja pinta su fondo en una caja: el ListTile necesita su
          // propio Material para que el toque se vea.
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              key: const ValueKey('reporte-consentimiento'),
              value: _consentimiento,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: _enviando
                  ? null
                  : (v) => setState(() => _consentimiento = v ?? false),
              title: Text(
                t.moderacionConsentimiento,
                style: TipografiaCampo.etiquetaCampo.copyWith(
                  color: paleta.texto,
                ),
              ),
              subtitle: Text(
                t.moderacionConsentimientoDetalle,
                style: TipografiaCampo.cuerpoSecundario.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  textoErrorModeracion(t, _error!),
                  key: const ValueKey('reporte-error'),
                  style: TipografiaCampo.cuerpoSecundario.copyWith(
                    color: paleta.error,
                  ),
                ),
              ),
            ),
          const SizedBox(height: EspaciadoCampo.s),
          BotonPrimarioCampo(
            key: const ValueKey('reporte-enviar'),
            texto: t.moderacionEnviarReporte,
            enviando: _enviando,
            anchoCompleto: true,
            onPressed: _puedeEnviar ? _enviar : null,
          ),
        ],
      ),
    );
  }
}
