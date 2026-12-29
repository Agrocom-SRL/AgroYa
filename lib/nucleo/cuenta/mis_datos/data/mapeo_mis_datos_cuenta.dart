import '../domain/mis_datos.dart';

/// `datos` de `GET /api/cuenta/mis-datos` a los grupos de «Mis datos»:
/// identidad y contacto, iguales en las dos apps (ADR 0069). Sin sección de
/// cuenta ni rol (ADR 0056): el estado se ve en el perfil.
MisDatos mapearMisDatosCuenta(Map<dynamic, dynamic> datos) {
  String? texto(Object? v) {
    final t = v == null ? null : '$v'.trim();
    return t == null || t.isEmpty ? null : t;
  }

  Map<dynamic, dynamic>? mapa(Object? v) => v is Map ? v : null;

  final nombres = texto(datos['nombres']);
  final apellidos = texto(datos['apellidos']);
  final unido = [nombres, apellidos].nonNulls.join(' ');
  final documento = mapa(datos['documento_identidad']);
  return MisDatos(
    grupos: [
      GrupoDatosCuenta(
        titulo: TextosMisDatos.grupoIdentidad,
        datos: [
          DatoCuenta(
            etiqueta: TextosMisDatos.nombreCompleto,
            clase: ClaseDato.nombre,
            valor: unido.isEmpty ? texto(datos['nombre_completo']) : unido,
          ),
          DatoCuenta(
            etiqueta: TextosMisDatos.tipoDocumento(documento?['tipo']),
            clase: ClaseDato.documento,
            valor: texto(documento?['numero']),
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: TextosMisDatos.grupoContacto,
        datos: [
          DatoCuenta(
            etiqueta: TextosMisDatos.celular,
            clase: ClaseDato.celular,
            valor: texto(datos['telefono']),
          ),
          DatoCuenta(
            etiqueta: TextosMisDatos.correo,
            clase: ClaseDato.correo,
            valor: texto(datos['correo_respaldo']) ?? texto(datos['correo']),
          ),
        ],
      ),
    ],
  );
}
