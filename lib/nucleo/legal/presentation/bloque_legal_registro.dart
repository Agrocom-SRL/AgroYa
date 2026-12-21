import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/esqueleto_campo.dart';
import '../../ui/componentes/hoja_inferior_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/legal.dart';
import 'documento_legal_pantalla.dart';
import 'legal_cubit.dart';

/// Validador del campo «Correo de respaldo» del registro de las dos apps.
FormFieldValidator<String> validarCorreoRespaldo(AppLocalizations l10n) =>
    (valor) {
      final v = (valor ?? '').trim();
      if (v.isEmpty) return l10n.registroCorreoVacio;
      if (!ReglasCorreo.esValido(v)) return l10n.registroCorreoInvalido;
      return null;
    };

/// El paso legal del registro, compartido por el cliente y el operador: la
/// casilla «Soy mayor de 18 años», la casilla explícita «Acepto los Términos
/// y la Política de privacidad» y el acceso a cada documento.
///
/// Las versiones llegan de `GET /api/legal/vigentes` ([LegalCubit]); sin
/// ellas no se puede registrar, así que la carga, el error y la falta de red
/// tienen su propio estado con «Reintentar». La selección es compacta (la
/// casilla de Material) con un área táctil de toda la fila: 48 dp en el
/// cliente y 56 en el operador. El estado de las casillas vive en el
/// formulario de cada app; este bloque solo lo pinta.
class BloqueLegalRegistro extends StatelessWidget {
  const BloqueLegalRegistro({
    required this.estado,
    required this.mayorDeEdad,
    required this.aceptaLegal,
    required this.alCambiarMayorDeEdad,
    required this.alCambiarAceptaLegal,
    required this.alReintentar,
    this.mostrarFaltantes = false,
    this.errorMayorDeEdad,
    this.errorLegal,
    this.habilitado = true,
    this.titulo,
    super.key,
  });

  final EstadoLegal estado;
  final bool mayorDeEdad;
  final bool aceptaLegal;
  final ValueChanged<bool> alCambiarMayorDeEdad;
  final ValueChanged<bool> alCambiarAceptaLegal;
  final VoidCallback alReintentar;

  /// La persona intentó enviar: se marcan las casillas sin marcar.
  final bool mostrarFaltantes;

  /// Errores `422` del servidor (`mayor_de_edad`, versiones aceptadas).
  final String? errorMayorDeEdad;
  final String? errorLegal;

  final bool habilitado;

  /// Encabezado del bloque; el cliente pone el suyo con el estilo de sus
  /// otros bloques y no lo pasa.
  final String? titulo;

  /// 48 dp en el cliente y 56 en el operador (guantes).
  static double altoTactil(BuildContext context) =>
      Theme.of(context).extension<TemaCampo>()?.flavor == Flavor.cliente
      ? ObjetivoTactilCampo.minimo
      : ObjetivoTactilCampo.guantes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alto = altoTactil(context);
    final vigentes = estado.vigentes;
    final Widget contenido;
    if (estado.fase == FaseLegal.cargando || vigentes == null) {
      contenido = switch (estado.fase) {
        FaseLegal.sinConexion => _FalloCarga(
          mensaje: l10n.registroLegalSinConexion,
          tono: TonoAviso.alerta,
          icono: Icons.wifi_off_rounded,
          alReintentar: alReintentar,
        ),
        FaseLegal.error => _FalloCarga(
          mensaje: l10n.registroLegalError,
          tono: TonoAviso.error,
          alReintentar: alReintentar,
        ),
        _ => Semantics(
          key: const Key('registro-legal-cargando'),
          label: l10n.registroLegalCargando,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EsqueletoCampo(alto: alto - EspaciadoCampo.l),
              const SizedBox(height: EspaciadoCampo.l),
              EsqueletoCampo(alto: alto - EspaciadoCampo.l),
            ],
          ),
        ),
      };
    } else {
      final faltaMayor = mostrarFaltantes && !mayorDeEdad;
      // Si los términos cambiaron, el aviso de arriba ya pide aceptarlos.
      final faltaLegal = mostrarFaltantes && !aceptaLegal && !estado.cambiaron;
      contenido = Column(
        key: const Key('registro-legal-lista'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (estado.cambiaron && !aceptaLegal) ...[
            Semantics(
              liveRegion: true,
              child: AvisoMarketplace(
                key: const Key('registro-legal-cambiaron'),
                mensaje: l10n.registroLegalCambiaron,
                tono: TonoAviso.alerta,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.m),
          ],
          _Casilla(
            clave: const Key('registro-mayor-de-edad'),
            texto: l10n.registroLegalMayorDeEdad(vigentes.edadMinima),
            valor: mayorDeEdad,
            alto: alto,
            habilitado: habilitado,
            error:
                errorMayorDeEdad ??
                (faltaMayor
                    ? l10n.registroLegalMayorDeEdadFalta(vigentes.edadMinima)
                    : null),
            alCambiar: alCambiarMayorDeEdad,
          ),
          const SizedBox(height: EspaciadoCampo.s),
          _Casilla(
            clave: const Key('registro-acepta-legal'),
            texto: l10n.registroLegalAcepto,
            valor: aceptaLegal,
            alto: alto,
            habilitado: habilitado,
            error:
                errorLegal ??
                (faltaLegal ? l10n.registroLegalAceptoFalta : null),
            alCambiar: alCambiarAceptaLegal,
          ),
          Padding(
            // Los enlaces se alinean con el texto de la casilla.
            padding: EdgeInsets.only(left: alto - EspaciadoCampo.s),
            child: Wrap(
              spacing: EspaciadoCampo.s,
              children: [
                _Enlace(
                  key: const Key('registro-leer-terminos'),
                  texto: l10n.registroLegalLeerTerminos,
                  alto: alto,
                  alTocar: () => mostrarDocumentoLegal(
                    context,
                    titulo: l10n.registroLegalTerminos,
                    documento: vigentes.terminos,
                    clave: ClavesLegales.terminos,
                  ),
                ),
                _Enlace(
                  key: const Key('registro-leer-privacidad'),
                  texto: l10n.registroLegalLeerPrivacidad,
                  alto: alto,
                  alTocar: () => mostrarDocumentoLegal(
                    context,
                    titulo: l10n.registroLegalPrivacidad,
                    documento: vigentes.privacidad,
                    clave: ClavesLegales.privacidad,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final cambio = AnimatedSwitcher(
      duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
      switchInCurve: MovimientoCampo.entrada,
      switchOutCurve: MovimientoCampo.salida,
      child: contenido,
    );
    final encabezado = titulo;
    if (encabezado == null) return cambio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            encabezado,
            style: TipografiaCampo.tituloSeccion.copyWith(
              color: context.paleta.texto,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        cambio,
      ],
    );
  }
}

class _FalloCarga extends StatelessWidget {
  const _FalloCarga({
    required this.mensaje,
    required this.tono,
    required this.alReintentar,
    this.icono,
  });

  final String mensaje;
  final TonoAviso tono;
  final IconData? icono;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('registro-legal-fallo'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: AvisoMarketplace(mensaje: mensaje, tono: tono, icono: icono),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        BotonSecundarioCampo(
          key: const Key('registro-legal-reintentar'),
          texto: l10n.registroLegalReintentar,
          icono: Icons.refresh_rounded,
          anchoCompleto: true,
          onPressed: alReintentar,
        ),
      ],
    );
  }
}

/// Casilla compacta con el área táctil de toda la fila. El error va debajo
/// con ícono y texto (no solo el color del borde). [clave] marca la fila
/// tocable, no el error.
class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.clave,
    required this.texto,
    required this.valor,
    required this.alto,
    required this.habilitado,
    required this.alCambiar,
    this.error,
  });

  final Key clave;
  final String texto;
  final bool valor;
  final double alto;
  final bool habilitado;
  final String? error;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final conError = error != null;
    final tocar = habilitado ? () => alCambiar(!valor) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          key: clave,
          child: InkWell(
            onTap: tocar,
            borderRadius: BorderRadius.circular(RadioCampo.chip),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: alto),
              child: Row(
                children: [
                  SizedBox(
                    width: alto - EspaciadoCampo.s,
                    child: Checkbox(
                      value: valor,
                      onChanged: tocar == null ? null : (_) => tocar(),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      activeColor: paleta.acento,
                      checkColor: paleta.sobreAcento,
                      side: BorderSide(
                        color: conError ? paleta.error : paleta.bordeFuerte,
                        width: 2,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: EspaciadoCampo.s,
                      ),
                      child: Text(
                        texto,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (conError)
          Padding(
            padding: EdgeInsets.only(left: alto - EspaciadoCampo.s),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: paleta.error,
                  ),
                  const SizedBox(width: EspaciadoCampo.xs),
                  Expanded(
                    child: Text(
                      error!,
                      style: TipografiaCampo.ayuda.copyWith(
                        color: paleta.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Enlace extends StatelessWidget {
  const _Enlace({
    required this.texto,
    required this.alto,
    required this.alTocar,
    super.key,
  });

  final String texto;
  final double alto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return TextButton(
      onPressed: alTocar,
      style: TextButton.styleFrom(
        minimumSize: Size(alto, alto),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        alignment: Alignment.centerLeft,
        foregroundColor: paleta.acentoTexto,
        padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
        textStyle: TipografiaCampo.etiquetaCampo.copyWith(
          decoration: TextDecoration.underline,
        ),
      ),
      child: Text(texto),
    );
  }
}

/// Abre una dirección en el navegador externo; `false` si no se pudo.
typedef AbridorDeEnlaces = Future<bool> Function(Uri url);

Future<bool> _abrirEnNavegador(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// Cómo se abren los documentos legales; las pruebas lo sustituyen.
@visibleForTesting
AbridorDeEnlaces abridorDeEnlaces = _abrirEnNavegador;

/// Abre un documento legal. Con [clave] y un [DocumentosLegalesRepositorio]
/// (el de [repositorio] o el `LegalRepositorio` del árbol), lo muestra dentro
/// de la app con [DocumentoLegalPantalla], leído de la API. Si no, lo abre en
/// el navegador; si tampoco se puede (dirección inválida o sin navegador),
/// cae a una hoja con la versión, la dirección y «Copiar la dirección».
Future<void> mostrarDocumentoLegal(
  BuildContext context, {
  required String titulo,
  required DocumentoLegal documento,
  String? clave,
  DocumentosLegalesRepositorio? repositorio,
}) async {
  final documentos = repositorio ?? _documentosDelArbol(context);
  if (clave != null && documentos != null) {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DocumentoLegalPantalla(
          clave: clave,
          titulo: titulo,
          repositorio: documentos,
        ),
      ),
    );
    return;
  }
  final url = Uri.tryParse(documento.url);
  if (url != null && url.hasScheme && await abridorDeEnlaces(url)) return;
  if (!context.mounted) return;
  await mostrarHojaInferiorCampo<void>(
    context: context,
    builder: (_) => _HojaDocumento(titulo: titulo, documento: documento),
  );
}

DocumentosLegalesRepositorio? _documentosDelArbol(BuildContext context) {
  try {
    final legal = context.read<LegalRepositorio>();
    return legal is DocumentosLegalesRepositorio
        ? legal as DocumentosLegalesRepositorio
        : null;
  } on Object {
    return null;
  }
}

class _HojaDocumento extends StatefulWidget {
  const _HojaDocumento({required this.titulo, required this.documento});

  final String titulo;
  final DocumentoLegal documento;

  @override
  State<_HojaDocumento> createState() => _HojaDocumentoState();
}

class _HojaDocumentoState extends State<_HojaDocumento> {
  bool _copiada = false;

  /// `AAAA-MM-DD` a `DD/MM/AAAA`; si no tiene esa forma, tal cual.
  static String _fecha(String iso) {
    final partes = iso.split('-');
    if (partes.length != 3) return iso;
    return '${partes[2]}/${partes[1]}/${partes[0]}';
  }

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: widget.documento.url));
    if (mounted) setState(() => _copiada = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final doc = widget.documento;
    final desde = doc.vigenteDesde;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        EspaciadoCampo.xl,
        EspaciadoCampo.s,
        EspaciadoCampo.xl,
        EspaciadoCampo.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.titulo,
              style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            desde == null
                ? l10n.registroLegalVersionSinFecha(doc.version)
                : l10n.registroLegalVersion(doc.version, _fecha(desde)),
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Text(
            l10n.registroLegalAbrirEnNavegador,
            style: TipografiaCampo.ayuda.copyWith(color: paleta.texto),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          DecoratedBox(
            decoration: BoxDecoration(
              color: paleta.superficie2,
              borderRadius: BorderRadius.circular(RadioCampo.media),
              border: Border.all(color: paleta.bordeTarjeta),
            ),
            child: Padding(
              padding: const EdgeInsets.all(EspaciadoCampo.l),
              child: SelectableText(
                doc.url,
                key: const Key('registro-legal-url'),
                style: TipografiaCampo.metadato.copyWith(color: paleta.texto),
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Semantics(
            liveRegion: true,
            child: BotonSecundarioCampo(
              key: const Key('registro-legal-copiar'),
              texto: _copiada
                  ? l10n.registroLegalCopiada
                  : l10n.registroLegalCopiar,
              icono: _copiada ? Icons.check_rounded : Icons.copy_rounded,
              anchoCompleto: true,
              enAcento: true,
              onPressed: _copiar,
            ),
          ),
        ],
      ),
    );
  }
}
