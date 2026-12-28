import 'package:flutter/foundation.dart' show mapEquals;

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show Dron, EstadoAprobacion, EstadoFotoDron;

/// Si el estado ya se leyó del servidor. Lo marca el `EstadoCuentaCubit`; el
/// repositorio no lo decide.
enum LecturaEstadoCuenta {
  /// Todavía no llegó la primera lectura.
  sinLeer,
  leida,

  /// La primera lectura falló sin red.
  sinRed,

  /// La primera lectura falló por otra causa.
  fallida,
}

/// Los requisitos que no son documentos: los pasos del registro que el
/// servidor pide por `siguiente_paso` (los mismos códigos del contrato).
abstract final class RequisitoCuenta {
  static const registrarDron = 'registrar_dron';

  /// Solo un aviso: la falta de fotos nunca retiene ni bloquea (ADR 0063).
  static const subirFotosDron = 'subir_fotos_dron';

  /// El dron ya está enviado y lo revisa la oficina: nada que hacer.
  static const esperarRevisionDron = 'esperar_revision_dron';

  /// No son del servidor: a dónde lleva lo que falta para ofertar.
  static const misDrones = 'mis_drones';
  static const soporte = 'soporte';
}

/// Por qué la cuenta no puede ofertar hoy: los códigos de `aptitud.motivos`
/// de `GET /api/cuenta/mis-datos` (ADR 0064).
abstract final class MotivoNoApto {
  static const proveedorNoAprobado = 'proveedor_no_aprobado';
  static const operadorNoAprobado = 'operador_no_aprobado';
  static const dronNoAprobado = 'dron_no_aprobado';
  static const documentosIncompletos = 'documentos_operador_incompletos';
  static const sinDron = 'sin_dron';
  static const sinEquipo = 'sin_equipo';
  static const fueraDeVigencia = 'fuera_de_vigencia';
}

/// `aptitud` de `mis-datos`: si hoy hay un equipo con el que ofertar y, si
/// no, por qué. La regla es del servidor.
class AptitudCuenta {
  const AptitudCuenta({required this.apto, this.motivos = const []});

  final bool apto;

  /// Códigos de [MotivoNoApto]; puede traer alguno que la app no conoce.
  final List<String> motivos;
}

/// Un dron de la cuenta como lo resume `mis-datos`, con su [detalle] si ya se
/// leyó (`GET /api/proveedores/drones`: el motivo y cada foto).
class DronDeCuenta {
  const DronDeCuenta({
    required this.id,
    required this.nombre,
    required this.aprobacion,
    this.faltanFotos = false,
    this.principal = false,
    this.detalle,
  });

  /// Con un servidor que no resume los drones, todo sale del detalle.
  DronDeCuenta.deDetalle(Dron dron)
    : this(
        id: dron.id,
        nombre: dron.modelo,
        aprobacion: dron.aprobacion,
        faltanFotos: dron.fotos.every(
          (f) => f.estado == EstadoFotoDron.rechazada,
        ),
        principal: dron.principal,
        detalle: dron,
      );

  final String id;
  final String nombre;
  final EstadoAprobacion aprobacion;

  /// Ninguna foto suya vale (una rechazada no cuenta).
  final bool faltanFotos;
  final bool principal;
  final Dron? detalle;

  /// Por qué se rechazó, si ya se leyó.
  String? get motivo => detalle?.motivoEstado;

  DronDeCuenta conDetalle(Dron? detalle) => DronDeCuenta(
    id: id,
    nombre: nombre,
    aprobacion: aprobacion,
    faltanFotos: faltanFotos,
    principal: principal,
    detalle: detalle,
  );
}

/// Lo que el servidor dice de la cuenta (`GET /api/cuenta/mis-datos`:
/// `estado`, `aprobacion.motivo`, `en_espera`, `permisos`,
/// `documentos_faltantes`, `verificada_por_oficina`; ADR 0066 de la API) y,
/// si el servidor lo informa, qué sigue del registro (`siguiente_paso`) y lo
/// que falta subir (`documentos_por_subir`). La app no deduce nada: habilita
/// o deshabilita según [puedePublicar], [recibeSolicitudes],
/// [veSolicitudes] y [puedeOfertar], y la página del estado muestra
/// [requisitos] (ADR 0060, fase 2).
class EstadoCuenta {
  const EstadoCuenta({
    this.aprobacion,
    this.motivo,
    this.enEspera = false,
    this.motivoEspera,
    this.documentosFaltantes = const [],
    this.documentosPorSubir,
    this.siguientePaso,
    this.rechazos = const {},
    this.rechazosLeidos = false,
    this.drones,
    this.resumenDrones,
    this.aptitud,
    this.verificadaPorOficina = false,
    this.puedePublicar = true,
    this.recibeSolicitudes = true,
    this.veSolicitudes = true,
    this.puedeOfertar = true,
    this.lectura = LecturaEstadoCuenta.leida,
  });

  /// Sin dato (sin red o sin lectura): no se bloquea nada; si la cuenta no
  /// puede, el servidor responde `403` con su motivo.
  static const sinDato = EstadoCuenta(lectura: LecturaEstadoCuenta.sinLeer);

  /// Estado de aprobación (`estado`); `null` si la cuenta no tiene ficha o
  /// no se leyó.
  final EstadoAprobacion? aprobacion;

  /// Motivo del rechazo, la suspensión o la baja (`aprobacion.motivo`).
  final String? motivo;

  final bool enEspera;

  /// Lo que escribió el administrador; se puede mostrar.
  final String? motivoEspera;

  /// Tipos obligatorios sin una foto aprobada y vigente (`selfie`,
  /// `cedula_anverso`, `cedula_reverso`): incluye los ya enviados que la
  /// oficina todavía no revisó.
  final List<String> documentosFaltantes;

  /// Lo que la persona todavía tiene que subir (`documentos_por_subir`): los
  /// faltantes sin una foto en revisión. `null` si el servidor no lo
  /// informó.
  final List<String>? documentosPorSubir;

  /// Qué sigue del registro (`siguiente_paso`); `null` si no se informó.
  final String? siguientePaso;

  /// Los documentos que la oficina rechazó, con su motivo (`null` si no lo
  /// dio): de `requisitos` de `mis-datos` o, con un servidor anterior, de
  /// `GET /api/verificacion`. Vale solo para lo que sigue en [porSubir]; ver
  /// [rechazados].
  final Map<String, String?> rechazos;

  /// [rechazos] ya vino en `mis-datos`: no hace falta leer la verificación.
  final bool rechazosLeidos;

  /// Los drones de la cuenta con su estado y sus fotos; `null` si la app no
  /// los aporta (cliente) o no se pudieron leer.
  final List<Dron>? drones;

  /// Los drones como los resume `mis-datos`; `null` con un servidor que no
  /// los envía. Ver [dronesDeLaCuenta].
  final List<DronDeCuenta>? resumenDrones;

  /// Si hoy puede ofertar con su equipo; `null` en el cliente o con un
  /// servidor que no lo informa.
  final AptitudCuenta? aptitud;

  /// La oficina aprobó la cuenta sin todos sus documentos.
  final bool verificadaPorOficina;

  final bool puedePublicar;
  final bool recibeSolicitudes;

  /// Ve el mapa y el detalle de las solicitudes (`ve_solicitudes`): también
  /// la cuenta en revisión (ADR 0058).
  final bool veSolicitudes;

  /// Puede ofertar (`puede_ofertar`): solo la cuenta aprobada (ADR 0058).
  final bool puedeOfertar;

  final LecturaEstadoCuenta lectura;

  bool get faltanDocumentos => documentosFaltantes.isNotEmpty;

  /// Hay algo que decirle a la persona en el Inicio: está en espera, no está
  /// aprobada o le queda algo por hacer o por revisar.
  bool get conAviso =>
      enEspera ||
      faltanDocumentos ||
      requisitos.isNotEmpty ||
      dronesRechazados.isNotEmpty ||
      sinEquipoApto ||
      (aprobacion != null && !aprobada);

  bool get aprobada => aprobacion == EstadoAprobacion.aprobado;

  /// Los documentos que la persona tiene que subir: lo que el servidor dice
  /// que falta subir o, si no lo informó, los faltantes.
  List<String> get porSubir => documentosPorSubir ?? documentosFaltantes;

  /// Los documentos ya enviados que espera revisar la oficina: faltan (no
  /// están aprobados) pero no hay que subirlos.
  List<String> get enviadosEnRevision => [
    for (final d in documentosFaltantes)
      if (!porSubir.contains(d)) d,
  ];

  /// Los documentos por subir que la oficina rechazó: hay que volver a
  /// enviarlos.
  List<String> get rechazados => [
    for (final d in porSubir)
      if (rechazos.containsKey(d)) d,
  ];

  /// Los documentos por subir que nunca se enviaron (o vencieron).
  List<String> get sinEnviar => [
    for (final d in porSubir)
      if (!rechazos.containsKey(d)) d,
  ];

  /// Lo que la persona tiene que hacer, en orden: cada documento por subir y
  /// registrar un dron si no tiene ninguno. También en la cuenta aprobada, a
  /// la que se le recuerda sin retenerla ([faltaAlgoParaOperar]). Las fotos
  /// del dron no son un requisito: ver [faltanFotosDelDron] (ADR 0063).
  List<String> get requisitos => [
    ...porSubir,
    if (siguientePaso == RequisitoCuenta.registrarDron)
      RequisitoCuenta.registrarDron,
  ];

  /// Los drones de la cuenta: el estado y el principal los dice `mis-datos` y
  /// el motivo y las fotos, el detalle. `null` si no se sabe.
  List<DronDeCuenta>? get dronesDeLaCuenta {
    final resumen = resumenDrones;
    if (resumen == null) {
      return drones?.map(DronDeCuenta.deDetalle).toList();
    }
    final detalles = {for (final d in drones ?? const <Dron>[]) d.id: d};
    return [for (final d in resumen) d.conDetalle(detalles[d.id])];
  }

  /// Los drones a los que les faltan fotos. Si la cuenta no las puede leer
  /// (solo las gestiona el titular), no se le piden (ADR 0063).
  List<DronDeCuenta> get dronesSinFotos => [
    for (final d in dronesDeLaCuenta ?? const <DronDeCuenta>[])
      if (d.faltanFotos &&
          d.aprobacion != EstadoAprobacion.suspendido &&
          d.detalle?.fotosLeidas != false)
        d,
  ];

  /// Los drones que la oficina rechazó: se corrigen y se reenvían.
  List<DronDeCuenta> get dronesRechazados => [
    for (final d in dronesDeLaCuenta ?? const <DronDeCuenta>[])
      if (d.aprobacion == EstadoAprobacion.rechazado) d,
  ];

  /// Aviso, nunca un bloqueo (ADR 0063): algún dron no tiene fotos. Lo dicen
  /// los drones o, si no se conocen, el `siguiente_paso`.
  bool get faltanFotosDelDron => dronesDeLaCuenta == null
      ? siguientePaso == RequisitoCuenta.subirFotosDron
      : dronesSinFotos.isNotEmpty;

  /// La persona tiene algo que hacer: un requisito o un dron por corregir.
  bool get hayAlgoPorHacer =>
      requisitos.isNotEmpty || dronesRechazados.isNotEmpty;

  /// La cuenta está bien pero el servidor dice que hoy no hay con qué ofertar
  /// (`aptitud`). Con la cuenta sin aprobar, eso ya lo explica su estado.
  bool get sinEquipoApto => aprobada && aptitud?.apto == false;

  /// Por qué no puede ofertar, sin repetir lo que ya está en [requisitos].
  List<String> get motivosNoApto => [
    if (sinEquipoApto)
      for (final m in aptitud!.motivos)
        if (!(m == MotivoNoApto.documentosIncompletos && porSubir.isNotEmpty) &&
            !(m == MotivoNoApto.sinDron &&
                requisitos.contains(RequisitoCuenta.registrarDron)))
          m,
  ];

  /// Rechazada: se corrige y se vuelve a enviar a revisión.
  bool get debeCorregir =>
      siguientePaso == 'corregir' ||
      (siguientePaso == null && aprobacion == EstadoAprobacion.rechazado);

  /// La cuenta pendiente que ya envió todo: la revisa la oficina y la
  /// persona no tiene nada que hacer.
  bool get enRevisionPorLaOficina =>
      aprobacion == EstadoAprobacion.pendiente && !hayAlgoPorHacer;

  /// Todavía no se sabe qué falta: no se afirma que ya envió todo.
  bool get sinDetalle => lectura != LecturaEstadoCuenta.leida;

  /// La página del estado es la raíz de la app mientras a la persona le
  /// falte algo por hacer para operar (ADR 0060, fase 2; ADR 0058): un
  /// requisito, corregir tras un rechazo o una suspensión. La cuenta
  /// aprobada, la que está en revisión con todo enviado y la que no se pudo
  /// leer van al inicio de su app (el servidor frena cada acción).
  bool get faltaAlgoParaOperar => switch (aprobacion) {
    null || EstadoAprobacion.aprobado => false,
    EstadoAprobacion.pendiente => requisitos.isNotEmpty,
    EstadoAprobacion.rechazado || EstadoAprobacion.suspendido => true,
  };

  EstadoCuenta conLectura(LecturaEstadoCuenta lectura) =>
      _copiar(lectura: lectura);

  /// El mismo estado con el detalle de otra lectura: los rechazos y los
  /// drones que `mis-datos` no trae. Un `null` conserva el que ya tenía, y los
  /// rechazos que sí trajo no se pisan.
  EstadoCuenta conDetalle({
    Map<String, String?>? rechazos,
    List<Dron>? drones,
  }) => _copiar(rechazos: rechazosLeidos ? null : rechazos, drones: drones);

  EstadoCuenta _copiar({
    LecturaEstadoCuenta? lectura,
    Map<String, String?>? rechazos,
    List<Dron>? drones,
  }) => EstadoCuenta(
    aprobacion: aprobacion,
    motivo: motivo,
    enEspera: enEspera,
    motivoEspera: motivoEspera,
    documentosFaltantes: documentosFaltantes,
    documentosPorSubir: documentosPorSubir,
    siguientePaso: siguientePaso,
    verificadaPorOficina: verificadaPorOficina,
    puedePublicar: puedePublicar,
    recibeSolicitudes: recibeSolicitudes,
    veSolicitudes: veSolicitudes,
    puedeOfertar: puedeOfertar,
    rechazos: rechazos ?? this.rechazos,
    rechazosLeidos: rechazosLeidos,
    drones: drones ?? this.drones,
    resumenDrones: resumenDrones,
    aptitud: aptitud,
    lectura: lectura ?? this.lectura,
  );

  @override
  bool operator ==(Object other) =>
      other is EstadoCuenta &&
      other.aprobacion == aprobacion &&
      other.motivo == motivo &&
      other.enEspera == enEspera &&
      other.motivoEspera == motivoEspera &&
      other.siguientePaso == siguientePaso &&
      other.verificadaPorOficina == verificadaPorOficina &&
      other.puedePublicar == puedePublicar &&
      other.recibeSolicitudes == recibeSolicitudes &&
      other.veSolicitudes == veSolicitudes &&
      other.puedeOfertar == puedeOfertar &&
      other.lectura == lectura &&
      mapEquals(other.rechazos, rechazos) &&
      other.rechazosLeidos == rechazosLeidos &&
      _firmaDrones(other.drones) == _firmaDrones(drones) &&
      _firmaResumen(other.resumenDrones) == _firmaResumen(resumenDrones) &&
      _firmaAptitud(other.aptitud) == _firmaAptitud(aptitud) &&
      other.documentosFaltantes.join(',') == documentosFaltantes.join(',') &&
      other.documentosPorSubir?.join(',') == documentosPorSubir?.join(',');

  @override
  int get hashCode => Object.hash(
    aprobacion,
    motivo,
    enEspera,
    motivoEspera,
    siguientePaso,
    verificadaPorOficina,
    puedePublicar,
    recibeSolicitudes,
    veSolicitudes,
    puedeOfertar,
    lectura,
    documentosFaltantes.join(','),
    documentosPorSubir?.join(','),
    rechazos.keys.join(','),
    _firmaDrones(drones),
    _firmaResumen(resumenDrones),
    _firmaAptitud(aptitud),
  );

  /// Lo que se muestra de cada dron, para comparar dos lecturas.
  static String? _firmaDrones(List<Dron>? drones) => drones
      ?.map(
        (d) => [
          d.id,
          d.modelo,
          d.aprobacion.name,
          d.motivoEstado,
          d.fotosLeidas,
          d.principal,
          for (final f in d.fotos) '${f.id}:${f.estado.name}:${f.motivo}',
        ].join('|'),
      )
      .join(';');

  static String? _firmaResumen(List<DronDeCuenta>? drones) => drones
      ?.map(
        (d) => [
          d.id,
          d.nombre,
          d.aprobacion.name,
          d.faltanFotos,
          d.principal,
        ].join('|'),
      )
      .join(';');

  static String? _firmaAptitud(AptitudCuenta? a) =>
      a == null ? null : '${a.apto}:${a.motivos.join(',')}';
}

abstract interface class EstadoCuentaRepositorio {
  Future<EstadoCuenta> cargar();
}

/// Un repositorio que además trae el detalle que `mis-datos` no da: el motivo
/// de cada documento rechazado y los drones con sus fotos. Va aparte para que
/// la primera lectura no espere: el `EstadoCuentaCubit` muestra el estado y
/// luego lo completa.
abstract interface class EstadoCuentaConDetalle
    implements EstadoCuentaRepositorio {
  /// [estado] con su detalle. Nunca lanza: lo que no se pudo leer conserva lo
  /// que ya se sabía.
  Future<EstadoCuenta> completar(EstadoCuenta estado);
}

/// Modo demo: la cuenta en espera se puede ver (usuario `demo.espera`).
class EstadoCuentaDemo implements EstadoCuentaRepositorio {
  const EstadoCuentaDemo({this.enEspera = false, this.usuarioActual});

  /// Siempre en espera, sea quien sea la sesión.
  final bool enEspera;

  /// Usuario de la sesión demo; `demo.espera` entra con la cuenta en espera.
  final String? Function()? usuarioActual;

  static const usuarioEnEspera = 'demo.espera';

  @override
  Future<EstadoCuenta> cargar() async =>
      (enEspera || usuarioActual?.call() == usuarioEnEspera)
      ? const EstadoCuenta(
          // Una cuenta aprobada que la oficina puso en espera (ADR 0066):
          // entra a su inicio y ve el aviso.
          aprobacion: EstadoAprobacion.aprobado,
          enEspera: true,
          motivoEspera: 'Faltan tus documentos de identidad.',
          documentosFaltantes: ['selfie', 'cedula_anverso', 'cedula_reverso'],
          puedePublicar: false,
          recibeSolicitudes: false,
          veSolicitudes: false,
          puedeOfertar: false,
        )
      : EstadoCuenta.sinDato;
}
