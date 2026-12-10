import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/sonido_de_mensajes.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sonido implements SonidoDeAviso {
  int mensajes = 0;

  @override
  Future<void> sonarMensaje() async => mensajes++;
}

Future<void> _bombear() => Future<void>.delayed(Duration.zero);

void main() {
  late BusDeCambios bus;
  late _Sonido sonido;
  late SonidoDeMensajes sonidoDeMensajes;
  var ahora = DateTime(2026, 12, 10, 12);

  setUp(() {
    ahora = DateTime(2026, 12, 10, 12);
    bus = BusDeCambios();
    sonido = _Sonido();
    sonidoDeMensajes = SonidoDeMensajes(
      bus: bus,
      sonido: sonido,
      reloj: () => ahora,
    );
  });

  tearDown(() async {
    await sonidoDeMensajes.cerrar();
    bus.cerrar();
  });

  test('un mensaje con la conversación cerrada suena', () async {
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await _bombear();
    expect(sonido.mensajes, 1);
  });

  test('con esa conversación abierta no suena', () async {
    bus.chatAbierto.value = 5;
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await _bombear();
    expect(sonido.mensajes, 0);
  });

  test('con otra conversación abierta, el mensaje de esta sí suena', () async {
    bus.chatAbierto.value = 9;
    bus.publicarMensaje(5, fuente: FuenteDeCambio.push);
    await _bombear();
    expect(sonido.mensajes, 1);
  });

  test('el mismo mensaje por socket, push y consulta suena una vez', () async {
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await _bombear();
    ahora = ahora.add(const Duration(seconds: 1));
    bus.publicarMensaje(5, fuente: FuenteDeCambio.push);
    await _bombear();
    ahora = ahora.add(const Duration(seconds: 3));
    bus.publicarMensaje(5, fuente: FuenteDeCambio.consulta);
    await _bombear();
    expect(sonido.mensajes, 1);
  });

  test('pasada la ventana, otro mensaje vuelve a sonar', () async {
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await _bombear();
    ahora = ahora.add(const Duration(seconds: 30));
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    await _bombear();
    expect(sonido.mensajes, 2);
  });

  test('conversaciones distintas suenan cada una', () async {
    bus.publicarMensaje(5, fuente: FuenteDeCambio.socket);
    bus.publicarMensaje(6, fuente: FuenteDeCambio.socket);
    await _bombear();
    expect(sonido.mensajes, 2);
  });

  test('un cambio que no es mensaje no suena', () async {
    bus.publicarCambio(
      5,
      fuente: FuenteDeCambio.socket,
      tipoDeAviso: 'oferta_recibida',
    );
    await _bombear();
    expect(sonido.mensajes, 0);
  });
}
