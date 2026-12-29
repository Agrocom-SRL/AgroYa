import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../flavor.dart';
import '../../presentation/tarjeta_paso_acceso.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tema_campo.dart';
import '../../../ui/tokens_campo.dart';
import 'campo_otro_contacto.dart';
import 'paso_celular_vista.dart' show DestinoAcceso, celularParaCampo;

/// Máximo de caracteres de nombre y de apellido en el registro.
const int largoMaximoNombreRegistro = 80;

/// Máximo de caracteres de la empresa opcional del registro (contrato de
/// `agroya-web`).
const int largoMaximoEmpresaRegistro = 150;

/// Cuerpo del paso «¿Cómo te llamas?» del registro por celular (ADR 0045).
/// Compartido por las dos apps; las pantallas de registro ponen la marca
/// alrededor. No guarda nada: entrega el nombre y el apellido ya recortados
/// en [alContinuar] y quien lo use decide dónde van.
class PasoNombreVista extends StatefulWidget {
  const PasoNombreVista({
    required this.alContinuar,
    this.nombreInicial = '',
    this.apellidoInicial = '',
    this.otroContacto,
    this.alOtroContacto,
    this.otroContactoInicial = '',
    this.alCedula,
    this.cedulaInicial = '',
    this.etiquetaEmpresa,
    this.alEmpresa,
    this.empresaInicial = '',
    this.antesDelBoton,
    super.key,
  });

  final void Function(String nombre, String apellido) alContinuar;
  final String nombreInicial;
  final String apellidoInicial;

  /// Tipo del campo obligatorio del otro contacto (el celular, ADR 0053),
  /// cuando el correo ya se verificó antes del nombre (entrada sin cuenta).
  /// Sin él no se muestra.
  final DestinoAcceso? otroContacto;

  /// Recibe el otro contacto normalizado justo antes de [alContinuar].
  final ValueChanged<String?>? alOtroContacto;
  final String otroContactoInicial;

  /// Con él se pide la cédula de identidad junto al celular de contacto
  /// (obligatoria, ADR 0056) y se entrega recortada antes de continuar.
  final ValueChanged<String>? alCedula;
  final String cedulaInicial;

  /// Con [etiquetaEmpresa] y [alEmpresa] se ofrece el campo opcional de la
  /// empresa o razón social, que se entrega recortado antes de continuar.
  final String? etiquetaEmpresa;
  final ValueChanged<String>? alEmpresa;
  final String empresaInicial;

  /// Contenido justo sobre «Continuar» (las casillas legales del registro:
  /// la aceptación va en el primer paso, ADR 0060).
  final Widget? antesDelBoton;

  @override
  State<PasoNombreVista> createState() => _PasoNombreVistaState();
}

class _PasoNombreVistaState extends State<PasoNombreVista> {
  late final _nombre = TextEditingController(text: widget.nombreInicial);
  late final _apellido = TextEditingController(text: widget.apellidoInicial);
  late final _cedula = TextEditingController(text: widget.cedulaInicial);
  late final _empresa = TextEditingController(text: widget.empresaInicial);
  late final _otro = TextEditingController(
    text:
        widget.otroContacto == DestinoAcceso.celular &&
            widget.otroContactoInicial.isNotEmpty
        ? celularParaCampo(widget.otroContactoInicial)
        : widget.otroContactoInicial,
  );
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
    _otro.dispose();
    _cedula.dispose();
    _empresa.dispose();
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

  String? _errorOtro(AppLocalizations l10n) {
    final tipo = widget.otroContacto;
    if (tipo == null || widget.alOtroContacto == null) return null;
    return errorOtroContacto(l10n, tipo, _otro.text);
  }

  bool get _conCedula =>
      widget.otroContacto != null &&
      widget.alOtroContacto != null &&
      widget.alCedula != null;

  String? _errorCedula(AppLocalizations l10n) =>
      _conCedula ? errorCedulaRegistro(l10n, _cedula.text) : null;

  bool get _conEmpresa =>
      widget.etiquetaEmpresa != null && widget.alEmpresa != null;

  String? _errorEmpresa(AppLocalizations l10n) =>
      _conEmpresa && _empresa.text.trim().length > largoMaximoEmpresaRegistro
      ? l10n.registroCelularDemasiadoLargo(largoMaximoEmpresaRegistro)
      : null;

  void _continuar() {
    final l10n = AppLocalizations.of(context);
    setState(() => _intentado = true);
    if (_error(_nombre.text, l10n.registroCelularNombreVacio, l10n) != null ||
        _error(_apellido.text, l10n.registroCelularApellidoVacio, l10n) !=
            null ||
        _errorOtro(l10n) != null ||
        _errorCedula(l10n) != null ||
        _errorEmpresa(l10n) != null) {
      return;
    }
    final tipo = widget.otroContacto;
    final alOtro = widget.alOtroContacto;
    if (tipo != null && alOtro != null) {
      alOtro(normalizarOtroContacto(tipo, _otro.text));
    }
    if (_conCedula) widget.alCedula!(_cedula.text.trim());
    if (_conEmpresa) widget.alEmpresa!(_empresa.text.trim());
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
          ? [
              _errorNombre(l10n),
              _errorApellido(l10n),
              _errorOtro(l10n),
              _errorCedula(l10n),
              _errorEmpresa(l10n),
            ].nonNulls.join(' ')
          : null,
    );
    return DesplazableTarjetaAcceso(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.otroContacto != null && widget.alOtroContacto != null
                  ? l10n.registroDatosTitulo
                  : l10n.registroCelularNombreTitulo,
              style: texto.headlineSmall,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            l10n.registroCelularNombreApoyo,
            style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          // El celular va primero: se ve sin desplazar en un teléfono
          // pequeño (la entrada sin cuenta llega aquí a pedirlo).
          if (widget.otroContacto != null && widget.alOtroContacto != null) ...[
            CampoOtroContacto(
              tipo: widget.otroContacto!,
              controller: _otro,
              error: _intentado ? _errorOtro(l10n) : null,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          CampoFormularioMarketplace(
            key: const Key('paso-nombre-nombre'),
            etiqueta: l10n.registroCelularNombreEtiqueta,
            icono: Icons.person_outline_rounded,
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
            keyboardType: TextInputType.name,
            onChanged: (_) => setState(() {}),
            // «Siguiente» del teclado lleva al apellido (el recorrido de
            // foco del campo con `TextInputAction.next`).
            errorServidor: _intentado
                ? _error(_nombre.text, l10n.registroCelularNombreVacio, l10n)
                : null,
          ),
          const SizedBox(height: EspaciadoCampo.m),
          CampoFormularioMarketplace(
            key: const Key('paso-nombre-apellido'),
            etiqueta: l10n.registroCelularApellidoEtiqueta,
            icono: Icons.person_outline_rounded,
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
          if (_conCedula) ...[
            const SizedBox(height: EspaciadoCampo.m),
            CampoCedulaRegistro(
              key: const Key('registro-cedula'),
              controller: _cedula,
              error: _intentado ? _errorCedula(l10n) : null,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _continuar(),
            ),
          ],
          if (_conEmpresa) ...[
            const SizedBox(height: EspaciadoCampo.m),
            CampoFormularioMarketplace(
              key: const Key('paso-nombre-empresa'),
              etiqueta: widget.etiquetaEmpresa!,
              icono: Icons.storefront_outlined,
              controller: _empresa,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.organizationName],
              onChanged: (_) => setState(() {}),
              errorServidor: _intentado ? _errorEmpresa(l10n) : null,
            ),
          ],
          if (widget.antesDelBoton case final antes?) ...[
            const SizedBox(height: EspaciadoCampo.m),
            antes,
          ],
          const SizedBox(height: EspaciadoCampo.l),
          BotonPrincipalMarketplace(
            key: const Key('paso-nombre-continuar'),
            texto: l10n.cuentaContinuar,
            alto: operador
                ? ObjetivoTactilCampo.guantes
                : BotonPrincipalMarketplace.altoMinimo,
            // Solo con nombre y apellido escritos.
            onPressed:
                _nombre.text.trim().isEmpty || _apellido.text.trim().isEmpty
                ? null
                : _continuar,
          ),
        ],
      ),
    );
  }
}
