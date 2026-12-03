/// Rutas de los assets visuales del modo "campo" (ADR 0008) — un solo lugar
/// para el nombre de cada archivo, así una pantalla no repite el string y un
/// rename del asset se corrige acá y en `pubspec.yaml`, no en cada uso.
///
/// Procedencia y peso de cada foto: `assets/imagenes/FUENTES.md`. Son
/// fondos decorativos — nunca evidencia de un trabajo real (invariante 8 de
/// `CLAUDE.md`: la evidencia siempre la captura el operador).
abstract final class ImagenesCampo {
  /// Símbolo de AgroYa (el mismo en las dos apps), para fondo claro y para
  /// fondo oscuro o foto. Con variantes `2.0x/` y `3.0x/` en `assets/marca/`.
  static const String simbolo = 'assets/marca/agroya-simbolo.png';
  static const String simboloOscuro = 'assets/marca/agroya-simbolo-oscuro.png';

  /// Logo vertical (símbolo y nombre) de AgroYa: splash y onboarding.
  static const String logoVertical = 'assets/marca/agroya-logo-vertical.png';
  static const String logoVerticalOscuro =
      'assets/marca/agroya-logo-vertical-oscuro.png';

  /// Logo horizontal de AgroYa, para donde el alto es escaso.
  static const String logoHorizontal =
      'assets/marca/agroya-logo-horizontal.png';
  static const String logoHorizontalOscuro =
      'assets/marca/agroya-logo-horizontal-oscuro.png';

  /// Agras pulverizando sobre un cultivo verde al atardecer, apaisada —
  /// fondo pleno del login.
  static const String dronPulverizando =
      'assets/imagenes/fondo_dron_pulverizando.jpg';

  /// Agras pulverizando con sierras de fondo, vertical — fondo pleno del
  /// onboarding (la única en formato de celular, sin recorte agresivo).
  static const String dronPulverizandoVertical =
      'assets/imagenes/fondo_dron_pulverizando_vertical.jpg';

  /// Agras T50 pulverizando a contraluz dorado, primer plano — franja
  /// superior de inicio.
  static const String dronAgrasT50 = 'assets/imagenes/fondo_dron_agras_t50.jpg';

  /// Agras en vuelo estacionario sobre agua, cielo gris — franja superior de
  /// una pantalla técnica (vinculación de dispositivo).
  static const String dronSobreAgua =
      'assets/imagenes/fondo_dron_sobre_agua.jpg';

  /// Equipo en tierra: dron, generador, baterías y RC — reservada para las
  /// pantallas de equipos y baterías (HU-80).
  static const String equipoDron = 'assets/imagenes/fondo_equipo_dron.jpg';

  /// Fondo de la cabecera del perfil del operador (dron y control remoto).
  static const String perfilOperador =
      'assets/imagenes/perfil_operador_dron.jpg';

  /// Dron pulverizando frente a la montaña, apaisada — tarjeta destacada del
  /// inicio del cliente (la solicitud en curso).
  static const String dronMontana = 'assets/imagenes/dron_montana.jpg';

  /// Operador cargando el tanque del dron en el campo — vacío del mercado del
  /// operador (todavía no hay solicitudes abiertas).
  static const String operadorCargandoDron =
      'assets/imagenes/operador_cargando_dron.jpg';

  /// Fotos por cultivo de las tarjetas «Mis campos» del inicio del cliente.
  /// La de trigo es provisional (no muestra trigo).
  static const String cultivoSoya = 'assets/imagenes/cultivo_soya.jpg';
  static const String cultivoTrigo = 'assets/imagenes/cultivo_trigo.jpg';
  static const String cultivoMaiz = 'assets/imagenes/cultivo_maiz.jpg';

  /// Cultivo sin foto propia: dron sobre un campo verde.
  static const String cultivoGenerico = 'assets/imagenes/cultivo_generico.jpg';

  /// Foto de un cultivo por su nombre («Soya», «soja», «Maíz»…); sin foto
  /// propia, [cultivoGenerico]. Es decoración: no identifica el terreno.
  static String deCultivo(String cultivo) =>
      fotoPropiaDeCultivo(cultivo) ?? cultivoGenerico;

  /// Foto propia del cultivo, o nula si no tiene (la elección de cultivo
  /// muestra entonces el ícono `cultivo` en vez de repetir la genérica).
  static String? fotoPropiaDeCultivo(String cultivo) {
    final c = cultivo.trim().toLowerCase();
    if (c.startsWith('soy') || c.startsWith('soj')) return cultivoSoya;
    if (c.startsWith('trig')) return cultivoTrigo;
    if (c.startsWith('maí') || c.startsWith('mai')) return cultivoMaiz;
    return null;
  }

  /// Agras pulverizando un cultivo verde, vertical y centrado en el dron —
  /// portada del operador en teléfono y panel de marca del ingreso en iPad.
  static const String portadaOperador =
      'assets/imagenes/portada_operador_dron_fumigando.jpg';

  /// La misma escena apaisada — portada del operador en pantalla ancha.
  static const String portadaOperadorAncha =
      'assets/imagenes/portada_operador_dron_fumigando_ancha.jpg';

  /// Dron agrícola en tierra mientras le cargan el tanque — foto de
  /// referencia de la tarjeta de un dron en «Mis drones» cuando no hay una
  /// foto propia del modelo.
  static const String dronEnTierra = 'assets/imagenes/dron_en_tierra.jpg';

  /// Foto de referencia de un dron por su [modelo] («DJI Agras T50»): la del
  /// T50 si el modelo lo es y, si no, [dronEnTierra]. Es decoración: no es
  /// la foto del dron del operador (esas las revisa un administrador y la app
  /// no las descarga).
  static String deDron(String modelo) =>
      modelo.toUpperCase().contains('T50') ? dronAgrasT50 : dronEnTierra;

  /// Fondo de la cabecera del perfil del cliente (productor en su cultivo).
  static const String perfilCliente =
      'assets/imagenes/perfil_cliente_campo.jpg';

  /// Operador cargando el tanque del dron en el lote — preparación del equipo
  /// y el vacío de la pestaña Servicio del operador.
  static const String dronPreparacion = 'assets/imagenes/dron_preparacion.jpg';

  /// Mando RC con el lote en pantalla — vacío de «Mis ofertas» del operador.
  static const String mandoRc = 'assets/imagenes/mando_rc.jpg';
}
