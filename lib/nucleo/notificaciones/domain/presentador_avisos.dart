import 'dart:async';

import '../../../l10n/app_localizations_es.dart';
import '../notificador_local.dart';
import 'textos_canal.dart';
import '../remotas/notificaciones_remotas.dart';
import 'aviso.dart';
import 'canal_aviso.dart';
import 'canales_del_aviso.dart';
import 'categoria_aviso.dart';
import 'preferencias_canales.dart';

/// Los avisos que ya se presentaron como notificación, para no repetirlos.
abstract interface class AvisosPresentadosStore {
  /// `null` si nunca se guardó nada (primer uso).
  Future<Set<int>?> leer();

  Future<void> guardar(Set<int> ids);
}

class AvisosPresentadosMemoria implements AvisosPresentadosStore {
  Set<int>? _ids;

  @override
  Future<Set<int>?> leer() async => _ids;

  @override
  Future<void> guardar(Set<int> ids) async => _ids = {...ids};
}

/// Convierte los avisos del servidor en notificaciones del sistema, con la
/// lógica de presentación completa aunque Firebase esté apagado: sale de la
/// bandeja (`GET /api/notificaciones`) y de [NotificacionesRemotas] cuando
/// haya un proveedor de push. Respeta el canal, el silencio y el horario de
/// cada canal en este teléfono.
///
/// No calcula a quién avisar ni qué solicitudes encajan: eso lo decide el
/// servidor (ADR 0023). La primera vez solo registra lo que ya hay, para no
/// avisar de golpe de todo el historial.
class PresentadorAvisos {
  PresentadorAvisos({
    required NotificadorLocal notificador,
    required PreferenciasCanalesStore preferencias,
    required AvisosPresentadosStore presentados,
    CanalesDelAvisoStore? canalesDelAviso,
    this.maximoPorRevision = 3,
    this.categoriasConSonidoPropio = const {CategoriaAviso.mensajes},
    this.categoriasDeOtroPresentador = const {},
  }) : _notificador = notificador,
       _preferencias = preferencias,
       _presentados = presentados,
       _canalesDelAviso = canalesDelAviso;

  final NotificadorLocal _notificador;
  final PreferenciasCanalesStore _preferencias;
  final AvisosPresentadosStore _presentados;

  /// La copia local de los canales de la cuenta: con el sonido apagado la
  /// notificación sale muda (en Android, `setSilent` también calla la
  /// vibración). La alarma de nueva solicitud no se calla nunca (ADR 0068
  /// de `agroya-web`). Sin ella, suena como dice el canal.
  final CanalesDelAvisoStore? _canalesDelAviso;

  /// Los canales de la cuenta; sin copia legible, los dos encendidos.
  Future<CanalesDelAviso> _canales() async {
    try {
      return (await _canalesDelAviso?.leer()) ?? const CanalesDelAviso();
    } on Object {
      return const CanalesDelAviso();
    }
  }

  /// Más avisos que esto en una revisión se agrupan en una sola notificación.
  final int maximoPorRevision;

  /// Categorías cuyo sonido ya lo da la app con ella al frente (el chat suena
  /// por el bus, `SonidoDeMensajes`): su notificación sale muda.
  final Set<CategoriaAviso> categoriasConSonidoPropio;

  /// Categorías que presenta otro componente con más información (la alarma
  /// de nueva solicitud del operador): aquí se dan por presentadas sin
  /// mostrar nada, para no duplicar la notificación ni el sonido.
  final Set<CategoriaAviso> categoriasDeOtroPresentador;

  static const _tope = 200;
  static const _idResumen = 7100;

  /// Presenta los avisos no leídos que todavía no se mostraron. Devuelve
  /// cuántos presentó.
  Future<int> presentar(Bandeja bandeja) async =>
      (await presentarNuevos(bandeja)).length;

  /// Como [presentar], pero devuelve los avisos nuevos que presentó para que
  /// la app decida si además los destaca dentro de la pantalla. Un aviso que
  /// [omitir] acepta se da por presentado sin mostrarse ni devolverse (por
  /// ejemplo, el mensaje de un chat que ya está abierto). Lo ya presentado
  /// no se repite, venga de la campana o del revisor en primer plano.
  Future<List<Aviso>> presentarNuevos(
    Bandeja bandeja, {
    bool Function(Aviso aviso)? omitir,
  }) async {
    final anteriores = await _presentados.leer();
    final actuales = {for (final a in bandeja.avisos) a.id};
    final guardados = {...?anteriores, ...actuales};
    await _presentados.guardar(_recortar(guardados));
    if (anteriores == null) return const [];

    final prefs = await _preferencias.leer();
    final nuevos = [
      for (final a in bandeja.avisos)
        if (!a.leida &&
            !anteriores.contains(a.id) &&
            prefs.permite(a.canal) &&
            !categoriasDeOtroPresentador.contains(a.categoria) &&
            !(omitir?.call(a) ?? false))
          a,
    ];
    if (nuevos.isEmpty) return const [];
    final canales = await _canales();
    final muda = !canales.sonido;
    final textos = AppLocalizationsEs();
    if (nuevos.length > maximoPorRevision) {
      await _notificador.mostrar(
        id: _idResumen,
        titulo: textos.avisosTitulo,
        cuerpo: textos.avisosVariosNuevos(nuevos.length),
        canal: CanalAviso.cuenta,
        silencioso: muda,
        vibrar: canales.vibracion,
      );
      return nuevos;
    }
    for (final a in nuevos) {
      await _notificador.mostrar(
        id: a.id,
        titulo: a.esRepublicada
            ? textos.avisoSolicitudRepublicadaTitulo
            : a.categoria.nombre(textos),
        cuerpo: a.esRepublicada
            ? textos.avisoSolicitudRepublicadaTexto
            : a.esOperadorNoDisponible
            ? textos.clienteOperadorNoDisponible
            : a.titulo,
        canal: a.canal,
        categoria: a.categoria,
        silencioso:
            (muda && !a.categoria.alarma) ||
            categoriasConSonidoPropio.contains(a.categoria),
        vibrar: canales.vibracion || a.categoria.alarma,
        carga: a.destino.carga,
      );
    }
    return nuevos;
  }

  /// Presenta un aviso que llegó por push con la app abierta.
  Future<void> presentarRemoto(
    AvisoRemoto aviso, {
    CanalAviso? canal,
    CategoriaAviso? categoria,
  }) async {
    final c = canal ?? CanalAviso.cuenta;
    final prefs = await _preferencias.leer();
    if (!prefs.permite(c)) return;
    final canales = await _canales();
    final alarma = categoria?.alarma ?? false;
    await _notificador.mostrar(
      id: aviso.hashCode & 0x7fffffff,
      titulo: aviso.titulo,
      cuerpo: aviso.cuerpo,
      canal: c,
      categoria: categoria,
      silencioso:
          (!canales.sonido && !alarma) ||
          (categoria != null && categoriasConSonidoPropio.contains(categoria)),
      vibrar: canales.vibracion || alarma,
      carga: aviso.solicitudId == null
          ? null
          : 'solicitud:${aviso.solicitudId}',
    );
  }

  /// Escucha los avisos del puerto de push. Con el puerto nulo, el flujo está
  /// vacío y no hace nada.
  StreamSubscription<AvisoRemoto> escuchar(NotificacionesRemotas remotas) =>
      remotas.avisos.listen((a) => unawaited(presentarRemoto(a)));

  Set<int> _recortar(Set<int> ids) {
    if (ids.length <= _tope) return ids;
    final ordenados = ids.toList()..sort();
    return ordenados.skip(ids.length - _tope).toSet();
  }
}
