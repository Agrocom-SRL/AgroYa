import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';

/// `GET /api/auth/sesion` (usuario) y `GET /api/proveedores/mi` (proveedor)
/// a los grupos de «Mis datos». Solo muestra lo que el servidor entrega: no
/// hay apellido, documento de identidad ni correo de respaldo en esas
/// lecturas.
MisDatos mapearMisDatosProveedor(
  Map<dynamic, dynamic> usuario,
  Map<dynamic, dynamic> proveedor,
) {
  String? texto(Object? v) => v == null ? null : '$v';
  final tipo = switch (proveedor['tipo']) {
    'propio' => 'Operador de Agrocom',
    'independiente' => 'Operador independiente',
    'tercero' => 'Empresa o dueño de drones',
    _ => null,
  };
  final aprobado = DateTime.tryParse('${proveedor['aprobado_en']}');
  final motivo = texto(proveedor['motivo_estado']);
  return MisDatos(
    grupos: [
      GrupoDatosCuenta(
        titulo: 'Identidad',
        datos: [
          DatoCuenta(
            etiqueta: 'Nombre',
            valor: texto(usuario['name']),
            bloqueado: true,
            nota: TextosMisDatos.notaAdministrador,
          ),
          DatoCuenta(
            etiqueta: 'Razón social',
            valor: texto(proveedor['razon_social']),
          ),
          DatoCuenta(
            etiqueta: 'Documento',
            valor: texto(proveedor['documento_fiscal']),
            bloqueado: true,
            nota: TextosMisDatos.notaAdministrador,
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: 'Contacto',
        datos: [
          DatoCuenta(
            etiqueta: 'Teléfono',
            valor: texto(proveedor['telefono']),
            bloqueado: true,
            nota: TextosMisDatos.notaTelefono,
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: 'Cuenta',
        datos: [
          DatoCuenta(etiqueta: 'Usuario', valor: texto(usuario['username'])),
          DatoCuenta(etiqueta: 'Tipo de proveedor', valor: tipo),
          DatoCuenta(
            etiqueta: 'Estado de la cuenta',
            valor: TextosMisDatos.estadoCuenta(proveedor['estado']),
            nota: motivo == null ? null : 'Motivo: $motivo',
          ),
          if (aprobado != null)
            DatoCuenta(
              etiqueta: 'Aprobada el',
              valor:
                  '${aprobado.day.toString().padLeft(2, '0')}/'
                  '${aprobado.month.toString().padLeft(2, '0')}/'
                  '${aprobado.year}',
            ),
        ],
      ),
    ],
  );
}
