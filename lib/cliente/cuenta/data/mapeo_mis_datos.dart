import '../../../nucleo/cuenta/mis_datos/domain/mis_datos.dart';

/// `GET /api/auth/sesion` (usuario) y `GET /api/clientes/mi` (cliente) a
/// los grupos de «Mis datos». Solo muestra lo que el servidor entrega: no
/// hay apellido, documento de identidad ni correo de respaldo en esas
/// lecturas.
MisDatos mapearMisDatosCliente(
  Map<dynamic, dynamic> usuario,
  Map<dynamic, dynamic> cliente,
) {
  String? texto(Object? v) => v == null ? null : '$v';
  final esEmpresa = cliente['tipo'] == 'empresa';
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
            etiqueta: 'Tipo de cliente',
            valor: esEmpresa ? 'Empresa' : 'Persona',
          ),
          if (esEmpresa)
            DatoCuenta(
              etiqueta: 'Empresa',
              valor: texto(cliente['razon_social']),
            ),
          DatoCuenta(
            etiqueta: 'Documento',
            valor: texto(cliente['documento_fiscal']),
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
            valor: texto(cliente['telefono']),
            bloqueado: true,
            nota: TextosMisDatos.notaTelefono,
          ),
        ],
      ),
      GrupoDatosCuenta(
        titulo: 'Cuenta',
        datos: [
          DatoCuenta(etiqueta: 'Usuario', valor: texto(usuario['username'])),
          DatoCuenta(
            etiqueta: 'Estado de la cuenta',
            valor: TextosMisDatos.estadoCuenta(cliente['estado']),
          ),
        ],
      ),
    ],
  );
}
