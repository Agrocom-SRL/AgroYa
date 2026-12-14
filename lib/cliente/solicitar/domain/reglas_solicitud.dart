import 'package:decimal/decimal.dart';

/// Reglas del formulario de solicitud que se validan en el dispositivo antes
/// de enviar. El servidor las vuelve a validar: estas solo evitan un viaje de
/// red que ya se sabe que va a fallar.
abstract final class ReglasSolicitud {
  /// Días de anticipación mínima: el servicio se puede pedir desde hoy. El
  /// servidor decide el día de hoy (hora de Bolivia).
  static const anticipacionMinimaDias = 0;

  /// Anticipación máxima de la fecha deseada, en días: la que publica el
  /// contrato (`ventana_desde`, 365 días). Una solicitud se puede pedir con
  /// semanas o meses de anticipación (ADR 0023). Si el servidor valida otro
  /// tope, manda el servidor y su rechazo llega como mensaje.
  static const anticipacionMaximaDias = 365;

  /// Número de aplicaciones que se puede pedir: de 1 a 3. El contrato no
  /// tiene `numero_aplicaciones` (viaja en las observaciones); si el
  /// servidor valida otro rango, manda el servidor
  /// (`docs/gestion/brechas-api.md`).
  static const aplicacionesMinimas = 1;
  static const aplicacionesMaximas = 3;

  /// Una fecha deseada a menos de estos días muestra la sugerencia de marcar
  /// la solicitud como urgente; nunca la marca sola. Es el valor por defecto
  /// de `dias_sugerencia` del catálogo de urgencia, que el contrato todavía
  /// no publica (`docs/gestion/brechas-api.md`).
  static const diasSugerenciaUrgencia = 2;

  /// Hasta cuántos días desde hoy se ofrece la fecha límite de una urgente;
  /// valor por defecto del tope del catálogo de urgencia.
  static const topeFechaLimiteDias = 14;

  /// Superficie máxima de una sola solicitud, en hectáreas.
  static final hectareasMaximas = Decimal.fromInt(5000);

  /// Días que se suman a la fecha deseada para cerrar el periodo.
  static const diasDeVentana = 3;

  /// El periodo `(desde, hasta)` que viaja al servidor para una [fecha]
  /// deseada: tres días después, sin pasar de la [fechaLimite] de una urgente.
  /// Es la misma regla al publicar y al editar.
  static ({DateTime desde, DateTime hasta}) ventanaPara(
    DateTime fecha, {
    DateTime? fechaLimite,
  }) {
    final desde = _dia(fecha);
    final hasta = DateTime(desde.year, desde.month, desde.day + diasDeVentana);
    final limite = fechaLimite;
    return (
      desde: desde,
      hasta: limite != null && limite.isBefore(hasta) && !limite.isBefore(desde)
          ? limite
          : hasta,
    );
  }

  static DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);

  static int _diasHasta(DateTime fecha, DateTime ahora) =>
      // Entre fechas sin hora; se redondea porque un cambio de horario de
      // verano deja 23 o 25 horas entre dos medianoches.
      (_dia(fecha).difference(_dia(ahora)).inHours / 24).round();

  /// Fechas que se pueden elegir, de la más próxima (hoy) a la más
  /// lejana (la anticipación máxima).
  static List<DateTime> fechasDisponibles(DateTime ahora) => [
    for (var i = anticipacionMinimaDias; i <= anticipacionMaximaDias; i++)
      DateTime(ahora.year, ahora.month, ahora.day + i),
  ];

  /// Mensaje si [fecha] no se puede pedir; `null` si es válida.
  static String? errorDeFecha(DateTime fecha, DateTime ahora) {
    final dias = _diasHasta(fecha, ahora);
    if (dias < anticipacionMinimaDias) {
      return 'Elige una fecha a partir de hoy.';
    }
    if (dias > anticipacionMaximaDias) {
      return 'Elige una fecha dentro de los próximos $anticipacionMaximaDias '
          'días.';
    }
    return null;
  }

  /// Si conviene sugerir «¿Es urgente?» para [fecha]. Solo decide si se
  /// muestra la sugerencia: la urgencia la declara el cliente (ADR 0023).
  static bool sugerirUrgente(DateTime fecha, DateTime ahora) =>
      _diasHasta(fecha, ahora) < diasSugerenciaUrgencia;

  /// Fechas límite que se pueden elegir: de hoy hasta el tope.
  static List<DateTime> fechasLimiteDisponibles(DateTime ahora) => [
    for (var i = 0; i <= topeFechaLimiteDias; i++)
      DateTime(ahora.year, ahora.month, ahora.day + i),
  ];

  /// Qué falla de la fecha límite de una urgente; `null` si sirve. Ayuda a
  /// no enviar algo que el servidor va a rechazar; el servidor decide.
  static ErrorFechaLimite? errorDeFechaLimite(
    DateTime? limite,
    DateTime ahora, {
    DateTime? fechaDeseada,
  }) {
    if (limite == null) return ErrorFechaLimite.requerida;
    final dias = _diasHasta(limite, ahora);
    if (dias < 0) return ErrorFechaLimite.pasada;
    if (dias > topeFechaLimiteDias) return ErrorFechaLimite.fueraDeRango;
    if (fechaDeseada != null && _dia(limite).isBefore(_dia(fechaDeseada))) {
      return ErrorFechaLimite.anteriorAFechaDeseada;
    }
    return null;
  }

  /// Interpreta lo que el cliente escribió como hectáreas («85,5» o «85.5»).
  /// Devuelve `null` si no es un número. Nunca pasa por `double`.
  static Decimal? parsearHectareas(String texto) {
    final limpio = texto.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(limpio)) return null;
    return Decimal.tryParse(limpio);
  }

  /// Qué falla del texto de hectáreas; `null` si es válido.
  static ErrorHectareas? errorDeHectareas(String texto) {
    if (texto.trim().isEmpty) {
      return ErrorHectareas.vacio;
    }
    final valor = parsearHectareas(texto);
    if (valor == null) return ErrorHectareas.noEsNumero;
    if (valor <= Decimal.zero) return ErrorHectareas.noPositivo;
    if (valor.scale > 2) return ErrorHectareas.decimales;
    if (valor > hectareasMaximas) return ErrorHectareas.sobreMaximo;
    return null;
  }

  /// Precio por hectárea con el que arranca el formulario (Bs 100); el
  /// cliente lo ajusta. Es solo un punto de partida: no lo valida ni lo
  /// envía por sí mismo.
  static final Decimal precioInicialPorHectarea = Decimal.fromInt(100);

  /// Interpreta lo que el cliente escribió como precio por hectárea («120»
  /// o «118,50»). Nunca pasa por `double`.
  static Decimal? parsearPrecio(String texto) => parsearHectareas(texto);

  /// Qué falla del precio por hectárea; `null` si es válido. El
  /// servidor vuelve a validar el máximo de sanidad.
  static ErrorPrecio? errorDePrecio(String texto) {
    if (texto.trim().isEmpty) {
      return ErrorPrecio.vacio;
    }
    final valor = parsearPrecio(texto);
    if (valor == null) return ErrorPrecio.noEsNumero;
    if (valor <= Decimal.zero) return ErrorPrecio.noPositivo;
    if (valor.scale > 2) return ErrorPrecio.decimales;
    return null;
  }
}

/// Por qué no sirve el texto de hectáreas. La pantalla lo traduce a texto.
enum ErrorHectareas {
  vacio,
  noEsNumero,
  noPositivo,
  decimales,
  sobreMaximo,

  /// Pide más hectáreas de las que tiene el lote guardado.
  sobreLote,
}

/// Por qué no sirve el precio por hectárea. La pantalla lo traduce a texto.
enum ErrorPrecio { vacio, noEsNumero, noPositivo, decimales }

/// Por qué no sirve la fecha límite de una urgente. La pantalla lo traduce.
enum ErrorFechaLimite { requerida, pasada, fueraDeRango, anteriorAFechaDeseada }
