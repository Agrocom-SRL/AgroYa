import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../flavor.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tema_campo.dart';
import '../../../ui/tokens_campo.dart';

/// Máximo de caracteres de nombre y de apellido en el registro.
const int largoMaximoNombreRegistro = 80;

/// Cuerpo del paso «¿Cómo te llamas?» del registro por celular (ADR 0045).
/// Compartido por las dos apps; las pantallas de registro ponen la marca
/// alrededor. No guarda nada: entrega el nombre y el apellido ya recortados
/// en [alContinuar] y quien lo use decide dónde van.
class PasoNombreVista extends StatefulWidget {
  const PasoNombreVista({
    required this.alContinuar,
    this.nombreInicial = '',
    this.apellidoInicial = '',
    super.key,
  });

  final void Function(String nombre, String apellido) alContinuar;
  final String nombreInicial;
  final String apellidoInicial;

  @override
  State<PasoNombreVista> createState() => _PasoNombreVistaState();
}

class _PasoNombreVistaState extends State<PasoNombreVista> {
  late final _nombre = TextEditingController(text: widget.nombreInicial);
  late final _apellido = TextEditingController(text: widget.apellidoInicial);
  final _focoApellido = FocusNode();
  bool _intentado = false;
  String? _ultimoAnunciado;

  /// Anuncia los errores solo al aparecer o cambiar de texto, no en cada tecla.
  void _anunciar(String? error) {
    if (error != null && error.isEmpty) error = null;
    if (error == _ultimoAnunciado) return;
    _ultimoAnunciado = error;
    if (error == null) return;
    final mensaje = error;
    final vista = View.of(context);
    final direccion = Directionality.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SemanticsService.sendAnnouncement(vista, mensaje, direccion);
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _focoApellido.dispose();
    super.dispose();
  }

  String? _error(String valor, String vacio, AppLocalizations l10n) {
    final v = valor.trim();
    if (v.isEmpty) return vacio;
    if (v.length > largoMaximoNombreRegistro) {
      return l10n.registroCelularDemasiadoLargo(largoMaximoNombreRegistro);
    }
    return null;
  }

  String? _errorNombre(AppLocalizations l10n) =>
      _error(_nombre.text, l10n.registroCelularNombreVacio, l10n);

  String? _errorApellido(AppLocalizations l10n) =>
      _error(_apellido.text, l10n.registroCelularApellidoVacio, l10n);

  void _continuar() {
    final l10n = AppLocalizations.of(context);
    setState(() => _intentado = true);
    if (_error(_nombre.text, l10n.registroCelularNombreVacio, l10n) != null ||
        _error(_apellido.text, l10n.registroCelularApellidoVacio, l10n) !=
            null) {
      return;
    }
    widget.alContinuar(_nombre.text.trim(), _apellido.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final operador = context.temaCampo.flavor == Flavor.operador;
    _anunciar(
      _intentado
          ? [_errorNombre(l10n), _errorApellido(l10n)].nonNulls.join(' ')
          : null,
    );
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.registroCelularNombreTitulo,
              style: texto.headlineSmall,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            l10n.registroCelularNombreApoyo,
            style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          CampoFormularioMarketplace(
            key: const Key('paso-nombre-nombre'),
            etiqueta: l10n.registroCelularNombreEtiqueta,
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
            keyboardType: TextInputType.name,
            onChanged: (_) => setState(() {}),
            onFieldSubmitted: (_) => _focoApellido.requestFocus(),
            errorServidor: _intentado
                ? _error(_nombre.text, l10n.registroCelularNombreVacio, l10n)
                : null,
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Focus(
            focusNode: _focoApellido,
            skipTraversal: true,
            child: CampoFormularioMarketplace(
              key: const Key('paso-nombre-apellido'),
              etiqueta: l10n.registroCelularApellidoEtiqueta,
              controller: _apellido,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.familyName],
              keyboardType: TextInputType.name,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _continuar(),
              errorServidor: _intentado
                  ? _error(
                      _apellido.text,
                      l10n.registroCelularApellidoVacio,
                      l10n,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          BotonPrincipalMarketplace(
            key: const Key('paso-nombre-continuar'),
            texto: l10n.cuentaContinuar,
            alto: operador
                ? ObjetivoTactilCampo.guantes
                : BotonPrincipalMarketplace.altoMinimo,
            onPressed: _continuar,
          ),
        ],
      ),
    );
  }
}
