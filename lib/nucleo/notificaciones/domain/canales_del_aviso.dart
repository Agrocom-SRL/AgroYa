import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/sonido_de_mensajes.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';

/// Los canales del aviso de la cuenta: si los avisos suenan y si vibran
/// (`canales` de `GET/PUT /api/preferencias/app`, ADR 0099 punto 5). Son de
/// la cuenta, no del teléfono: el servidor los guarda y arma el push con
/// ellos; el teléfono guarda solo una copia para presentar los avisos sin
/// red. Sin nada guardado, los dos están encendidos.
class CanalesDelAviso {
  const CanalesDelAviso({this.sonido = true, this.vibracion = true});

  final bool sonido;
  final bool vibracion;

  CanalesDelAviso copiarCon({bool? sonido, bool? vibracion}) => CanalesDelAviso(
    sonido: sonido ?? this.sonido,
    vibracion: vibracion ?? this.vibracion,
  );

  /// ¿Suena un aviso de [tipo] (el `tipo` del servidor)? Suena si la cuenta
  /// tiene el sonido encendido y su categoría tiene sonido propio: la oferta
  /// y la contraoferta (`agroya_oferta`), la rescisión (`agroya_rescision`)
  /// y el mensaje del chat (`agroya_mensaje`).
  /// La alarma de nueva solicitud suena siempre: el sonido de la cuenta no
  /// la calla (ADR 0068 de `agroya-web`).
  bool suenaElTipo(String tipo) {
    final categoria = CategoriaAviso.deTipo(tipo);
    if (categoria.alarma) return true;
    return sonido && categoria.sonido != null;
  }

  Map<String, Object?> aJson() => {'sonido': sonido, 'vibracion': vibracion};

  /// Lee `{sonido, vibracion}`; lo que falte o no sea booleano queda
  /// encendido, igual que el valor por defecto del servidor.
  static CanalesDelAviso deJson(Object? json) {
    if (json is! Map) return const CanalesDelAviso();
    return CanalesDelAviso(
      sonido: json['sonido'] != false,
      vibracion: json['vibracion'] != false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CanalesDelAviso &&
      other.sonido == sonido &&
      other.vibracion == vibracion;

  @override
  int get hashCode => Object.hash(sonido, vibracion);
}

/// La copia en el teléfono de los canales de la cuenta, con la marca de
/// una elección que todavía no llegó al servidor (se eligió sin red).
abstract interface class CanalesDelAvisoStore {
  Future<CanalesDelAviso> leer();

  Future<void> guardar(CanalesDelAviso canales);

  /// ¿La copia es una elección que el servidor todavía no recibió?
  Future<bool> pendiente();

  Future<void> marcarPendiente(bool pendiente);
}

class CanalesDelAvisoMemoria implements CanalesDelAvisoStore {
  CanalesDelAvisoMemoria([this.valor = const CanalesDelAviso()]);

  CanalesDelAviso valor;
  bool porEnviar = false;

  @override
  Future<CanalesDelAviso> leer() async => valor;

  @override
  Future<void> guardar(CanalesDelAviso canales) async => valor = canales;

  @override
  Future<bool> pendiente() async => porEnviar;

  @override
  Future<void> marcarPendiente(bool pendiente) async => porEnviar = pendiente;
}

/// Los canales de la cuenta con su copia local, como el tema
/// (`TemaVisualCubit`): el servidor manda y el teléfono guarda lo último que
/// supo para arrancar sin red.
class CanalesDelAvisoDeCuenta {
  CanalesDelAvisoDeCuenta({required this.local, this.servidor});

  final CanalesDelAvisoStore local;
  final PreferenciasDeAppRepositorio? servidor;

  /// Lo que dice el servidor, guardado también en el teléfono. Sin red (o
  /// sin servidor), la copia local. Si en el teléfono quedó una elección sin
  /// enviar, primero la manda: si no llega, vale la copia local y el
  /// servidor no la pisa.
  Future<CanalesDelAviso> sincronizar() async {
    final s = servidor;
    if (s != null) {
      if (!await _enviarPendiente(s)) return local.leer();
      try {
        final remotos = await s.leerCanales();
        if (remotos != null) {
          await local.guardar(remotos);
          return remotos;
        }
      } on Object {
        // Sin red vale la copia del teléfono.
      }
    }
    return local.leer();
  }

  /// Guarda la elección en el teléfono y, con sesión, en el servidor. Sin
  /// red queda en este teléfono marcada como pendiente; la próxima
  /// [sincronizar] la manda antes de leer el servidor.
  Future<void> elegir(CanalesDelAviso canales) async {
    try {
      await local.guardar(canales);
      if (servidor != null) await local.marcarPendiente(true);
    } on Object {
      // Sin copia local, el servidor sigue siendo la fuente.
    }
    final s = servidor;
    if (s != null) await _enviarPendiente(s);
  }

  /// Manda la elección pendiente, si la hay. Devuelve si el servidor quedó
  /// al día (no había nada pendiente o el PUT llegó).
  Future<bool> _enviarPendiente(PreferenciasDeAppRepositorio s) async {
    try {
      if (!await local.pendiente()) return true;
    } on Object {
      return true;
    }
    try {
      await s.guardarCanales(await local.leer());
      await local.marcarPendiente(false);
      return true;
    } on Object {
      // Sin red queda pendiente en este teléfono.
      return false;
    }
  }
}

/// Envuelve el sonido del chat con la app al frente: con el sonido de la
/// cuenta apagado no suena.
class SonidoDeAvisoSegunCanales implements SonidoDeAviso {
  const SonidoDeAvisoSegunCanales(this._sonido, this._canales);

  final SonidoDeAviso _sonido;
  final CanalesDelAvisoStore _canales;

  @override
  Future<void> sonarMensaje() async {
    try {
      if (!(await _canales.leer()).suenaElTipo('mensaje_nuevo')) return;
    } on Object {
      // Sin copia legible vale el valor por defecto: suena.
    }
    await _sonido.sonarMensaje();
  }
}
