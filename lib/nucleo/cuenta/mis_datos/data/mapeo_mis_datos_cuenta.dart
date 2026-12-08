import '../domain/mis_datos.dart';

/// `datos` de `GET /api/cuenta/mis-datos` a los grupos de «Mis datos». Sirve
/// a las dos apps: el servidor ya trae el bloque propio (`cliente` o
/// `proveedor`). Solo muestra lo que llega; el teléfono nunca se llama
/// «verificado» aunque venga `telefono_verificado`.
MisDatos mapearMisDatosCuenta(Map<dynamic, dynamic> datos) {
  String? texto(Object? v) {
    final t = v == null ? null : '$v'.trim();
    return t == null || t.isEmpty ? null : t;
  }

  Map<dynamic, dynamic>? mapa(Object? v) => v is Map ? v : null;

  final nombres = texto(datos['nombres']);
  final apellidos = texto(datos['apellidos']);
  final documento = mapa(datos['documento_identidad']);
  final aprobacion = mapa(datos['aprobacion']);
  final verificacion = mapa(datos['verificacion']);
  final cliente = mapa(datos['cliente']);
  final proveedor = mapa(datos['proveedor']);
  final motivo = texto(aprobacion?['motivo']);
  final faltantes = [
    for (final f in (verificacion?['documentos_faltantes'] as List? ?? []))
      TextosMisDatos.documentoFaltante(f),
  ];
  final registrado = fechaLarga(datos['registrado_en']);
  final aprobada = fechaLarga(aprobacion?['aprobado_en']);

  return MisDatos(
    grupos: [
      GrupoDatosCuenta(
        titulo: TextosMisDatos.grupoIdentidad,
        datos: [
          if (nombres != null || apellidos != null) ...[
            DatoCuenta(
              etiqueta: TextosMisDatos.nombres,
              valor: nombres,
              bloqueado: true,
              nota: TextosMisDatos.notaAdministrador,
            ),
            DatoCuenta(
              etiqueta: TextosMisDatos.apellidos,
              valor: apellidos,
              bloqueado: true,
              nota: TextosMisDatos.notaAdministrador,
            ),
          ] else
            DatoCuenta(
              etiqueta: TextosMisDatos.nombre,
              valor: texto(datos['nombre_completo']),
              bloqueado: true,
              nota: TextosMisDatos.notaAdministrador,
            ),
          DatoCuenta(
            etiqueta: TextosMisDatos.tipoDocumento(documento?['tipo']),
            valor: texto(documento?['numero']),
            bloqueado: true,
            nota: TextosMisDatos.notaAdministrador,
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: TextosMisDatos.grupoContacto,
        datos: [
          DatoCuenta(
            etiqueta: TextosMisDatos.telefono,
            valor: texto(datos['telefono']),
            bloqueado: true,
            nota: TextosMisDatos.notaTelefono,
          ),
          DatoCuenta(
            etiqueta: TextosMisDatos.correoRespaldo,
            valor: texto(datos['correo_respaldo']),
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: TextosMisDatos.grupoCuenta,
        datos: [
          DatoCuenta(
            etiqueta: TextosMisDatos.usuario,
            valor: texto(datos['username']),
          ),
          DatoCuenta(
            etiqueta: TextosMisDatos.estado,
            valor: TextosMisDatos.estadoCuenta(aprobacion?['estado']),
            nota: motivo == null ? null : '${TextosMisDatos.motivo}: $motivo',
          ),
          if (verificacion?['verificada_por_oficina'] == true)
            const DatoCuenta(
              etiqueta: TextosMisDatos.verificada,
              valor: TextosMisDatos.verificadaPorLaOficina,
            ),
          if (faltantes.isNotEmpty)
            DatoCuenta(
              etiqueta: TextosMisDatos.teFalta,
              valor: faltantes.join(', '),
            ),
          DatoCuenta(etiqueta: TextosMisDatos.registradaEl, valor: registrado),
          DatoCuenta(etiqueta: TextosMisDatos.aprobadaEl, valor: aprobada),
        ],
      ),
      if (cliente != null)
        GrupoDatosCuenta(
          titulo: TextosMisDatos.grupoCliente,
          datos: [
            DatoCuenta(
              etiqueta: TextosMisDatos.tipo,
              valor: cliente['tipo'] == 'empresa'
                  ? TextosMisDatos.empresaTipo
                  : TextosMisDatos.personaTipo,
            ),
            if (cliente['tipo'] == 'empresa')
              DatoCuenta(
                etiqueta: TextosMisDatos.empresa,
                valor: texto(cliente['razon_social']),
              ),
            DatoCuenta(
              etiqueta: TextosMisDatos.documentoFiscal,
              valor: texto(cliente['documento_fiscal']),
              bloqueado: true,
              nota: TextosMisDatos.notaAdministrador,
            ),
          ],
        ),
      if (proveedor != null)
        GrupoDatosCuenta(
          titulo: TextosMisDatos.grupoOperador,
          datos: [
            DatoCuenta(
              etiqueta: TextosMisDatos.rol,
              valor: switch (proveedor['rol']) {
                'titular' => TextosMisDatos.rolTitular,
                'operador' => TextosMisDatos.rolOperador,
                _ => null,
              },
            ),
            DatoCuenta(
              etiqueta: TextosMisDatos.tipoProveedor,
              valor: switch (proveedor['tipo']) {
                'propio' => TextosMisDatos.proveedorPropio,
                'independiente' => TextosMisDatos.proveedorIndependiente,
                'tercero' => TextosMisDatos.proveedorTercero,
                _ => null,
              },
            ),
            DatoCuenta(
              etiqueta: TextosMisDatos.empresa,
              valor: texto(proveedor['razon_social']),
            ),
            DatoCuenta(
              etiqueta: TextosMisDatos.documentoFiscal,
              valor: texto(proveedor['documento_fiscal']),
              bloqueado: true,
              nota: TextosMisDatos.notaAdministrador,
            ),
          ],
        ),
    ],
  );
}

/// «8 de diciembre de 2026», o `null` si no hay fecha válida.
String? fechaLarga(Object? iso) {
  final f = iso == null ? null : DateTime.tryParse('$iso')?.toLocal();
  if (f == null) return null;
  const meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${f.day} de ${meses[f.month - 1]} de ${f.year}';
}
