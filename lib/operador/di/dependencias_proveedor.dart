import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/demo/mis_datos_demo.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/data/mis_datos_red.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/operador/acceso/presentation/contenido_acceso_operador.dart';
import 'package:agroya/nucleo/documentos/selector_archivos_file_picker.dart';
import 'package:agroya/nucleo/cuenta/estado/data/mapeo_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/verificacion/data/verificacion_demo.dart';
import 'package:agroya/nucleo/verificacion/data/verificacion_red.dart';
import 'package:agroya/nucleo/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_red.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/contactos/data/contactos_demo.dart';
import 'package:agroya/nucleo/contactos/data/contactos_red.dart';
import 'package:agroya/nucleo/contactos/domain/contactos_repositorio.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_demo.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_red.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_demo.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_red.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/data/soporte_red.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/entorno/config_firebase.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_token_push.dart';
import 'package:agroya/nucleo/notificaciones/push/dispositivos_push_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_token_push_firebase.dart';
import 'package:agroya/nucleo/notificaciones/push/registro_push.dart';
import 'package:agroya/nucleo/permisos/data/gestor_permisos_plataforma.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/notificaciones/push/token_push_store.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/foto_perfil_repositorio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/acceso/data/acceso_demo_operador.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_red.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/dron/data/drones_demo.dart';
import 'package:agroya/operador/dron/data/drones_red.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/contratos/di/dependencias_contratos.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_red.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/operador/perfil/data/perfil_demo.dart';
import 'package:agroya/operador/perfil/data/perfil_red.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';

/// Repositorios de la superficie del proveedor: la negociación (mapa de
/// solicitudes, mis ofertas, chat y avisos), los contratos adjudicados, el
/// perfil y los drones. La monta el flavor `operador` (ADR 0012).
class DependenciasProveedor {
  DependenciasProveedor({
    required this.negociacion,
    required this.contratos,
    required this.drones,
    required this.perfil,
    required this.fotoPerfil,
    required this.preparadorFoto,
    required this.push,
    CuentaProveedorRepositorio? cuenta,
    VerificacionRepositorio? verificacion,
    SelectorArchivos? selectorArchivos,
    GestorPermisos? permisos,
    CuentaSeguridadRepositorio? seguridad,
    VerificacionCodigoRepositorio? verificacionCodigo,
    LegalRepositorio? legal,
    FuenteTokenPush? fuentePush,
    this.datosPersonales,
    this.misDatos,
    this.estadoCuenta,
    this.soporte,
    this.contactos,
    this.reclamos,
    this.moderacion,
    this.crearPuenteSocket,
  }) : cuenta = cuenta ?? CuentaProveedorDemo(),
       verificacion = verificacion ?? VerificacionDemo(),
       selectorArchivos = selectorArchivos ?? SelectorArchivosSistema(),
       permisos = permisos ?? GestorPermisosEnMemoria(),
       seguridad = seguridad ?? CuentaSeguridadDemo(),
       verificacionCodigo = verificacionCodigo ?? VerificacionCodigoDemo(),
       legal = legal ?? LegalDemo(),
       registroPush = RegistroPush(
         fuente: fuentePush ?? const FuenteTokenPushNula(),
         dispositivos: push,
       );

  factory DependenciasProveedor.demo(
    AlmacenDemoProveedor almacen, {
    DependenciasNegociacion? negociacion,
    DependenciasContratos? contratos,
    SelectorImagen? selectorImagen,
    PreparadorFoto? preparadorFoto,
    String? usuarioDemo,
  }) {
    final personales = DatosPersonalesDemo(
      const DatosPersonales(
        nombres: DatosDemo.operadorNombres,
        apellidos: DatosDemo.operadorApellidos,
        nombreCompleto: DatosDemo.operadorNombre,
        documento: DocumentoIdentidad(
          tipo: TipoDocumentoIdentidad.ci,
          numero: '4587123',
        ),
        correo: 'contacto@mamani.example',
        correoVerificado: true,
        telefono: '+591 7654 3210',
        telefonoVerificado: true,
      ),
    );
    return DependenciasProveedor(
      negociacion: negociacion ?? DependenciasNegociacion.demo(),
      contratos: contratos ?? DependenciasContratos.demo(),
      drones: DronesDemo(almacen),
      perfil: PerfilDemo(almacen),
      fotoPerfil: FotoPerfilDemo(),
      soporte: SoporteDemo(app: 'operador'),
      contactos: ContactosDemo(),
      reclamos: ReclamosDemo(lado: LadoReclamo.proveedor),
      moderacion: ModeracionDemo(),
      misDatos: MisDatosDemo.operador(personales: () => personales.actual),
      estadoCuenta: EstadoCuentaDemo(usuarioActual: () => usuarioDemo),
      datosPersonales: personales,
      preparadorFoto:
          preparadorFoto ??
          PreparadorFoto(
            selectorImagen ?? SelectorImagenImagePicker(),
            CompresorEvidenciaAdaptativo(),
          ),
      push: DispositivosPushDemo(TokenPushEnMemoria()),
    );
  }

  /// Contra la API: contratos, perfil y drones por red; la negociación la
  /// arma quien compone la app (necesita el notificador local).
  factory DependenciasProveedor.red(
    MarketplaceHttp http, {
    required DependenciasNegociacion negociacion,
    required LegalRepositorio legal,
    required ApiClient api,
    CuentaSeguridadRepositorio? seguridad,
    UbicacionesRed? ubicaciones,
    PuenteSocket Function(BusDeCambios bus)? crearPuenteSocket,
  }) => DependenciasProveedor(
    negociacion: negociacion,
    contratos: DependenciasContratos.red(http, ubicaciones: ubicaciones),
    drones: DronesRed(http),
    perfil: PerfilRed(http),
    fotoPerfil: FotoPerfilRed(http),
    misDatos: MisDatosRed(http),
    // `mis-datos` ya dice qué sigue y qué falta subir. `proveedores/mi`
    // solo se lee con un servidor anterior (v1.0.3) o, con todo subido, para
    // los pasos del dron, que `mis-datos` no informa.
    estadoCuenta: EstadoCuentaRed(
      () => http.obtener('/api/cuenta/mis-datos'),
      leerPasos: () => http.obtener('/api/proveedores/mi'),
      leerPasosDelDron: () => http.obtener('/api/proveedores/mi'),
      leerVerificacion: () async {
        final v = (await http.obtener('/api/verificacion'))['verificacion'];
        return v is Map ? v : null;
      },
      leerDrones: DronesRed(http).leer,
    ),
    datosPersonales: DatosPersonalesRed(http),
    soporte: SoporteRed(http),
    contactos: ContactosRed(http),
    reclamos: ReclamosRed(http),
    moderacion: ModeracionRed(http),
    preparadorFoto: PreparadorFoto(
      SelectorImagenImagePicker(),
      CompresorEvidenciaAdaptativo(),
    ),
    push: DispositivosPushRed(http, TokenPushStoreSeguro()),
    // Sin las claves de Firebase en el entorno la fuente es nula: no hay
    // push y los avisos se siguen viendo dentro de la app.
    fuentePush: FuenteTokenPushFirebase.segun(ConfigFirebase.operador),
    cuenta: CuentaProveedorRed(http),
    verificacion: VerificacionRed(http),
    permisos: GestorPermisosPlataforma(),
    seguridad: seguridad,
    verificacionCodigo: VerificacionCodigoRed(api: api),
    legal: legal,
    crearPuenteSocket: crearPuenteSocket,
  );

  final DependenciasNegociacion negociacion;
  final DependenciasContratos contratos;

  final DronesRepositorio drones;
  final PerfilRepositorio perfil;

  /// Foto de perfil de la cuenta del proveedor.
  final FotoPerfilRepositorio fotoPerfil;

  /// «Ayuda y soporte» y los tickets (ADR 0057); sin él, el Perfil no
  /// ofrece el grupo «Ayuda».
  final SoporteRepositorio? soporte;

  /// El reclamo de un trabajo terminado (desde el contrato).
  final ContactosRepositorio? contactos;
  final ReclamosRepositorio? reclamos;
  final ModeracionRepositorio? moderacion;

  /// Edición única de datos personales y solicitud de cambio; sin él (o con
  /// `disponible` falso) Ajustes no ofrece la fila.
  final DatosPersonalesRepositorio? datosPersonales;

  /// «Mis datos»: los datos propios en solo lectura; sin él, el Perfil no
  /// ofrece la fila.
  final MisDatosRepositorio? misDatos;

  /// Estado de la cuenta que dicta el servidor (cuenta en espera, ADR 0041).
  final EstadoCuentaRepositorio? estadoCuenta;

  /// Elige y comprime las fotos que se suben (perfil).
  final PreparadorFoto preparadorFoto;

  /// Token de push del aparato; se retira al cerrar sesión.
  final DispositivosPushRepositorio push;

  /// Registra el token de push al entrar y lo retira al salir. Sin
  /// configuración de Firebase (demo, pruebas) no hace nada.
  final RegistroPush registroPush;

  /// Canal en vivo de la sesión; solo la app real lo arma (sin él, demo y
  /// pruebas siguen con la consulta periódica).
  final PuenteSocket Function(BusDeCambios bus)? crearPuenteSocket;

  /// Estado de aprobación, documentos y disponibilidad (ADR 0024).
  final CuentaProveedorRepositorio cuenta;

  /// La verificación de identidad, la misma que la del cliente
  /// (`/api/verificacion`, ADR 0060 fase 3 y ADR 0100 F-F del backend).
  final VerificacionRepositorio verificacion;
  final SelectorArchivos selectorArchivos;

  /// Permisos del sistema con su explicación previa (ADR 0026).
  final GestorPermisos permisos;

  /// Seguridad de la cuenta: verificar el teléfono, renovar la sesión y
  /// eliminar la cuenta (códigos por SMS o correo).
  final CuentaSeguridadRepositorio seguridad;

  /// Verificación del celular por código del acceso y el
  /// registro (`/api/verificacion-celular/*`, ADR 0047).
  final VerificacionCodigoRepositorio verificacionCodigo;

  /// Versiones legales vigentes que el registro muestra y acepta
  /// (`GET /api/legal/vigentes`); en demo y pruebas, las de [LegalDemo].
  final LegalRepositorio legal;

  /// Para sumarlos al `MultiRepositoryProvider` del flavor.
  List<RepositoryProvider<Object>> get proveedores => [
    ...negociacion.proveedores,
    ...contratos.proveedores,
    RepositoryProvider<ConfiguracionDeApp>.value(value: configuracionOperador),
    RepositoryProvider<RegistroPush>.value(value: registroPush),
    RepositoryProvider<DronesRepositorio>.value(value: drones),
    RepositoryProvider<PerfilRepositorio>.value(value: perfil),
    RepositoryProvider<FotoPerfilRepositorio>.value(value: fotoPerfil),
    RepositoryProvider<PreparadorFoto>.value(value: preparadorFoto),
    RepositoryProvider<CuentaProveedorRepositorio>.value(value: cuenta),
    RepositoryProvider<VerificacionRepositorio>.value(value: verificacion),
    RepositoryProvider<SelectorArchivos>.value(value: selectorArchivos),
    RepositoryProvider<GestorPermisos>.value(value: permisos),
    RepositoryProvider<CuentaSeguridadRepositorio>.value(value: seguridad),
    RepositoryProvider<VerificacionCodigoRepositorio>.value(
      value: verificacionCodigo,
    ),
    RepositoryProvider<LegalRepositorio>.value(value: legal),
    if (soporte != null)
      RepositoryProvider<SoporteRepositorio>.value(value: soporte!),
    if (contactos != null)
      RepositoryProvider<ContactosRepositorio>.value(value: contactos!),
    if (reclamos != null)
      RepositoryProvider<ReclamosRepositorio>.value(value: reclamos!),
    if (moderacion != null)
      RepositoryProvider<ModeracionRepositorio>.value(value: moderacion!),
    if (estadoCuenta != null)
      RepositoryProvider<EstadoCuentaRepositorio>.value(value: estadoCuenta!),
    if (misDatos != null)
      RepositoryProvider<MisDatosRepositorio>.value(value: misDatos!),
    if (datosPersonales != null)
      RepositoryProvider<DatosPersonalesRepositorio>.value(
        value: datosPersonales!,
      ),
  ];

  Widget proveer({required Widget child}) =>
      MultiRepositoryProvider(providers: proveedores, child: child);
}

/// Lo que la app real necesita además de la superficie: el acceso y el alta.
class DependenciasAccesoProveedor {
  const DependenciasAccesoProveedor({
    required this.acceso,
    this.sesionExpirada,
    this.nota,
  });

  /// El acceso en memoria del modo demo (ADR 0010): sin sesión y con la
  /// presentación por ver, salvo que [conSesion] la abra.
  factory DependenciasAccesoProveedor.demo({bool conSesion = false}) =>
      DependenciasAccesoProveedor(
        acceso: AccesoDemoOperador(
          onboardingVisto: conSesion,
          sesionIniciada: conSesion,
        ),
        nota:
            'Modo demo: ingresa con cualquier celular y el código 000000. '
            'Los datos son ficticios.',
      );

  final AccesoOperador acceso;

  /// Avisa cuando el servidor revocó el token (`401`).
  final Stream<void>? sesionExpirada;

  /// Host y versión al pie del ingreso.
  final String? nota;
}
