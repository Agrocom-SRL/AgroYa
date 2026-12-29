import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/cuenta/presentation/campo_otro_contacto.dart';
import '../../auth/cuenta/presentation/paso_celular_vista.dart';
import '../../marketplace/ui/boton_principal_marketplace.dart';
import '../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../ui/componentes/barras_sistema_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/contacto.dart';
import 'contactos_cubit.dart';

/// Hoja para agregar o corregir un contacto. [guardar] devuelve el resultado
/// del servidor: si falla, la hoja queda abierta con lo escrito y dice por
/// qué.
class HojaContacto extends StatefulWidget {
  const HojaContacto({required this.guardar, this.contacto, super.key});

  final ContactoReferencia? contacto;
  final Future<ResultadoContacto> Function(DatosContacto datos) guardar;

  /// Abre la hoja; devuelve `true` si el contacto se guardó.
  static Future<bool?> abrir(
    BuildContext context, {
    required Future<ResultadoContacto> Function(DatosContacto datos) guardar,
    ContactoReferencia? contacto,
  }) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => HojaContacto(guardar: guardar, contacto: contacto),
  );

  @override
  State<HojaContacto> createState() => _HojaContactoState();
}

class _HojaContactoState extends State<HojaContacto> {
  late final _nombre = TextEditingController(text: widget.contacto?.nombre);
  late final _celular = TextEditingController(
    text: widget.contacto?.telefono.replaceFirst(RegExp(r'^\+591'), ''),
  );

  /// Un número de otro país se edita entero, con su `+`.
  late final bool _extranjero = switch (widget.contacto?.telefono) {
    final t? => t.startsWith('+') && !t.startsWith('+591'),
    null => false,
  };
  bool _enviando = false;
  bool _intento = false;
  String? _fallo;

  @override
  void dispose() {
    _nombre.dispose();
    _celular.dispose();
    super.dispose();
  }

  bool get _nombreValido => _nombre.text.trim().isNotEmpty;
  String? _errorCelular(AppLocalizations t) =>
      errorOtroContacto(t, DestinoAcceso.celular, _celular.text);

  Future<void> _guardar() async {
    setState(() => _intento = true);
    final celular = normalizarOtroContacto(
      DestinoAcceso.celular,
      _celular.text,
    );
    if (!_nombreValido || celular == null) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _fallo = null;
    });
    final r = await widget.guardar(
      DatosContacto(nombre: _nombre.text, telefono: celular),
    );
    if (!mounted) return;
    switch (r) {
      case ContactoGuardado():
        Navigator.of(context).pop(true);
      case ContactoFallo(:final sinConexion, :final mensaje):
        setState(() {
          _enviando = false;
          _fallo = sinConexion
              ? t.contactosSinConexion
              : (mensaje ?? t.contactosErrorGuardar);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        0,
        EspaciadoCampo.l,
        math.max(
              MediaQuery.viewInsetsOf(context).bottom,
              context.insetInferior,
            ) +
            EspaciadoCampo.l,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                widget.contacto == null ? t.contactosNuevo : t.contactosEditar,
                style: EscalaPaginaCampo.tituloSeccion(context),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              estilo: EstiloCampo.limpio,
              icono: Icons.person_outline_rounded,
              key: const ValueKey('contacto-nombre'),
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              etiqueta: t.contactosNombre,
              errorServidor: _intento && !_nombreValido
                  ? t.contactosErrorNombre
                  : null,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            CampoFormularioMarketplace(
              estilo: EstiloCampo.limpio,
              icono: Icons.phone_outlined,
              key: const ValueKey('contacto-celular'),
              controller: _celular,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              prefijo: _extranjero ? null : '+591',
              etiqueta: t.contactosCelular,
              errorServidor: _intento ? _errorCelular(t) : null,
              onFieldSubmitted: (_) => _guardar(),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              t.contactosAvisar,
              style: EscalaPaginaCampo.secundario(context),
            ),
            if (_fallo != null) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Semantics(
                liveRegion: true,
                child: Text(
                  _fallo!,
                  key: const ValueKey('contacto-fallo'),
                  style: EscalaPaginaCampo.secundario(
                    context,
                  ).copyWith(color: paleta.error),
                ),
              ),
            ],
            const SizedBox(height: EspaciadoCampo.l),
            BotonPrincipalMarketplace(
              key: const ValueKey('contacto-guardar'),
              texto: t.contactosGuardar,
              enviando: _enviando,
              textoEnviando: t.envioGuardando,
              onPressed: _guardar,
            ),
            TextButton(
              onPressed: _enviando ? null : () => Navigator.of(context).pop(),
              child: Text(t.contactosCancelar),
            ),
          ],
        ),
      ),
    );
  }
}
