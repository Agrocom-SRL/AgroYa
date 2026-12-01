import 'dart:typed_data';

import 'package:agrocom_field/l10n/app_localizations_es.dart';
import 'package:agrocom_field/nucleo/evidencias/compresor_adaptativo.dart'
    show FotoDemasiadoPesada;
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/foto_preparador.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/domain/acceso_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/presentation/dron_gestion_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dobles_foto.dart';
import 'dobles_drones.dart';

final _datos = DatosDron(
  marca: 'DJI',
  modelo: 'Agras T40',
  numeroSerie: 'S1',
  capacidadTanqueL: Decimal.parse('40'),
  anchoPasadaM: Decimal.parse('11'),
);

FotoDelDron _foto(int id, String tipo, EstadoFotoDron estado) =>
    FotoDelDron(id: id, tipo: tipo, estado: estado);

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
    for (final t in [
      TipoFotoDron.frontal,
      TipoFotoDron.lateral,
      TipoFotoDron.placaSerie,
    ]) {
      await c.elegirFoto(t, origen: OrigenFoto.galeria);
    }
  }

  setUp(() {
    repo = DronesFalso();
    selector = SelectorImagenFalso();
  });

  group('alta', () {
    test('sin las tres fotos obligatorias no están listas', () async {
      final c = cubit();
      await c.elegirFoto(TipoFotoDron.frontal, origen: OrigenFoto.galeria);
      expect(c.state.fotosObligatoriasListas, isFalse);
      await tresFotos(c);
      expect(c.state.fotosObligatoriasListas, isTrue);
      await c.close();
    });

    test('registra el dron, sube cada foto y queda registrado', () async {
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(repo.llamadas, [
        'registrar',
        'subir:n50:frontal',
        'subir:n50:lateral',
        'subir:n50:placa_serie',
      ]);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      expect(c.state.enviando, isFalse);
      await c.close();
    });

    test('un 422 por campo queda en erroresPorCampo y no termina', () async {
      repo.falla = const OperacionRechazada(
        'Serie repetida.',
        codigo: 422,
        errores: {'numero_serie': 'Ese número de serie ya está registrado.'},
      );
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.terminado, isFalse);
      expect(
        c.state.erroresPorCampo['numero_serie'],
        'Ese número de serie ya está registrado.',
      );
      expect(c.state.mensaje, isNull);
      // Corrige y reintenta: ahora sí registra.
      await c.enviar(_datos);
      expect(c.state.resultado, ResultadoGestionDron.registrado);
      await c.close();
    });

    test('un 409 sale como mensaje general', () async {
      repo.falla = const OperacionRechazada(
        'Ya hay un dron con esa serie.',
        codigo: 409,
      );
      final c = cubit();
      await tresFotos(c);
      await c.enviar(_datos);
      expect(c.state.mensaje, 'Ya hay un dron con esa serie.');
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
      // La frontal ya subió: no se repite.
      expect(
        repo2.llamadas.where((l) => l == 'subir:n50:frontal'),
        hasLength(1),
      );
      expect(
        repo2.llamadas.where((l) => l == 'subir:n50:lateral'),
        hasLength(1),
      );
      await c.close();
    });

    test('una foto muy pesada avisa y no la agrega', () async {
      final c = DronGestionCubit(
        repo,
        PreparadorFoto(selector, _Pesado()),
        AppLocalizationsEs(),
      );
      await c.elegirFoto(TipoFotoDron.frontal, origen: OrigenFoto.galeria);
      expect(c.state.nuevas, isEmpty);
      expect(c.state.avisoFoto, contains('muy pesada'));
      await c.close();
    });

    test('cancelar el selector no cambia nada', () async {
      selector.cancela = true;
      final c = cubit();
      await c.elegirFoto(TipoFotoDron.frontal, origen: OrigenFoto.camara);
      expect(c.state.nuevas, isEmpty);
      expect(c.state.fotoCargando, isNull);
      await c.close();
    });
  });

  group('edición', () {
    test('un dron pendiente se actualiza sin reenviar', () async {
      final d = dronDePrueba('3', aprobacion: EstadoAprobacion.pendiente);
      repo.fotosPorDron['3'] = [_foto(1, 'frontal', EstadoFotoDron.enRevision)];
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.iniciar();
      expect(c.state.existentes, hasLength(1));
      await c.enviar(_datos);
      expect(repo.llamadas, ['actualizar:3']);
      expect(c.state.resultado, ResultadoGestionDron.guardado);
      await c.close();
    });

    test('uno rechazado corrige, cambia la foto rechazada y reenvía', () async {
      final d = dronDePrueba(
        '4',
        aprobacion: EstadoAprobacion.rechazado,
        motivo: 'Foto borrosa',
      );
      repo.fotosPorDron['4'] = [
        _foto(1, 'frontal', EstadoFotoDron.rechazada),
        _foto(2, 'lateral', EstadoFotoDron.aprobada),
        _foto(3, 'placa_serie', EstadoFotoDron.enRevision),
      ];
      repo.drones.add(d);
      final c = cubit(dron: d);
      await c.iniciar();
      expect(c.state.fotosObligatoriasListas, isTrue);
      await c.elegirFoto(TipoFotoDron.frontal, origen: OrigenFoto.camara);
      await c.enviar(_datos);
      expect(repo.llamadas, [
        'actualizar:4',
        'borrar:4:1',
        'subir:4:frontal',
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
          _foto(1, 'otra', EstadoFotoDron.enRevision),
          _foto(2, 'frontal', EstadoFotoDron.aprobada),
        ];
        final c = cubit(dron: d);
        await c.iniciar();
        c.quitarFoto(TipoFotoDron.frontal);
        expect(c.state.existente(TipoFotoDron.frontal), isNotNull);
        c.quitarFoto(TipoFotoDron.otra);
        expect(c.state.existente(TipoFotoDron.otra), isNull);
        await c.enviar(_datos);
        expect(repo.llamadas, ['actualizar:5', 'borrar:5:1']);
        await c.close();
      },
    );

    test('quitar una foto nueva solo la descarta', () async {
      final c = cubit();
      await c.elegirFoto(TipoFotoDron.frontal, origen: OrigenFoto.galeria);
      c.quitarFoto(TipoFotoDron.frontal);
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

  @override
  Future<FotoDelDron> subirFoto(String dronId, FotoDronLista foto) async {
    if (fallar && foto.tipo == TipoFotoDron.lateral) {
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
