import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../dominio/dominio.dart';

/// Cómo se abre la dirección de Google Maps; las pruebas lo sustituyen.
typedef AbridorDeMapa = Future<bool> Function(Uri url);

Future<bool> _abrirExterno(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// «Abrir en Google Maps»: abre la app de Google Maps con el punto de la
/// propiedad (o el navegador si no está instalada). Un solo componente para
/// las dos apps, en el detalle de solicitud y en el mapa a pantalla completa.
class BotonAbrirEnMapsCampo extends StatelessWidget {
  const BotonAbrirEnMapsCampo({
    required this.punto,
    this.abridor = _abrirExterno,
    this.anchoCompleto = true,
    this.compacto = false,
    super.key,
  });

  final GeoPunto punto;
  final AbridorDeMapa abridor;
  final bool anchoCompleto;
  final bool compacto;

  /// La dirección de búsqueda de Google Maps para [punto].
  static Uri direccion(GeoPunto punto) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': '${punto.latitud},${punto.longitud}'},
  );

  Future<void> _abrir(BuildContext context) async {
    final mensajero = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    final abierto = await abridor(direccion(punto));
    if (!abierto) {
      mensajero?.showSnackBar(SnackBar(content: Text(l10n.mapaNoSePudoAbrir)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BotonSecundarioCampo(
      key: const ValueKey('abrir-en-google-maps'),
      texto: AppLocalizations.of(context).mapaAbrirEnGoogleMaps,
      icono: Icons.map_outlined,
      anchoCompleto: anchoCompleto,
      compacto: compacto,
      onPressed: () => _abrir(context),
    );
  }
}
