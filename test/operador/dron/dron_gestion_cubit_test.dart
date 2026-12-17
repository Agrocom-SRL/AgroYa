import 'dart:typed_data';

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart'
    show FotoDemasiadoPesada;
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/presentation/dron_gestion_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';
import 'dobles_drones.dart';

final _datos = DatosDron(
  marca: 'DJI',
  modelo: 'Agras T40',
  capacidadTanqueL: Decimal.parse('40'),
);

FotoDelDron _foto(int id, EstadoFotoDron estado) =>
    FotoDelDron(id: id, estado: estado);

void main() {
  late DronesFalso repo;
  late SelectorImagenFalso selector;

  DronGestionCubit cubit({Dron? dron}) => DronGestionCubit(
    repo,
    preparadorDePrueba(selector),
    AppLocalizationsEs(),
    dron: dron,
  );

  Future<void> tresFotos(DronGestionCubit c) async {
    for (var i = 0; i < 3; i++) {
      await c.elegirFoto(origen: OrigenFoto.galeria);
    }
  }

  setUp(() {
    repo = DronesFalso();
    selector = SelectorImagenFalso();
  });

  group('alta', () {
    test(
      'las fotos son libres: sin ninguna no están listas, con una sí',
      () async {
        final c = cubit();
        expect(c.state.fotosListas, isFalse);
        await c.elegirFoto(origen: OrigenFoto.galeria);
        expect(c.state.fotosListas, isTrue);
        await tresFotos(c);
        expect(c.state.nuevas, hasLength(4));
        await c.close();
      },
    );

    test('registra el dron, sube cada foto y queda registrado', () async {
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(repo.llamadas, [
        'registrar',
        'subir:n50',
        'subir:n50',
        'subir:n50',
      ]);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      expect(c.state.enviando, isFalse);
      await c.close();
    });

    test('un 422 por campo queda en erroresPorCampo y no termina', () async {
      repo.falla = const OperacionRechazada(
        'Datos inválidos.',
        codigo: 422,
        errores: {'capacidad_tanque_l': 'La capacidad debe ser mayor a 0.'},
      );
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      expect(
        c.state.erroresPorCampo['capacidad_tanque_l'],
        'La capacidad debe ser mayor a 0.',
      );
      expect(c.state.mensaje, isNull);
      // Corrige y reintenta: ahora sí registra.
      await c.enviar(_datos);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      await c.close();
    });

    test('un 409 sale como mensaje general', () async {
      repo.falla = const OperacionRechazada(
        'El proveedor no admite altas.',
        codigo: 409,
      );
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.mensaje, 'El proveedor no admite altas.');
      expect(c.state.erroresPorCampo, isEmpty);
      await c.close();
    });

    test('sin conexión dice que no hay red y se puede reintentar', () async {
      repo.falla = const SinConexion();
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.mensaje, contains('Sin conexión'));
      expect(c.state.enviando, isFalse);
      await c.enviar(_datos);
      expect(c.state.terminado, isTrue);
      await c.close();
    });

    test('una foto que falla a medias no vuelve a registrar el dron', () async {
      final repo2 = _FallaAlSubir();
      final c = DronGestionCubit(
        repo2,
        preparadorDePrueba(selector),
        AppLocalizationsEs(),
      );
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      expect(c.state.mensaje, isNotNull);
      repo2.fallar = false;
      await c.enviar(_datos);
      expect(c.state.terminado, isTrue);
      expect(repo2.llamadas.where((l) => l == 'registrar'), hasLength(1));
      // La primera ya subió: no se repite; cada foto sube una sola vez.
      expect(repo2.llamadas.where((l) => l == 'subir:n50'), hasLength(3));
      await c.close();
    });

    test('una foto muy pesada avisa y no la agrega', () async {
      final c = DronGestionCubit(
        repo,
        PreparadorFoto(selector, _Pesado()),
        AppLocalizationsEs(),
      );
      await c.elegirFoto(origen: OrigenFoto.galeria);
      expect(c.state.nuevas, isEmpty);
      expect(c.state.avisoFoto, contains('muy pesada'));
      await c.close();
    });

    test('cancelar el selector no cambia nada', () async {
      selector.cancela = true;
      final c = cubit();
      await c.elegirFoto(origen: OrigenFoto.camara);
      expect(c.state.nuevas, isEmpty);
      expect(c.state.fotoCargando, isFalse);
      await c.close();
    });
  });

  group('edición', () {
    test('un dron pendiente se actualiza sin reenviar', () async {
      final d = dronDePrueba('3', aprobacion: EstadoAprobacion.pendiente);
      repo.fotosPorDron['3'] = [_foto(1, EstadoFotoDron.enRevision)];
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.iniciar();
      expect(c.state.existentes, hasLength(1));
      await c.enviar(_datos);
      expect(repo.llamadas, ['actualizar:3']);
      expect(c.state.resultado, ResultadoGestionDron.guardado);
      await c.close();
    });

    test('uno rechazado corrige, quita la foto rechazada, agrega otra y '
        'reenvía', () async {
      final d = dronDePrueba(
        '4',
        aprobacion: EstadoAprobacion.rechazado,
        motivo: 'Foto borrosa',
      );
      repo.fotosPorDron['4'] = [
        _foto(1, EstadoFotoDron.rechazada),
        _foto(2, EstadoFotoDron.aprobada),
        _foto(3, EstadoFotoDron.enRevision),
      ];
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.iniciar();
      expect(c.state.fotosListas, isTrue);
      c.quitarExistente(1);
      await c.elegirFoto(origen: OrigenFoto.camara);
      await c.enviar(_datos);
      expect(repo.llamadas, [
        'actualizar:4',
        'borrar:4:1',
        'subir:4',
        'reenviar:4',
      ]);
      expect(c.state.resultado, ResultadoGestionDron.reenviado);
      await c.close();
    });

    test(
      'quitar una foto la borra al guardar; una aprobada no se quita',
      () async {
        final d = dronDePrueba('5', aprobacion: EstadoAprobacion.pendiente);
        repo.drones.add(d);
        repo.fotosPorDron['5'] = [
          _foto(1, EstadoFotoDron.enRevision),
          _foto(2, EstadoFotoDron.aprobada),
        ];
        final c = cubit(dron: d);
        await c.iniciar();
        c.quitarExistente(2);
        expect(c.state.existentes.map((f) => f.id), [1, 2]);
        c.quitarExistente(1);
        expect(c.state.existentes.map((f) => f.id), [2]);
        await c.enviar(_datos);
        expect(repo.llamadas, ['actualizar:5', 'borrar:5:1']);
        await c.close();
      },
    );

    test('quitar una foto nueva solo la descarta', () async {
      final c = cubit();
      await c.elegirFoto(origen: OrigenFoto.galeria);
      c.quitarNueva(c.state.nuevas.keys.single);
      expect(c.state.nuevas, isEmpty);
      await c.close();
    });

    test('un reenvío que falla no repite la corrección', () async {
      final d = dronDePrueba('6', aprobacion: EstadoAprobacion.rechazado);
      final repo3 = _FallaAlReenviar([d]);
      final c = DronGestionCubit(
        repo3,
        preparadorDePrueba(selector),
        AppLocalizationsEs(),
        dron: d,
      );
      await c.iniciar();
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      repo3.fallar = false;
      await c.enviar(_datos);
      expect(c.state.resultado, ResultadoGestionDron.reenviado);
      expect(repo3.llamadas.where((l) => l == 'actualizar:6'), hasLength(1));
      await c.close();
    });
  });
}

class _Pesado extends CompresorFalso {
  @override
  Future<Uint8List> comprimir(Uint8List bytesOriginales) =>
      Future.error(const FotoDemasiadoPesada(400000));
}

class _FallaAlSubir extends DronesFalso {
  bool fallar = true;
  var _intentos = 0;

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    // Falla la segunda foto mientras [fallar] siga encendido.
    if (fallar && ++_intentos == 2) {
      llamadas.add('subir-falla');
      throw const SinConexion();
    }
    return super.subirFoto(dronId, foto);
  }
}

class _FallaAlReenviar extends DronesFalso {
  _FallaAlReenviar(super.drones);

  bool fallar = true;

  @override
  Future<void> reenviar(String dronId) async {
    if (fallar) throw const SinConexion();
    return super.reenviar(dronId);
  }
}
