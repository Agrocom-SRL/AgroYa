import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/demo/mis_datos_demo.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/data/mis_datos_red.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/documentos/selector_archivos_file_picker.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/envivo/data/fabrica_puente_socket.dart'
    show armarPuenteSocket;
import 'package:agroya/nucleo/cuenta/estado/data/mapeo_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/conectividad/data/conectividad_falsa.dart';
import 'package:agroya/nucleo/conectividad/data/conectividad_real.dart';
import 'package:agroya/nucleo/conectividad/domain/conectividad_servicio.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/data/verificacion_codigo_red.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/trabajo/domain/avances.dart';
import 'package:agroya/nucleo/trabajo/data/avances_demo.dart';
import 'package:agroya/nucleo/trabajo/data/avances_red.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_demo.dart';
import 'package:agroya/nucleo/trabajo/data/trabajo_red.dart';
import 'package:agroya/nucleo/trabajo/domain/trabajo.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/data/legal_red.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/foto_perfil_repositorio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';

import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';

import 'package:agroya/nucleo/notificaciones/data/almacenes_locales.dart';
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart'
    as avisos_red;
import 'package:agroya/nucleo/notificaciones/data/preferencias_de_avisos_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/avisos_de_la_cuenta.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/cliente/solicitar/data/pregunta_notificaciones_local.dart';
import 'package:agroya/cliente/solicitar/domain/pregunta_notificaciones.dart';
import 'package:agroya/nucleo/entorno/config_firebase.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_token_push.dart';
import 'package:agroya/nucleo/notificaciones/push/dispositivos_push_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_de_push_firebase.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_token_push_firebase.dart';
import 'package:agroya/nucleo/notificaciones/push/registro_push.dart';
import 'package:agroya/nucleo/permisos/data/gestor_permisos_plataforma.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_demo.dart';
import 'package:agroya/nucleo/moderacion/data/moderacion_red.dart';
import 'package:agroya/nucleo/moderacion/domain/moderacion.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_demo.dart';
import 'package:agroya/nucleo/reclamos/data/reclamos_red.dart';
import 'package:agroya/nucleo/reclamos/domain/reclamo.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/data/soporte_red.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/notificaciones/push/token_push_store.dart';
import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/data/acceso_red.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/contenido_acceso_cliente.dart';

import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';

import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_red.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';

import 'package:agroya/cliente/demo/avatar_demo.dart';

import 'package:agroya/cliente/calificar/data/calificacion_demo.dart';
import 'package:agroya/cliente/calificar/data/calificacion_red.dart';
import 'package:agroya/cliente/calificar/domain/calificacion_repositorio.dart';

import 'package:agroya/nucleo/marketplace/ui/foto_remota.dart';

import 'package:agroya/nucleo/contactos/data/contactos_demo.dart';
import 'package:agroya/nucleo/contactos/data/contactos_red.dart';
import 'package:agroya/nucleo/contactos/domain/contactos_repositorio.dart';
import 'package:agroya/cliente/cuenta/data/cuenta_demo.dart';
import 'package:agroya/cliente/cuenta/data/cuenta_red.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/inicio/data/inicio_cliente_demo.dart';
import 'package:agroya/cliente/inicio/data/inicio_cliente_red.dart';
import 'package:agroya/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_demo.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_red.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/propiedades/data/propiedades_demo.dart';
import 'package:agroya/cliente/propiedades/data/propiedades_red.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/problema/data/problema_demo.dart';
import 'package:agroya/cliente/problema/data/problema_red.dart';
import 'package:agroya/cliente/problema/domain/problema_repositorio.dart';
import 'package:agroya/cliente/red/fallas_http_cliente.dart';
import 'package:agroya/cliente/red/fuente_solicitudes.dart';
import 'package:agroya/cliente/chat/data/chat_demo.dart';
import 'package:agroya/cliente/chat/data/chat_red.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/nucleo/verificacion/data/verificacion_demo.dart';
import 'package:agroya/nucleo/verificacion/data/verificacion_red.dart';
import 'package:agroya/nucleo/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/cliente/solicitar/data/solicitud_demo.dart';
import 'package:agroya/cliente/solicitar/data/solicitud_red.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_demo.dart';
import 'package:agroya/nucleo/auth/cuenta/data/cuenta_seguridad_red.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_red.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';

/// Repositorios del flavor cliente. La interfaz de cada feature es lo único
/// que ven las pantallas; este contenedor decide qué implementación se usa.
///
/// El flavor cliente es online-first: no hay base local ni outbox
/// (ADR 0030 y 0033).
class DependenciasCliente {
  DependenciasCliente({
    required this.solicitudes,
    required this.solicitud,
    required this.ofertas,
    required this.chat,
    required this.calificacion,
    required this.problema,
    required this.cuenta,
    required this.acceso,
    required this.inicio,
    required this.fotoPerfil,
    required this.fotosTerreno,
    required this.preparadorFoto,
    required this.push,
    this.avisos,
    this.preferenciasAvisos,
    this.preferenciasApp,
    this.contactos,
    this.datosPersonales,
    this.misDatos,
    this.estadoCuenta,
    this.soporte,
    this.trabajo,
    this.avances,
    this.reclamos,
    this.moderacion,
    this.notaAcceso,
    this.sesionExpirada,
    PropiedadesRepositorio? propiedades,
    ConectividadServicio? conectividad,
    CuentaSeguridadRepositorio? seguridad,
    GestorPermisos? permisos,
    LegalRepositorio? legal,
    VerificacionCodigoRepositorio? verificacionCodigo,
    RegistroPush? registroPush,
    VerificacionRepositorio? verificacion,
    SelectorArchivos? selectorArchivos,
    this.crearPuenteSocket,
    this.preguntaNotificaciones,
  }) : propiedades =
           propiedades ?? PropiedadesDemo(solicitud, latencia: Duration.zero),
       conectividad = conectividad ?? ConectividadFalsa(),
       seguridad = seguridad ?? CuentaSeguridadDemo(),
       permisos = permisos ?? GestorPermisosEnMemoria(),
       legal = legal ?? LegalDemo(),
       verificacionCodigo = verificacionCodigo ?? VerificacionCodigoDemo(),
       registroPush =
           registroPush ??
           RegistroPush(
             fuente: const FuenteTokenPushNula(),
             dispositivos: push,
           ),
       verificacion = verificacion ?? VerificacionDemo(),
       selectorArchivos = selectorArchivos ?? SelectorArchivosSistema();

  /// Repositorios en memoria con datos ficticios (`MODO_DEMO`, ADR 0010).
  ///
  /// Por defecto la sesión ya está iniciada y la app abre en el inicio. Con
  /// [primerUso] arranca como recién instalada: presentación, acceso y
  /// después el inicio (así corre `main_cliente.dart` en modo demo), y los
  /// operadores simulados responden: ofertan, contraofertan y contestan el chat.
  /// Con [conSesion] sigue con los operadores simulados pero ya dentro de la app
  /// (`SESION_DEMO`). Con [almacen] y [latencia] las pruebas fijan los datos y quitan la
  /// espera simulada.
  factory DependenciasCliente.demo({
    bool primerUso = false,
    bool conSesion = false,
    AlmacenDemoCliente? almacen,
    Duration? latencia,
    SelectorImagen? selectorImagen,
    PreparadorFoto? preparadorFoto,
    PuenteSocket Function(BusDeCambios bus)? crearPuenteSocket,
  }) {
    almacen ??= AlmacenDemoCliente(
      respuestasAutomaticas: primerUso,
      conOperadorNoDisponible: true,
    );
    final solicitud = latencia == null
        ? SolicitudDemo(almacen)
        : SolicitudDemo(almacen, latencia: latencia);
    final solicitudesDemo = latencia == null
        ? SolicitudesDemo(almacen, fotoOperador: avatarDemo)
        : SolicitudesDemo(almacen, latencia: latencia);
    final propiedadesDemo = latencia == null
        ? PropiedadesDemo(solicitud, almacen: almacen)
        : PropiedadesDemo(solicitud, almacen: almacen, latencia: latencia);
    final personales = DatosPersonalesDemo(
      const DatosPersonales(
        nombres: DatosDemo.clienteNombres,
        apellidos: DatosDemo.clienteApellidos,
        nombreCompleto: DatosDemo.clienteNombre,
        documento: DocumentoIdentidad(
          tipo: TipoDocumentoIdentidad.ci,
          numero: '6123456',
        ),
        correo: 'hugo.antelo@ejemplo.com',
        correoVerificado: true,
        telefono: '+591 7712 3456',
        telefonoVerificado: true,
      ),
    );
    return DependenciasCliente(
      crearPuenteSocket: crearPuenteSocket,
      // Sin latencia (la app demo) el operador adjudicado lleva un avatar de
      // relleno en el contrato y el chat; nunca antes de adjudicar.
      solicitudes: solicitudesDemo,
      solicitud: solicitud,
      propiedades: propiedadesDemo,
      // La cuenta demo está aprobada; en el primer uso todavía no.
      verificacion: primerUso
          ? null
          : VerificacionDemo(inicial: VerificacionDemo.aprobada),
      ofertas: latencia == null
          ? OfertasDemo(almacen)
          : OfertasDemo(almacen, latencia: latencia),
      chat: latencia == null
          ? ChatDemo(almacen)
          : ChatDemo(almacen, latencia: latencia),
      calificacion: latencia == null
          ? CalificacionDemo(almacen)
          : CalificacionDemo(almacen, latencia: latencia),
      problema: latencia == null
          ? ProblemaDemo(almacen)
          : ProblemaDemo(almacen, latencia: latencia),
      cuenta: CuentaDemo(almacen),
      acceso: AccesoDemoCliente(
        almacen,
        onboardingVisto: !primerUso || conSesion,
        sesionIniciada: !primerUso || conSesion,
      ),
      inicio: latencia == null
          ? InicioClienteDemo(almacen)
          : InicioClienteDemo(almacen, latencia: latencia),
      fotoPerfil: FotoPerfilDemo(),
      fotosTerreno: FotosTerrenoDemo(),
      preparadorFoto:
          preparadorFoto ??
          PreparadorFoto(
            selectorImagen ?? SelectorImagenImagePicker(),
            CompresorEvidenciaAdaptativo(),
          ),
      push: DispositivosPushDemo(TokenPushEnMemoria()),
      contactos: ContactosDemo(),
      soporte: SoporteDemo(),
      trabajo: TrabajoDemo(
        alRescindir: (id, motivo) => solicitudesDemo.rescindir('$id', motivo),
      ),
      avances: AvancesDemo.conFotos(),
      reclamos: ReclamosDemo(),
      moderacion: ModeracionDemo(
        latencia: latencia ?? const Duration(milliseconds: 300),
      ),
      misDatos: MisDatosDemo.cliente(personales: () => personales.actual),
      estadoCuenta: EstadoCuentaDemo(
        usuarioActual: () => almacen?.sesion?.usuario,
      ),
      datosPersonales: personales,
      // La persona demo se registró con el celular ya verificado (ADR 0071).
      seguridad: CuentaSeguridadDemo(telefonoVerificado: true),
      notaAcceso:
          'Modo demo: ingresa con cualquier celular y el código 000000. '
          'Los datos son ficticios.',
    );
  }

  /// Repositorios que hablan con la API (online-first, sin `drift` ni
  /// outbox). El token vive en [tokenStore] (Keychain/Keystore). Cuando un
  /// request autenticado recibe `401`, se borra el token, se descartan los
  /// datos en memoria y [sesionExpirada] avisa para volver al acceso.
  factory DependenciasCliente.red({
    required ApiClient api,
    required TokenStore tokenStore,
    required DispositivoStore dispositivoStore,
    OnboardingStore? onboarding,
    String? notaAcceso,
  }) {
    final http = httpCliente(api);
    final marketplace = MarketplaceHttp(api);
    final fuente = FuenteSolicitudes(http, UbicacionesRed(marketplace));
    final cuenta = CuentaRed(http);
    final solicitud = SolicitudRed(http, fuente);
    final propiedadesRed = PropiedadesRed(api, http, fuente);
    final push = DispositivosPushRed(marketplace, TokenPushStoreSeguro());
    // Sin las claves de Firebase en el entorno no hay push: la fuente es
    // nula y los avisos se siguen viendo dentro de la app.
    final registroPush = RegistroPush(
      fuente: FuenteTokenPushFirebase.segun(ConfigFirebase.cliente),
      dispositivos: push,
    );
    // El cliente no recibe solicitudes nuevas: no tiene ese canal.
    final notificador = NotificadorLocalPlugin(
      categorias: CategoriaAviso.deApp(operador: false),
    );
    final expiracion = StreamController<void>.broadcast();
    void olvidar() {
      fuente.olvidar();
      FotoRemota.limpiarCache();
    }

    api.alSesionExpirada = () {
      unawaited(tokenStore.borrarToken());
      olvidar();
      expiracion.add(null);
    };
    Future<Map<dynamic, dynamic>?> leerVerificacion() async {
      final v = (await http.obtener('/api/verificacion'))['verificacion'];
      return v is Map ? v : null;
    }

    return DependenciasCliente(
      crearPuenteSocket: (bus) => armarPuenteSocket(api: api, bus: bus),
      solicitudes: SolicitudesRed(http, fuente),
      solicitud: solicitud,
      propiedades: propiedadesRed,
      ofertas: OfertasRed(http, fuente),
      chat: ChatRed(http),
      calificacion: CalificacionRed(http, fuente),
      problema: ProblemaRed(http, fuente),
      cuenta: cuenta,
      acceso: AccesoRedCliente(
        api: api,
        tokenStore: tokenStore,
        dispositivoStore: dispositivoStore,
        onboarding:
            onboarding ??
            OnboardingStoreLocal(clave: AccesoRedCliente.claveOnboarding),
        alCerrarSesion: olvidar,
        retirarPush: registroPush.alCerrarSesion,
      ),
      inicio: InicioClienteRed(fuente, http, cuenta, solicitud: solicitud),
      fotoPerfil: FotoPerfilRed(marketplace),
      fotosTerreno: FotosTerrenoRed(marketplace),
      preparadorFoto: PreparadorFoto(
        SelectorImagenImagePicker(),
        CompresorEvidenciaAdaptativo(),
      ),
      push: push,
      registroPush: registroPush,
      preferenciasAvisos: PreferenciasDeAvisosRed(
        obtener: (ruta) => marketplace.obtener(ruta),
        guardar: (ruta, {datos}) => marketplace.guardar(ruta, datos: datos),
      ),
      preferenciasApp: PreferenciasDeAppRed(
        obtener: (ruta) => marketplace.obtener(ruta),
        guardar: (ruta, {datos}) => marketplace.guardar(ruta, datos: datos),
      ),
      avisos: AvisosDeLaCuenta(
        control: notificador,
        fuentePush: FuenteDePushFirebase.segun(ConfigFirebase.cliente),
        bandeja: avisos_red.BandejaRed(
          obtener: (ruta, query) => http.obtener(ruta, query: query),
          enviar: (ruta, {datos}) => http.enviar(ruta, datos: datos),
        ),
        presentador: PresentadorAvisos(
          notificador: notificador,
          preferencias: PreferenciasCanalesLocal(),
          presentados: AvisosPresentadosLocal(),
          canalesDelAviso: CanalesDelAvisoLocal(),
        ),
      ),
      contactos: ContactosRed(http),
      soporte: SoporteRed(marketplace),
      trabajo: TrabajoRed(marketplace),
      avances: AvancesRed(marketplace),
      reclamos: ReclamosRed(marketplace),
      moderacion: ModeracionRed(marketplace),
      misDatos: MisDatosRed(http),
      // `mis-datos` ya dice qué sigue y qué falta subir; la verificación
      // completa el motivo de lo rechazado (y los pasos, con un servidor
      // anterior a v1.0.3 que no los informa).
      estadoCuenta: EstadoCuentaRed(
        () => http.obtener('/api/cuenta/mis-datos'),
        leerPasos: leerVerificacion,
        leerVerificacion: leerVerificacion,
      ),
      datosPersonales: DatosPersonalesRed(marketplace),
      notaAcceso: notaAcceso,
      sesionExpirada: expiracion.stream,
      conectividad: ConectividadReal(),
      seguridad: CuentaSeguridadRed(api: api, tokenStore: tokenStore),
      permisos: GestorPermisosPlataforma(),
      legal: LegalRed(api),
      verificacionCodigo: VerificacionCodigoRed(api: api),
      verificacion: VerificacionRed(marketplace),
      preguntaNotificaciones: PreguntaNotificacionesLocal(),
    );
  }

  final SolicitudesRepositorio solicitudes;
  final SolicitudRepositorio solicitud;

  /// Propiedades del cliente (pestaña Propiedades). Sin él, las de
  /// [solicitud] con lo nuevo en memoria (pruebas que no lo necesitan).
  final PropiedadesRepositorio propiedades;

  final OfertasRepositorio ofertas;
  final ChatRepositorio chat;
  final CalificacionRepositorio calificacion;
  final ProblemaRepositorio problema;
  final CuentaRepositorio cuenta;
  final AccesoCliente acceso;
  final InicioClienteRepositorio inicio;

  /// Foto de perfil de la cuenta.
  final FotoPerfilRepositorio fotoPerfil;

  /// Fotos de los terrenos del cliente (hasta 8 por terreno).
  final FotosTerrenoRepositorio fotosTerreno;

  /// Elige y comprime las fotos que se suben.
  final PreparadorFoto preparadorFoto;

  /// Token de push del aparato; se retira al cerrar sesión.
  final DispositivosPushRepositorio push;

  /// Registra el token de push al entrar y lo retira al salir. Sin
  /// configuración de Firebase (demo, pruebas) no hace nada.
  final RegistroPush registroPush;

  /// Canal en vivo de la sesión; solo la app real lo arma (sin él, demo y
  /// pruebas siguen con la consulta periódica).
  final PuenteSocket Function(BusDeCambios bus)? crearPuenteSocket;

  /// La bandeja «Mis notificaciones» y su presentación local; sin él, la app
  /// no muestra la campana.
  final AvisosDeLaCuenta? avisos;

  /// Las preferencias de avisos por categoría (`/api/preferencias/avisos`);
  /// sin ellas (demo y pruebas) Ajustes usa un doble en memoria.
  final PreferenciasDeAvisosRepositorio? preferenciasAvisos;

  /// El tema de la cuenta en el servidor (`/api/preferencias/app`); sin él
  /// (demo y pruebas) el tema queda solo en el teléfono.
  final PreferenciasDeAppRepositorio? preferenciasApp;

  /// Contactos de referencia del cliente; sin él, no los
  /// gestiona (las pruebas que no los necesitan lo omiten).
  final ContactosRepositorio? contactos;

  /// «Ayuda y soporte» y los tickets (ADR 0057); sin él, el Perfil no
  /// ofrece el grupo «Ayuda».
  final SoporteRepositorio? soporte;

  /// «Rescindir trabajo» con la vista previa de la consecuencia (ADR 0058);
  /// sin él, la pantalla de seguimiento no ofrece rescindir.
  final TrabajoRepositorio? trabajo;

  /// Las fotos del avance que sube el operador (ADR 0066); sin él, el detalle
  /// no muestra la sección.
  final AvancesRepositorio? avances;

  /// El reclamo de un trabajo terminado (desde su seguimiento).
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

  /// Seguridad de la cuenta: verificar el teléfono, renovar la sesión y
  /// eliminar la cuenta (códigos por SMS o correo).
  final CuentaSeguridadRepositorio seguridad;

  /// Permisos del sistema con su explicación previa (ADR 0026): la cámara se
  /// pide al tomar una foto, nunca al abrir la app.
  final GestorPermisos permisos;

  /// Si ya se ofreció activar las notificaciones tras publicar. Solo en la
  /// app real: sin él (demo y pruebas) no se ofrece.
  final PreguntaNotificacionesStore? preguntaNotificaciones;

  /// Versiones legales vigentes que el registro muestra y acepta
  /// (`GET /api/legal/vigentes`); en demo y pruebas, las de [LegalDemo].
  final LegalRepositorio legal;

  /// Envío y verificación del código del celular en el registro (ADR 0045);
  /// en demo y pruebas, en memoria (el código válido es `000000`).
  final VerificacionCodigoRepositorio verificacionCodigo;

  /// Verificación de identidad (selfie y documento): `GET /api/verificacion`
  /// y sus dos `PUT`; en demo y pruebas, en memoria.
  final VerificacionRepositorio verificacion;

  /// Elige el archivo del documento de verificación (imagen o PDF).
  final SelectorArchivos selectorArchivos;

  /// Nota que la pantalla de ingreso muestra bajo el formulario; solo la
  /// define el modo demo.
  final String? notaAcceso;

  /// Avisa cuando la sesión venció o se revocó (`401`); solo lo define la
  /// implementación de red.
  final Stream<void>? sesionExpirada;

  /// Estado de la red para el banner «Sin señal»: falsa en demo y pruebas,
  /// real en la implementación de red.
  final ConectividadServicio conectividad;

  /// Expone los repositorios al árbol de widgets.
  Widget proveer({required Widget child}) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<ConfiguracionDeApp>.value(value: configuracionCliente),
      RepositoryProvider<RegistroPush>.value(value: registroPush),
      RepositoryProvider<SolicitudesRepositorio>.value(value: solicitudes),
      RepositoryProvider<SolicitudRepositorio>.value(value: solicitud),
      RepositoryProvider<PropiedadesRepositorio>.value(value: propiedades),
      RepositoryProvider<OfertasRepositorio>.value(value: ofertas),
      RepositoryProvider<ChatRepositorio>.value(value: chat),
      RepositoryProvider<CalificacionRepositorio>.value(value: calificacion),
      RepositoryProvider<ProblemaRepositorio>.value(value: problema),
      RepositoryProvider<CuentaRepositorio>.value(value: cuenta),
      RepositoryProvider<AccesoCliente>.value(value: acceso),
      RepositoryProvider<InicioClienteRepositorio>.value(value: inicio),
      RepositoryProvider<FotoPerfilRepositorio>.value(value: fotoPerfil),
      RepositoryProvider<CuentaSeguridadRepositorio>.value(value: seguridad),
      RepositoryProvider<GestorPermisos>.value(value: permisos),
      RepositoryProvider<LegalRepositorio>.value(value: legal),
      RepositoryProvider<VerificacionCodigoRepositorio>.value(
        value: verificacionCodigo,
      ),
      RepositoryProvider<VerificacionRepositorio>.value(value: verificacion),
      RepositoryProvider<SelectorArchivos>.value(value: selectorArchivos),
      RepositoryProvider<FotosTerrenoRepositorio>.value(value: fotosTerreno),
      RepositoryProvider<PreparadorFoto>.value(value: preparadorFoto),
      if (avisos != null)
        RepositoryProvider<AvisosDeLaCuenta>.value(value: avisos!),
      if (preferenciasAvisos != null)
        RepositoryProvider<PreferenciasDeAvisosRepositorio>.value(
          value: preferenciasAvisos!,
        ),
      if (preferenciasApp != null)
        RepositoryProvider<PreferenciasDeAppRepositorio>.value(
          value: preferenciasApp!,
        ),
      if (preguntaNotificaciones != null)
        RepositoryProvider<PreguntaNotificacionesStore>.value(
          value: preguntaNotificaciones!,
        ),
      if (contactos != null)
        RepositoryProvider<ContactosRepositorio>.value(value: contactos!),
      if (soporte != null)
        RepositoryProvider<SoporteRepositorio>.value(value: soporte!),
      if (trabajo != null)
        RepositoryProvider<TrabajoRepositorio>.value(value: trabajo!),
      if (avances != null)
        RepositoryProvider<AvancesRepositorio>.value(value: avances!),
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
    ],
    child: child,
  );
}
