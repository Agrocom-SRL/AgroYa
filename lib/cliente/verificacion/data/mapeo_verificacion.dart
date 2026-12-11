import '../../../nucleo/documentos/mapeo_versiones.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/verificacion.dart';

/// Lee la respuesta de `GET /api/verificacion` y de los dos `PUT`:
/// `{"verificacion": {...}}`. Un valor de enumeración que la app no conoce
/// cae al más prudente (sin acciones), nunca a «aprobado».
VerificacionIdentidad verificacionDesdeJson(Map<String, dynamic> cuerpo) {
  final v = cuerpo['verificacion'];
  if (v is! Map) {
    throw const OperacionRechazada(
      'No pudimos leer tu verificación. Vuelve a intentarlo en un momento.',
    );
  }
  final faltantes = <TipoFotoVerificacion>[];
  if (v['documentos_faltantes'] is List) {
    for (final t in v['documentos_faltantes'] as List) {
      final tipo = TipoFotoVerificacion.desdeCodigo(t);
      if (tipo != null) faltantes.add(tipo);
    }
  }
  final fotos = <FotoVerificacion>[];
  if (v['documentos'] is List) {
    for (final d in v['documentos'] as List) {
      if (d is! Map) continue;
      final tipo = TipoFotoVerificacion.desdeCodigo(d['tipo']);
      final id = d['id'];
      if (tipo == null || id is! num) continue;
      fotos.add(
        FotoVerificacion(
          id: id.toInt(),
          tipo: tipo,
          estado: _estadoFoto(d['estado']),
          motivoRechazo: _texto(d['motivo_rechazo']),
          subidoEn: DateTime.tryParse('${d['subido_en']}'),
        ),
      );
    }
  }
  final requisitos = <RequisitoVerificacion>[];
  if (v['requisitos'] is List) {
    for (final r in v['requisitos'] as List) {
      if (r is! Map) continue;
      final tipo = TipoFotoVerificacion.desdeCodigo(r['tipo']);
      if (tipo == null) continue;
      requisitos.add(
        RequisitoVerificacion(
          tipo: tipo,
          puedeSubir: r['puede_subir'] == true,
          vigente: versionDocumentoDesdeJson(r['vigente']),
          reemplazoPendiente: versionDocumentoDesdeJson(
            r['reemplazo_pendiente'],
          ),
          reemplazoRechazado: versionDocumentoDesdeJson(
            r['reemplazo_rechazado'],
          ),
          versionActual: versionDocumentoDesdeJson(r['version_actual']),
        ),
      );
    }
  }
  return VerificacionIdentidad(
    estado: _estado(v['estado']),
    siguientePaso: _paso(v['siguiente_paso']),
    motivoRechazo: _texto(v['motivo_rechazo']),
    documentosFaltantes: faltantes,
    verificadaPorOficina: v['verificada_por_oficina'] == true,
    fotos: fotos,
    requisitos: requisitos,
  );
}

String? _texto(Object? valor) {
  if (valor is! String) return null;
  final t = valor.trim();
  return t.isEmpty ? null : t;
}

EstadoVerificacion _estado(Object? valor) => switch (valor) {
  'aprobado' => EstadoVerificacion.aprobado,
  'suspendido' => EstadoVerificacion.suspendido,
  'rechazado' => EstadoVerificacion.rechazado,
  'baja' => EstadoVerificacion.baja,
  _ => EstadoVerificacion.pendiente,
};

SiguientePasoVerificacion _paso(Object? valor) => switch (valor) {
  'listo' => SiguientePasoVerificacion.listo,
  'inicio' => SiguientePasoVerificacion.inicio,
  'subir_documentos' => SiguientePasoVerificacion.subirDocumentos,
  'corregir' => SiguientePasoVerificacion.corregir,
  'suspendido' => SiguientePasoVerificacion.suspendido,
  'baja' => SiguientePasoVerificacion.baja,
  _ => SiguientePasoVerificacion.enRevision,
};

EstadoFotoVerificacion _estadoFoto(Object? valor) => switch (valor) {
  'aprobado' => EstadoFotoVerificacion.aprobado,
  'rechazado' => EstadoFotoVerificacion.rechazado,
  'vencido' => EstadoFotoVerificacion.vencido,
  _ => EstadoFotoVerificacion.enRevision,
};
