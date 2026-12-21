import '../domain/mis_datos.dart';

/// `datos` de `GET /api/cuenta/mis-datos` a los grupos de «Mis datos». Sirve
/// a las dos apps: el servidor ya trae el bloque propio (`cliente` o
/// `proveedor`). Sin sección de cuenta ni rol (ADR 0056): el estado se ve en
/// el perfil. Empresa y documento fiscal solo para una empresa; la empresa
/// de referencia opcional va aparte, en [MisDatos.empresa].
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
  final cliente = mapa(datos['cliente']);
  final proveedor = mapa(datos['proveedor']);
  // Solo una empresa con operadores tiene razón social y documento fiscal.
  final proveedorEmpresa = proveedor?['tipo'] == 'tercero';
  final edicionEmpresa = mapa(mapa(datos['edicion'])?['empresa']);
  final empresa = texto((cliente ?? proveedor)?['empresa']);

  return MisDatos(
    // Un servidor anterior no trae `edicion.empresa`: se muestra solo lo
    // declarado, sin editar.
    empresa: edicionEmpresa == null && empresa == null
        ? null
        : EmpresaMisDatos(
            valor: empresa,
            editable: edicionEmpresa?['editable'] == true,
            motivo: texto(edicionEmpresa?['motivo']),
          ),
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
      if (cliente != null)
        GrupoDatosCuenta(
          titulo: TextosMisDatos.grupoCliente,
          datos: [
            DatoCuenta(
              etiqueta: TextosMisDatos.tipo,
              clase: ClaseDato.tipo,
              valor: cliente['tipo'] == 'empresa'
                  ? TextosMisDatos.empresaTipo
                  : TextosMisDatos.personaTipo,
            ),
            if (cliente['tipo'] == 'empresa') ...[
              DatoCuenta(
                etiqueta: TextosMisDatos.empresa,
                clase: ClaseDato.empresa,
                valor: texto(cliente['razon_social']),
              ),
              DatoCuenta(
                etiqueta: TextosMisDatos.documentoFiscal,
                clase: ClaseDato.documentoFiscal,
                valor: texto(cliente['documento_fiscal']),
              ),
            ],
          ],
        ),
      if (proveedor != null)
        GrupoDatosCuenta(
          titulo: TextosMisDatos.grupoOperador,
          datos: [
            DatoCuenta(
              etiqueta: TextosMisDatos.tipoProveedor,
              clase: ClaseDato.tipo,
              valor: switch (proveedor['tipo']) {
                'propio' => TextosMisDatos.proveedorPropio,
                'independiente' => TextosMisDatos.proveedorIndependiente,
                'tercero' => TextosMisDatos.proveedorTercero,
                _ => null,
              },
            ),
            if (proveedorEmpresa) ...[
              DatoCuenta(
                etiqueta: TextosMisDatos.empresa,
                clase: ClaseDato.empresa,
                valor: texto(proveedor['razon_social']),
              ),
              DatoCuenta(
                etiqueta: TextosMisDatos.documentoFiscal,
                clase: ClaseDato.documentoFiscal,
                valor: texto(proveedor['documento_fiscal']),
              ),
            ],
          ],
        ),
    ],
  );
}
