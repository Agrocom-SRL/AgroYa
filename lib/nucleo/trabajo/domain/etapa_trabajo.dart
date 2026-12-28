/// Cómo se nombra el trabajo acordado en las dos apps (ADR 0061). Desde que se
/// adjudica hasta que termina es «Trabajo en marcha»: la app no distingue
/// `adjudicada` de `en_ejecucion` ni mira la fecha acordada.
abstract final class EtapaTrabajo {
  static const enMarcha = 'Trabajo en marcha';
  static const terminado = 'Trabajo terminado';
  static const rescindido = 'Trabajo rescindido';

  /// El trabajo terminó (calificado o no): el chat queda como historial.
  static bool estaTerminado(String? estado) =>
      estado == 'finalizada' || estado == 'calificada';
}
