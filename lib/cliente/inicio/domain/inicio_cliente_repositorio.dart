import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import '../../cultivos/domain/grupo_cultivo.dart';
import '../../solicitudes/domain/solicitud.dart';

enum TonoAvisoInicio { info, alerta }

/// Parte del día para el saludo («Buenos días», «Buenas tardes», «Buenas
/// noches»), según la hora local del dispositivo.
enum FranjaDelDia {
  manana,
  tarde,
  noche;

  static FranjaDelDia de(DateTime momento) => switch (momento.hour) {
    >= 5 && < 12 => manana,
    >= 12 && < 19 => tarde,
    _ => noche,
  };
}

/// Aviso breve del inicio: algo que al cliente le conviene saber hoy.
class AvisoInicio {
  const AvisoInicio({
    required this.id,
    required this.titulo,
    required this.detalle,
    this.tono = TonoAvisoInicio.info,
  });

  final String id;
  final String titulo;
  final String detalle;
  final TonoAvisoInicio tono;
}

/// Lo que muestra el inicio del cliente, ya resuelto: la pantalla no filtra,
/// no ordena ni calcula.
class ResumenInicio {
  const ResumenInicio({
    required this.nombre,
    this.empresa,
    this.fotoUrl,
    this.solicitudActiva,
    this.enEjecucion,
    this.otrosActivos = 0,
    this.porCalificar = const [],
    this.recientes = const [],
    this.avisos = const [],
    this.notificacionesSinLeer = 0,
    this.estadoCuenta = EstadoCuentaCliente.aprobado,
    this.propiedades = 0,
    this.hectareasTotales,
    this.campos = const [],
    this.misCampos = const [],
    this.franja = FranjaDelDia.manana,
  });

  /// Primer nombre del cliente, para el saludo.
  final String nombre;
  final String? empresa;

  /// Foto de perfil (URL o `assets/…`); sin ella, el avatar muestra las
  /// iniciales.
  final String? fotoUrl;

  /// La solicitud activa más relevante: la que tiene ofertas esperando, la
  /// que está en ejecución o, si no hay, la activa más reciente.
  final Solicitud? solicitudActiva;

  /// La primera solicitud en ejecución, si hay: es la que destaca la tarjeta
  /// con foto del inicio (avance, hectáreas, seguimiento).
  final Solicitud? enEjecucion;

  /// Cuántas solicitudes activas hay además de [solicitudActiva].
  final int otrosActivos;

  /// Finalizadas que el cliente todavía no calificó.
  final List<Solicitud> porCalificar;

  /// Últimas solicitudes terminadas (finalizadas o calificadas), de la más
  /// reciente a la más antigua, hasta `ReglasInicioCliente.maximoRecientes`.
  final List<Solicitud> recientes;

  final List<AvisoInicio> avisos;

  /// Notificaciones sin leer de la cuenta (contador de la campana).
  final int notificacionesSinLeer;

  /// Estado de aprobación que informa el servidor.
  final EstadoCuentaCliente estadoCuenta;

  /// Propiedades registradas y su superficie total; [hectareasTotales] es
  /// nulo si no se pudieron leer.
  final int propiedades;
  final Decimal? hectareasTotales;

  /// Superficie por cultivo, de mayor a menor.
  final List<GrupoCultivo> campos;

  /// Las propiedades del carrusel «Mis campos», primero las de actividad
  /// más reciente (ver `ReglasInicioCliente.ordenarPorActividad`).
  final List<Lote> misCampos;

  /// Para el saludo.
  final FranjaDelDia franja;

  /// La solicitud que destaca la tarjeta con foto.
  Solicitud? get destacada => enEjecucion ?? solicitudActiva;

  /// Cuántas solicitudes siguen activas.
  int get activas => (solicitudActiva == null ? 0 : 1) + otrosActivos;

  ResumenInicio sinAviso(String id) => ResumenInicio(
    nombre: nombre,
    empresa: empresa,
    fotoUrl: fotoUrl,
    solicitudActiva: solicitudActiva,
    enEjecucion: enEjecucion,
    otrosActivos: otrosActivos,
    porCalificar: porCalificar,
    recientes: recientes,
    avisos: [
      for (final a in avisos)
        if (a.id != id) a,
    ],
    notificacionesSinLeer: notificacionesSinLeer,
    estadoCuenta: estadoCuenta,
    propiedades: propiedades,
    hectareasTotales: hectareasTotales,
    campos: campos,
    misCampos: misCampos,
    franja: franja,
  );
}

/// La red no respondió al cargar el inicio.
class InicioSinConexion implements Exception {
  const InicioSinConexion();
}

/// Resumen del inicio del cliente. Online-first (ADR 0009): el repositorio
/// de red lee de la API con caché de lectura.
abstract interface class InicioClienteRepositorio {
  /// Emite el resumen y vuelve a emitir cuando algo cambia (solicitud
  /// nueva, avance del servicio, calificación). Un error de red llega como
  /// [InicioSinConexion].
  Stream<ResumenInicio> observar();
}
