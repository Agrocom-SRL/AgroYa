import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/data/negociacion_red.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/ubicacion/data/ubicaciones_red.dart';
import 'package:agroya/nucleo/notificaciones/data/almacenes_locales.dart';
import 'package:agroya/nucleo/notificaciones/data/bandeja_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/entorno/config_firebase.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/data/preferencias_de_avisos_red.dart';
import 'package:agroya/nucleo/notificaciones/domain/preferencias_de_avisos.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:agroya/operador/negociacion/presentation/solicitudes_que_quiero_recibir.dart';
import 'package:agroya/nucleo/notificaciones/domain/presentador_avisos.dart';
import 'package:agroya/nucleo/notificaciones/push/fuente_de_push_firebase.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/permisos/data/gestor_permisos_plataforma.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';

/// Los repositorios de la negociación del proveedor: mapa de solicitudes,
/// mis ofertas, chat y avisos. Los monta `operador` (ADR 0012).
class DependenciasNegociacion {
  const DependenciasNegociacion({
    required this.mercado,
    required this.negociacion,
    required this.mensajes,
    required this.avisos,
    required this.bandeja,
    this.presentador,
    this.avisador,
    this.notificador,
    this.permisos,
    this.fuentePush,
    this.preferenciasAvisos,
    this.preferenciasApp,
    this.trabajoEnMarcha,
  });

  /// Datos ficticios en memoria (`MODO_DEMO`, ADR 0010).
  factory DependenciasNegociacion.demo({AlmacenNegociacionDemo? almacen}) {
    // La demo de la app trae el caso del trabajo en marcha; las pruebas
    // pasan su almacén.
    almacen ??= AlmacenNegociacionDemo(conTrabajoEnMarcha: true);
    return DependenciasNegociacion(
      mercado: MercadoDemo(almacen),
      negociacion: NegociacionDemo(almacen),
      mensajes: MensajesDemo(almacen),
      avisos: AvisosDemo(almacen),
      bandeja: BandejaDemo(const []),
      trabajoEnMarcha: TrabajoEnMarchaDemo(almacen),
    );
  }

  /// Contra la API.
  factory DependenciasNegociacion.red(
    MarketplaceHttp http, {
    required NotificadorLocal notificador,
    AvisadorSolicitudesNuevas? avisador,
    UbicacionesRed? ubicaciones,
  }) {
    ubicaciones ??= UbicacionesRed(http);
    final mercado = MercadoRed(http, ubicaciones);
    final avisos = AvisosRed(http);
    return DependenciasNegociacion(
      mercado: mercado,
      negociacion: NegociacionRed(http, ubicaciones),
      mensajes: MensajesRed(http),
      avisos: avisos,
      trabajoEnMarcha: TrabajoEnMarchaRed(http),
      bandeja: BandejaRed(
        obtener: (ruta, query) => http.obtener(ruta, query: query),
        enviar: (ruta, {datos}) => http.enviar(ruta, datos: datos),
      ),
      notificador: notificador,
      permisos: GestorPermisosPlataforma(),
      // Los avisos de nuevas solicitudes salen del servidor (por oleadas) y
      // se presentan desde la bandeja; el operador ya no compara el mercado
      // completo en el teléfono (ADR 0023).
      presentador: PresentadorAvisos(
        notificador: notificador,
        preferencias: PreferenciasCanalesLocal(),
        presentados: AvisosPresentadosLocal(),
        canalesDelAviso: CanalesDelAvisoLocal(),
        // La alarma de nueva solicitud (pantalla completa, sonido repetido y
        // «Omitir») la presenta `AlertasEnVivoCubit`: aquí no se duplica.
        categoriasDeOtroPresentador: const {CategoriaAviso.nuevasSolicitudes},
      ),
      avisador: avisador,
      preferenciasAvisos: PreferenciasDeAvisosRed(
        obtener: (ruta) => http.obtener(ruta),
        guardar: (ruta, {datos}) => http.guardar(ruta, datos: datos),
      ),
      preferenciasApp: PreferenciasDeAppRed(
        obtener: (ruta) => http.obtener(ruta),
        guardar: (ruta, {datos}) => http.guardar(ruta, datos: datos),
      ),
      // Sin las claves de Firebase en el entorno la fuente es nula.
      fuentePush: FuenteDePushFirebase.segun(ConfigFirebase.operador),
    );
  }

  final MercadoRepositorio mercado;
  final NegociacionRepositorio negociacion;
  final ChatRepositorio mensajes;
  final AvisosRepositorio avisos;

  /// El trabajo en marcha que limita ofertar.
  final TrabajoEnMarchaRepositorio? trabajoEnMarcha;

  /// «Mis notificaciones»: los avisos propios del servidor.
  final BandejaRepositorio bandeja;

  /// Convierte lo nuevo de la bandeja en notificaciones del sistema, con o
  /// sin Firebase. Sin él (demo y pruebas), la bandeja solo se lee.
  final PresentadorAvisos? presentador;

  /// Avisa de solicitudes nuevas al abrir o refrescar el mapa; solo con red.
  final AvisadorSolicitudesNuevas? avisador;

  /// Para pedir el permiso de notificaciones al activar los avisos.
  final NotificadorLocal? notificador;

  /// Pide los permisos con su explicación previa (ADR 0026). Sin él (demo y
  /// pruebas), el aviso del sistema sale directo por [notificador].
  final GestorPermisos? permisos;

  /// Los push del servidor; sin ella (demo y pruebas) no hay push.
  final FuenteDePush? fuentePush;

  /// Las preferencias de avisos por categoría (`/api/preferencias/avisos`);
  /// sin ellas (demo y pruebas) Ajustes usa un doble en memoria.
  final PreferenciasDeAvisosRepositorio? preferenciasAvisos;

  /// El tema de la cuenta en el servidor (`/api/preferencias/app`); sin él
  /// (demo y pruebas) el tema queda solo en el teléfono.
  final PreferenciasDeAppRepositorio? preferenciasApp;

  List<RepositoryProvider<Object>> get proveedores => [
    RepositoryProvider<DependenciasNegociacion>.value(value: this),
    RepositoryProvider<MercadoRepositorio>.value(value: mercado),
    RepositoryProvider<NegociacionRepositorio>.value(value: negociacion),
    RepositoryProvider<ChatRepositorio>.value(value: mensajes),
    RepositoryProvider<AvisosRepositorio>.value(value: avisos),
    if (trabajoEnMarcha != null)
      RepositoryProvider<TrabajoEnMarchaRepositorio>.value(
        value: trabajoEnMarcha!,
      ),
    RepositoryProvider<BandejaRepositorio>.value(value: bandeja),
    // Notificaciones lleva «Solicitudes que quieres recibir» (ADR 0060).
    RepositoryProvider<SeccionPreferenciasDelRol>.value(
      value: seccionPreferenciasOperador,
    ),
    if (preferenciasApp != null)
      RepositoryProvider<PreferenciasDeAppRepositorio>.value(
        value: preferenciasApp!,
      ),
    if (preferenciasAvisos != null)
      RepositoryProvider<PreferenciasDeAvisosRepositorio>.value(
        value: preferenciasAvisos!,
      ),
  ];

  Widget proveer({required Widget child}) =>
      MultiRepositoryProvider(providers: proveedores, child: child);
}
