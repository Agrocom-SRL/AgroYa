import '../../../nucleo/marketplace/precio/justificacion_precio.dart';

import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../contactos/domain/contacto.dart';
import '../../../nucleo/marketplace/ui/formato_marketplace.dart';
import '../../../nucleo/ui/componentes/fecha_en_cuadros.dart';
import '../../contactos/domain/contactos_repositorio.dart';
import '../../cuenta/domain/cuenta_repositorio.dart' show EstadoCuentaCliente;
import '../domain/reglas_solicitud.dart';
import '../domain/solicitud_repositorio.dart';
import 'solicitar_estado.dart';

/// Texto editable de una superficie: «85,5», «120».
String _textoHectareas(Decimal valor) {
  final entera = valor.toStringAsFixed(1).endsWith('.0');
  return FormatoMarketplace.numero(
    valor,
    decimales: entera ? 0 : 1,
  ).replaceAll('.', '');
}

/// Formulario de solicitud del flavor cliente. Online-first: no hay outbox;
/// si el envío falla, el estado conserva todo lo escrito y el reintento usa
/// la misma clave de idempotencia, de modo que un doble toque o un reintento
/// nunca crean dos solicitudes (ADR 0009).
///
/// [estadoCuenta] es lo que la app ya sabe de la aprobación al abrir el
/// flujo; con la cuenta sin aprobar, «Publicar solicitud» queda bloqueado.
/// Quien decide es el servidor (`403 cuenta_no_aprobada`).
class SolicitarCubit extends Cubit<SolicitarEstado> {
  SolicitarCubit(
    this._repositorio, {
    ContactosRepositorio? contactos,
    DateTime Function()? reloj,
    String? claveIdempotencia,
    EstadoCuentaCliente estadoCuenta = EstadoCuentaCliente.aprobado,
  }) : _contactos = contactos,
       _reloj = reloj ?? DateTime.now,
       super(
         SolicitarEstado(
           claveIdempotencia: claveIdempotencia ?? const Uuid().v4(),
           estadoCuenta: estadoCuenta,
           precioTexto: ReglasSolicitud.precioInicialPorHectarea.toString(),
         ),
       );

  final SolicitudRepositorio _repositorio;
  final ContactosRepositorio? _contactos;
  final DateTime Function() _reloj;

  /// El día de hoy en Bolivia, no el de la zona del teléfono: es el que usa
  /// el servidor para aceptar una fecha.
  DateTime _hoy() => DiaBolivia.de(_reloj());

  Future<void> cargar() async {
    emit(state.copiarCon(carga: CargaSolicitud.cargando));
    try {
      final lotes = await _repositorio.lotesDelCliente();
      final productos = await _repositorio.productosSugeridos();
      final cultivos = await _repositorio.cultivosSugeridos();
      // Los contactos son un extra de la empresa: si no cargan, se publica
      // con el principal que el servidor elige por defecto.
      var contactos = state.contactos;
      try {
        contactos = await _contactos?.listar() ?? const [];
      } on Object {
        contactos = const [];
      }
      if (isClosed) return;
      final hoy = _hoy();
      emit(
        state.copiarCon(
          contactos: contactos,
          contactoId: state.contactoId ?? _principal(contactos),
          carga: CargaSolicitud.lista,
          lotes: lotes,
          catalogoProductos: productos,
          cultivos: cultivos,
          fechas: ReglasSolicitud.fechasDisponibles(hoy),
          fechasLimite: ReglasSolicitud.fechasLimiteDisponibles(hoy),
          // La fecha deseada abre en hoy; el cliente la cambia si quiere.
          fecha: state.fecha ?? hoy,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copiarCon(carga: CargaSolicitud.error));
    }
  }

  static int? _principal(List<ContactoCliente> lista) {
    for (final c in lista) {
      if (c.esPrincipal) return c.id;
    }
    return lista.isEmpty ? null : lista.first.id;
  }

  /// Vuelve al formulario tras un envío fallido, con todo lo escrito.
  void descartarFallo() =>
      emit(state.copiarCon(falloEnvio: null, mensajeRechazo: null));

  /// La propiedad elegida se corrigió (se le completó la ubicación): queda
  /// elegida con sus datos nuevos, sin tocar lo demás que escribió el
  /// cliente, y se vuelve al formulario para publicar.
  void propiedadCorregida(Lote lote) => emit(
    state.copiarCon(
      loteGuardado: lote,
      lotes: [for (final l in state.lotes) l.id == lote.id ? lote : l],
      falloEnvio: null,
      mensajeRechazo: null,
    ),
  );

  void elegirContacto(int id) => emit(state.copiarCon(contactoId: id));

  // ── Paso 1: lote ─────────────────────────────────────────────────────

  /// Elige una propiedad guardada. El cultivo y los obstáculos se piden en la
  /// solicitud; los que declaró una propiedad antigua solo se sugieren.
  /// Volver a tocar la misma no pisa lo que ya eligió el cliente.
  void elegirLote(Lote lote) {
    final misma =
        state.modoLote == ModoLote.guardado &&
        state.loteGuardado?.id == lote.id;
    final sugerido = lote.cultivo.trim();
    _emitirGeometria(
      state.copiarCon(
        modoLote: ModoLote.guardado,
        loteGuardado: lote,
        cultivo: misma ? state.cultivo : (sugerido.isEmpty ? null : sugerido),
        tipoTerreno: misma
            ? state.tipoTerreno
            : TipoTerreno.deCodigo(lote.limpieza),
      ),
    );
  }

  /// Usa la propiedad que el cliente acaba de agregar en su página: queda
  /// elegida y trae sus hectáreas y sus accesos.
  void usarPropiedadNueva(PropiedadNueva p) {
    _emitirGeometria(
      state.copiarCon(
        modoLote: ModoLote.nueva,
        loteNuevo: p.lote,
        cultivo: null,
        tipoTerreno: null,
        accesos: p.accesos ?? '',
      ),
    );
  }

  /// Cuando cambia el terreno, las hectáreas propuestas vuelven a salir del
  /// terreno guardado: una edición manual solo vale para el terreno sobre el
  /// que se hizo.
  void _emitirGeometria(SolicitarEstado nuevo) {
    final calculadas = nuevo.hectareasCalculadas;
    emit(
      nuevo.copiarCon(
        hectareasTexto: calculadas == null ? '' : _textoHectareas(calculadas),
      ),
    );
  }

  // ── Paso 2: aplicación ───────────────────────────────────────────────

  void cambiarHectareas(String texto) =>
      emit(state.copiarCon(hectareasTexto: texto));

  void elegirCultivo(String cultivo) => emit(state.copiarCon(cultivo: cultivo));

  /// Marca o desmarca un producto: se pueden aplicar varios.
  void alternarProducto(String producto) {
    final actuales = [...state.productosElegidos];
    if (!actuales.remove(producto)) actuales.add(producto);
    emit(state.copiarCon(productosElegidos: actuales));
  }

  /// Elige la presentación (líquido o sólido). Los productos marcados que
  /// no existen en la nueva presentación se desmarcan; los que están en las
  /// dos (fertilizante) se conservan.
  void elegirTipoProducto(TipoProducto tipo) {
    final validos = state.catalogoProductos[tipo] ?? const <String>[];
    emit(
      state.copiarCon(
        tipoProducto: tipo,
        productosElegidos: [
          for (final p in state.productosElegidos)
            if (validos.contains(p)) p,
        ],
      ),
    );
  }

  void cambiarAplicaciones(int cantidad) => emit(
    state.copiarCon(
      aplicaciones: cantidad.clamp(
        ReglasSolicitud.aplicacionesMinimas,
        ReglasSolicitud.aplicacionesMaximas,
      ),
    ),
  );

  void elegirTipoTerreno(TipoTerreno tipo) =>
      emit(state.copiarCon(tipoTerreno: tipo));

  // ── Paso 3: cuándo y accesos ─────────────────────────────────────────

  void elegirFecha(DateTime fecha) {
    final error = ReglasSolicitud.errorDeFecha(fecha, _hoy());
    if (error != null) {
      emit(state.copiarCon(errorFecha: error));
      return;
    }
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    // Una fecha límite anterior a la nueva fecha deseada ya no sirve; una a
    // medias se lleva al rango nuevo.
    final limite = state.fechaLimite;
    final limiteVencido = limite != null && limite.isBefore(dia);
    final nuevo = limiteVencido
        ? state.copiarCon(
            fecha: dia,
            errorFecha: null,
            fechaLimite: null,
            errorFechaLimite: null,
          )
        : state.copiarCon(fecha: dia, errorFecha: null);
    final desde = nuevo.primerDiaLimite;
    final hasta = nuevo.ultimoDiaLimite;
    final cuadrosLimite = nuevo.cuadrosLimite;
    emit(
      cuadrosLimite.fecha == null &&
              desde != null &&
              hasta != null &&
              !desde.isAfter(hasta)
          ? nuevo.copiarCon(
              cuadrosLimite: cuadrosLimite.ajustadaA(desde, hasta),
            )
          : nuevo,
    );
  }

  /// Un cambio en los cuadros «Año | Mes | Día» de la fecha deseada: completa
  /// se elige como cualquier fecha; a medias solo se guarda (el estado de lo
  /// que se está armando vive aquí, no en el widget).
  void cambiarCuadrosFecha(FechaEnCuadros cuadros) {
    final fecha = cuadros.fecha;
    if (fecha != null) return elegirFecha(fecha);
    emit(state.copiarCon(cuadrosFecha: cuadros, errorFecha: null));
  }

  /// Mostrar «¿Es urgente?» bajo la fecha deseada. Solo sugiere: la urgencia
  /// la declara el cliente con el interruptor (ADR 0023).
  bool get sugerirUrgente =>
      !state.urgente &&
      state.fecha != null &&
      ReglasSolicitud.sugerirUrgente(state.fecha!, _hoy());

  /// El interruptor «Es urgente». Apagarlo conserva la fecha límite y el
  /// motivo por si se vuelve a encender, pero no se envían.
  void cambiarUrgente(bool urgente) => emit(state.copiarCon(urgente: urgente));

  void elegirFechaLimite(DateTime limite) {
    final dia = DateTime(limite.year, limite.month, limite.day);
    emit(
      state.copiarCon(
        fechaLimite: dia,
        errorFechaLimite: ReglasSolicitud.errorDeFechaLimite(
          dia,
          _hoy(),
          fechaDeseada: state.fecha,
        ),
      ),
    );
  }

  /// Un cambio en los cuadros de la fecha límite (completa o a medias).
  void cambiarCuadrosLimite(FechaEnCuadros cuadros) {
    final limite = cuadros.fecha;
    if (limite != null) return elegirFechaLimite(limite);
    emit(state.copiarCon(cuadrosLimite: cuadros, errorFechaLimite: null));
  }

  /// Elige la disposición de los lotes; tocar la elegida la quita (es
  /// opcional).
  void elegirDisposicionLotes(DisposicionLotes disposicion) => emit(
    state.copiarCon(
      disposicionLotes: state.disposicionLotes == disposicion
          ? null
          : disposicion,
    ),
  );

  /// Elige el motivo de la urgencia; tocar el elegido lo quita (es opcional).
  void elegirMotivoUrgencia(MotivoUrgencia motivo) => emit(
    state.copiarCon(
      motivoUrgencia: state.motivoUrgencia == motivo ? null : motivo,
    ),
  );

  void cambiarAccesos(String texto) => emit(state.copiarCon(accesos: texto));

  void cambiarObservaciones(String texto) =>
      emit(state.copiarCon(observaciones: texto));

  // ── Navegación entre pasos ───────────────────────────────────────────

  /// Acción principal de la pantalla: siguiente paso o, en el último,
  /// publicar.
  Future<void> avanzar() async {
    if (!state.puedeAvanzar) return;
    switch (state.paso) {
      case PasoSolicitud.lote:
        emit(state.copiarCon(paso: PasoSolicitud.aplicacion, avanza: true));
      case PasoSolicitud.aplicacion:
        // Si cambió el día con la pantalla abierta, la fecha que quedó atrás
        // vuelve a hoy: el cliente la ve en este paso antes de seguir.
        final hoy = _hoy();
        final fecha = state.fecha;
        emit(
          _conFechasDeHoy(state).copiarCon(
            paso: PasoSolicitud.cuando,
            avanza: true,
            fecha: fecha == null || fecha.isBefore(hoy) ? hoy : fecha,
            errorFecha: null,
          ),
        );
      case PasoSolicitud.cuando:
        if (_fechaVencida()) return;
        emit(
          state.copiarCon(
            paso: PasoSolicitud.precio,
            avanza: true,
            falloEnvio: null,
          ),
        );
      case PasoSolicitud.precio:
        await publicar();
    }
  }

  /// [estado] con los días elegibles calculados con el reloj de ahora: si
  /// la pantalla quedó abierta de un día para otro, ayer deja de ofrecerse.
  SolicitarEstado _conFechasDeHoy(SolicitarEstado estado) {
    final hoy = _hoy();
    return estado.copiarCon(
      fechas: ReglasSolicitud.fechasDisponibles(hoy),
      fechasLimite: ReglasSolicitud.fechasLimiteDisponibles(hoy),
    );
  }

  /// Si la fecha deseada elegida ya pasó (se eligió ayer y la pantalla
  /// siguió abierta), la borra, vuelve al paso «Cuándo» con el error y el
  /// calendario al día, y devuelve `true`: nunca se publica hacia atrás.
  bool _fechaVencida() {
    final fecha = state.fecha;
    if (fecha == null) return false;
    final error = ReglasSolicitud.errorDeFecha(fecha, _hoy());
    if (error == null) return false;
    emit(
      _conFechasDeHoy(state).copiarCon(
        fecha: null,
        errorFecha: error,
        fechaLimite: null,
        errorFechaLimite: null,
        paso: PasoSolicitud.cuando,
        avanza: false,
      ),
    );
    return true;
  }

  void retroceder() {
    if (state.paso == PasoSolicitud.lote || state.enviando) return;
    emit(
      state.copiarCon(
        paso: PasoSolicitud.values[state.paso.index - 1],
        avanza: false,
      ),
    );
  }

  // ── Paso 4: precio y publicación ─────────────────────────────────────

  void cambiarPrecio(String texto) => emit(state.copiarCon(precioTexto: texto));

  void cambiarJustificacion(String texto) =>
      emit(state.copiarCon(justificacion: texto));

  Future<void> publicar() async {
    final lote = state.lote;
    final hectareas = state.hectareas;
    final precio = state.precio;
    final tipoTerreno = state.tipoTerreno;
    // Un segundo toque mientras viaja el primero no hace nada; y si llegara
    // a salir, la clave de idempotencia lo deja en una sola solicitud.
    if (state.enviando || state.solicitud != null) return;
    if (state.bloqueadaPorCuenta) return;
    if (_fechaVencida()) return;
    if (state.urgente && state.fechaLimite == null) return;
    if (lote == null ||
        hectareas == null ||
        precio == null ||
        !state.tieneCultivo ||
        tipoTerreno == null ||
        state.producto == null ||
        state.fecha == null) {
      return;
    }
    emit(
      state.copiarCon(enviando: true, falloEnvio: null, mensajeRechazo: null),
    );
    try {
      final accesos = state.accesos.trim();
      final observaciones = state.observaciones.trim();
      final solicitud = await _repositorio.publicar(
        NuevaSolicitud(
          lote: lote,
          hectareas: hectareas,
          cultivo: state.cultivo!.trim(),
          producto: state.producto!,
          fechaDeseada: state.fecha!,
          precioHa: precio,
          claveIdempotencia: state.claveIdempotencia,
          accesos: accesos.isEmpty ? null : accesos,
          observaciones: observaciones.isEmpty ? null : observaciones,
          tipoTerreno: tipoTerreno,
          tipoProducto: state.tipoProducto,
          aplicaciones: state.aplicaciones,
          contactoId: state.contactos.isEmpty ? null : state.contactoId,
          justificacionPrecio: JustificacionPrecio.normalizar(
            state.justificacion,
          ),
          urgente: state.urgente,
          fechaLimite: state.urgente ? state.fechaLimite : null,
          motivoUrgencia: state.urgente ? state.motivoUrgencia : null,
          disposicionLotes: state.disposicionLotes,
        ),
      );
      if (isClosed) return;
      emit(state.copiarCon(enviando: false, solicitud: solicitud));
    } on SolicitudSinConexion {
      if (isClosed) return;
      emit(
        state.copiarCon(enviando: false, falloEnvio: FalloEnvio.sinConexion),
      );
    } on SolicitudTerrenoSinUbicacion catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          falloEnvio: FalloEnvio.terrenoSinUbicacion,
          mensajeRechazo: e.mensaje,
        ),
      );
    } on SolicitudCuentaNoAprobada catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          falloEnvio: FalloEnvio.cuentaNoAprobada,
          mensajeRechazo: e.mensaje,
          cuentaEnEspera: e.enEspera,
        ),
      );
    } on OperacionRechazada catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          falloEnvio: FalloEnvio.rechazado,
          mensajeRechazo: e.mensaje,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        state.copiarCon(enviando: false, falloEnvio: FalloEnvio.desconocido),
      );
    }
  }
}
