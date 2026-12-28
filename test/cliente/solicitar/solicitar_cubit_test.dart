import 'package:agroya/cliente/contactos/data/contactos_demo.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/solicitar/domain/reglas_solicitud.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/cliente/solicitar/presentation/solicitar_cubit.dart';
import 'package:agroya/cliente/solicitar/presentation/solicitar_estado.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/componentes/fecha_en_cuadros.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_solicitar.dart';

void main() {
  late RepositorioEspia repo;
  late SolicitarCubit cubit;

  setUp(() {
    repo = RepositorioEspia();
    cubit = crearCubit(repo);
  });
  tearDown(() => cubit.close());

  test('cargar trae lotes, productos, cultivos y fechas desde hoy', () async {
    expect(cubit.state.carga, CargaSolicitud.cargando);
    await cubit.cargar();
    expect(cubit.state.carga, CargaSolicitud.lista);
    expect(cubit.state.lotes, hasLength(7));
    expect(cubit.state.productos, isNotEmpty);
    expect(cubit.state.cultivos.map((c) => c.nombre), contains('Soya'));
    expect(cubit.state.fechas.first, DateTime(2026, 11, 23));
    expect(cubit.state.puedeAvanzar, isFalse);
  });

  test('si la carga falla queda en error y se puede reintentar', () async {
    repo.fallaLaCarga = true;
    await cubit.cargar();
    expect(cubit.state.carga, CargaSolicitud.error);
    repo.fallaLaCarga = false;
    await cubit.cargar();
    expect(cubit.state.carga, CargaSolicitud.lista);
  });

  test('sin propiedades guardadas no se avanza hasta agregar una', () async {
    final vacio = RepositorioEspia(lotes: const []);
    final c = crearCubit(vacio);
    await c.cargar();
    expect(c.state.lotes, isEmpty);
    expect(c.state.puedeAvanzar, isFalse);
    await c.close();
  });

  test('elegir un lote propone sus hectáreas y su cultivo', () async {
    await cubit.cargar();
    cubit.elegirLote(cubit.state.lotes[1]);
    expect(cubit.state.hectareasTexto, '85,5');
    expect(cubit.state.hectareas, Decimal.parse('85.5'));
    expect(cubit.state.cultivo, 'Maíz');
    expect(cubit.state.puedeAvanzar, isTrue);
  });

  PropiedadNueva propiedadDePrueba() => PropiedadNueva(
    lote: Lote(
      id: 'lote-nuevo',
      nombre: 'Lote Norte',
      ubicacion: 'Ubicación marcada',
      cultivo: '',
      hectareas: Decimal.fromInt(120),
      poligono: [contornoDePrueba.first],
    ),
    accesos: 'Portón azul',
  );

  test('usar la propiedad nueva la elige con todo lo que declaró', () async {
    await cubit.cargar();
    cubit.usarPropiedadNueva(propiedadDePrueba());

    expect(cubit.state.modoLote, ModoLote.nueva);
    expect(cubit.state.lote!.nombre, 'Lote Norte');
    expect(cubit.state.lote!.poligono, [contornoDePrueba.first]);
    expect(cubit.state.hectareas, Decimal.fromInt(120));
    // El cultivo y los obstáculos se piden en la solicitud.
    expect(cubit.state.cultivo, isNull);
    expect(cubit.state.tipoTerreno, isNull);
    expect(cubit.state.accesos, 'Portón azul');
    expect(cubit.state.puedeAvanzar, isTrue);
  });

  test('los productos son casillas: se marcan varios', () async {
    await cubit.cargar();
    cubit
      ..alternarProducto('Insecticida')
      ..alternarProducto('Fertilizante');
    expect(cubit.state.producto, 'Insecticida, Fertilizante');
    cubit.alternarProducto('Insecticida');
    expect(cubit.state.producto, 'Fertilizante');
  });

  test('los productos dependen de la presentación elegida', () async {
    await cubit.cargar();
    expect(cubit.state.productos, [
      'Insecticida',
      'Herbicida',
      'Fungicida',
      'Fertilizante',
      'Coadyuvante',
      'Antiespumante',
    ]);
    cubit
      ..alternarProducto('Herbicida')
      ..alternarProducto('Fertilizante')
      ..alternarProducto('Coadyuvante')
      ..elegirTipoProducto(TipoProducto.solido);
    expect(cubit.state.productos, ['Fertilizante', 'Semilla de pasto']);
    expect(cubit.state.productosElegidos, [
      'Fertilizante',
    ], reason: 'cambiar de tipo desmarca lo que no existe en el nuevo');
    cubit
      ..alternarProducto('Semilla de pasto')
      ..elegirTipoProducto(TipoProducto.liquido);
    expect(cubit.state.productosElegidos, ['Fertilizante']);
  });

  test('tipo de terreno, tipo de producto y aplicaciones', () async {
    await cubit.cargar();
    expect(cubit.state.tipoTerreno, isNull, reason: 'lo elige el cliente');
    expect(cubit.state.tipoProducto, TipoProducto.liquido);
    expect(cubit.state.aplicaciones, 1);

    cubit
      ..elegirTipoTerreno(TipoTerreno.muchosObstaculos)
      ..elegirTipoProducto(TipoProducto.solido)
      ..cambiarAplicaciones(3);

    cubit.cambiarAplicaciones(99);
    expect(cubit.state.aplicaciones, 3, reason: 'el tope es 3');
    cubit.cambiarAplicaciones(0);
    expect(cubit.state.aplicaciones, 1, reason: 'el mínimo es 1');
  });

  test(
    'las hectáreas se pueden editar y un valor inválido no deja seguir',
    () async {
      await cubit.cargar();
      cubit
        ..elegirLote(cubit.state.lotes[1])
        ..elegirTipoTerreno(TipoTerreno.limpio)
        ..alternarProducto('Insecticida');
      await cubit.avanzar();
      expect(cubit.state.paso, PasoSolicitud.aplicacion);

      cubit.cambiarHectareas('40,25');
      expect(cubit.state.hectareas, Decimal.parse('40.25'));
      expect(cubit.state.puedeAvanzar, isTrue);

      cubit.cambiarHectareas('cuarenta');
      expect(cubit.state.errorHectareas, isNotNull);
      expect(cubit.state.puedeAvanzar, isFalse);
      await cubit.avanzar();
      expect(cubit.state.paso, PasoSolicitud.aplicacion);
    },
  );

  test(
    'un lote registrado no admite pedir más hectáreas que las suyas',
    () async {
      await cubit.cargar();
      cubit
        ..elegirLote(cubit.state.lotes[1])
        ..elegirTipoTerreno(TipoTerreno.limpio)
        ..cambiarHectareas('90');
      expect(cubit.state.errorHectareas, ErrorHectareas.sobreLote);
      expect(cubit.state.hectareas, isNull);
      cubit.cambiarHectareas('85,5');
      expect(cubit.state.errorHectareas, isNull);
    },
  );

  test('cambiar de lote descarta la edición manual de hectáreas', () async {
    await cubit.cargar();
    cubit
      ..elegirLote(cubit.state.lotes[1])
      ..elegirTipoTerreno(TipoTerreno.limpio)
      ..cambiarHectareas('40')
      ..elegirLote(cubit.state.lotes[0]);
    expect(cubit.state.hectareasTexto, '120');
  });

  test('fecha inválida: no se acepta y explica por qué', () async {
    await cubit.cargar();
    cubit.elegirFecha(DateTime(2026, 11, 22));
    expect(cubit.state.fecha, DateTime(2026, 11, 23), reason: 'sigue en hoy');
    expect(cubit.state.errorFecha, isNotNull);

    cubit.elegirFecha(DateTime(2027, 11, 24));
    expect(
      cubit.state.fecha,
      DateTime(2026, 11, 23),
      reason: 'pasa la anticipación máxima',
    );

    cubit.elegirFecha(DateTime(2027, 2, 8));
    expect(
      cubit.state.fecha,
      DateTime(2027, 2, 8),
      reason: 'se pide con meses de anticipación',
    );

    cubit.elegirFecha(DateTime(2026, 11, 26, 15, 30));
    expect(cubit.state.fecha, DateTime(2026, 11, 26));
    expect(cubit.state.errorFecha, isNull);
  });

  test('el precio por hectárea es decimal exacto y calcula el total', () async {
    await completarHastaPrecio(cubit);
    expect(cubit.state.paso, PasoSolicitud.precio);
    // Arranca en Bs 100 por hectárea y el cliente lo ajusta.
    expect(ReglasSolicitud.precioInicialPorHectarea, Decimal.fromInt(100));
    expect(cubit.state.precioTexto, '100');
    expect(cubit.state.precio, Decimal.fromInt(100));
    expect(cubit.state.puedeAvanzar, isTrue);
    expect(cubit.state.errorPrecio, isNull);

    cubit.cambiarPrecio('');
    expect(cubit.state.puedeAvanzar, isFalse, reason: 'sin precio no avanza');
    expect(cubit.state.errorPrecio, isNull, reason: 'no se regaña antes');

    cubit.cambiarPrecio('118,40');
    expect(cubit.state.precio, Decimal.parse('118.4'));
    // 85,5 × 118,4: en double daría 10123.199999999999.
    expect(cubit.state.total, Decimal.parse('10123.2'));
    expect(cubit.state.puedeAvanzar, isTrue);

    cubit.cambiarPrecio('abc');
    expect(cubit.state.errorPrecio, isNotNull);
    expect(cubit.state.puedeAvanzar, isFalse);
    cubit.cambiarPrecio('0');
    expect(cubit.state.errorPrecio, ErrorPrecio.noPositivo);
    cubit.cambiarPrecio('10,555');
    expect(cubit.state.errorPrecio, ErrorPrecio.decimales);
  });

  test('una fecha que pasó con la pantalla abierta no se publica: vuelve a '
      '«Cuándo» con el error y el calendario desde el día de hoy', () async {
    var ahora = ahoraDePrueba;
    final c = SolicitarCubit(
      repo,
      reloj: () => ahora,
      claveIdempotencia: 'clave-1',
    );
    addTearDown(c.close);
    await completarHastaPrecio(c);
    expect(c.state.fecha, DateTime(2026, 11, 26));

    // Pasan cuatro días: el 26 ya quedó atrás.
    ahora = ahoraDePrueba.add(const Duration(days: 4));
    await c.avanzar();

    expect(repo.enviadas, isEmpty);
    expect(c.state.paso, PasoSolicitud.cuando);
    expect(c.state.fecha, isNull);
    expect(c.state.errorFecha, 'Elige una fecha a partir de hoy.');
    expect(c.state.fechas.first, DateTime(2026, 11, 27));
  });

  test('al entrar a «Cuándo» el calendario empieza el día de hoy', () async {
    var ahora = ahoraDePrueba;
    final c = SolicitarCubit(
      repo,
      reloj: () => ahora,
      claveIdempotencia: 'clave-1',
    );
    addTearDown(c.close);
    await c.cargar();
    c
      ..elegirLote(c.state.lotes[1])
      ..elegirTipoTerreno(TipoTerreno.limpio)
      ..alternarProducto('Insecticida');
    await c.avanzar();
    ahora = ahoraDePrueba.add(const Duration(days: 1));
    await c.avanzar();
    expect(c.state.paso, PasoSolicitud.cuando);
    expect(c.state.fechas.first, DateTime(2026, 11, 24));
    expect(
      c.state.fecha,
      DateTime(2026, 11, 24),
      reason: 'la preseleccionada pasó a ser ayer: vuelve a hoy',
    );
  });

  Lote loteCon({String id = '1', String cultivo = '', String? limpieza}) =>
      Lote(
        id: id,
        nombre: 'Lote $id',
        ubicacion: '',
        cultivo: cultivo,
        limpieza: limpieza,
        hectareas: Decimal.fromInt(50),
        poligono: [contornoDePrueba.first],
      );

  test('sin cultivo o sin obstáculos elegidos no pasa de «Aplicación», '
      'aunque la propiedad guardada traiga el cultivo vacío', () async {
    await cubit.cargar();
    cubit
      ..elegirLote(loteCon())
      ..alternarProducto('Insecticida');
    await cubit.avanzar();
    expect(cubit.state.cultivo, isNull);
    expect(cubit.state.puedeAvanzar, isFalse);
    cubit.elegirCultivo('  ');
    cubit.elegirTipoTerreno(TipoTerreno.limpio);
    expect(cubit.state.puedeAvanzar, isFalse, reason: 'el cultivo es vacío');
    cubit.elegirCultivo('Soya');
    expect(cubit.state.puedeAvanzar, isTrue);
  });

  test('una propiedad antigua sugiere su cultivo y sus obstáculos; otra '
      'sin ellos los deja por elegir', () async {
    await cubit.cargar();
    final antigua = loteCon(cultivo: 'Trigo', limpieza: 'algunos_obstaculos');
    cubit.elegirLote(antigua);
    expect(cubit.state.cultivo, 'Trigo');
    expect(cubit.state.tipoTerreno, TipoTerreno.algunosObstaculos);
    cubit
      ..elegirCultivo('Maíz')
      ..elegirTipoTerreno(TipoTerreno.limpio)
      ..elegirLote(antigua);
    expect(cubit.state.cultivo, 'Maíz', reason: 'es la misma propiedad');
    expect(cubit.state.tipoTerreno, TipoTerreno.limpio);
    cubit.elegirLote(loteCon(id: '2'));
    expect(cubit.state.cultivo, isNull);
    expect(cubit.state.tipoTerreno, isNull);
  });

  test('la fecha deseada abre en el día de Bolivia, no en el de la zona del '
      'teléfono', () async {
    // 02:00 UTC del 24 son las 22:00 del 23 en Bolivia.
    final c = SolicitarCubit(repo, reloj: () => DateTime.utc(2026, 11, 24, 2));
    addTearDown(c.close);
    await c.cargar();
    expect(c.state.fecha, DateTime(2026, 11, 23));
    expect(c.state.fechas.first, DateTime(2026, 11, 23));
    c.elegirFecha(DateTime(2026, 11, 22));
    expect(c.state.errorFecha, isNotNull);
  });

  test('volver atrás conserva lo elegido', () async {
    await completarHastaPrecio(cubit);
    cubit
      ..cambiarPrecio('120')
      ..cambiarObservaciones('Línea eléctrica al sur')
      ..retroceder()
      ..retroceder();
    expect(cubit.state.paso, PasoSolicitud.aplicacion);
    expect(cubit.state.avanza, isFalse);
    expect(cubit.state.producto, 'Insecticida');
    expect(cubit.state.fecha, DateTime(2026, 11, 26));
    expect(cubit.state.precioTexto, '120');
    expect(cubit.state.observaciones, 'Línea eléctrica al sur');
  });

  group('fecha en cuadros', () {
    test('a medias se guarda en el cubit sin fecha completa', () async {
      await cubit.cargar();
      cubit.cambiarCuadrosFecha(const FechaEnCuadros(anio: 2027, mes: 2));
      expect(
        cubit.state.cuadrosFecha,
        const FechaEnCuadros(anio: 2027, mes: 2),
      );
      expect(cubit.state.fecha, isNull);
    });

    test('completa se elige como cualquier fecha', () async {
      await cubit.cargar();
      cubit.cambiarCuadrosFecha(FechaEnCuadros.de(DateTime(2027, 2, 8)));
      expect(cubit.state.fecha, DateTime(2027, 2, 8));
      expect(cubit.state.errorFecha, isNull);
    });

    test('la fecha límite completa pasa por sus reglas', () async {
      await cubit.cargar();
      cubit
        ..elegirFecha(DateTime(2026, 11, 26))
        ..cambiarUrgente(true)
        ..cambiarCuadrosLimite(FechaEnCuadros.de(DateTime(2026, 11, 25)));
      expect(
        cubit.state.errorFechaLimite,
        ErrorFechaLimite.anteriorAFechaDeseada,
      );
    });
  });

  group('urgencia (ADR 0023)', () {
    test(
      'pedir para mañana solo sugiere marcarla: nunca la marca sola',
      () async {
        await completarHastaPrecio(cubit);
        cubit.elegirFecha(cubit.state.fechas.first);
        expect(cubit.sugerirUrgente, isTrue);
        expect(cubit.state.urgente, isFalse);
        cubit.elegirFecha(cubit.state.fechas[2]);
        expect(cubit.sugerirUrgente, isFalse);
      },
    );

    test('ya marcada, no se sugiere otra vez', () async {
      await cubit.cargar();
      cubit
        ..elegirFecha(cubit.state.fechas.first)
        ..cambiarUrgente(true);
      expect(cubit.sugerirUrgente, isFalse);
    });

    test('urgente exige la fecha límite para seguir', () async {
      await cubit.cargar();
      cubit
        ..elegirLote(cubit.state.lotes[1])
        ..elegirTipoTerreno(TipoTerreno.limpio)
        ..alternarProducto('Insecticida');
      await cubit.avanzar();
      await cubit.avanzar();
      cubit
        ..elegirFecha(cubit.state.fechas[3])
        ..cambiarUrgente(true);
      expect(cubit.state.puedeAvanzar, isFalse, reason: 'falta la límite');

      cubit.elegirFechaLimite(DateTime(2026, 11, 25));
      expect(
        cubit.state.errorFechaLimite,
        ErrorFechaLimite.anteriorAFechaDeseada,
      );
      expect(cubit.state.puedeAvanzar, isFalse);

      cubit.elegirFechaLimite(DateTime(2026, 11, 28));
      expect(cubit.state.errorFechaLimite, isNull);
      expect(cubit.state.puedeAvanzar, isTrue);

      cubit.cambiarUrgente(false);
      expect(cubit.state.puedeAvanzar, isTrue, reason: 'ya no es urgente');
    });

    test('las fechas límite van de hoy al tope', () async {
      await cubit.cargar();
      expect(cubit.state.fechasLimite.first, DateTime(2026, 11, 23));
      expect(cubit.state.fechasLimite, hasLength(15));
      cubit.elegirFechaLimite(DateTime(2026, 12, 20));
      expect(cubit.state.errorFechaLimite, ErrorFechaLimite.fueraDeRango);
      cubit.elegirFechaLimite(DateTime(2026, 11, 22));
      expect(cubit.state.errorFechaLimite, ErrorFechaLimite.pasada);
    });

    test('mover la fecha deseada después de la límite la descarta', () async {
      await cubit.cargar();
      cubit
        ..elegirFecha(cubit.state.fechas.first)
        ..cambiarUrgente(true)
        ..elegirFechaLimite(DateTime(2026, 11, 25))
        ..elegirFecha(DateTime(2026, 11, 27));
      expect(cubit.state.fechaLimite, isNull);
    });

    test('una fecha límite a medias se lleva al rango nuevo', () async {
      await cubit.cargar();
      cubit
        ..cambiarUrgente(true)
        ..cambiarCuadrosLimite(const FechaEnCuadros(anio: 2026, mes: 11))
        // La fecha deseada en diciembre: la límite no puede ser antes.
        ..elegirFecha(DateTime(2026, 12, 2));
      expect(
        cubit.state.cuadrosLimite,
        const FechaEnCuadros(anio: 2026, mes: 12),
      );
      expect(cubit.state.fechaLimite, isNull);
    });

    test('el motivo es opcional y se quita tocándolo otra vez', () async {
      await cubit.cargar();
      cubit.elegirMotivoUrgencia(MotivoUrgencia.plaga);
      expect(cubit.state.motivoUrgencia, MotivoUrgencia.plaga);
      cubit.elegirMotivoUrgencia(MotivoUrgencia.plaga);
      expect(cubit.state.motivoUrgencia, isNull);
    });

    test('la disposición de los lotes viaja si se eligió', () async {
      await completarHastaPrecio(cubit);
      cubit
        ..elegirDisposicionLotes(DisposicionLotes.separados)
        ..elegirDisposicionLotes(DisposicionLotes.distantes)
        ..cambiarPrecio('120');
      expect(cubit.state.disposicionLotes, DisposicionLotes.distantes);
      await cubit.avanzar();
      final enviada = repo.enviadas.single;
      expect(enviada.disposicionLotes, DisposicionLotes.distantes);
    });

    test('tocar la disposición elegida la quita', () async {
      await cubit.cargar();
      cubit.elegirDisposicionLotes(DisposicionLotes.continuos);
      cubit.elegirDisposicionLotes(DisposicionLotes.continuos);
      expect(cubit.state.disposicionLotes, isNull);
    });

    test('se envía urgente con su fecha límite y su motivo', () async {
      await completarHastaPrecio(cubit, urgente: true);
      cubit
        ..elegirMotivoUrgencia(MotivoUrgencia.clima)
        ..cambiarPrecio('120');
      await cubit.avanzar();
      final enviada = repo.enviadas.single;
      expect(enviada.urgente, isTrue);
      expect(enviada.fechaLimite, DateTime(2026, 11, 25));
      expect(enviada.motivoUrgencia, MotivoUrgencia.clima);
    });

    test('apagada, no viaja ni la fecha límite ni el motivo', () async {
      await completarHastaPrecio(cubit, urgente: true);
      cubit
        ..elegirMotivoUrgencia(MotivoUrgencia.clima)
        ..cambiarUrgente(false)
        ..cambiarPrecio('120');
      await cubit.avanzar();
      final enviada = repo.enviadas.single;
      expect(enviada.urgente, isFalse);
      expect(enviada.fechaLimite, isNull);
      expect(enviada.motivoUrgencia, isNull);
    });
  });

  group('cuenta sin aprobar', () {
    test('conocida al abrir: no deja publicar ni llama al servidor', () async {
      final c = SolicitarCubit(
        repo,
        reloj: relojDePrueba,
        claveIdempotencia: 'clave-p',
        estadoCuenta: EstadoCuentaCliente.pendiente,
      );
      await completarHastaPrecio(c);
      c.cambiarPrecio('120');
      expect(c.state.bloqueadaPorCuenta, isTrue);
      expect(c.state.puedeAvanzar, isFalse);
      await c.publicar();
      expect(repo.enviadas, isEmpty);
      await c.close();
    });

    test(
      'un terreno sin ubicación rechazado lleva a completarla y, al '
      'corregir la propiedad, vuelve al formulario con ella elegida',
      () async {
        await completarHastaPrecio(cubit);
        cubit.cambiarPrecio('120');
        repo.demo.terrenoSinUbicacion = true;
        await cubit.avanzar();
        expect(cubit.state.falloEnvio, FalloEnvio.terrenoSinUbicacion);
        expect(cubit.state.solicitud, isNull);
        // No es un bloqueo de cuenta: se puede volver a publicar.
        expect(cubit.state.bloqueadaPorCuenta, isFalse);
        final elegido = cubit.state.lote!;
        cubit.propiedadCorregida(
          Lote(
            id: elegido.id,
            nombre: elegido.nombre,
            ubicacion: 'Warnes, Santa Cruz',
            cultivo: elegido.cultivo,
            hectareas: elegido.hectareas,
            poligono: elegido.poligono,
            lugar: const UbicacionTerreno(
              departamentoCodigo: '07',
              provinciaCodigo: '0702',
            ),
          ),
        );
        expect(cubit.state.falloEnvio, isNull);
        expect(cubit.state.lote!.lugar.provinciaCodigo, '0702');
        expect(
          cubit.state.lotes.firstWhere((l) => l.id == elegido.id).lugar,
          cubit.state.lote!.lugar,
        );
        // Sigue en el mismo paso, con lo que había escrito.
        expect(cubit.state.precioTexto, '120');
        repo.demo.terrenoSinUbicacion = false;
        await cubit.publicar();
        expect(cubit.state.solicitud, isNotNull);
      },
    );

    test('el 403 del servidor bloquea la publicación con su aviso', () async {
      await completarHastaPrecio(cubit);
      cubit.cambiarPrecio('120');
      repo.demo.cuentaNoAprobada = true;
      await cubit.avanzar();
      expect(cubit.state.falloEnvio, FalloEnvio.cuentaNoAprobada);
      expect(cubit.state.bloqueadaPorCuenta, isTrue);
      expect(cubit.state.puedeAvanzar, isFalse);
      expect(cubit.state.solicitud, isNull);
      await cubit.publicar();
      expect(repo.enviadas, hasLength(1), reason: 'no reintenta solo');
    });
  });

  test('doble envío: una sola solicitud publicada', () async {
    await completarHastaPrecio(cubit);
    cubit
      ..cambiarPrecio('120')
      ..cambiarObservaciones('  Línea eléctrica al sur  ');
    final antes = repo.almacen.solicitudes.length;
    // Dos toques seguidos sobre «Publicar solicitud».
    final primero = cubit.avanzar();
    final segundo = cubit.avanzar();
    expect(cubit.state.enviando, isTrue);
    await Future.wait([primero, segundo]);

    expect(repo.clavesEnviadas, ['clave-1']);
    expect(repo.almacen.solicitudes.length, antes + 1);
    final solicitud = cubit.state.solicitud!;
    expect(solicitud.estado, EstadoSolicitud.abierta);
    expect(solicitud.hectareas, Decimal.parse('85.5'));
    expect(solicitud.precioHaPropuesto, Decimal.fromInt(120));
    expect(solicitud.totalEstimado, Decimal.parse('10260'));
    expect(solicitud.observaciones, 'Línea eléctrica al sur');

    // Un tercer toque, ya publicada, tampoco envía.
    await cubit.publicar();
    expect(repo.clavesEnviadas, hasLength(1));
  });

  test('la solicitud publicada aparece abierta y sin ofertas', () async {
    await completarHastaPrecio(cubit);
    cubit.cambiarPrecio('120');
    await cubit.avanzar();
    final guardada = repo.almacen.porId(cubit.state.solicitud!.id)!;
    expect(guardada.estado, EstadoSolicitud.abierta);
    expect(guardada.ofertasVigentes, 0);
    expect(repo.almacen.ofertasDe(guardada.id), isEmpty);
  });

  test(
    'sin red conserva el formulario y el reintento usa la misma clave',
    () async {
      await completarHastaPrecio(cubit);
      cubit
        ..cambiarHectareas('60')
        ..cambiarPrecio('125');
      final antes = repo.almacen.solicitudes.length;
      repo.demo.sinConexion = true;
      await cubit.publicar();

      expect(cubit.state.falloEnvio, FalloEnvio.sinConexion);
      expect(cubit.state.enviando, isFalse);
      expect(cubit.state.solicitud, isNull);
      expect(cubit.state.paso, PasoSolicitud.precio);
      expect(cubit.state.hectareasTexto, '60');
      expect(cubit.state.precioTexto, '125');
      expect(cubit.state.producto, 'Insecticida');
      expect(cubit.state.fecha, DateTime(2026, 11, 26));
      expect(cubit.state.loteGuardado!.nombre, 'La Curva');
      expect(repo.almacen.solicitudes.length, antes);

      repo.demo.sinConexion = false;
      await cubit.avanzar();
      expect(cubit.state.falloEnvio, isNull);
      expect(cubit.state.solicitud, isNotNull);
      expect(repo.clavesEnviadas, ['clave-1', 'clave-1']);
      expect(repo.almacen.solicitudes.length, antes + 1);
      expect(cubit.state.solicitud!.hectareas, Decimal.fromInt(60));
    },
  );

  test('una propiedad nueva viaja con su punto y lo que declaró', () async {
    await cubit.cargar();
    cubit.usarPropiedadNueva(propiedadDePrueba());
    await cubit.avanzar();
    cubit
      ..elegirCultivo('Soya')
      ..elegirTipoTerreno(TipoTerreno.muchosObstaculos)
      ..alternarProducto('Fertilizante')
      ..elegirTipoProducto(TipoProducto.solido)
      ..cambiarAplicaciones(2);
    await cubit.avanzar();
    cubit.elegirFecha(cubit.state.fechas[3]);
    await cubit.avanzar();
    cubit.cambiarPrecio('100');
    await cubit.avanzar();
    final solicitud = cubit.state.solicitud!;
    expect(solicitud.lote.poligono, [contornoDePrueba.first]);
    expect(solicitud.cultivo, 'Soya');
    expect(solicitud.hectareas, Decimal.fromInt(120));
    expect(solicitud.accesos, 'Portón azul');
    final enviada = repo.enviadas.single;
    expect(enviada.tipoTerreno, TipoTerreno.muchosObstaculos);
    expect(enviada.tipoProducto, TipoProducto.solido);
    expect(enviada.aplicaciones, 2);
  });

  group('contacto de una empresa', () {
    test(
      'un cliente empresa publica con el contacto principal por defecto',
      () async {
        final empresa = SolicitarCubit(
          repo,
          contactos: ContactosDemo(),
          reloj: relojDePrueba,
          claveIdempotencia: 'clave-e',
        );
        await completarHastaPrecio(empresa);
        expect(empresa.state.contactos, hasLength(2));
        expect(empresa.state.contactoId, 1);
        empresa.cambiarPrecio('120');
        await empresa.avanzar();
        expect(repo.enviadas.single.contactoId, 1);
        await empresa.close();
      },
    );

    test('elegir otra persona la envía como contacto_id', () async {
      final empresa = SolicitarCubit(
        repo,
        contactos: ContactosDemo(),
        reloj: relojDePrueba,
        claveIdempotencia: 'clave-e2',
      );
      await completarHastaPrecio(empresa);
      empresa.elegirContacto(2);
      empresa.cambiarPrecio('120');
      await empresa.avanzar();
      expect(repo.enviadas.single.contactoId, 2);
      await empresa.close();
    });

    test('una persona (sin contactos) no envía contacto_id', () async {
      await completarHastaPrecio(cubit);
      expect(cubit.state.contactos, isEmpty);
      cubit.cambiarPrecio('120');
      await cubit.avanzar();
      expect(repo.enviadas.single.contactoId, isNull);
    });
  });
}
