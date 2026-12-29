import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/contacto.dart';

/// Qué hacer con un número de la otra parte: copiarlo, llamar o escribir por
/// WhatsApp. La persona decide; la app no sabe si el número tiene WhatsApp.
/// El número no se guarda ni se escribe en logs.
class HojaNumero extends StatefulWidget {
  const HojaNumero({required this.persona, super.key});

  final PersonaContacto persona;

  static Future<void> abrir(
    BuildContext context,
    PersonaContacto persona,
  ) async {
    final mensajero = ScaffoldMessenger.maybeOf(context);
    final copiado = AppLocalizations.of(context).numeroCopiado;
    final copiar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => HojaNumero(persona: persona),
    );
    if (copiar != true) return;
    await Clipboard.setData(ClipboardData(text: persona.telefono));
    mensajero?.showSnackBar(SnackBar(content: Text(copiado)));
  }

  /// Las cifras con código de país, como las pide `wa.me`. Con `+` ya lo
  /// trae; sin él, un celular de Bolivia (8 cifras) lo recibe.
  static String paraWhatsApp(String telefono) {
    final cifras = telefono.replaceAll(RegExp(r'\D'), '');
    if (telefono.trim().startsWith('+')) return cifras;
    return cifras.length == 8 ? '591$cifras' : cifras;
  }

  @override
  State<HojaNumero> createState() => _HojaNumeroState();
}

class _HojaNumeroState extends State<HojaNumero> {
  String? _fallo;

  Future<void> _abrir(Uri destino, String fallo) async {
    setState(() => _fallo = null);
    var abierto = false;
    try {
      abierto = await launchUrl(destino, mode: LaunchMode.externalApplication);
    } on Object {
      // Sin app que lo abra (una tableta, un simulador).
    }
    if (!mounted) return;
    if (abierto) {
      Navigator.of(context).pop();
    } else {
      setState(() => _fallo = fallo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final p = widget.persona;
    final marcable = p.telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        0,
        EspaciadoCampo.l,
        context.insetInferior + EspaciadoCampo.l,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p.nombre.isNotEmpty)
            Semantics(
              header: true,
              child: Text(
                p.nombre,
                style: EscalaPaginaCampo.tituloSeccion(context),
              ),
            ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            p.telefono,
            key: const ValueKey('numero-hoja'),
            style: TipografiaCampo.dato.copyWith(color: paleta.texto),
          ),
          if (_fallo != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              child: Text(
                _fallo!,
                key: const ValueKey('numero-fallo'),
                style: EscalaPaginaCampo.secundario(
                  context,
                ).copyWith(color: paleta.error),
              ),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.l),
          BotonSecundarioCampo(
            key: const ValueKey('numero-copiar'),
            texto: t.numeroCopiar,
            icono: Icons.copy_rounded,
            enAcento: true,
            anchoCompleto: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          BotonSecundarioCampo(
            key: const ValueKey('numero-llamar'),
            texto: t.trabajoLlamar,
            icono: Icons.phone_outlined,
            enAcento: true,
            anchoCompleto: true,
            onPressed: () => _abrir(
              Uri(scheme: 'tel', path: marcable),
              t.trabajoLlamarFallo(p.telefono),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          BotonSecundarioCampo(
            key: const ValueKey('numero-whatsapp'),
            texto: t.numeroWhatsApp,
            icono: Icons.chat_outlined,
            enAcento: true,
            anchoCompleto: true,
            onPressed: () => _abrir(
              Uri.https('wa.me', '/${HojaNumero.paraWhatsApp(p.telefono)}'),
              t.numeroWhatsAppFallo(p.telefono),
            ),
          ),
        ],
      ),
    );
  }
}
