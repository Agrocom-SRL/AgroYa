import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/nucleo/contactos/data/contactos_demo.dart';
import 'package:agroya/nucleo/contactos/data/contactos_red.dart';
import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:agroya/nucleo/contactos/presentation/contactos_cubit.dart';
import 'package:agroya/nucleo/contactos/presentation/hoja_numero.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

const _ruta = '/api/cuenta/contactos';
const _datos = DatosContacto(nombre: ' Ana ', telefono: '+59171234567');

void main() {
  late EntornoRed red;
  late ContactosRed repo;
  setUp(() {
    red = EntornoRed();
    repo = ContactosRed(red.http);
  });

  test('lee los contactos y el máximo', () async {
    red.servidor.responder(
      'GET',
      _ruta,
      cuerpo: {
        'contactos': [
          {'id': 3, 'nombre': 'Ana', 'telefono': '+59171234567'},
        ],
        'maximo': 5,
      },
    );
    final r = await repo.listar();
    expect(r.maximo, 5);
    expect(r.lleno, isFalse);
    expect(r.contactos.single.id, 3);
    expect(r.contactos.single.telefono, '+59171234567');
  });

  test('agrega, corrige y elimina en /api/cuenta/contactos', () async {
    red.servidor
      ..responder('POST', _ruta, cuerpo: {'contacto': <String, dynamic>{}})
      ..responder('PUT', '$_ruta/3', cuerpo: {'contacto': <String, dynamic>{}})
      ..responder('DELETE', '$_ruta/3', codigo: 204);
    await repo.agregar(_datos);
    await repo.actualizar(3, _datos);
    await repo.eliminar(3);
    expect(red.servidor.de('POST', _ruta).single.cuerpo, {
      'nombre': 'Ana',
      'telefono': '+59171234567',
    });
    expect(red.servidor.de('PUT', '$_ruta/3'), hasLength(1));
    expect(red.servidor.de('DELETE', '$_ruta/3'), hasLength(1));
  });

  test('la lista de la otra parte ausente o mal formada queda vacía', () {
    expect(PersonaContacto.lista(null), isEmpty);
    expect(PersonaContacto.lista('x'), isEmpty);
    expect(
      PersonaContacto.lista([
        {'nombre': 'Ana', 'telefono': '+59171234567'},
      ]),
      const [PersonaContacto(nombre: 'Ana', telefono: '+59171234567')],
    );
  });

  test('la solicitud trae el detalle y los números del operador', () {
    final s = MapeoSolicitud.solicitud({
      'id': 1,
      'estado': 'adjudicada',
      'hectareas_solicitadas': '50.00',
      'precio_ha_propuesto': '80.00',
      'ventana_desde': '2026-12-30',
      'detalle_hectareas': 'Dos lotes',
      'contactos_del_operador': [
        {'nombre': 'Ana', 'telefono': '+59171234567'},
      ],
    });
    expect(s.detalleHectareas, 'Dos lotes');
    expect(s.contactosDelOperador.single.nombre, 'Ana');
  });

  test('WhatsApp recibe el número con código de país', () {
    expect(HojaNumero.paraWhatsApp('+591 7123 4567'), '59171234567');
    expect(HojaNumero.paraWhatsApp('71234567'), '59171234567');
  });

  group('cubit', () {
    test('carga, agrega y elimina', () async {
      final cubit = ContactosCubit(ContactosDemo(iniciales: const []));
      await cubit.cargar();
      expect(await cubit.guardar(_datos), isA<ContactoGuardado>());
      var lista = (cubit.state as ContactosListos).lista;
      expect(lista.contactos.single.nombre, 'Ana');
      await cubit.eliminar(lista.contactos.single.id);
      lista = (cubit.state as ContactosListos).lista;
      expect(lista.contactos, isEmpty);
    });

    test('un número repetido devuelve el motivo y conserva la lista', () async {
      final cubit = ContactosCubit(ContactosDemo());
      await cubit.cargar();
      final r = await cubit.guardar(_datos);
      expect((r as ContactoFallo).mensaje, 'Ya registraste ese número.');
      expect((cubit.state as ContactosListos).lista.contactos, hasLength(2));
    });

    test('sin red queda en error', () async {
      red.servidor.sinRed = true;
      final cubit = ContactosCubit(repo);
      await cubit.cargar();
      expect((cubit.state as ContactosError).sinConexion, isTrue);
    });

    test('el límite del servidor llega como falla', () async {
      final demo = ContactosDemo(maximo: 2);
      await expectLater(
        demo.agregar(_datos),
        throwsA(isA<OperacionRechazada>()),
      );
    });
  });
}
