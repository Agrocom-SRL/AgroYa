import 'dart:typed_data';

import '../domain/verificacion.dart';
import '../domain/verificacion_repositorio.dart';

/// En memoria, para el modo demo y las pruebas. No decide nada real: cada
/// foto subida queda «en revisión» y, con las dos, el paso pasa a revisión.
class VerificacionDemo implements VerificacionRepositorio {
  VerificacionDemo({VerificacionIdentidad? inicial, this.latencia})
    : _actual = inicial ?? _sinFotos;

  final Duration? latencia;
  VerificacionIdentidad _actual;
  int _siguienteId = 100;

  /// La de la cuenta demo ya aprobada, con sus fotos revisadas.
  static const aprobada = VerificacionIdentidad(
    estado: EstadoVerificacion.aprobado,
    siguientePaso: SiguientePasoVerificacion.listo,
    fotos: [
      FotoVerificacion(
        id: 1,
        tipo: TipoFotoVerificacion.selfie,
        estado: EstadoFotoVerificacion.aprobado,
      ),
      FotoVerificacion(
        id: 2,
        tipo: TipoFotoVerificacion.cedulaAnverso,
        estado: EstadoFotoVerificacion.aprobado,
      ),
      FotoVerificacion(
        id: 3,
        tipo: TipoFotoVerificacion.cedulaReverso,
        estado: EstadoFotoVerificacion.aprobado,
      ),
    ],
  );

  static const _sinFotos = VerificacionIdentidad(
    estado: EstadoVerificacion.pendiente,
    siguientePaso: SiguientePasoVerificacion.subirDocumentos,
    documentosFaltantes: [
      TipoFotoVerificacion.selfie,
      TipoFotoVerificacion.cedulaAnverso,
      TipoFotoVerificacion.cedulaReverso,
    ],
  );

  @override
  Future<Uint8List?> vistaPrevia(String url) async => null;

  Future<void> _espera() async {
    final l = latencia;
    if (l != null) await Future<void>.delayed(l);
  }

  @override
  Future<VerificacionIdentidad> ver() async {
    await _espera();
    return _actual;
  }

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion captura) =>
      _subir(TipoFotoVerificacion.selfie);

  @override
  Future<VerificacionIdentidad> subirDocumento(CapturaVerificacion captura) =>
      _subir(captura.tipo);

  Future<VerificacionIdentidad> _subir(TipoFotoVerificacion tipo) async {
    await _espera();
    final faltantes = [
      for (final t in _actual.documentosFaltantes)
        if (t != tipo) t,
    ];
    _actual = VerificacionIdentidad(
      estado: _actual.estado,
      siguientePaso: faltantes.isEmpty
          ? SiguientePasoVerificacion.enRevision
          : _actual.siguientePaso,
      motivoRechazo: _actual.motivoRechazo,
      documentosFaltantes: faltantes,
      verificadaPorOficina: _actual.verificadaPorOficina,
      fotos: [
        FotoVerificacion(
          id: _siguienteId++,
          tipo: tipo,
          estado: EstadoFotoVerificacion.enRevision,
        ),
        for (final f in _actual.fotos)
          if (f.tipo != tipo) f,
      ],
    );
    return _actual;
  }

  @override
  Future<VerificacionIdentidad> anular(int versionId) async {
    await _espera();
    return _actual;
  }
}
