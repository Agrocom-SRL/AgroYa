import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/dominio/falla.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/datos_personales_repositorio.dart';

/// «Solicitar un cambio»: el motivo escrito va a atención al cliente, donde un
/// administrador lo revisa. Se cierra con `true` si la solicitud se envió.
/// Usa la plantilla de las páginas del perfil ([PaginaPerfilCampo]).
class SolicitarCambioPantalla extends StatefulWidget {
  const SolicitarCambioPantalla({required this.repositorio, super.key});

  final DatosPersonalesRepositorio repositorio;

  @override
  State<SolicitarCambioPantalla> createState() =>
      _SolicitarCambioPantallaState();
}

class _SolicitarCambioPantallaState extends State<SolicitarCambioPantalla> {
  static const _minimo = 10;

  final _clave = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  bool _enviando = false;
  bool _enviada = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!(_clave.currentState?.validate() ?? false)) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.repositorio.solicitarCambio(_motivo.text.trim());
      if (mounted) setState(() => _enviada = true);
    } on SinConexion {
      if (mounted) _fallo(t.datosPersonalesErrorSinConexion);
    } on OperacionRechazada catch (e) {
      if (mounted) {
        _fallo(
          e.motivo == 'solicitud_abierta'
              ? t.datosPersonalesSolicitudAbierta
              : t.datosPersonalesErrorEnviar,
        );
      }
    } on Object {
      if (mounted) _fallo(t.datosPersonalesErrorEnviar);
    }
  }

  void _fallo(String mensaje) => setState(() {
    _enviando = false;
    _error = mensaje;
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PaginaPerfilCampo(
      titulo: t.datosPersonalesSolicitar,
      etiquetaVolver: t.componentesVolver,
      cuerpo: _enviada ? _Enviada(alTerminar: _cerrar) : _formulario(t),
    );
  }

  void _cerrar() => Navigator.of(context).pop(true);

  Widget _formulario(AppLocalizations t) {
    return CuerpoConPieCampo(
      cuerpo: Form(
        key: _clave,
        child: ListView(
          padding: PaginaPerfilCampo.relleno,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: EntradaCampo.escalonar([
            Text(
              t.datosPersonalesSolicitarIntro,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            CampoFormularioMarketplace(
              estilo: EstiloCampo.limpio,
              icono: Icons.chat_bubble_outline_rounded,
              etiqueta: t.datosPersonalesMotivo,
              controller: _motivo,
              enabled: !_enviando,
              ayuda: t.datosPersonalesMotivoAyuda,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().length < _minimo
                  ? t.datosPersonalesMotivoCorto
                  : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              AvisoMarketplace(
                key: const Key('solicitar-cambio-error'),
                mensaje: _error!,
                tono: TonoAviso.error,
              ),
            ],
          ]),
        ),
      ),
      pie: BotonPrimarioCampo(
        key: const Key('solicitar-cambio-enviar'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.datosPersonalesEnviar,
        cargando: _enviando,
        onPressed: _enviar,
      ),
    );
  }
}

/// Éxito: confirma que la solicitud llegó y qué pasa ahora.
class _Enviada extends StatelessWidget {
  const _Enviada({required this.alTerminar});

  final VoidCallback alTerminar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CuerpoConPieCampo(
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: [
          const SizedBox(height: EspaciadoCampo.xxl),
          EntradaCampo(
            child: EstadoFinalPaginaCampo(
              icono: Icons.mark_email_read_outlined,
              titulo: t.datosPersonalesEnviada,
              detalle: t.datosPersonalesEnviadaDetalle,
            ),
          ),
        ],
      ),
      pie: BotonPrimarioCampo(
        key: const Key('solicitar-cambio-listo'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.datosPersonalesListo,
        onPressed: alTerminar,
      ),
    );
  }
}
