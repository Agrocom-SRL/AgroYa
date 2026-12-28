// Las fotos de un dron que ya existe (ADR 0063): cada una se sube y se quita
// en el momento, también con el dron aprobado, sin tocar sus datos.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';
import 'dobles_drones.dart';

final _l10n = AppLocalizationsEs();
final _nueva = FotoDronLista(fotoDePrueba);

void main() {
  late DronesFalso repo;
  late SelectorImagenFalso selector;
  late FotosDronCubit c;

  setUp(() {
    repo = DronesFalso();
    selector = SelectorImagenFalso();
    c = FotosDronCubit(repo, preparadorDePrueba(selector), _l10n, '3');
  });
  tearDown(() => c.close());

  List<int> ids() => [for (final f in c.state.fotos) f.id];

  test('sube una foto y queda al final, en revisión', () async {
    repo.fotosPorDron['3'] = const [
      FotoDelDron(id: 1, estado: EstadoFotoDron.aprobada),
    ];
    await c.cargar();
    final lista = await c.elegir(OrigenFoto.galeria);
    await c.subir(lista!);
    expect(repo.llamadas, ['subir:3']);
    expect(ids(), [1, 50]);
    expect(c.state.fotos.last.estado, EstadoFotoDron.enRevision);
    expect(c.state.enCurso, isFalse);
  });

  test('cambiar una sube la nueva y recién después quita la anterior, en su '
      'mismo lugar', () async {
    repo.fotosPorDron['3'] = const [
      FotoDelDron(id: 1, estado: EstadoFotoDron.rechazada),
      FotoDelDron(id: 2, estado: EstadoFotoDron.enRevision),
    ];
    await c.cargar();
    await c.subir(_nueva, reemplazaA: 1);
    expect(repo.llamadas, ['subir:3', 'borrar:3:1']);
    expect(ids(), [50, 2]);
  });

  test('si la nueva no sube, la anterior sigue', () async {
    repo.fotosPorDron['3'] = const [
      FotoDelDron(id: 1, estado: EstadoFotoDron.enRevision),
    ];
    await c.cargar();
    repo.falla = const SinConexion();
    expect(await c.subir(_nueva, reemplazaA: 1), isNull);
    expect(ids(), [1]);
    expect(c.state.aviso, contains('Sin conexión'));
    expect(c.state.enCurso, isFalse);
  });

  test(
    'quitar una foto la borra; si el servidor la rechaza, lo dice',
    () async {
      repo.fotosPorDron['3'] = const [
        FotoDelDron(id: 1, estado: EstadoFotoDron.enRevision),
        FotoDelDron(id: 2, estado: EstadoFotoDron.aprobada),
      ];
      await c.cargar();
      expect(await c.quitar(1), isTrue);
      expect(ids(), [2]);
      repo.falla = const OperacionRechazada(
        'La foto ya está aprobada.',
        codigo: 422,
      );
      expect(await c.quitar(2), isFalse);
      expect(ids(), [2]);
      expect(c.state.aviso, 'La foto ya está aprobada.');
    },
  );

  for (final codigo in [403, 404]) {
    test('$codigo: solo el titular gestiona las fotos', () async {
      repo.fallaFotos = OperacionRechazada('x', codigo: codigo);
      await c.cargar();
      expect(c.state.soloTitular, isTrue);
      expect(c.state.fallaCarga, isNull);
      repo.falla = OperacionRechazada('x', codigo: codigo);
      await c.subir(_nueva);
      expect(c.state.aviso, _l10n.proveedorDronFotosSoloTitular);
    });
  }

  test('sin red al leerlas: se puede reintentar', () async {
    repo.fallaFotos = const SinConexion();
    await c.cargar();
    expect(c.state.fallaCarga!.sinRed, isTrue);
    repo.fallaFotos = null;
    await c.cargar();
    expect(c.state.fallaCarga, isNull);
  });

  test('cancelar el selector no cambia nada', () async {
    selector.cancela = true;
    await c.cargar();
    expect(await c.elegir(OrigenFoto.camara), isNull);
    expect(c.state.aviso, isNull);
    expect(repo.llamadas, isEmpty);
  });
}
