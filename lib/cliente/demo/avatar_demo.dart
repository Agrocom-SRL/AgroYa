/// Avatar de relleno para los datos demo (`MODO_DEMO`, ADR 0010) de las dos
/// apps. Nunca se usa en código de red ni de producción.
///
/// Pide a unavatar.io el perfil de TikTok de un identificador inventado
/// («hugo.demo») y, como ese usuario no existe, unavatar devuelve el
/// respaldo: una ilustración de DiceBear (estilo «notionists», no
/// fotográfica) sembrada con el mismo nombre ficticio, sobre el verde tenue
/// del sistema visual. Sin red, el avatar de la app cae a las iniciales.
///
/// [nombreFicticio] es siempre un nombre de los datos demo: nunca el de una
/// persona real, su teléfono ni su correo.
String avatarDemo(String nombreFicticio) {
  final semilla = _sinTildes(nombreFicticio.trim().split(RegExp(r'\s+')).first);
  final handle = '${semilla.toLowerCase()}.demo';
  final respaldo = Uri.https('api.dicebear.com', '/9.x/notionists/png', {
    'seed': semilla,
    'backgroundColor': 'e1ede3',
  }).toString();
  return Uri.https('unavatar.io', '/tiktok/$handle', {
    'fallback': respaldo,
  }).toString();
}

String _sinTildes(String texto) {
  const de = 'áéíóúüñÁÉÍÓÚÜÑ';
  const a = 'aeiouunAEIOUUN';
  final buffer = StringBuffer();
  for (final c in texto.split('')) {
    final i = de.indexOf(c);
    buffer.write(i < 0 ? c : a[i]);
  }
  return buffer.toString();
}
