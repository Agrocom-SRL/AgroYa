import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../flavor.dart';
import '../../presentation/tarjeta_paso_acceso.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tema_campo.dart';
import '../../../ui/tokens_campo.dart';
import 'campo_otro_contacto.dart';

/// Prefijo de Bolivia que se antepone a un número de 8 dígitos.
const String prefijoCelularBolivia = '+591';

/// Normaliza lo escrito en el campo de celular, o devuelve `null` si la forma
/// no es válida. Quita espacios, guiones, puntos y paréntesis; después:
/// 8 dígitos → `+591` + dígitos; `+` seguido de 8 a 15 dígitos → se conserva.
/// La regla final la da el servidor.
String? normalizarCelularRegistro(String crudo) {
  final limpio = crudo.replaceAll(RegExp(r'[\s\-.()]'), '');
  if (RegExp(r'^\d{8}$').hasMatch(limpio)) {
    return '$prefijoCelularBolivia$limpio';
  }
  if (RegExp(r'^\+\d{8,15}$').hasMatch(limpio)) return limpio;
  return null;
}

/// Lo contrario de [normalizarCelularRegistro], para precargar el campo: un
/// celular guardado de Bolivia (`+59171234567`) vuelve a `712 34 567`, sin el
/// prefijo que el campo ya muestra. Otro país se deja con su `+`.
String celularParaCampo(String guardado) {
  final limpio = guardado.trim();
  final local = limpio.startsWith(prefijoCelularBolivia)
      ? limpio.substring(prefijoCelularBolivia.length)
      : limpio;
  return FormatoCelularBolivia.formatear(local);
}

/// Normaliza un correo escrito en el paso de acceso, o devuelve `null` si la
/// forma no es válida. Solo revisa la forma: la regla final la da el servidor.
String? normalizarCorreoAcceso(String crudo) {
  final limpio = crudo.trim();
  if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(limpio)) return limpio;
  return null;
}

/// Tipo de un contacto: el código de acceso llega solo al correo (ADR 0053);
/// el celular es un dato de contacto que se pide sin verificar.
enum DestinoAcceso { celular, correo }

/// Agrupa un celular de Bolivia como `7xx xx xxx` mientras se escribe: solo
/// dígitos y hasta 8. Si empieza con `+` (otro país) deja escribir libre
/// dígitos, espacios y guiones. El valor que se envía lo limpia
/// [normalizarCelularRegistro], así que los espacios nunca viajan.
class FormatoCelularBolivia extends TextInputFormatter {
  const FormatoCelularBolivia();

  /// Agrupa hasta 8 dígitos en `3 2 3`.
  static String agrupar(String digitos) {
    final b = StringBuffer();
    for (var i = 0; i < digitos.length; i++) {
      if (i == 3 || i == 5) b.write(' ');
      b.write(digitos[i]);
    }
    return b.toString();
  }

  /// El valor inicial con el mismo formato que al escribir.
  static String formatear(String crudo) => const FormatoCelularBolivia()
      .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: crudo))
      .text;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final texto = newValue.text.trimLeft();
    if (texto.startsWith('+')) {
      final libre =
          '+${texto.substring(1).replaceAll(RegExp(r'[^0-9\s\-]'), '')}';
      return TextEditingValue(
        text: libre,
        selection: TextSelection.collapsed(offset: libre.length),
      );
    }
    // Cuántos dígitos quedan antes del cursor, para reponerlo tras agrupar.
    final fin = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, newValue.text.length)
        : newValue.text.length;
    var antes = newValue.text
        .substring(0, fin)
        .replaceAll(RegExp(r'\D'), '')
        .length;
    final digitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    final recortados = digitos.length > 8 ? digitos.substring(0, 8) : digitos;
    if (antes > recortados.length) antes = recortados.length;
    final agrupado = agrupar(recortados);
    var cursor = 0;
    for (var vistos = 0; cursor < agrupado.length && vistos < antes; cursor++) {
      if (agrupado[cursor] != ' ') vistos++;
    }
    return TextEditingValue(
      text: agrupado,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

/// Cuerpo del paso «¿Cuál es tu correo?» del registro y la entrada (ADR 0053):
/// el código llega solo al correo. Compartido por las dos apps; no llama a la
/// red: entrega el correo normalizado en [alEnviar] y muestra lo que le pasen
/// ([enviando], [errorDelServidor], [yaTieneCuenta]). En el registro pide
/// además el celular obligatorio, que no se verifica ([alOtroContacto]).
class PasoCelularVista extends StatefulWidget {
  const PasoCelularVista({
    required this.alEnviar,
    this.alVolver,
    this.alIniciarSesion,
    this.enviando = false,
    this.errorDelServidor,
    this.yaTieneCuenta = false,
    this.telefonoInicial = '',
    this.antesDelBoton,
    this.despuesDelBoton,
    this.encabezado,
    this.titulo,
    this.apoyo,
    this.alOtroContacto,
    this.otroContactoInicial = '',
    this.alCedula,
    this.cedulaInicial = '',
    super.key,
  });

  /// Recibe el correo sin espacios.
  final ValueChanged<String> alEnviar;

  /// Vuelve al paso del nombre; sin él no se muestra la acción.
  final VoidCallback? alVolver;

  /// Acción del aviso «Ya tienes una cuenta».
  final VoidCallback? alIniciarSesion;
  final bool enviando;

  /// Texto ya traducido, bajo el campo.
  final String? errorDelServidor;
  final bool yaTieneCuenta;
  final String telefonoInicial;

  /// Contenido que va justo sobre «Enviar código» (p. ej. las casillas
  /// legales del registro del cliente).
  final Widget? antesDelBoton;

  /// Contenido bajo «Enviar código» (p. ej. el enlace «Crear cuenta» de la
  /// entrada del cliente).
  final Widget? despuesDelBoton;

  /// Contenido sobre el título (p. ej. la nota de sesión vencida).
  final Widget? encabezado;

  /// Título y apoyo ya traducidos; sin ellos, los del registro.
  final String? titulo;
  final String? apoyo;

  /// Con él, el registro muestra el campo obligatorio del celular de contacto
  /// (sin verificar) y lo entrega normalizado justo antes de [alEnviar].
  final ValueChanged<String?>? alOtroContacto;

  /// Lo ya escrito en el campo del celular, para no perderlo al volver.
  final String otroContactoInicial;

  /// Con él se pide la cédula de identidad junto al celular de contacto
  /// (obligatoria, ADR 0056) y se entrega recortada antes de continuar.
  final ValueChanged<String>? alCedula;
  final String cedulaInicial;

  @override
  State<PasoCelularVista> createState() => _PasoCelularVistaState();
}

class _PasoCelularVistaState extends State<PasoCelularVista> {
  late final _correo = TextEditingController(
    text: widget.telefonoInicial.contains('@') ? widget.telefonoInicial : '',
  );

  /// Celular de contacto del registro: obligatorio y sin verificar.
  late final _cedula = TextEditingController(text: widget.cedulaInicial);
  late final _celular = TextEditingController(
    text:
        widget.otroContactoInicial.isEmpty ||
            widget.otroContactoInicial.contains('@')
        ? ''
        : celularParaCampo(widget.otroContactoInicial),
  );
  bool _intentado = false;
  String? _ultimoAnunciado;

  /// Anuncia el error solo al aparecer o cambiar de texto, no en cada tecla.
  void _anunciar(String? error) {
    if (error == _ultimoAnunciado) return;
    _ultimoAnunciado = error;
    if (error == null) return;
    final vista = View.of(context);
    final direccion = Directionality.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SemanticsService.sendAnnouncement(vista, error, direccion);
    });
  }

  @override
  void dispose() {
    _correo.dispose();
    _celular.dispose();
    _cedula.dispose();
    super.dispose();
  }

  String? get _normalizado => normalizarCorreoAcceso(_correo.text);

  String? _errorLocal(AppLocalizations l10n) {
    if (_correo.text.trim().isEmpty) return l10n.accesoCorreoVacio;
    if (_normalizado == null) return l10n.accesoCorreoNoValido;
    return null;
  }

  void _enviar() {
    if (widget.enviando) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _intentado = true);
    if (_errorLocal(l10n) != null) return;
    final alOtro = widget.alOtroContacto;
    if (alOtro != null) {
      if (errorOtroContacto(l10n, DestinoAcceso.celular, _celular.text) !=
          null) {
        return;
      }
      alOtro(normalizarOtroContacto(DestinoAcceso.celular, _celular.text));
    }
    final alCedula = widget.alCedula;
    if (alCedula != null) {
      if (errorCedulaRegistro(l10n, _cedula.text) != null) return;
      alCedula(_cedula.text.trim());
    }
    widget.alEnviar(_normalizado!);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final operador = context.temaCampo.flavor == Flavor.operador;
    final alto = operador
        ? ObjetivoTactilCampo.guantes
        : BotonPrincipalMarketplace.altoMinimo;
    final servidor = widget.errorDelServidor;
    final error =
        (servidor == null || servidor.isEmpty ? null : servidor) ??
        (_intentado ? _errorLocal(l10n) : null);
    final conContacto = widget.alOtroContacto != null;
    // El servidor no dice cuál dato chocó: el aviso los nombra todos.
    final errorOtro = !conContacto
        ? null
        : widget.yaTieneCuenta
        ? l10n.registroContactoYaRegistrado
        : _intentado
        ? errorOtroContacto(l10n, DestinoAcceso.celular, _celular.text)
        : null;
    final errorCedula = widget.alCedula != null && _intentado
        ? errorCedulaRegistro(l10n, _cedula.text)
        : null;
    _anunciar(error ?? errorOtro ?? errorCedula);
    return DesplazableTarjetaAcceso(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.encabezado != null) ...[
            widget.encabezado!,
            const SizedBox(height: EspaciadoCampo.l),
          ],
          Semantics(
            header: true,
            child: Text(
              widget.titulo ??
                  (conContacto
                      ? l10n.registroContactoTitulo
                      : l10n.registroCelularTitulo),
              style: texto.headlineSmall,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            widget.apoyo ??
                (conContacto
                    ? l10n.registroContactoApoyo
                    : l10n.registroCelularApoyo),
            style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          // El celular va primero: se ve sin desplazar, también con el
          // teclado abierto en un teléfono pequeño.
          if (widget.alOtroContacto != null) ...[
            CampoOtroContacto(
              tipo: DestinoAcceso.celular,
              controller: _celular,
              error: errorOtro,
              enabled: !widget.enviando,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          CampoFormularioMarketplace(
            key: const Key('paso-celular-correo'),
            etiqueta: l10n.accesoCorreoEtiqueta,
            icono: Icons.mail_outline,
            controller: _correo,
            ayuda: l10n.accesoCorreoAyuda,
            keyboardType: TextInputType.emailAddress,
            textInputAction: widget.alCedula != null
                ? TextInputAction.next
                : TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            enabled: !widget.enviando,
            onChanged: (_) => setState(() {}),
            // Con la cédula debajo, «Siguiente» solo pasa a ella.
            onFieldSubmitted: widget.alCedula != null ? null : (_) => _enviar(),
            errorServidor: error,
          ),
          if (widget.alCedula != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            CampoCedulaRegistro(
              key: const Key('registro-cedula'),
              controller: _cedula,
              error: errorCedula,
              enabled: !widget.enviando,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _enviar(),
            ),
          ],
          if (widget.yaTieneCuenta) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                key: const Key('paso-celular-ya-tiene-cuenta'),
                padding: const EdgeInsets.all(EspaciadoCampo.m),
                decoration: BoxDecoration(
                  color: paleta.superficieElevada,
                  border: Border.all(color: paleta.bordeFuerte),
                  borderRadius: BorderRadius.circular(RadioCampo.media),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.info_outline,
                            color: paleta.acentoTexto,
                          ),
                        ),
                        const SizedBox(width: EspaciadoCampo.s),
                        Expanded(
                          child: Text(
                            l10n.cuentaYaRegistradaTitulo,
                            style: texto.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('paso-celular-iniciar-sesion'),
                        style: TextButton.styleFrom(
                          minimumSize: Size(64, alto),
                        ),
                        onPressed: widget.alIniciarSesion,
                        child: Text(l10n.cuentaIniciarSesion),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (widget.antesDelBoton != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            widget.antesDelBoton!,
          ],
          const SizedBox(height: EspaciadoCampo.l),
          BotonPrincipalMarketplace(
            key: const Key('paso-celular-enviar'),
            texto: l10n.registroCelularEnviarCodigo,
            alto: alto,
            enviando: widget.enviando,
            // Solo con un correo válido: el botón no invita a un error.
            onPressed: _normalizado == null ? null : _enviar,
          ),
          if (widget.despuesDelBoton != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            widget.despuesDelBoton!,
          ],
          if (widget.alVolver != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            TextButton(
              key: const Key('paso-celular-atras'),
              style: TextButton.styleFrom(minimumSize: Size.fromHeight(alto)),
              onPressed: widget.enviando ? null : widget.alVolver,
              child: Text(l10n.cuentaVolver),
            ),
          ],
        ],
      ),
    );
  }
}
