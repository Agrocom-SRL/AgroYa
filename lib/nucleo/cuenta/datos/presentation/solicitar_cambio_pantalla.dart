import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/dominio/falla.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';
import 'campos_datos_editables.dart';

/// «Solicitar un cambio»: la persona elige qué datos cambiar, escribe los
/// nuevos y el motivo. Un administrador la aprueba (los datos cambian) o la
/// rechaza con un motivo (ADR 0051). Se cierra con `true` si se envió.
class SolicitarCambioPantalla extends StatefulWidget {
  const SolicitarCambioPantalla({
    required this.repositorio,
    required this.actuales,
    super.key,
  });

  final DatosPersonalesRepositorio repositorio;

  /// Los datos vigentes: los campos elegidos empiezan con ellos.
  final DatosPersonales actuales;

  @override
  State<SolicitarCambioPantalla> createState() =>
      _SolicitarCambioPantallaState();
}

class _SolicitarCambioPantallaState extends State<SolicitarCambioPantalla> {
  static const _minimo = 10;
  static const _maximo = 1000;

  final _clave = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  late final _control = ControlDatosEditables(widget.actuales.editables);
  Set<CampoEditable> _campos = {};
  bool _enviando = false;
  bool _enviada = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    _control.dispose();
    super.dispose();
  }

  DatosEditables get _propuestos => DatosEditables(
    nombres: _campos.contains(CampoEditable.nombres)
        ? _control.nombres.text.trim()
        : null,
    apellidos: _campos.contains(CampoEditable.apellidos)
        ? _control.apellidos.text.trim()
        : null,
    documento: _campos.contains(CampoEditable.documento)
        ? _control.documento
        : null,
  );

  Future<void> _enviar() async {
    final t = AppLocalizations.of(context);
    if (_campos.isEmpty) {
      setState(() => _error = t.datosPersonalesSolicitarSinCampos);
      return;
    }
    if (!(_clave.currentState?.validate() ?? false)) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.repositorio.solicitarCambio(
        motivo: _motivo.text.trim(),
        datos: _propuestos,
      );
      if (mounted) setState(() => _enviada = true);
    } on SinConexion {
      if (mounted) _fallo(t.datosPersonalesErrorSinConexion);
    } on OperacionRechazada catch (e) {
      if (mounted) {
        _fallo(switch (e.motivo) {
          'solicitud_abierta' => t.datosPersonalesSolicitudAbierta,
          'sin_cambios' => t.datosPersonalesSinCambios,
          _ when e.codigo == 422 => e.errores.values.firstOrNull ?? e.mensaje,
          _ => t.datosPersonalesErrorEnviar,
        });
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
          children: [
            Text(
              t.datosPersonalesSolicitarIntro,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            Text(
              t.datosPersonalesSolicitarCampos,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            GrupoOpcionesCampo<CampoEditable>.chips(
              key: const Key('solicitar-cambio-campos'),
              opciones: [
                OpcionCampo(CampoEditable.nombres, t.datosPersonalesNombres),
                OpcionCampo(
                  CampoEditable.apellidos,
                  t.datosPersonalesApellidos,
                ),
                OpcionCampo(
                  CampoEditable.documento,
                  t.datosPersonalesDocumento,
                ),
              ],
              seleccionados: _campos,
              onCambiar: _enviando
                  ? (_) {}
                  : (c) => setState(() {
                      _campos = c;
                      _error = null;
                    }),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            ...camposDatosEditables(
              context: context,
              control: _control,
              habilitado: !_enviando,
              campos: _campos,
              alCambiarTipo: (tipo) => setState(() => _control.tipo = tipo),
            ),
            CampoFormularioMarketplace(
              key: const Key('solicitar-cambio-motivo'),
              estilo: EstiloCampo.limpio,
              icono: Icons.chat_bubble_outline_rounded,
              etiqueta: t.datosPersonalesMotivo,
              controller: _motivo,
              enabled: !_enviando,
              ayuda: t.datosPersonalesMotivoAyuda,
              minLines: 3,
              maxLines: 8,
              maxLength: _maximo,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) {
                final largo = (v ?? '').trim().length;
                if (largo < _minimo) return t.datosPersonalesMotivoCorto;
                if (largo > _maximo) return t.datosPersonalesMotivoLargo;
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              AvisoMarketplace(
                key: const Key('solicitar-cambio-error'),
                mensaje: _error!,
                tono: TonoAviso.error,
              ),
            ],
          ],
        ),
      ),
      pie: BotonPrimarioCampo(
        key: const Key('solicitar-cambio-enviar'),
        texto: t.datosPersonalesEnviar,
        enviando: _enviando,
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
        texto: t.datosPersonalesListo,
        onPressed: alTerminar,
      ),
    );
  }
}
