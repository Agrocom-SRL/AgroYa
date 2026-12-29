import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre'**
  String get editarDatosNombreTitulo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Escríbelo como figura en tu cédula de identidad.'**
  String get editarDatosNombreApoyo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Cédula y número celular'**
  String get editarDatosCedulaTitulo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Tu cédula de identidad y el número celular donde te contactamos.'**
  String get editarDatosCedulaApoyo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Completa tu nombre y tu cédula de identidad para guardar tus datos.'**
  String get editarDatosCompletar;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Tienes un cambio pendiente de revisión en la oficina. Cuando responda podrás pedir otro.'**
  String get editarDatosSolicitudAbierta;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'¿Por qué lo cambias?'**
  String get editarDatosMotivoEtiqueta;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta ya está aprobada: la oficina revisa el cambio.'**
  String get editarDatosMotivoAyuda;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos 10 caracteres.'**
  String get editarDatosMotivoCorto;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get editarDatosGuardar;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Enviar a revisión'**
  String get editarDatosEnviarSolicitud;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Datos guardados'**
  String get editarDatosGuardado;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar. Vuelve a intentarlo.'**
  String get editarDatosErrorGuardar;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Cambio enviado a la oficina'**
  String get editarDatosPendienteTitulo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Te avisaremos cuando lo revise. Mientras tanto, tus datos siguen como estaban.'**
  String get editarDatosPendienteDetalle;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get editarDatosListo;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Cédula de identidad'**
  String get registroCedulaEtiqueta;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'1234567-1A LP'**
  String get registroCedulaMarcador;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu cédula de identidad.'**
  String get registroCedulaVacia;

  /// ADR 0056: Mis datos por bloques y cédula en el registro.
  ///
  /// In es, this message translates to:
  /// **'Escribe entre 4 y 20 caracteres.'**
  String get registroCedulaNoValida;

  /// Aviso del bloque de edición con el motivo de rechazo (ADR 0056).
  ///
  /// In es, this message translates to:
  /// **'La oficina rechazó tu último cambio: {motivo}'**
  String editarDatosRechazada(String motivo);

  /// Título de la pantalla para reportar un problema con un servicio.
  ///
  /// In es, this message translates to:
  /// **'Reportar un problema'**
  String get problemaTitulo;

  /// No description provided for @problemaPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Qué pasó?'**
  String get problemaPregunta;

  /// No description provided for @problemaMotivoSemantica.
  ///
  /// In es, this message translates to:
  /// **'Motivo del problema'**
  String get problemaMotivoSemantica;

  /// No description provided for @problemaDetalleEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos qué viste'**
  String get problemaDetalleEtiqueta;

  /// No description provided for @problemaDetalleAyuda.
  ///
  /// In es, this message translates to:
  /// **'Al menos una oración: dónde, cuándo y qué.'**
  String get problemaDetalleAyuda;

  /// No description provided for @problemaSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. El reporte no se envió; vuelve a intentarlo cuando tengas señal.'**
  String get problemaSinConexion;

  /// No description provided for @problemaErrorEnvio.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar el reporte. Vuelve a intentarlo.'**
  String get problemaErrorEnvio;

  /// No description provided for @problemaAvisoSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte te responde en 24 horas hábiles. El operador también ve el reporte y puede responder.'**
  String get problemaAvisoSoporte;

  /// No description provided for @problemaBotonEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar reporte'**
  String get problemaBotonEnviar;

  /// No description provided for @problemaBotonReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get problemaBotonReintentar;

  /// No description provided for @problemaBotonVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver al servicio'**
  String get problemaBotonVolver;

  /// No description provided for @problemaEnviadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recibimos tu reporte'**
  String get problemaEnviadoTitulo;

  /// No description provided for @problemaEnviadoCaso.
  ///
  /// In es, this message translates to:
  /// **'Caso {numero} · {motivo}'**
  String problemaEnviadoCaso(String numero, String motivo);

  /// No description provided for @problemaEnviadoMensaje.
  ///
  /// In es, this message translates to:
  /// **'Soporte te responde en 24 horas hábiles. Mientras tanto, el servicio queda en revisión.'**
  String get problemaEnviadoMensaje;

  /// No description provided for @problemaMotivoCoberturaIncompleta.
  ///
  /// In es, this message translates to:
  /// **'Cobertura incompleta'**
  String get problemaMotivoCoberturaIncompleta;

  /// No description provided for @problemaMotivoCoberturaIncompletaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Quedaron partes del lote sin aplicar.'**
  String get problemaMotivoCoberturaIncompletaAyuda;

  /// No description provided for @problemaMotivoMalaAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Mala aplicación'**
  String get problemaMotivoMalaAplicacion;

  /// No description provided for @problemaMotivoMalaAplicacionAyuda.
  ///
  /// In es, this message translates to:
  /// **'Franjas sin cubrir o con doble pasada.'**
  String get problemaMotivoMalaAplicacionAyuda;

  /// No description provided for @problemaMotivoDanoCultivos.
  ///
  /// In es, this message translates to:
  /// **'Daño a cultivos o a terceros'**
  String get problemaMotivoDanoCultivos;

  /// No description provided for @problemaMotivoDanoCultivosAyuda.
  ///
  /// In es, this message translates to:
  /// **'La aplicación afectó tu cultivo o un lote vecino.'**
  String get problemaMotivoDanoCultivosAyuda;

  /// No description provided for @problemaMotivoProductoDistinto.
  ///
  /// In es, this message translates to:
  /// **'Producto distinto al pactado'**
  String get problemaMotivoProductoDistinto;

  /// No description provided for @problemaMotivoProductoDistintoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Se aplicó otro producto u otra dosis.'**
  String get problemaMotivoProductoDistintoAyuda;

  /// No description provided for @problemaMotivoEquipoAusente.
  ///
  /// In es, this message translates to:
  /// **'El equipo no se presentó'**
  String get problemaMotivoEquipoAusente;

  /// No description provided for @problemaMotivoEquipoAusenteAyuda.
  ///
  /// In es, this message translates to:
  /// **'Nadie llegó en la fecha pactada.'**
  String get problemaMotivoEquipoAusenteAyuda;

  /// No description provided for @problemaMotivoEvidenciaFaltante.
  ///
  /// In es, this message translates to:
  /// **'Faltan evidencias'**
  String get problemaMotivoEvidenciaFaltante;

  /// No description provided for @problemaMotivoEvidenciaFaltanteAyuda.
  ///
  /// In es, this message translates to:
  /// **'No están las fotos o el registro del vuelo.'**
  String get problemaMotivoEvidenciaFaltanteAyuda;

  /// No description provided for @problemaMotivoCobroIndebido.
  ///
  /// In es, this message translates to:
  /// **'Cobro indebido'**
  String get problemaMotivoCobroIndebido;

  /// No description provided for @problemaMotivoCobroIndebidoAyuda.
  ///
  /// In es, this message translates to:
  /// **'El monto no coincide con lo estimado.'**
  String get problemaMotivoCobroIndebidoAyuda;

  /// No description provided for @problemaMotivoTratoInadecuado.
  ///
  /// In es, this message translates to:
  /// **'Trato inadecuado'**
  String get problemaMotivoTratoInadecuado;

  /// No description provided for @problemaMotivoTratoInadecuadoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Hubo una falta de respeto o de cuidado.'**
  String get problemaMotivoTratoInadecuadoAyuda;

  /// No description provided for @navInicio.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navInicio;

  /// No description provided for @navLotes.
  ///
  /// In es, this message translates to:
  /// **'Propiedades'**
  String get navLotes;

  /// No description provided for @navServicios.
  ///
  /// In es, this message translates to:
  /// **'Servicios'**
  String get navServicios;

  /// No description provided for @navSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes'**
  String get navSolicitudes;

  /// No description provided for @navPerfil.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get navPerfil;

  /// No description provided for @navOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas'**
  String get navOfertas;

  /// Selector del tema visual en el perfil.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get temaTitulo;

  /// No description provided for @temaClaro.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get temaClaro;

  /// No description provided for @temaOscuro.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get temaOscuro;

  /// No description provided for @publicarLote.
  ///
  /// In es, this message translates to:
  /// **'Publicar lote'**
  String get publicarLote;

  /// No description provided for @publicarLoteCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get publicarLoteCerrar;

  /// No description provided for @perfilClienteRol.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get perfilClienteRol;

  /// No description provided for @perfilClienteEstadLotes.
  ///
  /// In es, this message translates to:
  /// **'lotes'**
  String get perfilClienteEstadLotes;

  /// No description provided for @perfilClienteEstadServicios.
  ///
  /// In es, this message translates to:
  /// **'servicios'**
  String get perfilClienteEstadServicios;

  /// No description provided for @perfilClienteEstadCalificacion.
  ///
  /// In es, this message translates to:
  /// **'como cliente'**
  String get perfilClienteEstadCalificacion;

  /// No description provided for @perfilMisCampos.
  ///
  /// In es, this message translates to:
  /// **'Mis lotes'**
  String get perfilMisCampos;

  /// No description provided for @perfilAgregarCampo.
  ///
  /// In es, this message translates to:
  /// **'+ Agregar'**
  String get perfilAgregarCampo;

  /// No description provided for @perfilMisCamposVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes lotes. Se guardan al publicar tu primera solicitud.'**
  String get perfilMisCamposVacio;

  /// No description provided for @perfilHectareasUnidad.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} ha'**
  String perfilHectareasUnidad(String hectareas);

  /// No description provided for @perfilLoDicen.
  ///
  /// In es, this message translates to:
  /// **'Lo que dicen de ti'**
  String get perfilLoDicen;

  /// No description provided for @perfilCerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get perfilCerrarSesion;

  /// No description provided for @perfilErrorCargaTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu perfil'**
  String get perfilErrorCargaTitulo;

  /// No description provided for @perfilErrorCargaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu conexión y vuelve a intentarlo.'**
  String get perfilErrorCargaDetalle;

  /// No description provided for @propiedadesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis propiedades'**
  String get propiedadesTitulo;

  /// No description provided for @propiedadesResumen.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} · {hectareas}'**
  String propiedadesResumen(int cantidad, String hectareas);

  /// No description provided for @propiedadesResumenAccesible.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 propiedad} other{{cantidad} propiedades}}, {hectareas} en total'**
  String propiedadesResumenAccesible(int cantidad, String hectareas);

  /// No description provided for @propiedadesAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar propiedad'**
  String get propiedadesAgregar;

  /// No description provided for @propiedadesMapaAccesible.
  ///
  /// In es, this message translates to:
  /// **'Mapa con {cantidad, plural, =1{tu propiedad} other{tus {cantidad} propiedades}}'**
  String propiedadesMapaAccesible(int cantidad);

  /// No description provided for @propiedadesMapaTocaPin.
  ///
  /// In es, this message translates to:
  /// **'Toca un pin para ver la propiedad.'**
  String get propiedadesMapaTocaPin;

  /// No description provided for @propiedadesCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando tus propiedades…'**
  String get propiedadesCargando;

  /// No description provided for @propiedadesQueNoCargo.
  ///
  /// In es, this message translates to:
  /// **'tus propiedades'**
  String get propiedadesQueNoCargo;

  /// No description provided for @propiedadesVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes propiedades'**
  String get propiedadesVacioTitulo;

  /// No description provided for @propiedadesVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Marca en el mapa la entrada de tu campo y anota sus hectáreas. Queda guardada para publicar solicitudes cuando quieras.'**
  String get propiedadesVacioDetalle;

  /// No description provided for @propiedadesGuardada.
  ///
  /// In es, this message translates to:
  /// **'Guardamos «{nombre}» en tus propiedades.'**
  String propiedadesGuardada(String nombre);

  /// No description provided for @nuevaPropiedadUbicarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ubica tu propiedad'**
  String get nuevaPropiedadUbicarTitulo;

  /// No description provided for @nuevaPropiedadDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Datos de la propiedad'**
  String get nuevaPropiedadDatosTitulo;

  /// No description provided for @nuevaPropiedadPaso.
  ///
  /// In es, this message translates to:
  /// **'Paso {paso} de {total}'**
  String nuevaPropiedadPaso(int paso, int total);

  /// No description provided for @nuevaPropiedadUsarPunto.
  ///
  /// In es, this message translates to:
  /// **'Usar este punto'**
  String get nuevaPropiedadUsarPunto;

  /// No description provided for @nuevaPropiedadCambiarUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Cambiar ubicación'**
  String get nuevaPropiedadCambiarUbicacion;

  /// No description provided for @nuevaPropiedadMiniaturaAccesible.
  ///
  /// In es, this message translates to:
  /// **'Punto elegido en el mapa'**
  String get nuevaPropiedadMiniaturaAccesible;

  /// No description provided for @nuevaPropiedadFaltaNombre.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre de la propiedad.'**
  String get nuevaPropiedadFaltaNombre;

  /// No description provided for @nuevaPropiedadFaltaHectareas.
  ///
  /// In es, this message translates to:
  /// **'Escribe las hectáreas.'**
  String get nuevaPropiedadFaltaHectareas;

  /// No description provided for @nuevaPropiedadSalirPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Salir sin guardar?'**
  String get nuevaPropiedadSalirPregunta;

  /// No description provided for @nuevaPropiedadSalirAviso.
  ///
  /// In es, this message translates to:
  /// **'Lo que escribiste de esta propiedad se perderá.'**
  String get nuevaPropiedadSalirAviso;

  /// No description provided for @nuevaPropiedadSeguir.
  ///
  /// In es, this message translates to:
  /// **'Seguir aquí'**
  String get nuevaPropiedadSeguir;

  /// No description provided for @nuevaPropiedadSalir.
  ///
  /// In es, this message translates to:
  /// **'Salir'**
  String get nuevaPropiedadSalir;

  /// No description provided for @nuevaPropiedadAyudaMapa.
  ///
  /// In es, this message translates to:
  /// **'Mueve el mapa hasta que el pin quede sobre la entrada del campo.'**
  String get nuevaPropiedadAyudaMapa;

  /// No description provided for @nuevaPropiedadMapaAccesible.
  ///
  /// In es, this message translates to:
  /// **'Mapa para ubicar la propiedad: el pin del centro marca el punto. Mueve el mapa con el buscador o con «Usar mi ubicación» hasta dejar el pin en la entrada del campo.'**
  String get nuevaPropiedadMapaAccesible;

  /// No description provided for @nuevaPropiedadCoordenadasAccesible.
  ///
  /// In es, this message translates to:
  /// **'Coordenadas del punto: {coordenadas}'**
  String nuevaPropiedadCoordenadasAccesible(String coordenadas);

  /// No description provided for @nuevaPropiedadUbicacionMarcada.
  ///
  /// In es, this message translates to:
  /// **'Ubicación marcada'**
  String get nuevaPropiedadUbicacionMarcada;

  /// No description provided for @nuevaPropiedadNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get nuevaPropiedadNombre;

  /// No description provided for @nuevaPropiedadNombreEjemplo.
  ///
  /// In es, this message translates to:
  /// **'El Palmar'**
  String get nuevaPropiedadNombreEjemplo;

  /// No description provided for @nuevaPropiedadHectareas.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas'**
  String get nuevaPropiedadHectareas;

  /// No description provided for @nuevaPropiedadHa.
  ///
  /// In es, this message translates to:
  /// **'ha'**
  String get nuevaPropiedadHa;

  /// No description provided for @nuevaPropiedadHectareasInvalidas.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número mayor que 0, por ejemplo 120 o 85,5.'**
  String get nuevaPropiedadHectareasInvalidas;

  /// No description provided for @nuevaPropiedadDepartamento.
  ///
  /// In es, this message translates to:
  /// **'Departamento'**
  String get nuevaPropiedadDepartamento;

  /// No description provided for @nuevaPropiedadProvincia.
  ///
  /// In es, this message translates to:
  /// **'Provincia'**
  String get nuevaPropiedadProvincia;

  /// No description provided for @nuevaPropiedadDepartamentoElegir.
  ///
  /// In es, this message translates to:
  /// **'Elige'**
  String get nuevaPropiedadDepartamentoElegir;

  /// No description provided for @nuevaPropiedadProvinciaElegir.
  ///
  /// In es, this message translates to:
  /// **'Elige'**
  String get nuevaPropiedadProvinciaElegir;

  /// No description provided for @nuevaPropiedadProvinciaPrimero.
  ///
  /// In es, this message translates to:
  /// **'Elige primero el departamento'**
  String get nuevaPropiedadProvinciaPrimero;

  /// No description provided for @nuevaPropiedadDepartamentoPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿En qué departamento queda?'**
  String get nuevaPropiedadDepartamentoPregunta;

  /// No description provided for @nuevaPropiedadProvinciaPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿En qué provincia queda?'**
  String get nuevaPropiedadProvinciaPregunta;

  /// No description provided for @nuevaPropiedadFaltaDepartamento.
  ///
  /// In es, this message translates to:
  /// **'Elige el departamento.'**
  String get nuevaPropiedadFaltaDepartamento;

  /// No description provided for @nuevaPropiedadFaltaProvincia.
  ///
  /// In es, this message translates to:
  /// **'Elige la provincia.'**
  String get nuevaPropiedadFaltaProvincia;

  /// No description provided for @nuevaPropiedadMunicipio.
  ///
  /// In es, this message translates to:
  /// **'Municipio'**
  String get nuevaPropiedadMunicipio;

  /// No description provided for @nuevaPropiedadMunicipioElegir.
  ///
  /// In es, this message translates to:
  /// **'Elige'**
  String get nuevaPropiedadMunicipioElegir;

  /// No description provided for @nuevaPropiedadMunicipioPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿En qué municipio queda?'**
  String get nuevaPropiedadMunicipioPregunta;

  /// No description provided for @nuevaPropiedadUbicacionAyuda.
  ///
  /// In es, this message translates to:
  /// **'Se completan con el punto del mapa. Cámbialos si no son los correctos.'**
  String get nuevaPropiedadUbicacionAyuda;

  /// No description provided for @nuevaPropiedadZonaDesconocida.
  ///
  /// In es, this message translates to:
  /// **'No reconocimos la zona de este punto. Elige el departamento y la provincia.'**
  String get nuevaPropiedadZonaDesconocida;

  /// No description provided for @nuevaPropiedadUbicacionCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando departamentos y provincias…'**
  String get nuevaPropiedadUbicacionCargando;

  /// No description provided for @nuevaPropiedadUbicacionError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar los departamentos y provincias. Revisa tu conexión y vuelve a intentarlo: sin la ubicación no se puede guardar la propiedad.'**
  String get nuevaPropiedadUbicacionError;

  /// No description provided for @nuevaPropiedadUbicacionReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get nuevaPropiedadUbicacionReintentar;

  /// No description provided for @nuevaPropiedadComoLlegar.
  ///
  /// In es, this message translates to:
  /// **'Cómo se llega'**
  String get nuevaPropiedadComoLlegar;

  /// No description provided for @nuevaPropiedadComoLlegarEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Tranca, camino, referencias…'**
  String get nuevaPropiedadComoLlegarEjemplo;

  /// No description provided for @nuevaPropiedadGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar propiedad'**
  String get nuevaPropiedadGuardar;

  /// No description provided for @nuevaPropiedadSinRed.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión y la propiedad no se guardó. Revisa tu señal y vuelve a intentarlo: lo que escribiste se conserva.'**
  String get nuevaPropiedadSinRed;

  /// No description provided for @nuevaPropiedadErrorGeneral.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar la propiedad. Vuelve a intentarlo en un momento.'**
  String get nuevaPropiedadErrorGeneral;

  /// No description provided for @perfilProveedorRolOperador.
  ///
  /// In es, this message translates to:
  /// **'Operador'**
  String get perfilProveedorRolOperador;

  /// No description provided for @perfilProveedorAjustes.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get perfilProveedorAjustes;

  /// No description provided for @perfilProveedorSinCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Todavía sin calificaciones'**
  String get perfilProveedorSinCalificaciones;

  /// No description provided for @perfilProveedorServicios.
  ///
  /// In es, this message translates to:
  /// **'{n} servicios'**
  String perfilProveedorServicios(int n);

  /// No description provided for @perfilProveedorDronesUno.
  ///
  /// In es, this message translates to:
  /// **'1 dron'**
  String get perfilProveedorDronesUno;

  /// No description provided for @perfilProveedorDronesVarios.
  ///
  /// In es, this message translates to:
  /// **'{n} drones'**
  String perfilProveedorDronesVarios(int n);

  /// No description provided for @perfilProveedorHectareasMes.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas por mes'**
  String get perfilProveedorHectareasMes;

  /// No description provided for @perfilProveedorHectareasVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes hectáreas'**
  String get perfilProveedorHectareasVacioTitulo;

  /// No description provided for @perfilProveedorHectareasVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando termines un trabajo, verás aquí cuántas hectáreas hiciste cada mes.'**
  String get perfilProveedorHectareasVacioDetalle;

  /// No description provided for @perfilProveedorHectareasVerSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Ver solicitudes'**
  String get perfilProveedorHectareasVerSolicitudes;

  /// No description provided for @perfilProveedorHectareasTotal.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} en los últimos {meses} meses'**
  String perfilProveedorHectareasTotal(String hectareas, int meses);

  /// No description provided for @perfilProveedorCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Calificaciones recibidas'**
  String get perfilProveedorCalificaciones;

  /// No description provided for @perfilProveedorResenasVacio.
  ///
  /// In es, this message translates to:
  /// **'Las calificaciones de tus clientes aparecen aquí después de cada servicio.'**
  String get perfilProveedorResenasVacio;

  /// No description provided for @perfilProveedorErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu perfil'**
  String get perfilProveedorErrorTitulo;

  /// No description provided for @perfilProveedorErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu conexión y vuelve a intentarlo.'**
  String get perfilProveedorErrorDetalle;

  /// No description provided for @perfilProveedorAvisosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Nuevas solicitudes, mensajes y ofertas'**
  String get perfilProveedorAvisosDetalle;

  /// No description provided for @perfilPublicoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Perfil del operador'**
  String get perfilPublicoTitulo;

  /// No description provided for @perfilPublicoOfertaPara.
  ///
  /// In es, this message translates to:
  /// **'Oferta para {lote}'**
  String perfilPublicoOfertaPara(String lote);

  /// No description provided for @perfilPublicoEstadCalificacion.
  ///
  /// In es, this message translates to:
  /// **'calificación'**
  String get perfilPublicoEstadCalificacion;

  /// No description provided for @perfilPublicoEstadResenas.
  ///
  /// In es, this message translates to:
  /// **'calificaciones'**
  String get perfilPublicoEstadResenas;

  /// No description provided for @perfilPublicoEstadCumplimiento.
  ///
  /// In es, this message translates to:
  /// **'cancelaciones'**
  String get perfilPublicoEstadCumplimiento;

  /// No description provided for @perfilPublicoEquipo.
  ///
  /// In es, this message translates to:
  /// **'EQUIPO'**
  String get perfilPublicoEquipo;

  /// No description provided for @perfilPublicoDron.
  ///
  /// In es, this message translates to:
  /// **'{dron} · {litros} L'**
  String perfilPublicoDron(String dron, String litros);

  /// No description provided for @perfilPublicoSinDron.
  ///
  /// In es, this message translates to:
  /// **'Este operador aún no muestra su dron.'**
  String get perfilPublicoSinDron;

  /// No description provided for @perfilPublicoSuOferta.
  ///
  /// In es, this message translates to:
  /// **'Su oferta'**
  String get perfilPublicoSuOferta;

  /// No description provided for @perfilPublicoTotal.
  ///
  /// In es, this message translates to:
  /// **'total {monto}'**
  String perfilPublicoTotal(String monto);

  /// No description provided for @perfilPublicoElegir.
  ///
  /// In es, this message translates to:
  /// **'Elegir'**
  String get perfilPublicoElegir;

  /// No description provided for @perfilPublicoVerPerfil.
  ///
  /// In es, this message translates to:
  /// **'Ver perfil'**
  String get perfilPublicoVerPerfil;

  /// No description provided for @perfilPublicoFotoDe.
  ///
  /// In es, this message translates to:
  /// **'Foto de {nombre}'**
  String perfilPublicoFotoDe(String nombre);

  /// No description provided for @contactosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Contactos de referencia'**
  String get contactosTitulo;

  /// No description provided for @contactosIntro.
  ///
  /// In es, this message translates to:
  /// **'Números a los que también te pueden llamar. Solo los ve la otra parte cuando acuerdan un trabajo.'**
  String get contactosIntro;

  /// No description provided for @contactosAvisar.
  ///
  /// In es, this message translates to:
  /// **'Avisa a esa persona antes de registrarla.'**
  String get contactosAvisar;

  /// No description provided for @contactosVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes contactos. Agrega a un ayudante o tu otro número, por si no contestas.'**
  String get contactosVacio;

  /// No description provided for @contactosContador.
  ///
  /// In es, this message translates to:
  /// **'{n} de {maximo}'**
  String contactosContador(int n, int maximo);

  /// No description provided for @contactosLleno.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes {maximo} contactos, el máximo. Para agregar otro, elimina uno.'**
  String contactosLleno(int maximo);

  /// No description provided for @contactosAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar contacto'**
  String get contactosAgregar;

  /// No description provided for @contactosEditar.
  ///
  /// In es, this message translates to:
  /// **'Editar contacto'**
  String get contactosEditar;

  /// No description provided for @contactosNuevo.
  ///
  /// In es, this message translates to:
  /// **'Nuevo contacto'**
  String get contactosNuevo;

  /// No description provided for @contactosNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get contactosNombre;

  /// No description provided for @contactosCelular.
  ///
  /// In es, this message translates to:
  /// **'Número de celular'**
  String get contactosCelular;

  /// No description provided for @contactosGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get contactosGuardar;

  /// No description provided for @contactosCancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get contactosCancelar;

  /// No description provided for @contactosQuitar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar contacto'**
  String get contactosQuitar;

  /// No description provided for @contactosQuitarPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar a {nombre}?'**
  String contactosQuitarPregunta(String nombre);

  /// No description provided for @contactosQuitarAviso.
  ///
  /// In es, this message translates to:
  /// **'La otra parte ya no verá este número.'**
  String get contactosQuitarAviso;

  /// No description provided for @contactosErrorNombre.
  ///
  /// In es, this message translates to:
  /// **'Escribe el nombre.'**
  String get contactosErrorNombre;

  /// No description provided for @contactosSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se guardó nada; vuelve a intentarlo cuando tengas señal.'**
  String get contactosSinConexion;

  /// No description provided for @contactosErrorGuardar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el contacto. Vuelve a intentarlo.'**
  String get contactosErrorGuardar;

  /// No description provided for @contactosFilaSemantica.
  ///
  /// In es, this message translates to:
  /// **'{nombre}, {celular}'**
  String contactosFilaSemantica(String nombre, String celular);

  /// No description provided for @contactosPerfilFila.
  ///
  /// In es, this message translates to:
  /// **'Contactos de referencia'**
  String get contactosPerfilFila;

  /// No description provided for @contactosPerfilDetalle.
  ///
  /// In es, this message translates to:
  /// **'Otros números para ubicarte'**
  String get contactosPerfilDetalle;

  /// No description provided for @tratoNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Este trato no está disponible por ahora. Elige otra opción.'**
  String get tratoNoDisponible;

  /// No description provided for @trabajoOtrosNumeros.
  ///
  /// In es, this message translates to:
  /// **'Otros números'**
  String get trabajoOtrosNumeros;

  /// No description provided for @numeroCopiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar número'**
  String get numeroCopiar;

  /// No description provided for @numeroCopiado.
  ///
  /// In es, this message translates to:
  /// **'Número copiado'**
  String get numeroCopiado;

  /// No description provided for @numeroWhatsApp.
  ///
  /// In es, this message translates to:
  /// **'Escribir por WhatsApp'**
  String get numeroWhatsApp;

  /// No description provided for @numeroWhatsAppFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir WhatsApp. Copia el número {telefono}.'**
  String numeroWhatsAppFallo(String telefono);

  /// No description provided for @detalleHectareasCampo.
  ///
  /// In es, this message translates to:
  /// **'Detalle de tus hectáreas'**
  String get detalleHectareasCampo;

  /// No description provided for @detalleHectareasEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ejemplo: son 3 lotes, dos juntos de 20 ha y uno aparte de 10 ha cruzando el camino.'**
  String get detalleHectareasEjemplo;

  /// No description provided for @detalleHectareasRotulo.
  ///
  /// In es, this message translates to:
  /// **'Detalle de las hectáreas'**
  String get detalleHectareasRotulo;

  /// No description provided for @registroClienteTitulo.
  ///
  /// In es, this message translates to:
  /// **'Registro de cliente'**
  String get registroClienteTitulo;

  /// No description provided for @registroClientePasoDatos.
  ///
  /// In es, this message translates to:
  /// **'Tus datos'**
  String get registroClientePasoDatos;

  /// No description provided for @registroClientePasoEmpresa.
  ///
  /// In es, this message translates to:
  /// **'Empresa'**
  String get registroClientePasoEmpresa;

  /// No description provided for @registroClienteApoyoDatos.
  ///
  /// In es, this message translates to:
  /// **'Cómo te llamas y con qué ingresarás. Toma menos de un minuto.'**
  String get registroClienteApoyoDatos;

  /// No description provided for @registroClienteApoyoEmpresa.
  ///
  /// In es, this message translates to:
  /// **'Si publicas a nombre de una empresa, agrégala. Si no, déjalo así y crea tu cuenta.'**
  String get registroClienteApoyoEmpresa;

  /// No description provided for @registroClienteContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get registroClienteContinuar;

  /// No description provided for @registroEmpresaInterruptor.
  ///
  /// In es, this message translates to:
  /// **'Asociar a una empresa'**
  String get registroEmpresaInterruptor;

  /// No description provided for @registroEmpresaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Si publicas lotes a nombre de una empresa, agrégala. Tú quedas como su contacto principal.'**
  String get registroEmpresaAyuda;

  /// No description provided for @registroEmpresaRazon.
  ///
  /// In es, this message translates to:
  /// **'Razón social'**
  String get registroEmpresaRazon;

  /// No description provided for @registroEmpresaDocumento.
  ///
  /// In es, this message translates to:
  /// **'NIT'**
  String get registroEmpresaDocumento;

  /// No description provided for @registroEmpresaCargo.
  ///
  /// In es, this message translates to:
  /// **'Tu cargo en la empresa (opcional)'**
  String get registroEmpresaCargo;

  /// No description provided for @registroEmpresaContactoNota.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre y teléfono quedan como contacto principal. Después puedes agregar a otras personas desde tu perfil.'**
  String get registroEmpresaContactoNota;

  /// Etiqueta del campo de correo en el registro de las dos apps (obligatorio para la API).
  ///
  /// In es, this message translates to:
  /// **'Correo de respaldo'**
  String get registroCorreoEtiqueta;

  /// No description provided for @registroCorreoVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribe un correo de respaldo.'**
  String get registroCorreoVacio;

  /// No description provided for @registroCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Revisa el correo. Ejemplo: ana.roca@correo.bo'**
  String get registroCorreoInvalido;

  /// No description provided for @registroLegalTitulo.
  ///
  /// In es, this message translates to:
  /// **'Antes de crear tu cuenta'**
  String get registroLegalTitulo;

  /// Casilla obligatoria del registro; la edad la entrega GET /api/legal/vigentes.
  ///
  /// In es, this message translates to:
  /// **'Soy mayor de {edad} años'**
  String registroLegalMayorDeEdad(int edad);

  /// No description provided for @registroLegalMayorDeEdadFalta.
  ///
  /// In es, this message translates to:
  /// **'Para usar AgroYa debes ser mayor de {edad} años.'**
  String registroLegalMayorDeEdadFalta(int edad);

  /// Casilla obligatoria del registro. {terminos} y {privacidad} son enlaces a cada documento: registroLegalAceptoTerminos y registroLegalPrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Acepto los {terminos} y la {privacidad}'**
  String registroLegalAcepto(String terminos, String privacidad);

  /// No description provided for @registroLegalAceptoTerminos.
  ///
  /// In es, this message translates to:
  /// **'Términos'**
  String get registroLegalAceptoTerminos;

  /// No description provided for @registroLegalAceptoFalta.
  ///
  /// In es, this message translates to:
  /// **'Acepta los Términos y la Política de privacidad para crear tu cuenta.'**
  String get registroLegalAceptoFalta;

  /// No description provided for @registroLegalTerminos.
  ///
  /// In es, this message translates to:
  /// **'Términos y condiciones'**
  String get registroLegalTerminos;

  /// No description provided for @registroLegalPrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get registroLegalPrivacidad;

  /// No description provided for @registroLegalVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} · vigente desde el {fecha}'**
  String registroLegalVersion(String version, String fecha);

  /// No description provided for @registroLegalVersionSinFecha.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String registroLegalVersionSinFecha(String version);

  /// No description provided for @registroLegalAbrirEnNavegador.
  ///
  /// In es, this message translates to:
  /// **'Para leerla, copia la dirección y ábrela en el navegador de tu teléfono.'**
  String get registroLegalAbrirEnNavegador;

  /// No description provided for @registroLegalCopiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar la dirección'**
  String get registroLegalCopiar;

  /// No description provided for @registroLegalCopiada.
  ///
  /// In es, this message translates to:
  /// **'Dirección copiada'**
  String get registroLegalCopiada;

  /// No description provided for @registroLegalCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando los términos y la política de privacidad'**
  String get registroLegalCargando;

  /// No description provided for @registroLegalSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Necesitas conexión para registrarte. Revisa tu señal y vuelve a intentarlo.'**
  String get registroLegalSinConexion;

  /// No description provided for @registroLegalError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar los términos y la política de privacidad. Vuelve a intentarlo.'**
  String get registroLegalError;

  /// No description provided for @registroLegalReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get registroLegalReintentar;

  /// No description provided for @documentoLegalCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando el documento'**
  String get documentoLegalCargando;

  /// No description provided for @documentoLegalSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión no podemos mostrar este documento. Conéctate a internet y vuelve a intentarlo.'**
  String get documentoLegalSinConexion;

  /// No description provided for @documentoLegalError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar el documento. Vuelve a intentarlo.'**
  String get documentoLegalError;

  /// No description provided for @documentoLegalDesdeCache.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: ves la última versión guardada en tu teléfono. Conéctate para ver si hay una más reciente.'**
  String get documentoLegalDesdeCache;

  /// No description provided for @reaceptacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Antes de empezar'**
  String get reaceptacionTitulo;

  /// No description provided for @reaceptacionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Lee y acepta los términos y la política de privacidad para usar AgroYa. Te lo pedimos una sola vez.'**
  String get reaceptacionDetalle;

  /// No description provided for @reaceptacionCambiaron.
  ///
  /// In es, this message translates to:
  /// **'Los textos cambiaron mientras los leías. Revisa las versiones nuevas y acéptalas.'**
  String get reaceptacionCambiaron;

  /// No description provided for @reaceptacionAlContinuar.
  ///
  /// In es, this message translates to:
  /// **'Al tocar «Aceptar y continuar» aceptas los documentos de arriba.'**
  String get reaceptacionAlContinuar;

  /// No description provided for @reaceptacionAceptar.
  ///
  /// In es, this message translates to:
  /// **'Aceptar y continuar'**
  String get reaceptacionAceptar;

  /// No description provided for @reaceptacionAceptando.
  ///
  /// In es, this message translates to:
  /// **'Guardando'**
  String get reaceptacionAceptando;

  /// No description provided for @reaceptacionVerificando.
  ///
  /// In es, this message translates to:
  /// **'Revisando tu cuenta'**
  String get reaceptacionVerificando;

  /// No description provided for @reaceptacionSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu señal y vuelve a intentarlo.'**
  String get reaceptacionSinConexion;

  /// No description provided for @reaceptacionError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar tu aceptación. Vuelve a intentarlo.'**
  String get reaceptacionError;

  /// No description provided for @registroLegalCambiaron.
  ///
  /// In es, this message translates to:
  /// **'Los términos cambiaron, revísalos y acéptalos de nuevo.'**
  String get registroLegalCambiaron;

  /// No description provided for @chatTitulo.
  ///
  /// In es, this message translates to:
  /// **'Chat con el operador'**
  String get chatTitulo;

  /// No description provided for @chatHoy.
  ///
  /// In es, this message translates to:
  /// **'HOY'**
  String get chatHoy;

  /// No description provided for @chatCabecera.
  ///
  /// In es, this message translates to:
  /// **'{lote} · {estado}'**
  String chatCabecera(String lote, String estado);

  /// No description provided for @chatFotoDe.
  ///
  /// In es, this message translates to:
  /// **'Foto de {nombre}'**
  String chatFotoDe(String nombre);

  /// No description provided for @chatVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay mensajes'**
  String get chatVacioTitulo;

  /// No description provided for @chatVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Escríbele al operador para coordinar el día de la visita y los accesos al lote.'**
  String get chatVacioDetalle;

  /// No description provided for @chatVacioCerradoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Este chat quedó sin mensajes'**
  String get chatVacioCerradoTitulo;

  /// No description provided for @chatVacioCerradoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Nadie escribió antes de que se cerrara.'**
  String get chatVacioCerradoDetalle;

  /// No description provided for @chatSinConexionAviso.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Los mensajes nuevos llegan cuando vuelva la señal.'**
  String get chatSinConexionAviso;

  /// No description provided for @chatCerradoAviso.
  ///
  /// In es, this message translates to:
  /// **'Este chat quedó como historial: puedes leerlo, pero ya no escribir. Si algo salió mal, reclama a soporte; revisará esta conversación como prueba.'**
  String get chatCerradoAviso;

  /// No description provided for @chatCerradoAvisoSinReclamo.
  ///
  /// In es, this message translates to:
  /// **'Este chat quedó como historial: ya no se puede escribir.'**
  String get chatCerradoAvisoSinReclamo;

  /// No description provided for @chatReclamarSoporte.
  ///
  /// In es, this message translates to:
  /// **'Reclamar a soporte'**
  String get chatReclamarSoporte;

  /// No description provided for @chatEscribe.
  ///
  /// In es, this message translates to:
  /// **'Escribe un mensaje'**
  String get chatEscribe;

  /// No description provided for @chatEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get chatEnviar;

  /// No description provided for @chatEnviarSemantica.
  ///
  /// In es, this message translates to:
  /// **'Enviar mensaje'**
  String get chatEnviarSemantica;

  /// No description provided for @chatEnviando.
  ///
  /// In es, this message translates to:
  /// **'Enviando'**
  String get chatEnviando;

  /// No description provided for @chatAdjuntar.
  ///
  /// In es, this message translates to:
  /// **'Enviar una foto'**
  String get chatAdjuntar;

  /// No description provided for @chatFotoCamara.
  ///
  /// In es, this message translates to:
  /// **'Tomar una foto'**
  String get chatFotoCamara;

  /// No description provided for @chatFotoGaleria.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get chatFotoGaleria;

  /// No description provided for @chatFalloSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tu mensaje sigue aquí; envíalo cuando vuelva la señal.'**
  String get chatFalloSinConexion;

  /// No description provided for @chatFalloCerrado.
  ///
  /// In es, this message translates to:
  /// **'El chat se cerró y no se envió tu mensaje.'**
  String get chatFalloCerrado;

  /// No description provided for @chatFalloDesconocido.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviarlo. Tu mensaje sigue aquí; vuelve a intentarlo.'**
  String get chatFalloDesconocido;

  /// No description provided for @chatFalloFoto.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar la foto. Vuelve a intentarlo.'**
  String get chatFalloFoto;

  /// No description provided for @chatAutorTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get chatAutorTu;

  /// No description provided for @chatAutorOperador.
  ///
  /// In es, this message translates to:
  /// **'Operador'**
  String get chatAutorOperador;

  /// No description provided for @chatMensajeSemantica.
  ///
  /// In es, this message translates to:
  /// **'{autor}, {hora}: {texto}'**
  String chatMensajeSemantica(String autor, String hora, String texto);

  /// No description provided for @chatFotoSemantica.
  ///
  /// In es, this message translates to:
  /// **'{autor}, {hora}: foto. {pie}'**
  String chatFotoSemantica(String autor, String hora, String pie);

  /// No description provided for @contactoOperadorTitulo.
  ///
  /// In es, this message translates to:
  /// **'Persona de contacto'**
  String get contactoOperadorTitulo;

  /// No description provided for @estadoReintentarAhora.
  ///
  /// In es, this message translates to:
  /// **'Reintentar ahora'**
  String get estadoReintentarAhora;

  /// No description provided for @estadoSinSenalBanner.
  ///
  /// In es, this message translates to:
  /// **'reintentando'**
  String get estadoSinSenalBanner;

  /// No description provided for @estadoSinConexionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get estadoSinConexionTitulo;

  /// No description provided for @estadoSinConexionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Necesitamos señal para cargar {queNoCargo}. Revisa tu conexión y vuelve a intentarlo.'**
  String estadoSinConexionDetalle(String queNoCargo);

  /// No description provided for @estadoErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal'**
  String get estadoErrorTitulo;

  /// No description provided for @estadoErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar {queNoCargo}. Vuelve a intentarlo en un momento.'**
  String estadoErrorDetalle(String queNoCargo);

  /// No description provided for @estadoTablaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Qué funciona sin red'**
  String get estadoTablaTitulo;

  /// No description provided for @estadoTablaFotos.
  ///
  /// In es, this message translates to:
  /// **'Fotos y avance'**
  String get estadoTablaFotos;

  /// No description provided for @estadoTablaFuncionan.
  ///
  /// In es, this message translates to:
  /// **'Funcionan sin red'**
  String get estadoTablaFuncionan;

  /// No description provided for @estadoTablaOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas y chat'**
  String get estadoTablaOfertas;

  /// No description provided for @estadoTablaRequieren.
  ///
  /// In es, this message translates to:
  /// **'Requieren red'**
  String get estadoTablaRequieren;

  /// No description provided for @estadoErrorEstaPantalla.
  ///
  /// In es, this message translates to:
  /// **'esta pantalla'**
  String get estadoErrorEstaPantalla;

  /// No description provided for @envioErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No se envió tu solicitud'**
  String get envioErrorTitulo;

  /// No description provided for @envioErrorDetalleSinRed.
  ///
  /// In es, this message translates to:
  /// **'Lo que escribiste sigue aquí. Cuando vuelva la señal, toca «Reintentar ahora»: no se publica dos veces.'**
  String get envioErrorDetalleSinRed;

  /// No description provided for @envioErrorDetalleRechazo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos publicarla. Lo que escribiste sigue aquí.'**
  String get envioErrorDetalleRechazo;

  /// No description provided for @envioErrorUbicacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Falta la ubicación de tu propiedad'**
  String get envioErrorUbicacionTitulo;

  /// No description provided for @envioErrorUbicacionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Para publicar necesitamos el departamento y la provincia de la propiedad. Complétalos y vuelve a publicar: lo que escribiste sigue aquí.'**
  String get envioErrorUbicacionDetalle;

  /// No description provided for @envioErrorUbicacionAccion.
  ///
  /// In es, this message translates to:
  /// **'Completar ubicación'**
  String get envioErrorUbicacionAccion;

  /// No description provided for @envioErrorUbicacionNoEncontrada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la propiedad. Revisa tu conexión y vuelve a intentarlo.'**
  String get envioErrorUbicacionNoEncontrada;

  /// No description provided for @envioErrorVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver al formulario'**
  String get envioErrorVolver;

  /// No description provided for @listaVerLotesMapa.
  ///
  /// In es, this message translates to:
  /// **'Ver lotes en el mapa'**
  String get listaVerLotesMapa;

  /// No description provided for @redSinSenalTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sin señal'**
  String get redSinSenalTitulo;

  /// No description provided for @redSinSenalMensaje.
  ///
  /// In es, this message translates to:
  /// **'lo que ya cargaste sigue a la vista. Publicar u ofertar necesita red.'**
  String get redSinSenalMensaje;

  /// No description provided for @componentesCalificacion.
  ///
  /// In es, this message translates to:
  /// **'Calificación: {valor} de 5'**
  String componentesCalificacion(int valor);

  /// No description provided for @componentesPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'Bs {valor} por hectárea'**
  String componentesPorHectarea(String valor);

  /// No description provided for @componentesBs.
  ///
  /// In es, this message translates to:
  /// **'Bs {valor}'**
  String componentesBs(String valor);

  /// No description provided for @componentesRonda.
  ///
  /// In es, this message translates to:
  /// **'Ronda {hechas} de {total}'**
  String componentesRonda(int hechas, int total);

  /// No description provided for @componentesRonda2.
  ///
  /// In es, this message translates to:
  /// **'RONDA {hechas}/{total}'**
  String componentesRonda2(int hechas, int total);

  /// No description provided for @componentesVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get componentesVolver;

  /// No description provided for @componentesCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando'**
  String get componentesCargando;

  /// No description provided for @componentesSincronizacion.
  ///
  /// In es, this message translates to:
  /// **'Sincronización: {texto}'**
  String componentesSincronizacion(String texto);

  /// No description provided for @componentesArrastraParaVerMas.
  ///
  /// In es, this message translates to:
  /// **'Arrastra para ver más o menos'**
  String get componentesArrastraParaVerMas;

  /// No description provided for @componentesAgroya.
  ///
  /// In es, this message translates to:
  /// **'AgroYa'**
  String get componentesAgroya;

  /// No description provided for @componentesOfertaServicioQuedanPara.
  ///
  /// In es, this message translates to:
  /// **'Oferta de servicio: {titulo}, {monto}, quedan {tiempo} para responder'**
  String componentesOfertaServicioQuedanPara(
    String titulo,
    String monto,
    String tiempo,
  );

  /// No description provided for @componentesPago.
  ///
  /// In es, this message translates to:
  /// **'PAGO'**
  String get componentesPago;

  /// No description provided for @componentesSinConexionParaResponder.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Para responder necesitas red.'**
  String get componentesSinConexionParaResponder;

  /// No description provided for @componentesRechazar.
  ///
  /// In es, this message translates to:
  /// **'Rechazar'**
  String get componentesRechazar;

  /// No description provided for @componentesVerDetalleMapa.
  ///
  /// In es, this message translates to:
  /// **'Ver detalle y mapa'**
  String get componentesVerDetalleMapa;

  /// No description provided for @componentesElegido.
  ///
  /// In es, this message translates to:
  /// **'ELEGIDO'**
  String get componentesElegido;

  /// No description provided for @componentesPedido.
  ///
  /// In es, this message translates to:
  /// **'Solicitud {numero}, {estado}'**
  String componentesPedido(String numero, String estado);

  /// No description provided for @componentesRondaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Ronda {ronda} de {totalRondas}, {autor}: {precio} bolivianos por hectárea, total {total} bolivianos{nota}{turno}'**
  String componentesRondaSemantica(
    Object ronda,
    Object totalRondas,
    String autor,
    Object precio,
    Object total,
    String nota,
    String turno,
  );

  /// No description provided for @componentesNotaSufijo.
  ///
  /// In es, this message translates to:
  /// **', {nota}'**
  String componentesNotaSufijo(String nota);

  /// No description provided for @componentesTurnoSufijo.
  ///
  /// In es, this message translates to:
  /// **', turno de responder'**
  String get componentesTurnoSufijo;

  /// No description provided for @componentesOperadorMinuscula.
  ///
  /// In es, this message translates to:
  /// **'operador'**
  String get componentesOperadorMinuscula;

  /// No description provided for @componentesClienteMinuscula.
  ///
  /// In es, this message translates to:
  /// **'cliente'**
  String get componentesClienteMinuscula;

  /// No description provided for @componentesOperadorMayuscula.
  ///
  /// In es, this message translates to:
  /// **'OPERADOR'**
  String get componentesOperadorMayuscula;

  /// No description provided for @componentesClienteMayuscula.
  ///
  /// In es, this message translates to:
  /// **'CLIENTE'**
  String get componentesClienteMayuscula;

  /// No description provided for @componentesHistorialRonda.
  ///
  /// In es, this message translates to:
  /// **'Ronda {numero}'**
  String componentesHistorialRonda(int numero);

  /// No description provided for @componentesHistorialTotal.
  ///
  /// In es, this message translates to:
  /// **'Total Bs'**
  String get componentesHistorialTotal;

  /// No description provided for @componentesHistorialVigente.
  ///
  /// In es, this message translates to:
  /// **'Vigente'**
  String get componentesHistorialVigente;

  /// No description provided for @componentesHistorialSemantica.
  ///
  /// In es, this message translates to:
  /// **'Ronda {numero}, {quien}: {precio} bolivianos por hectárea{total}{vigente}{nota}'**
  String componentesHistorialSemantica(
    int numero,
    String quien,
    String precio,
    String total,
    String vigente,
    String nota,
  );

  /// No description provided for @componentesHistorialTotalSufijo.
  ///
  /// In es, this message translates to:
  /// **', total {total} bolivianos'**
  String componentesHistorialTotalSufijo(String total);

  /// No description provided for @componentesHistorialVigenteSufijo.
  ///
  /// In es, this message translates to:
  /// **', oferta vigente'**
  String get componentesHistorialVigenteSufijo;

  /// No description provided for @componentesOfertaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Oferta de {operador}: {precio} bolivianos por hectárea, total {total} bolivianos{elegida}'**
  String componentesOfertaSemantica(
    String operador,
    Object precio,
    Object total,
    String elegida,
  );

  /// No description provided for @componentesElegidaSufijo.
  ///
  /// In es, this message translates to:
  /// **', elegida'**
  String get componentesElegidaSufijo;

  /// No description provided for @componentesCalificacionPromedioSemantica.
  ///
  /// In es, this message translates to:
  /// **'Calificación {valor} de 5{detalle}'**
  String componentesCalificacionPromedioSemantica(String valor, String detalle);

  /// No description provided for @componentesStepperSemantica.
  ///
  /// In es, this message translates to:
  /// **'{etiqueta}: {valor}{unidad}'**
  String componentesStepperSemantica(
    String etiqueta,
    Object valor,
    String unidad,
  );

  /// No description provided for @componentesStepperUnidad.
  ///
  /// In es, this message translates to:
  /// **' {unidad}'**
  String componentesStepperUnidad(String unidad);

  /// No description provided for @accesoFumigacionConDronesPedido.
  ///
  /// In es, this message translates to:
  /// **'Fumigación con drones cuando la necesites'**
  String get accesoFumigacionConDronesPedido;

  /// No description provided for @accesoSolicitaServicioSigueVuelo.
  ///
  /// In es, this message translates to:
  /// **'Solicita el servicio, sigue el vuelo en vivo y califica al operador.'**
  String get accesoSolicitaServicioSigueVuelo;

  /// No description provided for @accesoIngresaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Ingresa a tu cuenta'**
  String get accesoIngresaCuenta;

  /// No description provided for @accesoSolicitaServicioSigueloVivo.
  ///
  /// In es, this message translates to:
  /// **'Solicita un servicio y acuerda el precio con el operador.'**
  String get accesoSolicitaServicioSigueloVivo;

  /// No description provided for @accesoIngresar.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get accesoIngresar;

  /// No description provided for @accesoPrimeraVezAgroya.
  ///
  /// In es, this message translates to:
  /// **'¿Primera vez en AgroYa?'**
  String get accesoPrimeraVezAgroya;

  /// No description provided for @accesoCrearCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get accesoCrearCuenta;

  /// No description provided for @accesoNoTienesCuenta.
  ///
  /// In es, this message translates to:
  /// **'¿No tienes cuenta?'**
  String get accesoNoTienesCuenta;

  /// No description provided for @accesoComenzar.
  ///
  /// In es, this message translates to:
  /// **'Comenzar'**
  String get accesoComenzar;

  /// No description provided for @accesoTengoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Ya tengo cuenta'**
  String get accesoTengoCuenta;

  /// No description provided for @accesoSaltar.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get accesoSaltar;

  /// No description provided for @accesoPortada.
  ///
  /// In es, this message translates to:
  /// **'Portada {i} de {_portadas}'**
  String accesoPortada(int i, int _portadas);

  /// No description provided for @accesoHectareasPublicadas.
  ///
  /// In es, this message translates to:
  /// **'hectáreas publicadas'**
  String get accesoHectareasPublicadas;

  /// No description provided for @accesoPudimosAbrirSesion.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir tu sesión'**
  String get accesoPudimosAbrirSesion;

  /// No description provided for @accesoIntentaNuevoMomento.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get accesoIntentaNuevoMomento;

  /// No description provided for @accesoReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get accesoReintentar;

  /// Operador: se abrió la app sin red con la sesión guardada; no pide ingreso.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión sigue abierta. Cuando vuelva la señal, toca «Reintentar» para ingresar.'**
  String get accesoSinSenalSesionAbierta;

  /// No description provided for @accesoCreaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crea tu cuenta'**
  String get accesoCreaCuenta;

  /// No description provided for @accesoTomaMenosMinuto.
  ///
  /// In es, this message translates to:
  /// **'Toma menos de un minuto.'**
  String get accesoTomaMenosMinuto;

  /// No description provided for @accesoNombreCompleto.
  ///
  /// In es, this message translates to:
  /// **'Nombre completo'**
  String get accesoNombreCompleto;

  /// No description provided for @accesoTelefono.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get accesoTelefono;

  /// No description provided for @calificarGraciasPorCalificarServicio.
  ///
  /// In es, this message translates to:
  /// **'Gracias por calificar el servicio'**
  String get calificarGraciasPorCalificarServicio;

  /// No description provided for @calificarOmitir.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get calificarOmitir;

  /// No description provided for @calificarComentarioOpcional.
  ///
  /// In es, this message translates to:
  /// **'Comentario opcional'**
  String get calificarComentarioOpcional;

  /// No description provided for @comunAvance.
  ///
  /// In es, this message translates to:
  /// **'Avance: {etiqueta}'**
  String comunAvance(String etiqueta);

  /// No description provided for @comunPrecioPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'Precio por hectárea'**
  String get comunPrecioPorHectarea;

  /// No description provided for @comunBsHa.
  ///
  /// In es, this message translates to:
  /// **'Bs/ha'**
  String get comunBsHa;

  /// No description provided for @comunMensajeParaOperadorOpcional.
  ///
  /// In es, this message translates to:
  /// **'Mensaje para el operador (opcional)'**
  String get comunMensajeParaOperadorOpcional;

  /// No description provided for @comunAvanceSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Avance de la solicitud'**
  String get comunAvanceSolicitud;

  /// No description provided for @inicioSolicitudActiva.
  ///
  /// In es, this message translates to:
  /// **'Solicitud activa'**
  String get inicioSolicitudActiva;

  /// No description provided for @inicioCompararOfertas.
  ///
  /// In es, this message translates to:
  /// **'Comparar ofertas'**
  String get inicioCompararOfertas;

  /// No description provided for @inicioVerContrato.
  ///
  /// In es, this message translates to:
  /// **'Ver trabajo'**
  String get inicioVerContrato;

  /// No description provided for @inicioCalificar.
  ///
  /// In es, this message translates to:
  /// **'Calificar'**
  String get inicioCalificar;

  /// No description provided for @menuAbrir.
  ///
  /// In es, this message translates to:
  /// **'Abrir menú'**
  String get menuAbrir;

  /// No description provided for @menuMisPropiedades.
  ///
  /// In es, this message translates to:
  /// **'Mis propiedades'**
  String get menuMisPropiedades;

  /// No description provided for @menuMisServicios.
  ///
  /// In es, this message translates to:
  /// **'Mis solicitudes'**
  String get menuMisServicios;

  /// No description provided for @menuCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Calificaciones'**
  String get menuCalificaciones;

  /// No description provided for @menuPreferencias.
  ///
  /// In es, this message translates to:
  /// **'Preferencias'**
  String get menuPreferencias;

  /// No description provided for @inicioPublicarSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Publicar solicitud'**
  String get inicioPublicarSolicitud;

  /// No description provided for @inicioPublicarSolicitudDetalle.
  ///
  /// In es, this message translates to:
  /// **'Marca el terreno y propón tu precio'**
  String get inicioPublicarSolicitudDetalle;

  /// No description provided for @inicioAccesosRapidos.
  ///
  /// In es, this message translates to:
  /// **'Accesos rápidos'**
  String get inicioAccesosRapidos;

  /// No description provided for @inicioNotificacionesAcceso.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get inicioNotificacionesAcceso;

  /// No description provided for @inicioAyudaCliente.
  ///
  /// In es, this message translates to:
  /// **'Publica tu solicitud y recibe ofertas de operadores.'**
  String get inicioAyudaCliente;

  /// No description provided for @inicioQueQuieresFumigar.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres fumigar?'**
  String get inicioQueQuieresFumigar;

  /// No description provided for @inicioHistorial.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get inicioHistorial;

  /// No description provided for @menuMisCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Mis calificaciones'**
  String get menuMisCalificaciones;

  /// No description provided for @menuMisCultivos.
  ///
  /// In es, this message translates to:
  /// **'Mis cultivos'**
  String get menuMisCultivos;

  /// No description provided for @cultivosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis cultivos'**
  String get cultivosTitulo;

  /// No description provided for @cultivosErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus cultivos'**
  String get cultivosErrorTitulo;

  /// No description provided for @cultivosVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes cultivos'**
  String get cultivosVacioTitulo;

  /// No description provided for @cultivosVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando publiques una solicitud, el cultivo que elijas aparecerá aquí.'**
  String get cultivosVacioDetalle;

  /// No description provided for @cultivosSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 solicitud} other{{cantidad} solicitudes}}'**
  String cultivosSolicitudes(int cantidad);

  /// No description provided for @cultivosDetalleSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes con este cultivo'**
  String get cultivosDetalleSolicitudes;

  /// No description provided for @cultivosSeccionCultivos.
  ///
  /// In es, this message translates to:
  /// **'Cultivos'**
  String get cultivosSeccionCultivos;

  /// No description provided for @cultivosSeccionPasturas.
  ///
  /// In es, this message translates to:
  /// **'Pastos y potreros'**
  String get cultivosSeccionPasturas;

  /// No description provided for @cultivosDetalleResumen.
  ///
  /// In es, this message translates to:
  /// **'{solicitudes} · {hectareas}'**
  String cultivosDetalleResumen(String solicitudes, String hectareas);

  /// No description provided for @inicioHola.
  ///
  /// In es, this message translates to:
  /// **'Hola, {nombre}'**
  String inicioHola(String nombre);

  /// No description provided for @inicioPerfil.
  ///
  /// In es, this message translates to:
  /// **'Abrir mi perfil'**
  String get inicioPerfil;

  /// No description provided for @inicioPerfilSinFoto.
  ///
  /// In es, this message translates to:
  /// **'Abrir mi perfil y agregar tu foto'**
  String get inicioPerfilSinFoto;

  /// No description provided for @inicioPublicarLote.
  ///
  /// In es, this message translates to:
  /// **'Publicar lote'**
  String get inicioPublicarLote;

  /// No description provided for @inicioTienesSolicitudesCurso.
  ///
  /// In es, this message translates to:
  /// **'No tienes solicitudes en curso'**
  String get inicioTienesSolicitudesCurso;

  /// No description provided for @inicioTocaPublicarLoteMarca.
  ///
  /// In es, this message translates to:
  /// **'Toca «Publicar solicitud», marca tu terreno y compara las ofertas de los operadores.'**
  String get inicioTocaPublicarLoteMarca;

  /// No description provided for @inicioDescartarAviso.
  ///
  /// In es, this message translates to:
  /// **'Descartar notificación'**
  String get inicioDescartarAviso;

  /// No description provided for @inicioCalificasteCon.
  ///
  /// In es, this message translates to:
  /// **'Calificaste con {puntajeDelCliente} de 5'**
  String inicioCalificasteCon(int puntajeDelCliente);

  /// No description provided for @inicioReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get inicioReintentar;

  /// No description provided for @ofertasCompararOfertas.
  ///
  /// In es, this message translates to:
  /// **'Comparar ofertas'**
  String get ofertasCompararOfertas;

  /// No description provided for @ofertasEncontramosEstaSolicitud.
  ///
  /// In es, this message translates to:
  /// **'No encontramos esta solicitud'**
  String get ofertasEncontramosEstaSolicitud;

  /// No description provided for @ofertasVuelveSolicitudesAbrelaNuevo.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a «Solicitudes» y ábrela de nuevo.'**
  String get ofertasVuelveSolicitudesAbrelaNuevo;

  /// No description provided for @ofertasElegir.
  ///
  /// In es, this message translates to:
  /// **'¿Elegir a {nombre}?'**
  String ofertasElegir(String nombre);

  /// No description provided for @ofertasQuedanAcordadosPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'Quedan acordados {precioHa} por hectárea ({montoEstimado} estimados). Las demás ofertas se cierran y el operador recibe tu contacto.'**
  String ofertasQuedanAcordadosPorHectarea(
    String precioHa,
    String montoEstimado,
  );

  /// No description provided for @ofertasVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get ofertasVolver;

  /// No description provided for @ofertasElegirOperador.
  ///
  /// In es, this message translates to:
  /// **'Elegir operador'**
  String get ofertasElegirOperador;

  /// No description provided for @ofertasPideProponPrecioOperador.
  ///
  /// In es, this message translates to:
  /// **'Pide {precioHa}/ha. Propón tu precio; el operador puede aceptar o responder.'**
  String ofertasPideProponPrecioOperador(String precioHa);

  /// No description provided for @ofertasSinConexionVesUltimo.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.'**
  String get ofertasSinConexionVesUltimo;

  /// No description provided for @ofertasOfertasOrden.
  ///
  /// In es, this message translates to:
  /// **'OFERTAS · ORDEN: {etiqueta}'**
  String ofertasOfertasOrden(String etiqueta);

  /// No description provided for @ofertasElegir2.
  ///
  /// In es, this message translates to:
  /// **'Elegir a {primerNombre} · {montoEstimado}'**
  String ofertasElegir2(String primerNombre, String montoEstimado);

  /// No description provided for @ofertasContraofertar.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar'**
  String get ofertasContraofertar;

  /// No description provided for @ofertasRechazar.
  ///
  /// In es, this message translates to:
  /// **'Rechazar'**
  String get ofertasRechazar;

  /// No description provided for @ofertasUltimaRondaSoloPuedes.
  ///
  /// In es, this message translates to:
  /// **'Última ronda: solo puedes aceptarla o rechazarla.'**
  String get ofertasUltimaRondaSoloPuedes;

  /// No description provided for @ofertasEsperandoRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Esperando la respuesta de {primerNombre}'**
  String ofertasEsperandoRespuesta(String primerNombre);

  /// No description provided for @ofertasTodaviaHayOfertas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay ofertas'**
  String get ofertasTodaviaHayOfertas;

  /// No description provided for @ofertasLosOperadoresYaVen.
  ///
  /// In es, this message translates to:
  /// **'Los operadores ya ven tu solicitud. Cuando alguno ofrezca, te avisamos. Si tarda, puedes subir tu precio.'**
  String get ofertasLosOperadoresYaVen;

  /// No description provided for @ofertasFoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de {nombre}'**
  String ofertasFoto(String nombre);

  /// No description provided for @ofertasFotoDelDron.
  ///
  /// In es, this message translates to:
  /// **'Foto del dron {dron}'**
  String ofertasFotoDelDron(String dron);

  /// No description provided for @ofertasRondas.
  ///
  /// In es, this message translates to:
  /// **'Rondas'**
  String get ofertasRondas;

  /// No description provided for @ofertasRonda.
  ///
  /// In es, this message translates to:
  /// **'{precioHa}/ha · ronda {numero}'**
  String ofertasRonda(String precioHa, int numero);

  /// No description provided for @ofertasBsHa.
  ///
  /// In es, this message translates to:
  /// **'Bs {precioHa}/ha'**
  String ofertasBsHa(String precioHa);

  /// No description provided for @seguimientoCalificarOperador.
  ///
  /// In es, this message translates to:
  /// **'Calificar al operador'**
  String get seguimientoCalificarOperador;

  /// No description provided for @seguimientoSinConexionVesUltimo.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.'**
  String get seguimientoSinConexionVesUltimo;

  /// No description provided for @seguimientoFoto.
  ///
  /// In es, this message translates to:
  /// **'Foto de {nombre}'**
  String seguimientoFoto(String nombre);

  /// No description provided for @seguimientoOperador.
  ///
  /// In es, this message translates to:
  /// **'Tu operador'**
  String get seguimientoOperador;

  /// No description provided for @seguimientoChat.
  ///
  /// In es, this message translates to:
  /// **'Chat'**
  String get seguimientoChat;

  /// No description provided for @ofertasContraofertarA.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar a {nombre}'**
  String ofertasContraofertarA(String nombre);

  /// No description provided for @ofertasOfertaRecibida.
  ///
  /// In es, this message translates to:
  /// **'1 oferta recibida'**
  String get ofertasOfertaRecibida;

  /// No description provided for @ofertasOfertasRecibidas.
  ///
  /// In es, this message translates to:
  /// **'{recibidas} ofertas recibidas'**
  String ofertasOfertasRecibidas(int recibidas);

  /// No description provided for @ofertasLasOfertas.
  ///
  /// In es, this message translates to:
  /// **'las ofertas'**
  String get ofertasLasOfertas;

  /// No description provided for @ofertasEnviarContraoferta.
  ///
  /// In es, this message translates to:
  /// **'Enviar contraoferta'**
  String get ofertasEnviarContraoferta;

  /// No description provided for @ofertasPedido.
  ///
  /// In es, this message translates to:
  /// **'SOLICITUD #{id}'**
  String ofertasPedido(String id);

  /// No description provided for @ofertasSolicitudExpiroAbrelaNuevo.
  ///
  /// In es, this message translates to:
  /// **'La solicitud expiró. Ábrela de nuevo para recibir ofertas.'**
  String get ofertasSolicitudExpiroAbrelaNuevo;

  /// No description provided for @ofertasSolicitudCancelo.
  ///
  /// In es, this message translates to:
  /// **'La solicitud se canceló.'**
  String get ofertasSolicitudCancelo;

  /// No description provided for @ofertasElegisteOperadorParaEsta.
  ///
  /// In es, this message translates to:
  /// **'Ya elegiste a un operador para esta solicitud.'**
  String get ofertasElegisteOperadorParaEsta;

  /// No description provided for @ofertasOfertasCerradas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas cerradas'**
  String get ofertasOfertasCerradas;

  /// No description provided for @ofertasSinCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Sin calificaciones'**
  String get ofertasSinCalificaciones;

  /// No description provided for @ofertasAceptoPrecio.
  ///
  /// In es, this message translates to:
  /// **'Aceptó tu precio'**
  String get ofertasAceptoPrecio;

  /// No description provided for @ofertasContraoferta.
  ///
  /// In es, this message translates to:
  /// **'Tu contraoferta · R{numero}/{maximo}'**
  String ofertasContraoferta(int numero, int maximo);

  /// No description provided for @ofertasEnviamosContraofertaOperadorTiene.
  ///
  /// In es, this message translates to:
  /// **'Enviamos tu contraoferta. El operador tiene que responder.'**
  String get ofertasEnviamosContraofertaOperadorTiene;

  /// No description provided for @ofertasRechazasteOfertaLasDemas.
  ///
  /// In es, this message translates to:
  /// **'Rechazaste la oferta. Las demás siguen abiertas.'**
  String get ofertasRechazasteOfertaLasDemas;

  /// No description provided for @ofertasSinConexionEnviamosRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se envió tu respuesta; vuelve a intentarlo cuando tengas señal.'**
  String get ofertasSinConexionEnviamosRespuesta;

  /// No description provided for @ofertasPudimosEnviarRespuesta.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar tu respuesta. Vuelve a intentarlo.'**
  String get ofertasPudimosEnviarRespuesta;

  /// No description provided for @ofertasContraofertaRonda.
  ///
  /// In es, this message translates to:
  /// **'Tu contraoferta · ronda {numero}'**
  String ofertasContraofertaRonda(int numero);

  /// No description provided for @ofertasAceptaPrecio.
  ///
  /// In es, this message translates to:
  /// **'Acepta tu precio'**
  String get ofertasAceptaPrecio;

  /// No description provided for @ofertasPideMasQuePrecio.
  ///
  /// In es, this message translates to:
  /// **'Pide {dif}/ha más que tu precio'**
  String ofertasPideMasQuePrecio(String dif);

  /// No description provided for @ofertasIgualaPrecio.
  ///
  /// In es, this message translates to:
  /// **'Iguala tu precio'**
  String get ofertasIgualaPrecio;

  /// No description provided for @ofertasOfreceMenosQuePrecio.
  ///
  /// In es, this message translates to:
  /// **'Ofrece {dif}/ha menos que tu precio'**
  String ofertasOfreceMenosQuePrecio(String dif);

  /// No description provided for @ofertasCanceloSusServicios.
  ///
  /// In es, this message translates to:
  /// **'Canceló {porcentaje} % de sus servicios'**
  String ofertasCanceloSusServicios(int porcentaje);

  /// No description provided for @ofertasOfertaVencio.
  ///
  /// In es, this message translates to:
  /// **'La oferta venció'**
  String get ofertasOfertaVencio;

  /// No description provided for @ofertasVence.
  ///
  /// In es, this message translates to:
  /// **'Vence en {inMinutes}'**
  String ofertasVence(String inMinutes);

  /// No description provided for @ofertasVencida.
  ///
  /// In es, this message translates to:
  /// **'Vencida'**
  String get ofertasVencida;

  /// No description provided for @seguimientoChat2.
  ///
  /// In es, this message translates to:
  /// **'el chat'**
  String get seguimientoChat2;

  /// No description provided for @ofertasRondaCorta.
  ///
  /// In es, this message translates to:
  /// **'R{numero}/{maximo}'**
  String ofertasRondaCorta(int numero, int maximo);

  /// No description provided for @ofertasNotaCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'{nota}/5 · {cantidad, plural, =1{1 calificación} other{{cantidad} calificaciones}}'**
  String ofertasNotaCalificaciones(String nota, int cantidad);

  /// No description provided for @ofertasOrdenPrecio.
  ///
  /// In es, this message translates to:
  /// **'Menor precio'**
  String get ofertasOrdenPrecio;

  /// No description provided for @ofertasOrdenCalificacion.
  ///
  /// In es, this message translates to:
  /// **'Mejor calificación'**
  String get ofertasOrdenCalificacion;

  /// No description provided for @ofertasOfertaCambio.
  ///
  /// In es, this message translates to:
  /// **'La oferta cambió.'**
  String get ofertasOfertaCambio;

  /// No description provided for @ofertasActualizamosLista.
  ///
  /// In es, this message translates to:
  /// **'{motivo} Actualizamos la lista.'**
  String ofertasActualizamosLista(String motivo);

  /// No description provided for @solicitarHectareasFumigar.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas a fumigar'**
  String get solicitarHectareasFumigar;

  /// No description provided for @solicitarHa.
  ///
  /// In es, this message translates to:
  /// **'ha'**
  String get solicitarHa;

  /// No description provided for @solicitarComoLlegaLoteOpcional.
  ///
  /// In es, this message translates to:
  /// **'Cómo se llega al lote (opcional)'**
  String get solicitarComoLlegaLoteOpcional;

  /// No description provided for @solicitarCaminoPortonReferencias.
  ///
  /// In es, this message translates to:
  /// **'Camino, portón, referencias'**
  String get solicitarCaminoPortonReferencias;

  /// No description provided for @solicitarObservacionesOpcional.
  ///
  /// In es, this message translates to:
  /// **'Observaciones (opcional)'**
  String get solicitarObservacionesOpcional;

  /// No description provided for @solicitarObservacionesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cuenta si cerca hay apiarios, cultivos orgánicos, viviendas o fuentes de agua. El operador lo ve antes de ofertar.'**
  String get solicitarObservacionesAyuda;

  /// No description provided for @solicitarPrecioPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'Precio por hectárea'**
  String get solicitarPrecioPorHectarea;

  /// No description provided for @solicitarTotalEstimado.
  ///
  /// In es, this message translates to:
  /// **'Total estimado'**
  String get solicitarTotalEstimado;

  /// No description provided for @solicitarBs2.
  ///
  /// In es, this message translates to:
  /// **'Bs —'**
  String get solicitarBs2;

  /// No description provided for @solicitarPasoAnterior.
  ///
  /// In es, this message translates to:
  /// **'Paso anterior'**
  String get solicitarPasoAnterior;

  /// No description provided for @solicitarMapaParaMarcarUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Mapa para marcar la ubicación de la propiedad. Toca donde está el terreno.'**
  String get solicitarMapaParaMarcarUbicacion;

  /// No description provided for @solicitarUbicacionMarcada.
  ///
  /// In es, this message translates to:
  /// **'Ubicación marcada'**
  String get solicitarUbicacionMarcada;

  /// No description provided for @solicitarTusPropiedades.
  ///
  /// In es, this message translates to:
  /// **'Tus propiedades'**
  String get solicitarTusPropiedades;

  /// No description provided for @solicitarAgregarPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Agregar propiedad'**
  String get solicitarAgregarPropiedad;

  /// No description provided for @solicitarSinPropiedadesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes propiedades'**
  String get solicitarSinPropiedadesTitulo;

  /// No description provided for @solicitarSinPropiedadesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Marca en el mapa dónde está tu terreno y ponle un nombre.'**
  String get solicitarSinPropiedadesDetalle;

  /// No description provided for @solicitarMarcaUbicacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Marca la ubicación'**
  String get solicitarMarcaUbicacionTitulo;

  /// No description provided for @solicitarMarcaUbicacionAyuda.
  ///
  /// In es, this message translates to:
  /// **'Toca el mapa donde está el terreno. Si te equivocas, toca otra vez.'**
  String get solicitarMarcaUbicacionAyuda;

  /// No description provided for @solicitarNombrePropiedad.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la propiedad'**
  String get solicitarNombrePropiedad;

  /// No description provided for @solicitarNombrePropiedadEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej. Lote Norte'**
  String get solicitarNombrePropiedadEjemplo;

  /// No description provided for @solicitarUsarUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Usar esta ubicación'**
  String get solicitarUsarUbicacion;

  /// No description provided for @solicitarCancelarUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get solicitarCancelarUbicacion;

  /// No description provided for @solicitarPropiedadNueva.
  ///
  /// In es, this message translates to:
  /// **'Propiedad nueva'**
  String get solicitarPropiedadNueva;

  /// No description provided for @solicitarTipoTerreno.
  ///
  /// In es, this message translates to:
  /// **'Obstáculos en el terreno'**
  String get solicitarTipoTerreno;

  /// No description provided for @solicitarTerrenoLimpio.
  ///
  /// In es, this message translates to:
  /// **'Ninguno'**
  String get solicitarTerrenoLimpio;

  /// No description provided for @solicitarTerrenoAlgunos.
  ///
  /// In es, this message translates to:
  /// **'Algunos'**
  String get solicitarTerrenoAlgunos;

  /// No description provided for @solicitarTerrenoMuchos.
  ///
  /// In es, this message translates to:
  /// **'Muchos'**
  String get solicitarTerrenoMuchos;

  /// No description provided for @solicitarFaltaTerreno.
  ///
  /// In es, this message translates to:
  /// **'Elige si hay obstáculos: árboles, postes o cables que el operador debe esquivar.'**
  String get solicitarFaltaTerreno;

  /// Elección opcional `disposicion_lotes` de la solicitud (web #706).
  ///
  /// In es, this message translates to:
  /// **'Disposición de los lotes'**
  String get solicitarDisposicionLotes;

  /// No description provided for @solicitarLotesContinuos.
  ///
  /// In es, this message translates to:
  /// **'Continuos'**
  String get solicitarLotesContinuos;

  /// No description provided for @solicitarLotesSeparados.
  ///
  /// In es, this message translates to:
  /// **'Separados'**
  String get solicitarLotesSeparados;

  /// No description provided for @solicitarLotesDistantes.
  ///
  /// In es, this message translates to:
  /// **'Distantes'**
  String get solicitarLotesDistantes;

  /// Fila «Lotes: Continuos» del detalle de la solicitud, en las dos apps.
  ///
  /// In es, this message translates to:
  /// **'Lotes'**
  String get detalleSolicitudLotes;

  /// No description provided for @detalleSolicitudObstaculos.
  ///
  /// In es, this message translates to:
  /// **'Obstáculos'**
  String get detalleSolicitudObstaculos;

  /// No description provided for @detalleObstaculosNinguno.
  ///
  /// In es, this message translates to:
  /// **'Ninguno'**
  String get detalleObstaculosNinguno;

  /// No description provided for @detalleObstaculosAlgunos.
  ///
  /// In es, this message translates to:
  /// **'Algunos'**
  String get detalleObstaculosAlgunos;

  /// No description provided for @detalleObstaculosMuchos.
  ///
  /// In es, this message translates to:
  /// **'Muchos'**
  String get detalleObstaculosMuchos;

  /// No description provided for @detalleObservacionesCliente.
  ///
  /// In es, this message translates to:
  /// **'Observaciones del cliente'**
  String get detalleObservacionesCliente;

  /// No description provided for @solicitarTipoProducto.
  ///
  /// In es, this message translates to:
  /// **'Tipo de producto'**
  String get solicitarTipoProducto;

  /// No description provided for @solicitarProductoLiquido.
  ///
  /// In es, this message translates to:
  /// **'Líquido'**
  String get solicitarProductoLiquido;

  /// No description provided for @solicitarProductoSolido.
  ///
  /// In es, this message translates to:
  /// **'Sólido'**
  String get solicitarProductoSolido;

  /// No description provided for @solicitarNumeroAplicaciones.
  ///
  /// In es, this message translates to:
  /// **'Número de aplicaciones'**
  String get solicitarNumeroAplicaciones;

  /// No description provided for @solicitarNuevaPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Nueva propiedad'**
  String get solicitarNuevaPropiedad;

  /// No description provided for @solicitarHectareasPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas de la propiedad'**
  String get solicitarHectareasPropiedad;

  /// No description provided for @solicitarHectareasInvalidas.
  ///
  /// In es, this message translates to:
  /// **'Escribe las hectáreas, por ejemplo 120 o 85,5.'**
  String get solicitarHectareasInvalidas;

  /// No description provided for @solicitarGuardarPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Guardar propiedad'**
  String get solicitarGuardarPropiedad;

  /// No description provided for @solicitarPudimosCargarTusLotes.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus lotes'**
  String get solicitarPudimosCargarTusLotes;

  /// No description provided for @solicitarPublicarUnaSolicitudNecesita.
  ///
  /// In es, this message translates to:
  /// **'Publicar una solicitud necesita conexión. Revisa la señal y vuelve a intentarlo.'**
  String get solicitarPublicarUnaSolicitudNecesita;

  /// No description provided for @solicitarReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get solicitarReintentar;

  /// No description provided for @solicitarSuperficie.
  ///
  /// In es, this message translates to:
  /// **'Superficie: {texto}'**
  String solicitarSuperficie(String texto);

  /// No description provided for @solicitudesSuperficie.
  ///
  /// In es, this message translates to:
  /// **'Superficie'**
  String get solicitudesSuperficie;

  /// No description provided for @solicitudesTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get solicitudesTotal;

  /// No description provided for @solicitudesCalificasteEstrellas.
  ///
  /// In es, this message translates to:
  /// **'Calificaste con {puntajeDelCliente} de 5 estrellas'**
  String solicitudesCalificasteEstrellas(int puntajeDelCliente);

  /// No description provided for @solicitudesSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Solicitud'**
  String get solicitudesSolicitud;

  /// No description provided for @solicitudesEncontramosEstaSolicitud.
  ///
  /// In es, this message translates to:
  /// **'No encontramos esta solicitud'**
  String get solicitudesEncontramosEstaSolicitud;

  /// No description provided for @solicitudesVuelveSolicitudesAbrelaNuevo.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a «Solicitudes» y ábrela de nuevo.'**
  String get solicitudesVuelveSolicitudesAbrelaNuevo;

  /// No description provided for @solicitudesCambiarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Cambiar tu precio'**
  String get solicitudesCambiarPrecio;

  /// No description provided for @solicitudesLasOfertasQueRecibiste.
  ///
  /// In es, this message translates to:
  /// **'Las ofertas que ya recibiste no cambian; los operadores que negocian contigo reciben una notificación.'**
  String get solicitudesLasOfertasQueRecibiste;

  /// No description provided for @solicitudesVerLasOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ver las ofertas'**
  String get solicitudesVerLasOfertas;

  /// No description provided for @solicitudesCalificarOperador.
  ///
  /// In es, this message translates to:
  /// **'Calificar al operador'**
  String get solicitudesCalificarOperador;

  /// No description provided for @solicitudesVolverAbrirSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Volver a abrir la solicitud'**
  String get solicitudesVolverAbrirSolicitud;

  /// No description provided for @solicitudesEditarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Editar precio'**
  String get solicitudesEditarPrecio;

  /// No description provided for @solicitudesVence.
  ///
  /// In es, this message translates to:
  /// **'Vence el {venceEn}'**
  String solicitudesVence(String venceEn);

  /// No description provided for @solicitudesCultivo.
  ///
  /// In es, this message translates to:
  /// **'Cultivo, pasto o potrero'**
  String get solicitudesCultivo;

  /// No description provided for @solicitudesDesde.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get solicitudesDesde;

  /// No description provided for @solicitudesReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get solicitudesReintentar;

  /// No description provided for @solicitudesCancelarSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Cancelar la solicitud'**
  String get solicitudesCancelarSolicitud;

  /// No description provided for @solicitudesReportarProblema.
  ///
  /// In es, this message translates to:
  /// **'Reportar un problema'**
  String get solicitudesReportarProblema;

  /// No description provided for @solicitudesVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get solicitudesVolver;

  /// No description provided for @solicitudesReportasteProblemaCasoSoporte.
  ///
  /// In es, this message translates to:
  /// **'Reportaste un problema: {etiqueta}. Caso {numeroCaso}, {etiqueta2}. Soporte te responde en 24 horas hábiles.'**
  String solicitudesReportasteProblemaCasoSoporte(
    String etiqueta,
    String numeroCaso,
    String etiqueta2,
  );

  /// No description provided for @solicitudesCancelarSolicitud2.
  ///
  /// In es, this message translates to:
  /// **'¿Cancelar la solicitud?'**
  String get solicitudesCancelarSolicitud2;

  /// No description provided for @solicitudesGratisLosOperadoresCon.
  ///
  /// In es, this message translates to:
  /// **'Es gratis. Los operadores con ofertas verán que se cerró.'**
  String get solicitudesGratisLosOperadoresCon;

  /// No description provided for @solicitudesMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get solicitudesMotivo;

  /// No description provided for @solicitudesCancelarSolicitud3.
  ///
  /// In es, this message translates to:
  /// **'Cancelar solicitud'**
  String get solicitudesCancelarSolicitud3;

  /// No description provided for @solicitudesMisSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Mis solicitudes'**
  String get solicitudesMisSolicitudes;

  /// No description provided for @solicitudesSinConexionVesUltimo.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.'**
  String get solicitudesSinConexionVesUltimo;

  /// No description provided for @solicitudesTodos.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get solicitudesTodos;

  /// No description provided for @solicitudesActivos.
  ///
  /// In es, this message translates to:
  /// **'Activas'**
  String get solicitudesActivos;

  /// No description provided for @solicitudesListos.
  ///
  /// In es, this message translates to:
  /// **'Terminadas'**
  String get solicitudesListos;

  /// No description provided for @solicitudesFumigadoConAgroya.
  ///
  /// In es, this message translates to:
  /// **'Fumigado con AgroYa'**
  String get solicitudesFumigadoConAgroya;

  /// No description provided for @solicitarQueLoteFumigamos.
  ///
  /// In es, this message translates to:
  /// **'¿Dónde fumigamos?'**
  String get solicitarQueLoteFumigamos;

  /// No description provided for @solicitarCultivo.
  ///
  /// In es, this message translates to:
  /// **'Cultivo, pasto o potrero'**
  String get solicitarCultivo;

  /// No description provided for @solicitarFaltaCultivo.
  ///
  /// In es, this message translates to:
  /// **'Elige qué hay sembrado en el lote a fumigar.'**
  String get solicitarFaltaCultivo;

  /// No description provided for @solicitarProducto.
  ///
  /// In es, this message translates to:
  /// **'Productos'**
  String get solicitarProducto;

  /// No description provided for @solicitarEscribePrecioParaVer.
  ///
  /// In es, this message translates to:
  /// **'Escribe un precio para ver cuánto sería.'**
  String get solicitarEscribePrecioParaVer;

  /// No description provided for @solicitarPublicarSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Publicar solicitud'**
  String get solicitarPublicarSolicitud;

  /// No description provided for @solicitarContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get solicitarContinuar;

  /// No description provided for @solicitarMapaLoteElegido.
  ///
  /// In es, this message translates to:
  /// **'Mapa. Lote elegido: {nombre}, {ubicacion}.'**
  String solicitarMapaLoteElegido(String nombre, String ubicacion);

  /// No description provided for @solicitarMapaTusLotesToca.
  ///
  /// In es, this message translates to:
  /// **'Mapa de tus lotes. Toca uno para elegirlo.'**
  String get solicitarMapaTusLotesToca;

  /// No description provided for @calificarComoFueServicio.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue el servicio?'**
  String get calificarComoFueServicio;

  /// No description provided for @calificarComoFueServicio2.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue el servicio de {primerNombre}?'**
  String calificarComoFueServicio2(String primerNombre);

  /// No description provided for @calificarSinConexionCalificacionEnvio.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tu calificación no se envió; vuelve a intentarlo cuando tengas señal.'**
  String get calificarSinConexionCalificacionEnvio;

  /// No description provided for @calificarPudimosEnviarCalificacionPrueba.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar tu calificación. Vuelve a intentarlo.'**
  String get calificarPudimosEnviarCalificacionPrueba;

  /// No description provided for @calificarReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get calificarReintentar;

  /// No description provided for @calificarEnviarCalificacion.
  ///
  /// In es, this message translates to:
  /// **'Enviar calificación'**
  String get calificarEnviarCalificacion;

  /// No description provided for @calificarQueDestacas.
  ///
  /// In es, this message translates to:
  /// **'¿Qué destacas?'**
  String get calificarQueDestacas;

  /// No description provided for @calificarQuePuedeMejorar.
  ///
  /// In es, this message translates to:
  /// **'¿Qué se puede mejorar?'**
  String get calificarQuePuedeMejorar;

  /// No description provided for @accesoSesionVencioEntraNuevo.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión venció. Ingresa de nuevo.'**
  String get accesoSesionVencioEntraNuevo;

  /// No description provided for @accesoTusDatos.
  ///
  /// In es, this message translates to:
  /// **'Tus datos'**
  String get accesoTusDatos;

  /// No description provided for @accesoAcceso.
  ///
  /// In es, this message translates to:
  /// **'Tu acceso'**
  String get accesoAcceso;

  /// No description provided for @acceso118.
  ///
  /// In es, this message translates to:
  /// **'118 ha × 64'**
  String get acceso118;

  /// No description provided for @acceso552.
  ///
  /// In es, this message translates to:
  /// **'Bs 7.552'**
  String get acceso552;

  /// No description provided for @inicioVerOtraSolicitudActiva.
  ///
  /// In es, this message translates to:
  /// **'Ver la otra solicitud activa'**
  String get inicioVerOtraSolicitudActiva;

  /// No description provided for @inicioVerLasOtrasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Ver las otras {otrosActivos} solicitudes activas'**
  String inicioVerLasOtrasSolicitudes(int otrosActivos);

  /// No description provided for @inicioPorCalificar.
  ///
  /// In es, this message translates to:
  /// **'Por calificar'**
  String get inicioPorCalificar;

  /// No description provided for @inicioAvisos.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get inicioAvisos;

  /// No description provided for @inicioHistorialReciente.
  ///
  /// In es, this message translates to:
  /// **'Historial reciente'**
  String get inicioHistorialReciente;

  /// No description provided for @inicioVerTodo.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get inicioVerTodo;

  /// No description provided for @inicioSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get inicioSinConexion;

  /// No description provided for @inicioPudimosCargarInicio.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu inicio'**
  String get inicioPudimosCargarInicio;

  /// No description provided for @inicioRevisaSenalIntentaNuevo.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu señal y vuelve a intentarlo. Publicar una solicitud requiere conexión.'**
  String get inicioRevisaSenalIntentaNuevo;

  /// No description provided for @inicioIntentaNuevoMomento.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get inicioIntentaNuevoMomento;

  /// No description provided for @inicioBuenosDias.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get inicioBuenosDias;

  /// No description provided for @inicioBuenasTardes.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get inicioBuenasTardes;

  /// No description provided for @inicioBuenasNoches.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get inicioBuenasNoches;

  /// No description provided for @inicioMisCampos.
  ///
  /// In es, this message translates to:
  /// **'Mis campos'**
  String get inicioMisCampos;

  /// No description provided for @inicioResumenCampos.
  ///
  /// In es, this message translates to:
  /// **'{propiedades, plural, =1{1 propiedad} other{{propiedades} propiedades}} · {hectareas}'**
  String inicioResumenCampos(int propiedades, String hectareas);

  /// No description provided for @inicioCargandoSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Cargando tus solicitudes…'**
  String get inicioCargandoSolicitudes;

  /// No description provided for @inicioHectareasDe.
  ///
  /// In es, this message translates to:
  /// **'{ejecutadas} de {total}'**
  String inicioHectareasDe(String ejecutadas, String total);

  /// No description provided for @inicioPorcentaje.
  ///
  /// In es, this message translates to:
  /// **'{valor} %'**
  String inicioPorcentaje(String valor);

  /// No description provided for @inicioDetalleSolicitud.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} · {precio}/ha'**
  String inicioDetalleSolicitud(String hectareas, String precio);

  /// No description provided for @inicioVerSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Ver solicitud'**
  String get inicioVerSolicitud;

  /// No description provided for @inicioCuentaPendiente.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en revisión. Podrás publicar solicitudes cuando la aprobemos.'**
  String get inicioCuentaPendiente;

  /// No description provided for @inicioCuentaRechazada.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta no fue aprobada. Revisa tu verificación de identidad para poder publicar solicitudes.'**
  String get inicioCuentaRechazada;

  /// No description provided for @cuentaEsperaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en espera'**
  String get cuentaEsperaTitulo;

  /// No description provided for @cuentaEsperaCliente.
  ///
  /// In es, this message translates to:
  /// **'Puedes usar la app, pero no publicar solicitudes nuevas hasta que completes tus documentos. Tus solicitudes en curso siguen igual.'**
  String get cuentaEsperaCliente;

  /// No description provided for @cuentaEsperaOperador.
  ///
  /// In es, this message translates to:
  /// **'Puedes usar la app, pero no recibes solicitudes nuevas hasta que completes tus documentos. Tus trabajos en curso siguen igual.'**
  String get cuentaEsperaOperador;

  /// No description provided for @cuentaEsperaMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {motivo}'**
  String cuentaEsperaMotivo(String motivo);

  /// No description provided for @cuentaAvisoVerificar.
  ///
  /// In es, this message translates to:
  /// **'Verificar identidad'**
  String get cuentaAvisoVerificar;

  /// No description provided for @cuentaAvisoFaltaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Falta completar tu cuenta'**
  String get cuentaAvisoFaltaTitulo;

  /// No description provided for @cuentaAvisoDronRechazadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Hay un dron por corregir'**
  String get cuentaAvisoDronRechazadoTitulo;

  /// No description provided for @cuentaAvisoDocumentosEnRevision.
  ///
  /// In es, this message translates to:
  /// **'Tus documentos están en revisión'**
  String get cuentaAvisoDocumentosEnRevision;

  /// No description provided for @cuentaAvisoFaltaEnviar.
  ///
  /// In es, this message translates to:
  /// **'Falta enviar: {documentos}.'**
  String cuentaAvisoFaltaEnviar(String documentos);

  /// No description provided for @cuentaAvisoRechazado.
  ///
  /// In es, this message translates to:
  /// **'Rechazado: {documento}.'**
  String cuentaAvisoRechazado(String documento);

  /// No description provided for @cuentaAvisoRechazadoMotivo.
  ///
  /// In es, this message translates to:
  /// **'Rechazado: {documento}. Motivo: {motivo}'**
  String cuentaAvisoRechazadoMotivo(String documento, String motivo);

  /// No description provided for @cuentaAvisoEnRevision.
  ///
  /// In es, this message translates to:
  /// **'En revisión: {documentos}.'**
  String cuentaAvisoEnRevision(String documentos);

  /// No description provided for @cuentaAvisoFaltaDron.
  ///
  /// In es, this message translates to:
  /// **'Falta registrar tu dron.'**
  String get cuentaAvisoFaltaDron;

  /// No description provided for @cuentaAvisoQueSigueCliente.
  ///
  /// In es, this message translates to:
  /// **'Cuando envíes todos tus documentos, tu cuenta entrará en revisión. Al aprobarla podrás publicar solicitudes.'**
  String get cuentaAvisoQueSigueCliente;

  /// No description provided for @cuentaAvisoQueSigueOperador.
  ///
  /// In es, this message translates to:
  /// **'Cuando envíes todo, tu cuenta entrará en revisión. Al aprobarla podrás ofertar.'**
  String get cuentaAvisoQueSigueOperador;

  /// No description provided for @cuentaAvisoTodoEnviadoCliente.
  ///
  /// In es, this message translates to:
  /// **'Ya enviaste todo. Te avisamos cuando puedas publicar solicitudes.'**
  String get cuentaAvisoTodoEnviadoCliente;

  /// No description provided for @cuentaAvisoTodoEnviadoOperador.
  ///
  /// In es, this message translates to:
  /// **'Ya enviaste todo. Te avisamos cuando puedas ofertar.'**
  String get cuentaAvisoTodoEnviadoOperador;

  /// No description provided for @cuentaAvisoFotosDronTitulo.
  ///
  /// In es, this message translates to:
  /// **'Falta subir fotos de tu dron'**
  String get cuentaAvisoFotosDronTitulo;

  /// No description provided for @cuentaAvisoFotosDronDetalle.
  ///
  /// In es, this message translates to:
  /// **'Puedes seguir trabajando sin ellas, pero ayudan a que te elijan.'**
  String get cuentaAvisoFotosDronDetalle;

  /// No description provided for @cuentaDocumentosSelfie.
  ///
  /// In es, this message translates to:
  /// **'tu selfie'**
  String get cuentaDocumentosSelfie;

  /// No description provided for @cuentaDocumentosCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'el anverso de tu cédula'**
  String get cuentaDocumentosCedulaAnverso;

  /// No description provided for @cuentaDocumentosCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'el reverso de tu cédula'**
  String get cuentaDocumentosCedulaReverso;

  /// No description provided for @cuentaDocumentosIdentidad.
  ///
  /// In es, this message translates to:
  /// **'tu documento de identidad'**
  String get cuentaDocumentosIdentidad;

  /// No description provided for @inicioCuentaSuspendida.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está suspendida y no puede publicar solicitudes. Escríbenos para saber cómo seguir.'**
  String get inicioCuentaSuspendida;

  /// No description provided for @inicioMisCamposLista.
  ///
  /// In es, this message translates to:
  /// **'Mis campos, {propiedades, plural, =1{1 propiedad} other{{propiedades} propiedades}}'**
  String inicioMisCamposLista(int propiedades);

  /// No description provided for @inicioVerTodas.
  ///
  /// In es, this message translates to:
  /// **'Ver todas'**
  String get inicioVerTodas;

  /// No description provided for @inicioVerTodasPropiedades.
  ///
  /// In es, this message translates to:
  /// **'Ver todas las propiedades'**
  String get inicioVerTodasPropiedades;

  /// No description provided for @inicioVerTodasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Ver todas las solicitudes'**
  String get inicioVerTodasSolicitudes;

  /// No description provided for @inicioRecientes.
  ///
  /// In es, this message translates to:
  /// **'Recientes'**
  String get inicioRecientes;

  /// No description provided for @inicioRecienteDetalle.
  ///
  /// In es, this message translates to:
  /// **'{fecha} · {hectareas}'**
  String inicioRecienteDetalle(String fecha, String hectareas);

  /// No description provided for @inicioRecienteSemantica.
  ///
  /// In es, this message translates to:
  /// **'{nombre}, {detalle}'**
  String inicioRecienteSemantica(String nombre, String detalle);

  /// No description provided for @inicioRecienteCalificada.
  ///
  /// In es, this message translates to:
  /// **'{nombre}, {detalle}, calificaste con {puntaje} de 5'**
  String inicioRecienteCalificada(String nombre, String detalle, int puntaje);

  /// No description provided for @componentesPasoDe.
  ///
  /// In es, this message translates to:
  /// **'Paso {indice} de {total}: {etiqueta}'**
  String componentesPasoDe(int indice, int total, String etiqueta);

  /// No description provided for @componentesPasoCompletado.
  ///
  /// In es, this message translates to:
  /// **'{etiqueta}, completado'**
  String componentesPasoCompletado(String etiqueta);

  /// No description provided for @uiOpcional.
  ///
  /// In es, this message translates to:
  /// **'(opcional)'**
  String get uiOpcional;

  /// No description provided for @comunFoto.
  ///
  /// In es, this message translates to:
  /// **'Foto'**
  String get comunFoto;

  /// No description provided for @comunEscribePrecioParaVer.
  ///
  /// In es, this message translates to:
  /// **'Escribe un precio para ver el total.'**
  String get comunEscribePrecioParaVer;

  /// No description provided for @comunTotalEstimadoPor.
  ///
  /// In es, this message translates to:
  /// **'Total estimado: {valor} por {hectareas}'**
  String comunTotalEstimadoPor(String valor, String hectareas);

  /// No description provided for @solicitudesPrecioAcordado.
  ///
  /// In es, this message translates to:
  /// **'Precio acordado'**
  String get solicitudesPrecioAcordado;

  /// No description provided for @solicitudesPrecio.
  ///
  /// In es, this message translates to:
  /// **'Tu precio'**
  String get solicitudesPrecio;

  /// No description provided for @solicitudesSolicitud2.
  ///
  /// In es, this message translates to:
  /// **'la solicitud'**
  String get solicitudesSolicitud2;

  /// No description provided for @solicitudesGuardarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Guardar precio'**
  String get solicitudesGuardarPrecio;

  /// No description provided for @solicitudesPublicada.
  ///
  /// In es, this message translates to:
  /// **'{ubicacion} · publicada el {publicadaEn}'**
  String solicitudesPublicada(String ubicacion, String publicadaEn);

  /// No description provided for @solicitudesSinConexionGuardoCambio.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se guardó el cambio; vuelve a intentarlo cuando tengas señal.'**
  String get solicitudesSinConexionGuardoCambio;

  /// No description provided for @solicitudesPudimosCompletarOperacion.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la operación. Vuelve a intentarlo.'**
  String get solicitudesPudimosCompletarOperacion;

  /// No description provided for @solicitudesSinConexionFaltanCargar.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No pudimos cargar tu calificación ni el reclamo.'**
  String get solicitudesSinConexionFaltanCargar;

  /// No description provided for @solicitudesPudimosCargarCalificacionReclamo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu calificación y el reclamo.'**
  String get solicitudesPudimosCargarCalificacionReclamo;

  /// No description provided for @solicitudesCancelasteEstaSolicitudPuedes.
  ///
  /// In es, this message translates to:
  /// **'Cancelaste esta solicitud. Puedes publicar otra desde «Solicitar».'**
  String get solicitudesCancelasteEstaSolicitudPuedes;

  /// No description provided for @solicitudesCancelasteEstaSolicitudPuedes2.
  ///
  /// In es, this message translates to:
  /// **'Cancelaste esta solicitud: {motivoCancelacion}. Puedes publicar otra desde «Solicitar».'**
  String solicitudesCancelasteEstaSolicitudPuedes2(String motivoCancelacion);

  /// No description provided for @solicitudesEstado.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get solicitudesEstado;

  /// No description provided for @solicitudesQuePediste.
  ///
  /// In es, this message translates to:
  /// **'Lo que solicitaste'**
  String get solicitudesQuePediste;

  /// No description provided for @solicitudesProducto.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get solicitudesProducto;

  /// No description provided for @solicitudesFechaDeseada.
  ///
  /// In es, this message translates to:
  /// **'Fecha deseada'**
  String get solicitudesFechaDeseada;

  /// No description provided for @solicitudesAccesos.
  ///
  /// In es, this message translates to:
  /// **'Accesos'**
  String get solicitudesAccesos;

  /// No description provided for @solicitudesObservaciones.
  ///
  /// In es, this message translates to:
  /// **'Observaciones'**
  String get solicitudesObservaciones;

  /// No description provided for @solicitudesCalificacion.
  ///
  /// In es, this message translates to:
  /// **'Tu calificación'**
  String get solicitudesCalificacion;

  /// No description provided for @solicitudesTusSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'tus solicitudes'**
  String get solicitudesTusSolicitudes;

  /// No description provided for @solicitudesTodaviaPublicasteSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Todavía no publicaste solicitudes'**
  String get solicitudesTodaviaPublicasteSolicitudes;

  /// No description provided for @solicitudesHaySolicitudesCurso.
  ///
  /// In es, this message translates to:
  /// **'No hay solicitudes en curso'**
  String get solicitudesHaySolicitudesCurso;

  /// No description provided for @solicitudesTodaviaHayServiciosTerminados.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay servicios terminados'**
  String get solicitudesTodaviaHayServiciosTerminados;

  /// No description provided for @solicitudesCuandoOperadorTerminaQueda.
  ///
  /// In es, this message translates to:
  /// **'Cuando un servicio termina, queda guardado aquí con el monto acordado.'**
  String get solicitudesCuandoOperadorTerminaQueda;

  /// No description provided for @solicitudesPublicaLoteComparaLas.
  ///
  /// In es, this message translates to:
  /// **'Publica un lote, compara las ofertas de los operadores y elige.'**
  String get solicitudesPublicaLoteComparaLas;

  /// No description provided for @solicitarErrorHectareasVacio.
  ///
  /// In es, this message translates to:
  /// **'Indica cuántas hectáreas quieres fumigar.'**
  String get solicitarErrorHectareasVacio;

  /// No description provided for @solicitarErrorNoEsNumeroHectareas.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número, por ejemplo 85,5.'**
  String get solicitarErrorNoEsNumeroHectareas;

  /// No description provided for @solicitarErrorHectareasNoPositivas.
  ///
  /// In es, this message translates to:
  /// **'La superficie tiene que ser mayor a 0.'**
  String get solicitarErrorHectareasNoPositivas;

  /// No description provided for @solicitarErrorDosDecimales.
  ///
  /// In es, this message translates to:
  /// **'Usa como máximo dos decimales.'**
  String get solicitarErrorDosDecimales;

  /// No description provided for @solicitarErrorHectareasMaximas.
  ///
  /// In es, this message translates to:
  /// **'Una solicitud admite hasta {maximo} ha.'**
  String solicitarErrorHectareasMaximas(String maximo);

  /// No description provided for @solicitarErrorHectareasSobreLote.
  ///
  /// In es, this message translates to:
  /// **'El lote tiene {tope} ha: no puedes solicitar más.'**
  String solicitarErrorHectareasSobreLote(String tope);

  /// No description provided for @solicitarErrorPrecioVacio.
  ///
  /// In es, this message translates to:
  /// **'Propón cuánto pagarías por hectárea.'**
  String get solicitarErrorPrecioVacio;

  /// No description provided for @solicitarErrorNoEsNumeroPrecio.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número, por ejemplo 120.'**
  String get solicitarErrorNoEsNumeroPrecio;

  /// No description provided for @solicitarErrorPrecioNoPositivo.
  ///
  /// In es, this message translates to:
  /// **'El precio tiene que ser mayor a 0.'**
  String get solicitarErrorPrecioNoPositivo;

  /// No description provided for @solicitarHectareasDelLote.
  ///
  /// In es, this message translates to:
  /// **'El lote tiene {hectareas}. Ajústalas si vas a fumigar otra superficie.'**
  String solicitarHectareasDelLote(String hectareas);

  /// No description provided for @solicitarPasoLote.
  ///
  /// In es, this message translates to:
  /// **'Propiedad'**
  String get solicitarPasoLote;

  /// No description provided for @solicitarPasoAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Aplicación'**
  String get solicitarPasoAplicacion;

  /// No description provided for @solicitarPasoCuando.
  ///
  /// In es, this message translates to:
  /// **'Cuándo'**
  String get solicitarPasoCuando;

  /// No description provided for @solicitarPasoPrecio.
  ///
  /// In es, this message translates to:
  /// **'Precio'**
  String get solicitarPasoPrecio;

  /// No description provided for @publicarPasoDe.
  ///
  /// In es, this message translates to:
  /// **'{actual} de {total}'**
  String publicarPasoDe(int actual, int total);

  /// No description provided for @publicarHectareasDe.
  ///
  /// In es, this message translates to:
  /// **'de {hectareas}'**
  String publicarHectareasDe(String hectareas);

  /// No description provided for @publicarProductosVarios.
  ///
  /// In es, this message translates to:
  /// **'(puedes marcar varios)'**
  String get publicarProductosVarios;

  /// No description provided for @publicarAplicacionesRango.
  ///
  /// In es, this message translates to:
  /// **'De 1 a 3'**
  String get publicarAplicacionesRango;

  /// No description provided for @publicarFechaDeseada.
  ///
  /// In es, this message translates to:
  /// **'Fecha deseada'**
  String get publicarFechaDeseada;

  /// Ayuda en la hoja del mapa a pantalla completa del paso Propiedad de Publicar.
  ///
  /// In es, this message translates to:
  /// **'Toca una propiedad para elegirla.'**
  String get publicarMapaHojaAyuda;

  /// No description provided for @publicarEsUrgente.
  ///
  /// In es, this message translates to:
  /// **'Es urgente'**
  String get publicarEsUrgente;

  /// No description provided for @publicarUrgenteAyuda.
  ///
  /// In es, this message translates to:
  /// **'Avisaremos a los operadores más seguido y verán que es urgente. No cambia el precio: lo acuerdas con el operador.'**
  String get publicarUrgenteAyuda;

  /// No description provided for @publicarFechaLimite.
  ///
  /// In es, this message translates to:
  /// **'Fecha límite'**
  String get publicarFechaLimite;

  /// No description provided for @publicarFechaLimiteAyuda.
  ///
  /// In es, this message translates to:
  /// **'El último día en que te sirve el trabajo.'**
  String get publicarFechaLimiteAyuda;

  /// No description provided for @publicarMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get publicarMotivo;

  /// No description provided for @publicarMotivoPlaga.
  ///
  /// In es, this message translates to:
  /// **'Plaga'**
  String get publicarMotivoPlaga;

  /// No description provided for @publicarMotivoSiembra.
  ///
  /// In es, this message translates to:
  /// **'Siembra'**
  String get publicarMotivoSiembra;

  /// No description provided for @publicarMotivoCosecha.
  ///
  /// In es, this message translates to:
  /// **'Cosecha'**
  String get publicarMotivoCosecha;

  /// No description provided for @publicarMotivoClima.
  ///
  /// In es, this message translates to:
  /// **'Clima'**
  String get publicarMotivoClima;

  /// No description provided for @publicarMotivoOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get publicarMotivoOtro;

  /// No description provided for @publicarErrorFechaLimiteRequerida.
  ///
  /// In es, this message translates to:
  /// **'Elige la fecha límite.'**
  String get publicarErrorFechaLimiteRequerida;

  /// No description provided for @publicarErrorFechaLimitePasada.
  ///
  /// In es, this message translates to:
  /// **'Esa fecha límite ya pasó. Elige otra.'**
  String get publicarErrorFechaLimitePasada;

  /// No description provided for @publicarErrorFechaLimiteFueraDeRango.
  ///
  /// In es, this message translates to:
  /// **'Elige una fecha límite dentro de los próximos {dias} días.'**
  String publicarErrorFechaLimiteFueraDeRango(int dias);

  /// No description provided for @publicarErrorFechaLimiteAnterior.
  ///
  /// In es, this message translates to:
  /// **'La fecha límite no puede ser anterior a la fecha deseada.'**
  String get publicarErrorFechaLimiteAnterior;

  /// No description provided for @publicarObservaciones.
  ///
  /// In es, this message translates to:
  /// **'Observaciones'**
  String get publicarObservaciones;

  /// No description provided for @publicarPrecioPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Cuánto propones por hectárea?'**
  String get publicarPrecioPregunta;

  /// No description provided for @publicarPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'por hectárea'**
  String get publicarPorHectarea;

  /// No description provided for @publicarPrecioAyuda.
  ///
  /// In es, this message translates to:
  /// **'Los operadores pueden aceptar o contraofertar. Tú eliges.'**
  String get publicarPrecioAyuda;

  /// No description provided for @publicarJustificacion.
  ///
  /// In es, this message translates to:
  /// **'Justificación'**
  String get publicarJustificacion;

  /// No description provided for @publicarTotalDetalle.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} × {precio}'**
  String publicarTotalDetalle(String hectareas, String precio);

  /// No description provided for @publicarNotaPago.
  ///
  /// In es, this message translates to:
  /// **'El pago se hace fuera de la app. El monto será las hectáreas × el precio acordado.'**
  String get publicarNotaPago;

  /// No description provided for @publicarResumenAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Aplicación'**
  String get publicarResumenAplicacion;

  /// No description provided for @publicarResumenCuando.
  ///
  /// In es, this message translates to:
  /// **'Cuándo'**
  String get publicarResumenCuando;

  /// No description provided for @publicarAplicacionVeces.
  ///
  /// In es, this message translates to:
  /// **'{productos} · {veces, plural, =1{1 vez} other{{veces} veces}}'**
  String publicarAplicacionVeces(String productos, int veces);

  /// No description provided for @publicarCuandoUrgente.
  ///
  /// In es, this message translates to:
  /// **'{fecha} · urgente hasta {limite}'**
  String publicarCuandoUrgente(String fecha, String limite);

  /// No description provided for @publicarCuentaEnEspera.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en espera. Sube los documentos que faltan o consulta el motivo en el Inicio y vuelve a intentarlo.'**
  String get publicarCuentaEnEspera;

  /// No description provided for @publicarCuentaNoAprobada.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta todavía no está aprobada. Podrás publicar solicitudes cuando la aprobemos.'**
  String get publicarCuentaNoAprobada;

  /// No description provided for @publicarConfirmacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu solicitud está publicada'**
  String get publicarConfirmacionTitulo;

  /// No description provided for @publicarConfirmacionTexto.
  ///
  /// In es, this message translates to:
  /// **'Te avisaremos cuando lleguen ofertas de operadores. Puedes negociar con hasta 3 a la vez.'**
  String get publicarConfirmacionTexto;

  /// No description provided for @publicarConfirmacionResumen.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} · {fecha} · {precio}/ha'**
  String publicarConfirmacionResumen(
    String hectareas,
    String fecha,
    String precio,
  );

  /// No description provided for @publicarConfirmacionEstimado.
  ///
  /// In es, this message translates to:
  /// **'{monto} estimado'**
  String publicarConfirmacionEstimado(String monto);

  /// No description provided for @publicarVerMiSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Ver mi solicitud'**
  String get publicarVerMiSolicitud;

  /// No description provided for @publicarVolverAlInicio.
  ///
  /// In es, this message translates to:
  /// **'Volver al inicio'**
  String get publicarVolverAlInicio;

  /// No description provided for @componentesCantidadMenos.
  ///
  /// In es, this message translates to:
  /// **'{etiqueta}: restar'**
  String componentesCantidadMenos(String etiqueta);

  /// No description provided for @componentesCantidadMas.
  ///
  /// In es, this message translates to:
  /// **'{etiqueta}: sumar'**
  String componentesCantidadMas(String etiqueta);

  /// No description provided for @publicarFechaLimiteSinOpciones.
  ///
  /// In es, this message translates to:
  /// **'Tu fecha deseada queda a más de {dias} días: una solicitud urgente necesita su fecha límite dentro de ese plazo. Elige una fecha deseada más cercana o quita la urgencia.'**
  String publicarFechaLimiteSinOpciones(int dias);

  /// No description provided for @componentesCalendarioAnio.
  ///
  /// In es, this message translates to:
  /// **'Año'**
  String get componentesCalendarioAnio;

  /// No description provided for @componentesCalendarioMes.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get componentesCalendarioMes;

  /// No description provided for @componentesCalendarioDia.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get componentesCalendarioDia;

  /// Abreviatura del mes (1 a 12) en la rejilla de meses del calendario.
  ///
  /// In es, this message translates to:
  /// **'{mes, select, 1{ene} 2{feb} 3{mar} 4{abr} 5{may} 6{jun} 7{jul} 8{ago} 9{sept} 10{oct} 11{nov} 12{dic} other{}}'**
  String componentesMesCorto(String mes);

  /// Nombre del mes (1 a 12) para el lector de pantalla.
  ///
  /// In es, this message translates to:
  /// **'{mes, select, 1{enero} 2{febrero} 3{marzo} 4{abril} 5{mayo} 6{junio} 7{julio} 8{agosto} 9{septiembre} 10{octubre} 11{noviembre} 12{diciembre} other{}}'**
  String componentesMesLargo(String mes);

  /// Valor de un cuadro Año, Mes o Día del selector de fecha que todavía no se eligió.
  ///
  /// In es, this message translates to:
  /// **'—'**
  String get componentesFechaSinElegir;

  /// Lo que anuncia el lector de pantalla en un cuadro del selector de fecha ya elegido: «Año, 2027. Cambiar».
  ///
  /// In es, this message translates to:
  /// **'{cuadro}, {valor}. Cambiar'**
  String componentesFechaCuadro(String cuadro, String valor);

  /// Lo que anuncia el lector de pantalla en un cuadro del selector de fecha sin elegir: «Día, sin elegir. Elegir».
  ///
  /// In es, this message translates to:
  /// **'{cuadro}, sin elegir. Elegir'**
  String componentesFechaCuadroVacio(String cuadro);

  /// Título de la hoja con los años del selector de fecha.
  ///
  /// In es, this message translates to:
  /// **'Elige el año'**
  String get componentesFechaHojaAnio;

  /// Título de la hoja con los meses del selector de fecha (el año va en la cabecera del calendario).
  ///
  /// In es, this message translates to:
  /// **'Elige el mes'**
  String get componentesFechaHojaMes;

  /// Título de la hoja con los días del selector de fecha (el mes y el año van en la cabecera del calendario).
  ///
  /// In es, this message translates to:
  /// **'Elige el día'**
  String get componentesFechaHojaDia;

  /// No description provided for @accesoErrorSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Lo que escribiste sigue aquí: vuelve a intentarlo cuando tengas señal.'**
  String get accesoErrorSinConexion;

  /// No description provided for @accesoErrorDesconocido.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la operación. Vuelve a intentarlo en un momento.'**
  String get accesoErrorDesconocido;

  /// No description provided for @accesoPortadaPublicaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Publica tu solicitud'**
  String get accesoPortadaPublicaTitulo;

  /// No description provided for @accesoPortadaPublicaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Marca tu propiedad en el mapa, define tu precio por hectárea y recibe ofertas de operadores.'**
  String get accesoPortadaPublicaDetalle;

  /// No description provided for @accesoPortadaNegociaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Negocia el precio'**
  String get accesoPortadaNegociaTitulo;

  /// No description provided for @accesoPortadaNegociaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cada operador acepta tu precio o contraoferta. Tú eliges con quién trabajar.'**
  String get accesoPortadaNegociaDetalle;

  /// No description provided for @accesoPortadaPagasTitulo.
  ///
  /// In es, this message translates to:
  /// **'Pagas lo acordado'**
  String get accesoPortadaPagasTitulo;

  /// No description provided for @accesoPortadaPagasDetalle.
  ///
  /// In es, this message translates to:
  /// **'El monto es las hectáreas solicitadas por el precio acordado. El pago es directo con el operador.'**
  String get accesoPortadaPagasDetalle;

  /// No description provided for @accesoPortadaOperadorRecibeTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recibe solicitudes'**
  String get accesoPortadaOperadorRecibeTitulo;

  /// No description provided for @accesoPortadaOperadorRecibeDetalle.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos de las solicitudes de fumigación de los departamentos donde trabajas, con las hectáreas, el cultivo y las fotos del terreno.'**
  String get accesoPortadaOperadorRecibeDetalle;

  /// No description provided for @accesoPortadaOperadorOfreceTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ofrece tu precio'**
  String get accesoPortadaOperadorOfreceTitulo;

  /// No description provided for @accesoPortadaOperadorOfreceDetalle.
  ///
  /// In es, this message translates to:
  /// **'Acepta el precio por hectárea del cliente o envía tu contraoferta. El cliente elige con quién trabajar.'**
  String get accesoPortadaOperadorOfreceDetalle;

  /// No description provided for @accesoPortadaOperadorCobraTitulo.
  ///
  /// In es, this message translates to:
  /// **'Cobras lo acordado'**
  String get accesoPortadaOperadorCobraTitulo;

  /// No description provided for @accesoPortadaOperadorCobraDetalle.
  ///
  /// In es, this message translates to:
  /// **'El monto es las hectáreas solicitadas por el precio acordado. El cliente te paga directo, fuera de la app.'**
  String get accesoPortadaOperadorCobraDetalle;

  /// No description provided for @historialMesEne.
  ///
  /// In es, this message translates to:
  /// **'Ene'**
  String get historialMesEne;

  /// No description provided for @historialMesFeb.
  ///
  /// In es, this message translates to:
  /// **'Feb'**
  String get historialMesFeb;

  /// No description provided for @historialMesMar.
  ///
  /// In es, this message translates to:
  /// **'Mar'**
  String get historialMesMar;

  /// No description provided for @historialMesAbr.
  ///
  /// In es, this message translates to:
  /// **'Abr'**
  String get historialMesAbr;

  /// No description provided for @historialMesMay.
  ///
  /// In es, this message translates to:
  /// **'May'**
  String get historialMesMay;

  /// No description provided for @historialMesJun.
  ///
  /// In es, this message translates to:
  /// **'Jun'**
  String get historialMesJun;

  /// No description provided for @historialMesJul.
  ///
  /// In es, this message translates to:
  /// **'Jul'**
  String get historialMesJul;

  /// No description provided for @historialMesAgo.
  ///
  /// In es, this message translates to:
  /// **'Ago'**
  String get historialMesAgo;

  /// No description provided for @historialMesSep.
  ///
  /// In es, this message translates to:
  /// **'Sep'**
  String get historialMesSep;

  /// No description provided for @historialMesOct.
  ///
  /// In es, this message translates to:
  /// **'Oct'**
  String get historialMesOct;

  /// No description provided for @historialMesNov.
  ///
  /// In es, this message translates to:
  /// **'Nov'**
  String get historialMesNov;

  /// No description provided for @historialMesDic.
  ///
  /// In es, this message translates to:
  /// **'Dic'**
  String get historialMesDic;

  /// No description provided for @solicitudesVerOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ver {cantidad, plural, =1{1 oferta} other{{cantidad} ofertas}}'**
  String solicitudesVerOfertas(int cantidad);

  /// No description provided for @solicitudesOperadoresOfertaron.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 operador ofertó} other{{cantidad} operadores ofertaron}}. Compáralas y elige la que prefieras.'**
  String solicitudesOperadoresOfertaron(int cantidad);

  /// No description provided for @solicitudesComentarioEntreComillas.
  ///
  /// In es, this message translates to:
  /// **'«{comentario}»'**
  String solicitudesComentarioEntreComillas(String comentario);

  /// No description provided for @historialEnServicios.
  ///
  /// In es, this message translates to:
  /// **'en {cantidad, plural, =1{1 servicio} other{{cantidad} servicios}}'**
  String historialEnServicios(int cantidad);

  /// No description provided for @historialSemanticaHectareasPorMes.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas fumigadas por mes: {detalle}'**
  String historialSemanticaHectareasPorMes(String detalle);

  /// No description provided for @calificarTocaEstrella.
  ///
  /// In es, this message translates to:
  /// **'Toca una estrella'**
  String get calificarTocaEstrella;

  /// No description provided for @calificarMalo.
  ///
  /// In es, this message translates to:
  /// **'Malo'**
  String get calificarMalo;

  /// No description provided for @calificarRegular.
  ///
  /// In es, this message translates to:
  /// **'Regular'**
  String get calificarRegular;

  /// No description provided for @calificarBueno.
  ///
  /// In es, this message translates to:
  /// **'Bueno'**
  String get calificarBueno;

  /// No description provided for @calificarMuyBueno.
  ///
  /// In es, this message translates to:
  /// **'Muy bueno'**
  String get calificarMuyBueno;

  /// No description provided for @calificarExcelente.
  ///
  /// In es, this message translates to:
  /// **'Excelente'**
  String get calificarExcelente;

  /// No description provided for @terrenosSubePublicar.
  ///
  /// In es, this message translates to:
  /// **'se sube al publicar'**
  String get terrenosSubePublicar;

  /// No description provided for @terrenosPudoSubir.
  ///
  /// In es, this message translates to:
  /// **'no se pudo subir'**
  String get terrenosPudoSubir;

  /// No description provided for @terrenosFotosDelTerreno.
  ///
  /// In es, this message translates to:
  /// **'Fotos del terreno'**
  String get terrenosFotosDelTerreno;

  /// No description provided for @terrenosClienteSubioFotosDel.
  ///
  /// In es, this message translates to:
  /// **'El cliente no subió fotos del terreno. Si te eligen, pregúntale por el estado del lote en el chat.'**
  String get terrenosClienteSubioFotosDel;

  /// No description provided for @terrenosFoto.
  ///
  /// In es, this message translates to:
  /// **'Foto {_actual} de {fotos}'**
  String terrenosFoto(int _actual, int fotos);

  /// No description provided for @terrenosCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get terrenosCerrar;

  /// No description provided for @terrenosFotos.
  ///
  /// In es, this message translates to:
  /// **'{fotos} de {maximo} fotos'**
  String terrenosFotos(int fotos, int maximo);

  /// No description provided for @terrenosSubenCuandoPubliquesSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Se suben cuando publiques la solicitud.'**
  String get terrenosSubenCuandoPubliquesSolicitud;

  /// No description provided for @terrenosOperadorLasAntesOfertar.
  ///
  /// In es, this message translates to:
  /// **'El operador las ve antes de ofertar.'**
  String get terrenosOperadorLasAntesOfertar;

  /// No description provided for @terrenosTomarUnaFoto.
  ///
  /// In es, this message translates to:
  /// **'Tomar una foto'**
  String get terrenosTomarUnaFoto;

  /// No description provided for @terrenosElegirGaleria.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get terrenosElegirGaleria;

  /// No description provided for @terrenosAgregarUnaFotoDel.
  ///
  /// In es, this message translates to:
  /// **'Agregar una foto de la propiedad'**
  String get terrenosAgregarUnaFotoDel;

  /// No description provided for @terrenosAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get terrenosAgregar;

  /// No description provided for @proveedorDronDronRegistrado.
  ///
  /// In es, this message translates to:
  /// **'1 dron registrado'**
  String get proveedorDronDronRegistrado;

  /// No description provided for @proveedorDronDronesRegistrados.
  ///
  /// In es, this message translates to:
  /// **'{drones} drones registrados'**
  String proveedorDronDronesRegistrados(int drones);

  /// No description provided for @proveedorDronMisDrones.
  ///
  /// In es, this message translates to:
  /// **'Mis drones'**
  String get proveedorDronMisDrones;

  /// No description provided for @proveedorDronPudimosCargarTusDrones.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus drones'**
  String get proveedorDronPudimosCargarTusDrones;

  /// No description provided for @proveedorDronRevisaConexionVolveIntentar.
  ///
  /// In es, this message translates to:
  /// **'Revisa la conexión y vuelve a intentarlo.'**
  String get proveedorDronRevisaConexionVolveIntentar;

  /// No description provided for @proveedorDronTodaviaRegistrasteDrones.
  ///
  /// In es, this message translates to:
  /// **'Todavía no registraste drones'**
  String get proveedorDronTodaviaRegistrasteDrones;

  /// No description provided for @proveedorDronSinDronAprobadoLlegan.
  ///
  /// In es, this message translates to:
  /// **'Sin un dron aprobado no llegan ofertas. Cada dron lo aprueba un administrador.'**
  String get proveedorDronSinDronAprobadoLlegan;

  /// No description provided for @marketplaceAccesoFumigacionConDron.
  ///
  /// In es, this message translates to:
  /// **'Fumigación con dron'**
  String get marketplaceAccesoFumigacionConDron;

  /// No description provided for @marketplaceAccesoFumigacionConDronPrecio.
  ///
  /// In es, this message translates to:
  /// **'Fumigación con dron, al precio que acuerdes'**
  String get marketplaceAccesoFumigacionConDronPrecio;

  /// No description provided for @marketplaceAccesoPublicaLoteRecibeOfertas.
  ///
  /// In es, this message translates to:
  /// **'Publica tu lote, recibe ofertas de operadores y elige. El pago es directo con el operador.'**
  String get marketplaceAccesoPublicaLoteRecibeOfertas;

  /// No description provided for @marketplaceAccesoComoVasUsarAgroya.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo vas a usar AgroYa?'**
  String get marketplaceAccesoComoVasUsarAgroya;

  /// No description provided for @marketplaceAccesoEligeRol.
  ///
  /// In es, this message translates to:
  /// **'Elige tu rol'**
  String get marketplaceAccesoEligeRol;

  /// No description provided for @marketplaceAccesoContinuarComo.
  ///
  /// In es, this message translates to:
  /// **'Continuar como {enBoton}'**
  String marketplaceAccesoContinuarComo(String enBoton);

  /// No description provided for @marketplaceAccesoTengoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Ya tengo cuenta'**
  String get marketplaceAccesoTengoCuenta;

  /// No description provided for @fotoPerfilFotoPerfilTocaPara.
  ///
  /// In es, this message translates to:
  /// **'Foto de perfil de {nombre}. Toca para verla o cambiarla'**
  String fotoPerfilFotoPerfilTocaPara(String nombre);

  /// No description provided for @fotoPerfilSinFotoPerfilToca.
  ///
  /// In es, this message translates to:
  /// **'Sin foto de perfil. Toca para agregar una'**
  String get fotoPerfilSinFotoPerfilToca;

  /// No description provided for @fotoPerfilSubiendoFoto.
  ///
  /// In es, this message translates to:
  /// **'Subiendo foto…'**
  String get fotoPerfilSubiendoFoto;

  /// No description provided for @fotoPerfilCambiarFoto.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get fotoPerfilCambiarFoto;

  /// No description provided for @fotoPerfilAgregarFoto.
  ///
  /// In es, this message translates to:
  /// **'Agregar foto'**
  String get fotoPerfilAgregarFoto;

  /// No description provided for @fotoPerfilQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get fotoPerfilQuitar;

  /// No description provided for @fotoPerfilConUnaFotoCliente.
  ///
  /// In es, this message translates to:
  /// **'Con una foto, el cliente te reconoce al llegar al lote.'**
  String get fotoPerfilConUnaFotoCliente;

  /// No description provided for @fotoPerfilReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get fotoPerfilReintentar;

  /// No description provided for @fotoPerfilVer.
  ///
  /// In es, this message translates to:
  /// **'Ver foto'**
  String get fotoPerfilVer;

  /// No description provided for @fotoPerfilVerDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Tu foto de perfil'**
  String get fotoPerfilVerDescripcion;

  /// No description provided for @fotoPerfilVerCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando tu foto'**
  String get fotoPerfilVerCargando;

  /// No description provided for @fotoPerfilVerError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu foto. Vuelve a intentarlo.'**
  String get fotoPerfilVerError;

  /// No description provided for @fotoPerfilVerSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para ver tu foto.'**
  String get fotoPerfilVerSinRed;

  /// No description provided for @fotoPerfilTomarUnaFoto.
  ///
  /// In es, this message translates to:
  /// **'Tomar una foto'**
  String get fotoPerfilTomarUnaFoto;

  /// No description provided for @fotoPerfilElegirGaleria.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get fotoPerfilElegirGaleria;

  /// No description provided for @fotoPerfilQuitarFoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar la foto'**
  String get fotoPerfilQuitarFoto;

  /// No description provided for @fotoSinConexionReintentar.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu señal y vuelve a intentarlo.'**
  String get fotoSinConexionReintentar;

  /// No description provided for @fotoPerfilNoPreparada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos preparar la foto. Prueba con otra.'**
  String get fotoPerfilNoPreparada;

  /// No description provided for @fotoPerfilQuitada.
  ///
  /// In es, this message translates to:
  /// **'Quitamos tu foto. Verás tus iniciales.'**
  String get fotoPerfilQuitada;

  /// No description provided for @fotoPerfilNoQuitada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos quitar la foto. Vuelve a intentarlo.'**
  String get fotoPerfilNoQuitada;

  /// No description provided for @fotoPerfilActualizada.
  ///
  /// In es, this message translates to:
  /// **'Listo: tu foto de perfil está actualizada.'**
  String get fotoPerfilActualizada;

  /// No description provided for @fotoPerfilNoSubida.
  ///
  /// In es, this message translates to:
  /// **'No pudimos subir la foto. Vuelve a intentarlo.'**
  String get fotoPerfilNoSubida;

  /// No description provided for @terrenosFotosMaximo.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes {maximo} fotos, el máximo. Quita una para agregar otra.'**
  String terrenosFotosMaximo(int maximo);

  /// No description provided for @terrenosFotoNoPreparada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos preparar la foto. Prueba con otra.'**
  String get terrenosFotoNoPreparada;

  /// No description provided for @terrenosFotoGuardada.
  ///
  /// In es, this message translates to:
  /// **'Foto guardada.'**
  String get terrenosFotoGuardada;

  /// No description provided for @terrenosFotoNoSubida.
  ///
  /// In es, this message translates to:
  /// **'No pudimos subir la foto. Vuelve a intentarlo.'**
  String get terrenosFotoNoSubida;

  /// No description provided for @terrenosFotoQuitada.
  ///
  /// In es, this message translates to:
  /// **'Quitamos la foto.'**
  String get terrenosFotoQuitada;

  /// No description provided for @terrenosQuitarDetalle.
  ///
  /// In es, this message translates to:
  /// **'Se borra de la propiedad. Los operadores dejarán de verla, también en las solicitudes que ya publicaste.'**
  String get terrenosQuitarDetalle;

  /// No description provided for @terrenosFotoEstadoGuardada.
  ///
  /// In es, this message translates to:
  /// **'guardada'**
  String get terrenosFotoEstadoGuardada;

  /// No description provided for @terrenosFotoEstadoSubiendo.
  ///
  /// In es, this message translates to:
  /// **'subiendo'**
  String get terrenosFotoEstadoSubiendo;

  /// No description provided for @terrenosFotoEstadoQuitando.
  ///
  /// In es, this message translates to:
  /// **'quitando'**
  String get terrenosFotoEstadoQuitando;

  /// No description provided for @terrenosFotoNoQuitada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos quitar la foto. Vuelve a intentarlo.'**
  String get terrenosFotoNoQuitada;

  /// No description provided for @fotoMuyPesada.
  ///
  /// In es, this message translates to:
  /// **'La foto es muy pesada. Elige otra o toma una nueva.'**
  String get fotoMuyPesada;

  /// No description provided for @fotoNoProcesable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos procesar la foto. Vuelve a tomarla; si sigue fallando, cierra y abre la app.'**
  String get fotoNoProcesable;

  /// No description provided for @fotoPermisoCamaraDenegado.
  ///
  /// In es, this message translates to:
  /// **'AgroYa no tiene permiso para usar la cámara. Actívalo en los ajustes del teléfono.'**
  String get fotoPermisoCamaraDenegado;

  /// No description provided for @componentesEnviando.
  ///
  /// In es, this message translates to:
  /// **'Enviando…'**
  String get componentesEnviando;

  /// No description provided for @componentesAceptarServicio.
  ///
  /// In es, this message translates to:
  /// **'Aceptar servicio'**
  String get componentesAceptarServicio;

  /// No description provided for @uiMapaDelLote.
  ///
  /// In es, this message translates to:
  /// **'Mapa del lote {nombre}, {ubicacion}'**
  String uiMapaDelLote(String nombre, String ubicacion);

  /// No description provided for @uiMapaLotes.
  ///
  /// In es, this message translates to:
  /// **'Mapa de lotes'**
  String get uiMapaLotes;

  /// No description provided for @uiEstado.
  ///
  /// In es, this message translates to:
  /// **'Estado: {etiqueta}'**
  String uiEstado(String etiqueta);

  /// No description provided for @uiCurso.
  ///
  /// In es, this message translates to:
  /// **'{texto}, en curso'**
  String uiCurso(String texto);

  /// No description provided for @uiMostrarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get uiMostrarContrasena;

  /// No description provided for @uiOcultarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get uiOcultarContrasena;

  /// No description provided for @proveedorDronBateriaCiclosPorCiento.
  ///
  /// In es, this message translates to:
  /// **'Batería: {ciclosBateria} de {cicloMaximoBateria} ciclos, {porcentaje} por ciento de la vida útil'**
  String proveedorDronBateriaCiclosPorCiento(
    int ciclosBateria,
    int cicloMaximoBateria,
    int porcentaje,
  );

  /// No description provided for @proveedorDronCiclosBateria.
  ///
  /// In es, this message translates to:
  /// **'Ciclos de batería'**
  String get proveedorDronCiclosBateria;

  /// No description provided for @proveedorDronDe.
  ///
  /// In es, this message translates to:
  /// **'/{cicloMaximoBateria}'**
  String proveedorDronDe(int cicloMaximoBateria);

  /// No description provided for @proveedorDronBateriaCumplioVidaUtil.
  ///
  /// In es, this message translates to:
  /// **'La batería cumplió su vida útil. Hay que cambiarla.'**
  String get proveedorDronBateriaCumplioVidaUtil;

  /// No description provided for @proveedorDronQuedanCiclosPlanificaRecambio.
  ///
  /// In es, this message translates to:
  /// **'Quedan {ciclosRestantes} ciclos. Planifica el recambio.'**
  String proveedorDronQuedanCiclosPlanificaRecambio(int ciclosRestantes);

  /// No description provided for @proveedorDronQuedanCiclosVidaUtil.
  ///
  /// In es, this message translates to:
  /// **'Quedan {ciclosRestantes} ciclos de vida útil.'**
  String proveedorDronQuedanCiclosVidaUtil(int ciclosRestantes);

  /// No description provided for @proveedorPerfilEstasHabilitadoParaRecibir.
  ///
  /// In es, this message translates to:
  /// **'Estás habilitado para recibir ofertas.'**
  String get proveedorPerfilEstasHabilitadoParaRecibir;

  /// No description provided for @proveedorPerfilAdministradorEstaRevisandoTus.
  ///
  /// In es, this message translates to:
  /// **'Un administrador está revisando tus datos. Te avisamos cuando puedas recibir ofertas.'**
  String get proveedorPerfilAdministradorEstaRevisandoTus;

  /// No description provided for @proveedorPerfilRecibisOfertasMientrasDure.
  ///
  /// In es, this message translates to:
  /// **'No recibes ofertas mientras dure la suspensión.'**
  String get proveedorPerfilRecibisOfertasMientrasDure;

  /// No description provided for @proveedorPerfilSolicitudAproboPodesCorregir.
  ///
  /// In es, this message translates to:
  /// **'Tu registro no se aprobó. Puedes corregir los datos y reenviarlo.'**
  String get proveedorPerfilSolicitudAproboPodesCorregir;

  /// No description provided for @proveedorPerfilMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {motivo}'**
  String proveedorPerfilMotivo(String motivo);

  /// No description provided for @proveedorPerfilServicios.
  ///
  /// In es, this message translates to:
  /// **'SERVICIOS'**
  String get proveedorPerfilServicios;

  /// No description provided for @proveedorPerfilHectareas.
  ///
  /// In es, this message translates to:
  /// **'HECTÁREAS'**
  String get proveedorPerfilHectareas;

  /// No description provided for @proveedorPerfilCancelacion.
  ///
  /// In es, this message translates to:
  /// **'CANCELACIÓN'**
  String get proveedorPerfilCancelacion;

  /// No description provided for @proveedorPerfilCalificacionPromedioSobreCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Calificación promedio {promedio} de 5, sobre {total} calificaciones'**
  String proveedorPerfilCalificacionPromedioSobreCalificaciones(
    String promedio,
    int total,
  );

  /// No description provided for @proveedorPerfilCalificacion.
  ///
  /// In es, this message translates to:
  /// **'1 calificación'**
  String get proveedorPerfilCalificacion;

  /// No description provided for @proveedorPerfilCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'{total} calificaciones'**
  String proveedorPerfilCalificaciones(int total);

  /// No description provided for @terrenosFotoDelTerreno.
  ///
  /// In es, this message translates to:
  /// **'Foto {numero} de la propiedad, {estado}'**
  String terrenosFotoDelTerreno(int numero, String estado);

  /// No description provided for @terrenosReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get terrenosReintentar;

  /// No description provided for @terrenosQuitarFoto.
  ///
  /// In es, this message translates to:
  /// **'Quitar la foto {numero}'**
  String terrenosQuitarFoto(int numero);

  /// No description provided for @proveedorAccesoEntrar.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get proveedorAccesoEntrar;

  /// No description provided for @proveedorAccesoSoyOperadorQuieroRegistrarme.
  ///
  /// In es, this message translates to:
  /// **'Soy operador y quiero registrarme'**
  String get proveedorAccesoSoyOperadorQuieroRegistrarme;

  /// No description provided for @proveedorAccesoDatosPersonales.
  ///
  /// In es, this message translates to:
  /// **'Datos personales'**
  String get proveedorAccesoDatosPersonales;

  /// No description provided for @proveedorAccesoEquipo.
  ///
  /// In es, this message translates to:
  /// **'Tu equipo'**
  String get proveedorAccesoEquipo;

  /// No description provided for @proveedorAccesoFotosDelDron.
  ///
  /// In es, this message translates to:
  /// **'Fotos del dron'**
  String get proveedorAccesoFotosDelDron;

  /// No description provided for @proveedorAccesoAsiIdentificamosContactanLos.
  ///
  /// In es, this message translates to:
  /// **'Así te identificamos y te contactan los clientes.'**
  String get proveedorAccesoAsiIdentificamosContactanLos;

  /// No description provided for @proveedorAccesoDronVehiculoRevisamosAntes.
  ///
  /// In es, this message translates to:
  /// **'Opcional: puedes agregar tu dron ahora o después. Lo revisamos antes de aprobarlo.'**
  String get proveedorAccesoDronVehiculoRevisamosAntes;

  /// No description provided for @proveedorAccesoFotosDronApoyo.
  ///
  /// In es, this message translates to:
  /// **'Sube las fotos que quieras. También puedes hacerlo después.'**
  String get proveedorAccesoFotosDronApoyo;

  /// No description provided for @proveedorAccesoTelefono.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get proveedorAccesoTelefono;

  /// No description provided for @proveedorAccesoRevisionTerminarRegistro.
  ///
  /// In es, this message translates to:
  /// **'En revisión al terminar el registro'**
  String get proveedorAccesoRevisionTerminarRegistro;

  /// No description provided for @proveedorAccesoCapacidadDelTanqueLitros.
  ///
  /// In es, this message translates to:
  /// **'Capacidad del tanque (litros)'**
  String get proveedorAccesoCapacidadDelTanqueLitros;

  /// No description provided for @proveedorAccesoRegistroOperador.
  ///
  /// In es, this message translates to:
  /// **'Registro de operador'**
  String get proveedorAccesoRegistroOperador;

  /// No description provided for @proveedorAccesoPasoAnterior.
  ///
  /// In es, this message translates to:
  /// **'Paso anterior'**
  String get proveedorAccesoPasoAnterior;

  /// No description provided for @proveedorAccesoContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get proveedorAccesoContinuar;

  /// No description provided for @proveedorAccesoCrearCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get proveedorAccesoCrearCuenta;

  /// No description provided for @proveedorAccesoPaso.
  ///
  /// In es, this message translates to:
  /// **'Paso {paso} de {total}, {titulo}'**
  String proveedorAccesoPaso(int paso, int total, String titulo);

  /// No description provided for @proveedorAccesoPaso2.
  ///
  /// In es, this message translates to:
  /// **'PASO {paso} DE {total}'**
  String proveedorAccesoPaso2(int paso, int total);

  /// No description provided for @proveedorAccesoTomarOtra.
  ///
  /// In es, this message translates to:
  /// **'Tomar otra'**
  String get proveedorAccesoTomarOtra;

  /// No description provided for @proveedorAccesoQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get proveedorAccesoQuitar;

  /// No description provided for @proveedorAccesoRegistroEstaRevision.
  ///
  /// In es, this message translates to:
  /// **'Tu registro está en revisión'**
  String get proveedorAccesoRegistroEstaRevision;

  /// No description provided for @proveedorAccesoAdministradorRevisaDron.
  ///
  /// In es, this message translates to:
  /// **'Un administrador revisa tu dron. Mientras tanto no verás solicitudes; te avisamos cuando estés aprobado.'**
  String get proveedorAccesoAdministradorRevisaDron;

  /// No description provided for @proveedorAccesoEntrarApp.
  ///
  /// In es, this message translates to:
  /// **'Ingresar a la app'**
  String get proveedorAccesoEntrarApp;

  /// No description provided for @proveedorNegociacionLasSolicitudesLasOfertas.
  ///
  /// In es, this message translates to:
  /// **'las solicitudes y las ofertas necesitan red.'**
  String get proveedorNegociacionLasSolicitudesLasOfertas;

  /// No description provided for @proveedorNegociacionBuscarUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Buscar lugar o cultivo'**
  String get proveedorNegociacionBuscarUbicacion;

  /// No description provided for @proveedorNegociacionVenceHoy.
  ///
  /// In es, this message translates to:
  /// **'Vence hoy'**
  String get proveedorNegociacionVenceHoy;

  /// No description provided for @operadorMercadoFiltroTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get operadorMercadoFiltroTodos;

  /// No description provided for @operadorMercadoFiltroUrgente.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get operadorMercadoFiltroUrgente;

  /// No description provided for @operadorMercadoFiltroHasta100.
  ///
  /// In es, this message translates to:
  /// **'-100 ha'**
  String get operadorMercadoFiltroHasta100;

  /// No description provided for @operadorMercadoFiltroHasta200.
  ///
  /// In es, this message translates to:
  /// **'-200 ha'**
  String get operadorMercadoFiltroHasta200;

  /// No description provided for @operadorMercadoFiltroMas200.
  ///
  /// In es, this message translates to:
  /// **'+200 ha'**
  String get operadorMercadoFiltroMas200;

  /// No description provided for @operadorMercadoFiltroSoya.
  ///
  /// In es, this message translates to:
  /// **'Soya'**
  String get operadorMercadoFiltroSoya;

  /// No description provided for @operadorMercadoFiltroMaiz.
  ///
  /// In es, this message translates to:
  /// **'Maíz'**
  String get operadorMercadoFiltroMaiz;

  /// No description provided for @operadorMercadoFiltroPotrero.
  ///
  /// In es, this message translates to:
  /// **'Potrero'**
  String get operadorMercadoFiltroPotrero;

  /// Estado vacío del mercado cuando los filtros rápidos lo dejan sin solicitudes; nombra los filtros activos.
  ///
  /// In es, this message translates to:
  /// **'Ninguna solicitud con «{filtros}»'**
  String operadorMercadoVacioConFiltro(String filtros);

  /// No description provided for @operadorMercadoVerTodas.
  ///
  /// In es, this message translates to:
  /// **'Ver todas'**
  String get operadorMercadoVerTodas;

  /// No description provided for @proveedorNegociacionAbierta.
  ///
  /// In es, this message translates to:
  /// **'Abierta'**
  String get proveedorNegociacionAbierta;

  /// No description provided for @proveedorNegociacionSolicitudAbierta.
  ///
  /// In es, this message translates to:
  /// **'Solicitud abierta'**
  String get proveedorNegociacionSolicitudAbierta;

  /// No description provided for @proveedorNegociacionLote.
  ///
  /// In es, this message translates to:
  /// **'Lote de {cultivo}'**
  String proveedorNegociacionLote(String cultivo);

  /// No description provided for @proveedorNegociacionAceptarNecesitaRedReintenta.
  ///
  /// In es, this message translates to:
  /// **'aceptar necesita red. Vuelve a intentarlo con señal.'**
  String get proveedorNegociacionAceptarNecesitaRedReintenta;

  /// No description provided for @proveedorNegociacionOfertaEnviadaPorSigues.
  ///
  /// In es, this message translates to:
  /// **'Oferta enviada a {precioHa} por ha. La sigues en «Ofertas».'**
  String proveedorNegociacionOfertaEnviadaPorSigues(String precioHa);

  /// No description provided for @proveedorNegociacionNegociacionEstaSolicitudCerro.
  ///
  /// In es, this message translates to:
  /// **'Tu negociación en esta solicitud ya se cerró. No puedes ofertar de nuevo.'**
  String get proveedorNegociacionNegociacionEstaSolicitudCerro;

  /// No description provided for @proveedorNegociacionOfertasteAquiSigueNegociacion.
  ///
  /// In es, this message translates to:
  /// **'Ya ofertaste aquí. Sigue la negociación en «Ofertas».'**
  String get proveedorNegociacionOfertasteAquiSigueNegociacion;

  /// No description provided for @proveedorNegociacionContraofertar.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar'**
  String get proveedorNegociacionContraofertar;

  /// No description provided for @proveedorNegociacionAceptar.
  ///
  /// In es, this message translates to:
  /// **'Aceptar {precioHaPropuesto}'**
  String proveedorNegociacionAceptar(String precioHaPropuesto);

  /// No description provided for @proveedorNegociacionVerDetalleDelLote.
  ///
  /// In es, this message translates to:
  /// **'Ver detalle del lote'**
  String get proveedorNegociacionVerDetalleDelLote;

  /// No description provided for @proveedorNegociacionSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión'**
  String get proveedorNegociacionSinConexion;

  /// No description provided for @proveedorNegociacionMapaSolicitudesNecesitaSenal.
  ///
  /// In es, this message translates to:
  /// **'El mapa de solicitudes necesita señal para mostrar lo que hay disponible. Vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionMapaSolicitudesNecesitaSenal;

  /// No description provided for @proveedorNegociacionPudimosCargarLasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las solicitudes'**
  String get proveedorNegociacionPudimosCargarLasSolicitudes;

  /// No description provided for @proveedorNegociacionIntentaNuevoMomento.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get proveedorNegociacionIntentaNuevoMomento;

  /// No description provided for @proveedorNegociacionNingunaSolicitudConEstos.
  ///
  /// In es, this message translates to:
  /// **'Ninguna solicitud con estos filtros'**
  String get proveedorNegociacionNingunaSolicitudConEstos;

  /// No description provided for @proveedorNegociacionHaySolicitudesAbiertasAhora.
  ///
  /// In es, this message translates to:
  /// **'No hay solicitudes abiertas ahora'**
  String get proveedorNegociacionHaySolicitudesAbiertasAhora;

  /// No description provided for @proveedorNegociacionQuitaAlgunFiltroPrueba.
  ///
  /// In es, this message translates to:
  /// **'Quita algún filtro o prueba con otra búsqueda.'**
  String get proveedorNegociacionQuitaAlgunFiltroPrueba;

  /// No description provided for @proveedorNegociacionActivaLosAvisosPerfil.
  ///
  /// In es, this message translates to:
  /// **'Activa las notificaciones en tu perfil y te avisamos cuando llegue una que te corresponda.'**
  String get proveedorNegociacionActivaLosAvisosPerfil;

  /// No description provided for @proveedorNegociacionCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando…'**
  String get proveedorNegociacionCargando;

  /// No description provided for @proveedorNegociacionVerMasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Ver más solicitudes'**
  String get proveedorNegociacionVerMasSolicitudes;

  /// No description provided for @proveedorNegociacionSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'{nombre}: {cuantas} solicitudes, {ha}'**
  String proveedorNegociacionSolicitudes(String nombre, int cuantas, String ha);

  /// No description provided for @proveedorNegociacionOfertaste.
  ///
  /// In es, this message translates to:
  /// **'Ofertaste'**
  String get proveedorNegociacionOfertaste;

  /// No description provided for @proveedorNegociacionCerrada.
  ///
  /// In es, this message translates to:
  /// **'Cerrada'**
  String get proveedorNegociacionCerrada;

  /// No description provided for @proveedorNegociacionTotal.
  ///
  /// In es, this message translates to:
  /// **'total {montoPropuesto}'**
  String proveedorNegociacionTotal(String montoPropuesto);

  /// No description provided for @proveedorNegociacionSinOfertas.
  ///
  /// In es, this message translates to:
  /// **'sin ofertas'**
  String get proveedorNegociacionSinOfertas;

  /// No description provided for @proveedorNegociacionAvisos.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get proveedorNegociacionAvisos;

  /// No description provided for @proveedorNegociacionPudimosCargarTusAvisos.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus notificaciones'**
  String get proveedorNegociacionPudimosCargarTusAvisos;

  /// No description provided for @proveedorNegociacionNuevasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Nuevas solicitudes'**
  String get proveedorNegociacionNuevasSolicitudes;

  /// No description provided for @proveedorNegociacionAvisamosCuandoClientePublica.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos cuando un cliente publica una solicitud que te corresponde. Así ofertas antes que los demás.'**
  String get proveedorNegociacionAvisamosCuandoClientePublica;

  /// No description provided for @proveedorNegociacionRegiones.
  ///
  /// In es, this message translates to:
  /// **'Regiones'**
  String get proveedorNegociacionRegiones;

  /// No description provided for @proveedorNegociacionTodasLasRegiones.
  ///
  /// In es, this message translates to:
  /// **'Todas las regiones'**
  String get proveedorNegociacionTodasLasRegiones;

  /// No description provided for @proveedorNegociacionHectareasMinimas.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas mínimas'**
  String get proveedorNegociacionHectareasMinimas;

  /// No description provided for @proveedorNegociacionCualquiera.
  ///
  /// In es, this message translates to:
  /// **'Cualquiera'**
  String get proveedorNegociacionCualquiera;

  /// No description provided for @proveedorNegociacionHa2.
  ///
  /// In es, this message translates to:
  /// **'{ha} ha'**
  String proveedorNegociacionHa2(String ha);

  /// No description provided for @proveedorNegociacionSuperficie.
  ///
  /// In es, this message translates to:
  /// **'Superficie'**
  String get proveedorNegociacionSuperficie;

  /// No description provided for @proveedorNegociacionPrecioOfrecido.
  ///
  /// In es, this message translates to:
  /// **'Precio ofrecido'**
  String get proveedorNegociacionPrecioOfrecido;

  /// No description provided for @proveedorNegociacionSinConexionVesLos.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Ves los mensajes que ya recibimos; los nuevos llegan cuando vuelva la señal.'**
  String get proveedorNegociacionSinConexionVesLos;

  /// No description provided for @proveedorNegociacionTodaviaHayMensajes.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay mensajes'**
  String get proveedorNegociacionTodaviaHayMensajes;

  /// No description provided for @proveedorNegociacionEscribeleClienteParaCoordinar.
  ///
  /// In es, this message translates to:
  /// **'Escríbele al cliente para coordinar cómo llegar al lote y a qué hora.'**
  String get proveedorNegociacionEscribeleClienteParaCoordinar;

  /// No description provided for @proveedorNegociacionServicioCerroPuedesLeer.
  ///
  /// In es, this message translates to:
  /// **'El servicio ya cerró: puedes leer la conversación pero no escribir.'**
  String get proveedorNegociacionServicioCerroPuedesLeer;

  /// No description provided for @proveedorNegociacionEscribeMensaje.
  ///
  /// In es, this message translates to:
  /// **'Escribe un mensaje'**
  String get proveedorNegociacionEscribeMensaje;

  /// No description provided for @proveedorNegociacionEnviarMensaje.
  ///
  /// In es, this message translates to:
  /// **'Enviar mensaje'**
  String get proveedorNegociacionEnviarMensaje;

  /// No description provided for @proveedorNegociacionSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Solicitud'**
  String get proveedorNegociacionSolicitud;

  /// No description provided for @proveedorNegociacionPudimosAbrirSolicitud.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la solicitud'**
  String get proveedorNegociacionPudimosAbrirSolicitud;

  /// No description provided for @proveedorNegociacionParaVerDetalleOfertar.
  ///
  /// In es, this message translates to:
  /// **'Para ver el detalle y ofertar necesitas señal. Vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionParaVerDetalleOfertar;

  /// No description provided for @proveedorNegociacionPor.
  ///
  /// In es, this message translates to:
  /// **'{precioHaPropuesto} por ha'**
  String proveedorNegociacionPor(String precioHaPropuesto);

  /// No description provided for @proveedorNegociacionTotalEstimado.
  ///
  /// In es, this message translates to:
  /// **'Total estimado {montoPropuesto}'**
  String proveedorNegociacionTotalEstimado(String montoPropuesto);

  /// No description provided for @proveedorNegociacionTodaviaTieneOfertasPrimero.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tiene ofertas: sé el primero.'**
  String get proveedorNegociacionTodaviaTieneOfertasPrimero;

  /// No description provided for @proveedorNegociacionTieneOfertaVigente.
  ///
  /// In es, this message translates to:
  /// **'Ya tiene 1 oferta vigente.'**
  String get proveedorNegociacionTieneOfertaVigente;

  /// No description provided for @proveedorNegociacionTieneOfertasVigentes.
  ///
  /// In es, this message translates to:
  /// **'Ya tiene {ofertasVigentes} ofertas vigentes.'**
  String proveedorNegociacionTieneOfertasVigentes(int ofertasVigentes);

  /// No description provided for @proveedorNegociacionContactoConClienteLlega.
  ///
  /// In es, this message translates to:
  /// **'Los datos de contacto del cliente se muestran solo si te elige. Hasta entonces no ves su nombre, teléfono ni dirección.'**
  String get proveedorNegociacionContactoConClienteLlega;

  /// No description provided for @proveedorNegociacionOfertaEnviadaPorVes.
  ///
  /// In es, this message translates to:
  /// **'Oferta enviada: {precioHa} por ha. La ves en «Mis ofertas».'**
  String proveedorNegociacionOfertaEnviadaPorVes(String precioHa);

  /// No description provided for @proveedorNegociacionFechaDeseada.
  ///
  /// In es, this message translates to:
  /// **'Fecha deseada'**
  String get proveedorNegociacionFechaDeseada;

  /// No description provided for @proveedorNegociacionAl.
  ///
  /// In es, this message translates to:
  /// **'{ventanaDesde} al {ventanaHasta}'**
  String proveedorNegociacionAl(String ventanaDesde, String ventanaHasta);

  /// No description provided for @proveedorNegociacionAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Aplicación'**
  String get proveedorNegociacionAplicacion;

  /// No description provided for @proveedorNegociacionProducto.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get proveedorNegociacionProducto;

  /// No description provided for @proveedorNegociacionPoneProducto.
  ///
  /// In es, this message translates to:
  /// **'Quién aporta el producto'**
  String get proveedorNegociacionPoneProducto;

  /// No description provided for @proveedorNegociacionCliente.
  ///
  /// In es, this message translates to:
  /// **'El cliente'**
  String get proveedorNegociacionCliente;

  /// No description provided for @proveedorNegociacionTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get proveedorNegociacionTu;

  /// No description provided for @proveedorNegociacionUrgencia.
  ///
  /// In es, this message translates to:
  /// **'Urgencia'**
  String get proveedorNegociacionUrgencia;

  /// No description provided for @proveedorNegociacionPideAtencionPronta.
  ///
  /// In es, this message translates to:
  /// **'Lo necesita pronto'**
  String get proveedorNegociacionPideAtencionPronta;

  /// No description provided for @proveedorNegociacionComoLlegar.
  ///
  /// In es, this message translates to:
  /// **'Cómo llegar'**
  String get proveedorNegociacionComoLlegar;

  /// No description provided for @proveedorNegociacionCuidar.
  ///
  /// In es, this message translates to:
  /// **'Colindantes sensibles'**
  String get proveedorNegociacionCuidar;

  /// No description provided for @proveedorNegociacionAbiertaHasta.
  ///
  /// In es, this message translates to:
  /// **'Abierta hasta'**
  String get proveedorNegociacionAbiertaHasta;

  /// No description provided for @proveedorNegociacionContraofertarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar Bs {precio}/ha'**
  String proveedorNegociacionContraofertarPrecio(String precio);

  /// No description provided for @proveedorNegociacionEscribePrecioMayorCero.
  ///
  /// In es, this message translates to:
  /// **'Escribe un precio mayor a cero.'**
  String get proveedorNegociacionEscribePrecioMayorCero;

  /// No description provided for @proveedorNegociacionMismoPrecioCambialoAcepta.
  ///
  /// In es, this message translates to:
  /// **'Es el mismo precio. Cámbialo o acepta el actual.'**
  String get proveedorNegociacionMismoPrecioCambialoAcepta;

  /// No description provided for @proveedorNegociacionPor2.
  ///
  /// In es, this message translates to:
  /// **'{etiquetaReferencia}: {precioReferencia} por ha'**
  String proveedorNegociacionPor2(
    String etiquetaReferencia,
    String precioReferencia,
  );

  /// No description provided for @proveedorNegociacionPrecioPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'Tu precio por hectárea (Bs)'**
  String get proveedorNegociacionPrecioPorHectarea;

  /// No description provided for @proveedorNegociacionTotalApareceCuandoEscribes.
  ///
  /// In es, this message translates to:
  /// **'El total aparece cuando escribes el precio.'**
  String get proveedorNegociacionTotalApareceCuandoEscribes;

  /// No description provided for @proveedorNegociacionMensajeParaClienteOpcional.
  ///
  /// In es, this message translates to:
  /// **'Mensaje para el cliente (opcional)'**
  String get proveedorNegociacionMensajeParaClienteOpcional;

  /// No description provided for @proveedorNegociacionTusOfertasVenCon.
  ///
  /// In es, this message translates to:
  /// **'tus ofertas se ven con red.'**
  String get proveedorNegociacionTusOfertasVenCon;

  /// No description provided for @proveedorNegociacionQueVesPuedeEstar.
  ///
  /// In es, this message translates to:
  /// **'lo que ves puede estar desactualizado.'**
  String get proveedorNegociacionQueVesPuedeEstar;

  /// No description provided for @proveedorNegociacionMisOfertas.
  ///
  /// In es, this message translates to:
  /// **'Mis ofertas'**
  String get proveedorNegociacionMisOfertas;

  /// No description provided for @proveedorNegociacionDisponibles.
  ///
  /// In es, this message translates to:
  /// **'Disponibles'**
  String get proveedorNegociacionDisponibles;

  /// No description provided for @proveedorNegociacionActivas.
  ///
  /// In es, this message translates to:
  /// **'Activas'**
  String get proveedorNegociacionActivas;

  /// No description provided for @proveedorNegociacionGanadas.
  ///
  /// In es, this message translates to:
  /// **'Ganadas'**
  String get proveedorNegociacionGanadas;

  /// No description provided for @proveedorNegociacionCerradas.
  ///
  /// In es, this message translates to:
  /// **'Cerradas'**
  String get proveedorNegociacionCerradas;

  /// No description provided for @proveedorNegociacionParaVerResponderTus.
  ///
  /// In es, this message translates to:
  /// **'Para ver y responder tus ofertas necesitas señal. Vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionParaVerResponderTus;

  /// No description provided for @proveedorNegociacionPudimosCargarTusOfertas.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus ofertas'**
  String get proveedorNegociacionPudimosCargarTusOfertas;

  /// No description provided for @proveedorNegociacionTodaviaHicisteOfertas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hiciste ofertas'**
  String get proveedorNegociacionTodaviaHicisteOfertas;

  /// No description provided for @proveedorNegociacionAbreUnaSolicitudMapa.
  ///
  /// In es, this message translates to:
  /// **'En Solicitudes, abre una y acepta el precio del cliente o propón el tuyo.'**
  String get proveedorNegociacionAbreUnaSolicitudMapa;

  /// No description provided for @proveedorNegociacionTienesNegociacionesActivas.
  ///
  /// In es, this message translates to:
  /// **'No tienes negociaciones activas'**
  String get proveedorNegociacionTienesNegociacionesActivas;

  /// No description provided for @proveedorNegociacionCuandoOfertesMapaConversacion.
  ///
  /// In es, this message translates to:
  /// **'Cuando ofertes en Solicitudes, la conversación aparece aquí.'**
  String get proveedorNegociacionCuandoOfertesMapaConversacion;

  /// No description provided for @proveedorNegociacionAunGanasteNinguna.
  ///
  /// In es, this message translates to:
  /// **'Aún no ganaste ninguna'**
  String get proveedorNegociacionAunGanasteNinguna;

  /// No description provided for @proveedorNegociacionLasSolicitudesLasQue.
  ///
  /// In es, this message translates to:
  /// **'Las solicitudes en las que el cliente te elige quedan aquí.'**
  String get proveedorNegociacionLasSolicitudesLasQue;

  /// No description provided for @proveedorNegociacionNadaCerradoTodavia.
  ///
  /// In es, this message translates to:
  /// **'Nada cerrado todavía'**
  String get proveedorNegociacionNadaCerradoTodavia;

  /// No description provided for @proveedorNegociacionLasOfertasRechazadasRetiradas.
  ///
  /// In es, this message translates to:
  /// **'Las ofertas rechazadas, retiradas o vencidas se guardan aquí.'**
  String get proveedorNegociacionLasOfertasRechazadasRetiradas;

  /// No description provided for @proveedorNegociacionTurno.
  ///
  /// In es, this message translates to:
  /// **'Tu turno · R{rondaQueSigue}/5'**
  String proveedorNegociacionTurno(int rondaQueSigue);

  /// No description provided for @proveedorNegociacionEsperando.
  ///
  /// In es, this message translates to:
  /// **'Esperando · R{rondaQueSigue}/5'**
  String proveedorNegociacionEsperando(int rondaQueSigue);

  /// No description provided for @proveedorNegociacionAceptada.
  ///
  /// In es, this message translates to:
  /// **'Aceptada'**
  String get proveedorNegociacionAceptada;

  /// No description provided for @proveedorNegociacionRechazada.
  ///
  /// In es, this message translates to:
  /// **'Rechazada'**
  String get proveedorNegociacionRechazada;

  /// No description provided for @proveedorNegociacionSolicitud2.
  ///
  /// In es, this message translates to:
  /// **'Solicitud {solicitudId}'**
  String proveedorNegociacionSolicitud2(int solicitudId);

  /// No description provided for @proveedorNegociacionHa3.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} ha'**
  String proveedorNegociacionHa3(String hectareas);

  /// No description provided for @proveedorNegociacionCliente2.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get proveedorNegociacionCliente2;

  /// No description provided for @proveedorNegociacionVenceLas.
  ///
  /// In es, this message translates to:
  /// **'Vence {venceEn} a las {venceEn2}'**
  String proveedorNegociacionVenceLas(String venceEn, String venceEn2);

  /// No description provided for @proveedorNegociacionOfertarNecesitaRedPrecio.
  ///
  /// In es, this message translates to:
  /// **'ofertar necesita red. Tu precio se conserva y no se envió nada.'**
  String get proveedorNegociacionOfertarNecesitaRedPrecio;

  /// No description provided for @proveedorNegociacionVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get proveedorNegociacionVolver;

  /// No description provided for @proveedorNegociacionYaNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Esta solicitud ya no está disponible'**
  String get proveedorNegociacionYaNoDisponible;

  /// No description provided for @proveedorNegociacionYaNoDisponibleDetalle.
  ///
  /// In es, this message translates to:
  /// **'El cliente la cerró o se la dieron a otro operador. Puedes ver otras en Solicitudes.'**
  String get proveedorNegociacionYaNoDisponibleDetalle;

  /// No description provided for @proveedorNegociacionNegociacionConCliente.
  ///
  /// In es, this message translates to:
  /// **'Negociación con el cliente'**
  String get proveedorNegociacionNegociacionConCliente;

  /// No description provided for @proveedorNegociacionRonda.
  ///
  /// In es, this message translates to:
  /// **'Ronda {ronda} de {total}'**
  String proveedorNegociacionRonda(int ronda, int total);

  /// No description provided for @proveedorNegociacionAbrirNegociacionNecesitaRed.
  ///
  /// In es, this message translates to:
  /// **'abrir la negociación necesita red.'**
  String get proveedorNegociacionAbrirNegociacionNecesitaRed;

  /// No description provided for @proveedorNegociacionNegociarEntreDosPersonas.
  ///
  /// In es, this message translates to:
  /// **'Negociar necesita señal. No se perdió nada: vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionNegociarEntreDosPersonas;

  /// No description provided for @proveedorNegociacionPudimosAbrirNegociacion.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la negociación'**
  String get proveedorNegociacionPudimosAbrirNegociacion;

  /// No description provided for @proveedorNegociacionTu2.
  ///
  /// In es, this message translates to:
  /// **'TÚ'**
  String get proveedorNegociacionTu2;

  /// No description provided for @proveedorNegociacionPublicado.
  ///
  /// In es, this message translates to:
  /// **'Publicado'**
  String get proveedorNegociacionPublicado;

  /// No description provided for @proveedorNegociacionAceptasteSolicitudTuyaContacto.
  ///
  /// In es, this message translates to:
  /// **'Aceptaste la oferta: la solicitud es tuya. Los datos del cliente aparecen en «Servicio».'**
  String get proveedorNegociacionAceptasteSolicitudTuyaContacto;

  /// No description provided for @proveedorNegociacionRechazasteOfertaNegociacionCerro.
  ///
  /// In es, this message translates to:
  /// **'Rechazaste la oferta. La negociación se cerró.'**
  String get proveedorNegociacionRechazasteOfertaNegociacionCerro;

  /// No description provided for @proveedorNegociacionRetirasteOfertaNegociacionCerro.
  ///
  /// In es, this message translates to:
  /// **'Retiraste tu oferta. La negociación se cerró.'**
  String get proveedorNegociacionRetirasteOfertaNegociacionCerro;

  /// No description provided for @proveedorNegociacionEsperandoClienteAvisamosCuando.
  ///
  /// In es, this message translates to:
  /// **'Esperando al cliente · te avisamos cuando responda'**
  String get proveedorNegociacionEsperandoClienteAvisamosCuando;

  /// No description provided for @proveedorNegociacionEstaNegociacionCerroPuede.
  ///
  /// In es, this message translates to:
  /// **'Esta negociación ya se cerró. No se puede ofertar de nuevo.'**
  String get proveedorNegociacionEstaNegociacionCerroPuede;

  /// No description provided for @proveedorNegociacionTurnoRondaFinalAceptas.
  ///
  /// In es, this message translates to:
  /// **'Tu turno · es la ronda final: aceptas o la negociación se cierra'**
  String get proveedorNegociacionTurnoRondaFinalAceptas;

  /// No description provided for @proveedorNegociacionTurnoDespuesSoloQueda.
  ///
  /// In es, this message translates to:
  /// **'Tu turno · después solo queda la ronda {rondasMaximas}'**
  String proveedorNegociacionTurnoDespuesSoloQueda(int rondasMaximas);

  /// No description provided for @proveedorNegociacionTurnoRonda.
  ///
  /// In es, this message translates to:
  /// **'Tu turno · ronda {ronda} de {rondasMaximas}'**
  String proveedorNegociacionTurnoRonda(int ronda, int rondasMaximas);

  /// No description provided for @proveedorNegociacionVerMisOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ver mis ofertas'**
  String get proveedorNegociacionVerMisOfertas;

  /// No description provided for @proveedorNegociacionRetirarOferta.
  ///
  /// In es, this message translates to:
  /// **'Retirar mi oferta'**
  String get proveedorNegociacionRetirarOferta;

  /// No description provided for @proveedorNegociacionPrecioPorHectarea2.
  ///
  /// In es, this message translates to:
  /// **'Tu precio por hectárea'**
  String get proveedorNegociacionPrecioPorHectarea2;

  /// No description provided for @proveedorNegociacionTotal2.
  ///
  /// In es, this message translates to:
  /// **'total {total}'**
  String proveedorNegociacionTotal2(String total);

  /// No description provided for @proveedorNegociacionAceptar2.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get proveedorNegociacionAceptar2;

  /// No description provided for @proveedorNegociacionAceptar3.
  ///
  /// In es, this message translates to:
  /// **'Aceptar {aceptable}'**
  String proveedorNegociacionAceptar3(String aceptable);

  /// No description provided for @proveedorNegociacionReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar {precio}'**
  String proveedorNegociacionReintentar(int precio);

  /// No description provided for @proveedorNegociacionEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar {precio}'**
  String proveedorNegociacionEnviar(int precio);

  /// No description provided for @proveedorNegociacionRechazar.
  ///
  /// In es, this message translates to:
  /// **'Rechazar'**
  String get proveedorNegociacionRechazar;

  /// No description provided for @proveedorNegociacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Negociación'**
  String get proveedorNegociacionTitulo;

  /// No description provided for @proveedorNegociacionTuTurno.
  ///
  /// In es, this message translates to:
  /// **'Tu turno'**
  String get proveedorNegociacionTuTurno;

  /// No description provided for @proveedorNegociacionHistorial.
  ///
  /// In es, this message translates to:
  /// **'Ofertas'**
  String get proveedorNegociacionHistorial;

  /// No description provided for @proveedorNegociacionQuienCliente.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get proveedorNegociacionQuienCliente;

  /// No description provided for @proveedorNegociacionQuienTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get proveedorNegociacionQuienTu;

  /// No description provided for @proveedorNegociacionNotaPenultima.
  ///
  /// In es, this message translates to:
  /// **'Después de esta solo queda la ronda {rondasMaximas}.'**
  String proveedorNegociacionNotaPenultima(int rondasMaximas);

  /// No description provided for @proveedorNegociacionNotaFinal.
  ///
  /// In es, this message translates to:
  /// **'Es la ronda final: aceptas o la negociación se cierra.'**
  String get proveedorNegociacionNotaFinal;

  /// No description provided for @proveedorNegociacionUnidadPrecio.
  ///
  /// In es, this message translates to:
  /// **'Bs por hectárea'**
  String get proveedorNegociacionUnidadPrecio;

  /// No description provided for @proveedorNegociacionAceptarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Aceptar Bs {precio}/ha'**
  String proveedorNegociacionAceptarPrecio(String precio);

  /// No description provided for @proveedorNegociacionReintentarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Reintentar Bs {precio}/ha'**
  String proveedorNegociacionReintentarPrecio(String precio);

  /// No description provided for @proveedorNegociacionCambiaPrecio.
  ///
  /// In es, this message translates to:
  /// **'Es el precio del cliente. Cámbialo para contraofertar.'**
  String get proveedorNegociacionCambiaPrecio;

  /// No description provided for @proveedorNegociacionTotalDetalle.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} × Bs {precio}'**
  String proveedorNegociacionTotalDetalle(String hectareas, String precio);

  /// No description provided for @proveedorNegociacionPrecioClienteDetalle.
  ///
  /// In es, this message translates to:
  /// **'Total Bs {total} · {hectareas}'**
  String proveedorNegociacionPrecioClienteDetalle(
    String total,
    String hectareas,
  );

  /// No description provided for @negociacionNotaTotal.
  ///
  /// In es, this message translates to:
  /// **'Vista previa: el monto final lo calcula el servidor y se paga fuera de la app.'**
  String get negociacionNotaTotal;

  /// No description provided for @proveedorEjecucionServicio.
  ///
  /// In es, this message translates to:
  /// **'Servicio'**
  String get proveedorEjecucionServicio;

  /// No description provided for @contratosErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer tus trabajos'**
  String get contratosErrorTitulo;

  /// No description provided for @contratosErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Algo falló de nuestro lado. Vuelve a intentarlo en un momento.'**
  String get contratosErrorDetalle;

  /// No description provided for @contratosErrorSinRed.
  ///
  /// In es, this message translates to:
  /// **'Necesitamos señal para ver tus trabajos. Conéctate y vuelve a intentarlo.'**
  String get contratosErrorSinRed;

  /// No description provided for @contratosActualizacionFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos actualizar. Estás viendo lo último que cargó; desliza hacia abajo para reintentar.'**
  String get contratosActualizacionFallo;

  /// No description provided for @proveedorEjecucionTodaviaTienesServicioAdjudicado.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes un trabajo en marcha'**
  String get proveedorEjecucionTodaviaTienesServicioAdjudicado;

  /// No description provided for @proveedorEjecucionCuandoClienteElijaServicio.
  ///
  /// In es, this message translates to:
  /// **'Cuando un cliente te elija, el servicio aparece aquí con sus datos de contacto. Desliza hacia abajo para actualizar.'**
  String get proveedorEjecucionCuandoClienteElijaServicio;

  /// No description provided for @proveedorEjecucionPrecioAcordado.
  ///
  /// In es, this message translates to:
  /// **'Precio acordado'**
  String get proveedorEjecucionPrecioAcordado;

  /// No description provided for @proveedorEjecucionPor.
  ///
  /// In es, this message translates to:
  /// **'{precioHaAcordado} por ha'**
  String proveedorEjecucionPor(String precioHaAcordado);

  /// No description provided for @proveedorEjecucionAl.
  ///
  /// In es, this message translates to:
  /// **'{ventanaDesde} al {ventanaHasta}'**
  String proveedorEjecucionAl(String ventanaDesde, String ventanaHasta);

  /// No description provided for @proveedorEjecucionProducto.
  ///
  /// In es, this message translates to:
  /// **'Producto'**
  String get proveedorEjecucionProducto;

  /// No description provided for @proveedorEjecucionPoneProducto.
  ///
  /// In es, this message translates to:
  /// **'Quién aporta el producto'**
  String get proveedorEjecucionPoneProducto;

  /// No description provided for @proveedorEjecucionCliente.
  ///
  /// In es, this message translates to:
  /// **'El cliente'**
  String get proveedorEjecucionCliente;

  /// No description provided for @proveedorEjecucionTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get proveedorEjecucionTu;

  /// No description provided for @proveedorEjecucionComoLlegar.
  ///
  /// In es, this message translates to:
  /// **'Cómo llegar'**
  String get proveedorEjecucionComoLlegar;

  /// No description provided for @proveedorEjecucionCuidar.
  ///
  /// In es, this message translates to:
  /// **'Colindantes sensibles'**
  String get proveedorEjecucionCuidar;

  /// No description provided for @contratoRescindidoEstado.
  ///
  /// In es, this message translates to:
  /// **'Trabajo rescindido'**
  String get contratoRescindidoEstado;

  /// No description provided for @contratoElAcuerdo.
  ///
  /// In es, this message translates to:
  /// **'Lo acordado'**
  String get contratoElAcuerdo;

  /// No description provided for @contratoMontoAcordado.
  ///
  /// In es, this message translates to:
  /// **'Monto acordado'**
  String get contratoMontoAcordado;

  /// No description provided for @contratoPeriodo.
  ///
  /// In es, this message translates to:
  /// **'Periodo'**
  String get contratoPeriodo;

  /// No description provided for @contratoAcuerdoEnPersona.
  ///
  /// In es, this message translates to:
  /// **'Cómo y cuándo se trabaja el lote lo acuerdas en persona con el cliente. AgroYa registra lo acordado, no acompaña el trabajo.'**
  String get contratoAcuerdoEnPersona;

  /// No description provided for @contratoPasarEnTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Pasar a «En trabajo»'**
  String get contratoPasarEnTrabajo;

  /// No description provided for @contratoYaEnTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Estás en «En trabajo»: no recibes notificaciones de nuevas solicitudes hasta que vuelvas a «Disponible».'**
  String get contratoYaEnTrabajo;

  /// No description provided for @contratoRescindir.
  ///
  /// In es, this message translates to:
  /// **'Rescindir trabajo'**
  String get contratoRescindir;

  /// No description provided for @contratoRescindirTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Rescindir el trabajo?'**
  String get contratoRescindirTitulo;

  /// No description provided for @contratoRescindirAviso.
  ///
  /// In es, this message translates to:
  /// **'Rescindir baja tu calificación. El cliente podrá calificarte.'**
  String get contratoRescindirAviso;

  /// No description provided for @contratoMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get contratoMotivo;

  /// No description provided for @contratoMotivoCorto.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos {minimo} caracteres.'**
  String contratoMotivoCorto(int minimo);

  /// No description provided for @contratoVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get contratoVolver;

  /// No description provided for @contratoRescindidoAviso.
  ///
  /// In es, this message translates to:
  /// **'Rescindiste el trabajo. Ya puedes calificar al cliente.'**
  String get contratoRescindidoAviso;

  /// No description provided for @contratoSinRed.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión. No se guardó nada: conéctate y vuelve a intentarlo.'**
  String get contratoSinRed;

  /// No description provided for @contratoErrorGenerico.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la acción. Vuelve a intentarlo en un momento.'**
  String get contratoErrorGenerico;

  /// No description provided for @contratoNoPermiteRescindir.
  ///
  /// In es, this message translates to:
  /// **'Este trabajo ya no se puede rescindir. Vuelve a la lista de servicios y actualiza.'**
  String get contratoNoPermiteRescindir;

  /// No description provided for @contratoCalificarCliente.
  ///
  /// In es, this message translates to:
  /// **'Calificar al cliente'**
  String get contratoCalificarCliente;

  /// No description provided for @contratoCalificarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue el trabajo?'**
  String get contratoCalificarTitulo;

  /// No description provided for @contratoCalificarEtiquetas.
  ///
  /// In es, this message translates to:
  /// **'¿Qué destacas? (opcional)'**
  String get contratoCalificarEtiquetas;

  /// No description provided for @contratoCalificarComentario.
  ///
  /// In es, this message translates to:
  /// **'Comentario (opcional)'**
  String get contratoCalificarComentario;

  /// No description provided for @contratoCalificarEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar calificación'**
  String get contratoCalificarEnviar;

  /// No description provided for @contratoCalificarVerTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Ver el trabajo'**
  String get contratoCalificarVerTrabajo;

  /// No description provided for @contratoCalificarReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get contratoCalificarReintentar;

  /// No description provided for @contratoCalificarGracias.
  ///
  /// In es, this message translates to:
  /// **'Gracias. Tu calificación quedó registrada.'**
  String get contratoCalificarGracias;

  /// No description provided for @contratoCalificado.
  ///
  /// In es, this message translates to:
  /// **'Ya calificaste a este cliente'**
  String get contratoCalificado;

  /// No description provided for @contratoServiciosEnEjecucion.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 trabajo en marcha} other{{cantidad} trabajos en marcha}}'**
  String contratoServiciosEnEjecucion(int cantidad);

  /// No description provided for @proveedorAccesoSinConexionQueEscribiste.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Lo que escribiste se conserva: vuelve a intentarlo con señal y seguimos donde quedó.'**
  String get proveedorAccesoSinConexionQueEscribiste;

  /// No description provided for @proveedorAccesoPudimosCompletarRegistroIntenta.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar el registro. Vuelve a intentarlo.'**
  String get proveedorAccesoPudimosCompletarRegistroIntenta;

  /// No description provided for @proveedorAccesoSesionVencioEntraNuevo.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión venció. Ingresa de nuevo.'**
  String get proveedorAccesoSesionVencioEntraNuevo;

  /// No description provided for @proveedorAccesoSinConexionNecesitasSenal.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Necesitas señal para ingresar; lo que ya guardaste en el teléfono sigue ahí.'**
  String get proveedorAccesoSinConexionNecesitasSenal;

  /// No description provided for @proveedorAccesoEstaCuentaEstaApp.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta no es de esta app.'**
  String get proveedorAccesoEstaCuentaEstaApp;

  /// No description provided for @proveedorAccesoPudimosEntrarIntentaNuevo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos ingresar. Vuelve a intentarlo en un momento.'**
  String get proveedorAccesoPudimosEntrarIntentaNuevo;

  /// No description provided for @proveedorEntradaVerificacionVencida.
  ///
  /// In es, this message translates to:
  /// **'Tu verificación venció. Pide un código nuevo para ingresar.'**
  String get proveedorEntradaVerificacionVencida;

  /// No description provided for @proveedorEntradaCuentaDeshabilitada.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta está deshabilitada. Escribe a soporte para revisarla.'**
  String get proveedorEntradaCuentaDeshabilitada;

  /// No description provided for @proveedorEntradaTelefonoEnConflicto.
  ///
  /// In es, this message translates to:
  /// **'No es posible ingresar con este correo. Escribe a soporte para resolverlo.'**
  String get proveedorEntradaTelefonoEnConflicto;

  /// No description provided for @proveedorEntradaNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'El ingreso con el correo no está disponible ahora. Vuelve a intentarlo más tarde.'**
  String get proveedorEntradaNoDisponible;

  /// No description provided for @proveedorNegociacionSinConexionPuedeQue.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: puede que lo que ves esté desactualizado.'**
  String get proveedorNegociacionSinConexionPuedeQue;

  /// No description provided for @proveedorNegociacionListoClienteEligioPuedes.
  ///
  /// In es, this message translates to:
  /// **'¡Listo! El cliente te eligió. Ya puedes escribirle desde «Servicio».'**
  String get proveedorNegociacionListoClienteEligioPuedes;

  /// No description provided for @proveedorNegociacionRechazasteOfertaDelCliente.
  ///
  /// In es, this message translates to:
  /// **'Rechazaste la oferta del cliente.'**
  String get proveedorNegociacionRechazasteOfertaDelCliente;

  /// No description provided for @proveedorNegociacionRetirasteOferta.
  ///
  /// In es, this message translates to:
  /// **'Retiraste tu oferta.'**
  String get proveedorNegociacionRetirasteOferta;

  /// No description provided for @proveedorNegociacionEnviasteContraoferta.
  ///
  /// In es, this message translates to:
  /// **'Enviaste tu contraoferta.'**
  String get proveedorNegociacionEnviasteContraoferta;

  /// No description provided for @proveedorNegociacionHayConexionEnvioNada.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se envió nada: vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionHayConexionEnvioNada;

  /// No description provided for @proveedorNegociacionEsaOfertaEstaVigente.
  ///
  /// In es, this message translates to:
  /// **'Esa oferta ya no está vigente: el cliente respondió o venció. Actualizamos tu lista.'**
  String get proveedorNegociacionEsaOfertaEstaVigente;

  /// No description provided for @proveedorNegociacionClienteEligioOtroOperador.
  ///
  /// In es, this message translates to:
  /// **'El cliente ya eligió a otro operador para esta solicitud.'**
  String get proveedorNegociacionClienteEligioOtroOperador;

  /// No description provided for @proveedorNegociacionEquipoEstaDisponiblePara.
  ///
  /// In es, this message translates to:
  /// **'Tu equipo no está disponible para esas fechas. Revisa tus drones.'**
  String get proveedorNegociacionEquipoEstaDisponiblePara;

  /// No description provided for @proveedorNegociacionSinConexionMensajeSigue.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tu mensaje sigue aquí: vuelve a intentarlo.'**
  String get proveedorNegociacionSinConexionMensajeSigue;

  /// No description provided for @proveedorNegociacionRetiroReintentaCuandoTengas.
  ///
  /// In es, this message translates to:
  /// **'No se retiró. Vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionRetiroReintentaCuandoTengas;

  /// No description provided for @proveedorNegociacionEnvioPrecioSigueAqui.
  ///
  /// In es, this message translates to:
  /// **'No se envió. Tu precio sigue aquí: vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionEnvioPrecioSigueAqui;

  /// No description provided for @proveedorNegociacionEsaOfertaEstaVigente2.
  ///
  /// In es, this message translates to:
  /// **'Esa oferta ya no está vigente: el cliente respondió o venció.'**
  String get proveedorNegociacionEsaOfertaEstaVigente2;

  /// No description provided for @proveedorNegociacionHayConexionQueEscribiste.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Lo que escribiste se conserva: vuelve a intentarlo cuando tengas señal.'**
  String get proveedorNegociacionHayConexionQueEscribiste;

  /// No description provided for @proveedorDronFotosEnRevision.
  ///
  /// In es, this message translates to:
  /// **'{n} en revisión'**
  String proveedorDronFotosEnRevision(int n);

  /// No description provided for @proveedorDronFotosAprobadas.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 aprobada} other{{n} aprobadas}}'**
  String proveedorDronFotosAprobadas(int n);

  /// No description provided for @proveedorDronFotosRechazadas.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 rechazada} other{{n} rechazadas}}'**
  String proveedorDronFotosRechazadas(int n);

  /// No description provided for @proveedorDronFotos.
  ///
  /// In es, this message translates to:
  /// **'Fotos: {detalle}'**
  String proveedorDronFotos(String detalle);

  /// No description provided for @proveedorEjecucionServicioSemantica.
  ///
  /// In es, this message translates to:
  /// **'{hectareas}{cultivo}, {estado}{pendientes}'**
  String proveedorEjecucionServicioSemantica(
    String hectareas,
    String cultivo,
    String estado,
    String pendientes,
  );

  /// No description provided for @proveedorEjecucionDeCultivo.
  ///
  /// In es, this message translates to:
  /// **' de {cultivo}'**
  String proveedorEjecucionDeCultivo(String cultivo);

  /// No description provided for @proveedorPerfilGraficoBarras.
  ///
  /// In es, this message translates to:
  /// **'Gráfico de barras de hectáreas por mes: {detalle}'**
  String proveedorPerfilGraficoBarras(String detalle);

  /// No description provided for @proveedorNegociacionTotalPrecioCliente.
  ///
  /// In es, this message translates to:
  /// **'Total al precio del cliente: {monto}{ofertas}'**
  String proveedorNegociacionTotalPrecioCliente(String monto, String ofertas);

  /// No description provided for @proveedorNegociacionOfertasSufijo.
  ///
  /// In es, this message translates to:
  /// **' · {cantidad, plural, =1{1 oferta} other{{cantidad} ofertas}}'**
  String proveedorNegociacionOfertasSufijo(int cantidad);

  /// No description provided for @proveedorNegociacionSolicitudSemantica.
  ///
  /// In es, this message translates to:
  /// **'Solicitud en {ubicacion}, {hectareas}, {precio} por hectárea, {cantidad, plural, =1{1 oferta} other{{cantidad} ofertas}}{vence}'**
  String proveedorNegociacionSolicitudSemantica(
    String ubicacion,
    String hectareas,
    String precio,
    int cantidad,
    String vence,
  );

  /// No description provided for @proveedorNegociacionUbicacionSinIndicar.
  ///
  /// In es, this message translates to:
  /// **'ubicación sin indicar'**
  String get proveedorNegociacionUbicacionSinIndicar;

  /// No description provided for @proveedorNegociacionAvisosSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Las notificaciones se configuran con señal.'**
  String get proveedorNegociacionAvisosSinConexion;

  /// No description provided for @proveedorNegociacionAvisosNoGuardado.
  ///
  /// In es, this message translates to:
  /// **'No se guardó: no hay conexión. Vuelve a intentarlo con señal.'**
  String get proveedorNegociacionAvisosNoGuardado;

  /// No description provided for @proveedorNegociacionMapaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Mapa de solicitudes abiertas, {cantidad, plural, =1{1 solicitud} other{{cantidad} solicitudes}}'**
  String proveedorNegociacionMapaSemantica(int cantidad);

  /// No description provided for @proveedorNegociacionChatConCliente.
  ///
  /// In es, this message translates to:
  /// **'Chat con el cliente'**
  String get proveedorNegociacionChatConCliente;

  /// No description provided for @proveedorNegociacionEnviarContraoferta.
  ///
  /// In es, this message translates to:
  /// **'Enviar contraoferta'**
  String get proveedorNegociacionEnviarContraoferta;

  /// No description provided for @proveedorNegociacionOfertaSemantica.
  ///
  /// In es, this message translates to:
  /// **'{titulo}, {detalle}, {etiqueta}{cliente}{mia}'**
  String proveedorNegociacionOfertaSemantica(
    String titulo,
    String detalle,
    String etiqueta,
    String cliente,
    String mia,
  );

  /// No description provided for @proveedorNegociacionPrecioClienteSufijo.
  ///
  /// In es, this message translates to:
  /// **', cliente {precio} bolivianos por hectárea'**
  String proveedorNegociacionPrecioClienteSufijo(String precio);

  /// No description provided for @proveedorNegociacionPrecioMioSufijo.
  ///
  /// In es, this message translates to:
  /// **', tú {precio}'**
  String proveedorNegociacionPrecioMioSufijo(String precio);

  /// No description provided for @proveedorNegociacionRondaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Ronda {ronda} de {total}{turno}'**
  String proveedorNegociacionRondaSemantica(int ronda, int total, String turno);

  /// No description provided for @proveedorNegociacionEsTuTurno.
  ///
  /// In es, this message translates to:
  /// **', es tu turno'**
  String get proveedorNegociacionEsTuTurno;

  /// No description provided for @terrenosFotoSemantica.
  ///
  /// In es, this message translates to:
  /// **'Foto {numero} de {total} del terreno{descripcion}'**
  String terrenosFotoSemantica(int numero, int total, String descripcion);

  /// No description provided for @terrenosFotoDescripcionSufijo.
  ///
  /// In es, this message translates to:
  /// **': {descripcion}'**
  String terrenosFotoDescripcionSufijo(String descripcion);

  /// No description provided for @accesoRolCliente.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get accesoRolCliente;

  /// No description provided for @accesoRolClienteDetalle.
  ///
  /// In es, this message translates to:
  /// **'Publico lotes y elijo al operador'**
  String get accesoRolClienteDetalle;

  /// No description provided for @accesoRolClienteBoton.
  ///
  /// In es, this message translates to:
  /// **'cliente'**
  String get accesoRolClienteBoton;

  /// No description provided for @accesoRolOperador.
  ///
  /// In es, this message translates to:
  /// **'Operador'**
  String get accesoRolOperador;

  /// No description provided for @accesoRolOperadorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Busco lotes y negocio el precio'**
  String get accesoRolOperadorDetalle;

  /// No description provided for @accesoRolOperadorBoton.
  ///
  /// In es, this message translates to:
  /// **'operador'**
  String get accesoRolOperadorBoton;

  /// No description provided for @proveedorNegociacionVenceHoySufijo.
  ///
  /// In es, this message translates to:
  /// **', vence hoy'**
  String get proveedorNegociacionVenceHoySufijo;

  /// No description provided for @proveedorAccesoDatoObligatorio.
  ///
  /// In es, this message translates to:
  /// **'Este dato es obligatorio.'**
  String get proveedorAccesoDatoObligatorio;

  /// No description provided for @proveedorAccesoNumeroMayorCero.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número mayor a cero.'**
  String get proveedorAccesoNumeroMayorCero;

  /// No description provided for @componentesSinSenal.
  ///
  /// In es, this message translates to:
  /// **'Sin señal'**
  String get componentesSinSenal;

  /// No description provided for @componentesNuevoServicio.
  ///
  /// In es, this message translates to:
  /// **'NUEVO SERVICIO'**
  String get componentesNuevoServicio;

  /// No description provided for @componentesTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get componentesTotal;

  /// No description provided for @componentesSyncEnDispositivo.
  ///
  /// In es, this message translates to:
  /// **'En este teléfono'**
  String get componentesSyncEnDispositivo;

  /// No description provided for @componentesSyncSincronizando.
  ///
  /// In es, this message translates to:
  /// **'Sincronizando'**
  String get componentesSyncSincronizando;

  /// No description provided for @componentesSyncSincronizado.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado'**
  String get componentesSyncSincronizado;

  /// No description provided for @componentesSyncSinSincronizar.
  ///
  /// In es, this message translates to:
  /// **'Sin sincronizar'**
  String get componentesSyncSinSincronizar;

  /// No description provided for @permisosCamaraQuienVe.
  ///
  /// In es, this message translates to:
  /// **'Solo las ve el equipo de AgroYa que las revisa y, en las fotos del chat, la otra parte del servicio.'**
  String get permisosCamaraQuienVe;

  /// No description provided for @permisosCamaraSin.
  ///
  /// In es, this message translates to:
  /// **'Sin la cámara no puedes enviar fotos desde la app.'**
  String get permisosCamaraSin;

  /// No description provided for @permisosUbicacionQuienVe.
  ///
  /// In es, this message translates to:
  /// **'Nadie más la ve: no sale de este teléfono ni se envía a AgroYa ni a la otra parte.'**
  String get permisosUbicacionQuienVe;

  /// No description provided for @permisosUbicacionSin.
  ///
  /// In es, this message translates to:
  /// **'Sin la ubicación no podrás centrar el mapa donde estás.'**
  String get permisosUbicacionSin;

  /// No description provided for @permisosNotificacionesQuienVe.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones solo llegan a este teléfono. En Notificaciones puedes apagar las que no quieras.'**
  String get permisosNotificacionesQuienVe;

  /// No description provided for @permisosNotificacionesSin.
  ///
  /// In es, this message translates to:
  /// **'Sin notificaciones solo te enteras de las novedades al abrir la app.'**
  String get permisosNotificacionesSin;

  /// No description provided for @permisosDenegadoAjustes.
  ///
  /// In es, this message translates to:
  /// **'Puedes activarlo en los ajustes del teléfono. Al volver, la app lo toma al instante.'**
  String get permisosDenegadoAjustes;

  /// No description provided for @permisosDenegadoReintento.
  ///
  /// In es, this message translates to:
  /// **'Si cambias de idea, te lo volvemos a pedir cuando lo necesites.'**
  String get permisosDenegadoReintento;

  /// No description provided for @permisosCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get permisosCerrar;

  /// No description provided for @cuentaEnRevisionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en revisión'**
  String get cuentaEnRevisionTitulo;

  /// No description provided for @cuentaRechazadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta fue rechazada'**
  String get cuentaRechazadaTitulo;

  /// No description provided for @cuentaSuspendidaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está suspendida'**
  String get cuentaSuspendidaTitulo;

  /// No description provided for @cuentaEnRevisionOfertar.
  ///
  /// In es, this message translates to:
  /// **'Podrás ofertar cuando un administrador apruebe tu cuenta. Mientras tanto puedes ver las solicitudes y sus detalles.'**
  String get cuentaEnRevisionOfertar;

  /// No description provided for @cuentaVerEstado.
  ///
  /// In es, this message translates to:
  /// **'Ver estado de cuenta'**
  String get cuentaVerEstado;

  /// No description provided for @cuentaMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {motivo}'**
  String cuentaMotivo(String motivo);

  /// No description provided for @cuentaQueFalta.
  ///
  /// In es, this message translates to:
  /// **'Qué falta'**
  String get cuentaQueFalta;

  /// No description provided for @cuentaFaltaDocumentoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Falta. Tócalo para tomar la foto.'**
  String get cuentaFaltaDocumentoDetalle;

  /// No description provided for @cuentaFaltaDron.
  ///
  /// In es, this message translates to:
  /// **'Tu dron'**
  String get cuentaFaltaDron;

  /// No description provided for @cuentaFaltaDronDetalle.
  ///
  /// In es, this message translates to:
  /// **'Falta. Tócalo para registrar tu dron.'**
  String get cuentaFaltaDronDetalle;

  /// No description provided for @cuentaFaltanFotosDron.
  ///
  /// In es, this message translates to:
  /// **'Fotos de tu dron'**
  String get cuentaFaltanFotosDron;

  /// No description provided for @cuentaFaltanFotosDronDetalle.
  ///
  /// In es, this message translates to:
  /// **'Faltan. No te impide trabajar. Tócalo para subirlas.'**
  String get cuentaFaltanFotosDronDetalle;

  /// No description provided for @cuentaReenviar.
  ///
  /// In es, this message translates to:
  /// **'Volver a enviar a revisión'**
  String get cuentaReenviar;

  /// No description provided for @cuentaErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos revisar el estado de tu cuenta'**
  String get cuentaErrorCarga;

  /// No description provided for @cuentaErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get cuentaErrorDetalle;

  /// No description provided for @cuentaSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Necesitamos señal para revisar tu cuenta.'**
  String get cuentaSinRed;

  /// No description provided for @cuentaEstadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Estado de tu cuenta'**
  String get cuentaEstadoTitulo;

  /// No description provided for @documentosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis documentos'**
  String get documentosTitulo;

  /// No description provided for @documentosIntro.
  ///
  /// In es, this message translates to:
  /// **'Necesitamos tu selfie y las dos caras de tu cédula. Se envían por conexión segura y no se guardan en tu teléfono.'**
  String get documentosIntro;

  /// No description provided for @documentosTipoSelfie.
  ///
  /// In es, this message translates to:
  /// **'Selfie'**
  String get documentosTipoSelfie;

  /// No description provided for @documentosTipoCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'Cédula de identidad, anverso'**
  String get documentosTipoCedulaAnverso;

  /// No description provided for @documentosTipoCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'Cédula de identidad, reverso'**
  String get documentosTipoCedulaReverso;

  /// No description provided for @documentosDescripcionSelfie.
  ///
  /// In es, this message translates to:
  /// **'Toma una foto de tu rostro, con buena luz y sin lentes oscuros.'**
  String get documentosDescripcionSelfie;

  /// No description provided for @documentosDescripcionCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'Foto del frente de tu cédula, legible y sin reflejos.'**
  String get documentosDescripcionCedulaAnverso;

  /// No description provided for @documentosDescripcionCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'Foto del dorso de tu cédula, legible y sin reflejos.'**
  String get documentosDescripcionCedulaReverso;

  /// No description provided for @documentosAccionSelfie.
  ///
  /// In es, this message translates to:
  /// **'Tomar selfie'**
  String get documentosAccionSelfie;

  /// No description provided for @documentosAccionSelfieRepetir.
  ///
  /// In es, this message translates to:
  /// **'Volver a tomar la selfie'**
  String get documentosAccionSelfieRepetir;

  /// No description provided for @documentosAccionCedula.
  ///
  /// In es, this message translates to:
  /// **'Agregar foto'**
  String get documentosAccionCedula;

  /// No description provided for @documentosAccionCedulaCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get documentosAccionCedulaCambiar;

  /// No description provided for @documentosFilaPista.
  ///
  /// In es, this message translates to:
  /// **'Abre el documento para verlo o enviarlo'**
  String get documentosFilaPista;

  /// No description provided for @documentosDetallePrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Se envía por conexión segura y no se guarda en tu teléfono.'**
  String get documentosDetallePrivacidad;

  /// No description provided for @documentosDetalleTocaParaAmpliar.
  ///
  /// In es, this message translates to:
  /// **'Toca la foto para verla en grande.'**
  String get documentosDetalleTocaParaAmpliar;

  /// No description provided for @documentosVerEnviado.
  ///
  /// In es, this message translates to:
  /// **'Ver en grande la foto enviada de {documento}'**
  String documentosVerEnviado(String documento);

  /// No description provided for @documentosSubiendo.
  ///
  /// In es, this message translates to:
  /// **'Enviando tu foto…'**
  String get documentosSubiendo;

  /// No description provided for @documentosSelfieSinCamara.
  ///
  /// In es, this message translates to:
  /// **'Sin la cámara no podemos tomar tu selfie, y es obligatoria. La foto no se puede elegir de la galería.'**
  String get documentosSelfieSinCamara;

  /// No description provided for @documentosCamaraNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'La cámara no está disponible en este dispositivo'**
  String get documentosCamaraNoDisponible;

  /// No description provided for @documentosVolverATomar.
  ///
  /// In es, this message translates to:
  /// **'Volver a tomar'**
  String get documentosVolverATomar;

  /// No description provided for @documentosEtapaFaltante.
  ///
  /// In es, this message translates to:
  /// **'Falta'**
  String get documentosEtapaFaltante;

  /// No description provided for @documentosEtapaSubiendo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo'**
  String get documentosEtapaSubiendo;

  /// No description provided for @documentosEtapaEnRevision.
  ///
  /// In es, this message translates to:
  /// **'En revisión'**
  String get documentosEtapaEnRevision;

  /// No description provided for @documentosEtapaAprobado.
  ///
  /// In es, this message translates to:
  /// **'Aprobado'**
  String get documentosEtapaAprobado;

  /// No description provided for @documentosEtapaRechazado.
  ///
  /// In es, this message translates to:
  /// **'Rechazado'**
  String get documentosEtapaRechazado;

  /// No description provided for @documentosEtapaVencido.
  ///
  /// In es, this message translates to:
  /// **'Vencido'**
  String get documentosEtapaVencido;

  /// No description provided for @documentosEtapaError.
  ///
  /// In es, this message translates to:
  /// **'No se envió'**
  String get documentosEtapaError;

  /// No description provided for @documentosReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get documentosReintentar;

  /// No description provided for @documentosVence.
  ///
  /// In es, this message translates to:
  /// **'Vence el {fecha}'**
  String documentosVence(String fecha);

  /// No description provided for @documentosErrorSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. La foto sigue aquí: vuelve a intentarlo cuando tengas señal.'**
  String get documentosErrorSinRed;

  /// No description provided for @documentosErrorEnvio.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar la foto. Vuelve a intentarlo.'**
  String get documentosErrorEnvio;

  /// No description provided for @documentosErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir tus documentos'**
  String get documentosErrorCarga;

  /// No description provided for @documentosVacio.
  ///
  /// In es, this message translates to:
  /// **'No te pedimos ningún documento por ahora.'**
  String get documentosVacio;

  /// No description provided for @documentosVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Si falta algo, te lo mostramos aquí.'**
  String get documentosVacioDetalle;

  /// No description provided for @documentosSemantica.
  ///
  /// In es, this message translates to:
  /// **'{documento}, {estado}'**
  String documentosSemantica(String documento, String estado);

  /// No description provided for @documentosVencio.
  ///
  /// In es, this message translates to:
  /// **'Venció el {fecha}'**
  String documentosVencio(String fecha);

  /// No description provided for @documentosResumenPendientes.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{Te falta 1 documento} other{Te faltan {n} documentos}}'**
  String documentosResumenPendientes(int n);

  /// No description provided for @documentosResumenAvance.
  ///
  /// In es, this message translates to:
  /// **'{enviados} de {total} enviados'**
  String documentosResumenAvance(int enviados, int total);

  /// No description provided for @documentosResumenListo.
  ///
  /// In es, this message translates to:
  /// **'Enviaste todos tus documentos'**
  String get documentosResumenListo;

  /// No description provided for @documentosResumenListoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Un administrador los revisa. Te avisamos cuando los apruebe.'**
  String get documentosResumenListoDetalle;

  /// No description provided for @cuentaPasoRegistro.
  ///
  /// In es, this message translates to:
  /// **'Registro'**
  String get cuentaPasoRegistro;

  /// No description provided for @cuentaPasoDocumentos.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get cuentaPasoDocumentos;

  /// No description provided for @cuentaPasoRevision.
  ///
  /// In es, this message translates to:
  /// **'Revisión'**
  String get cuentaPasoRevision;

  /// No description provided for @disponibilidadTitulo.
  ///
  /// In es, this message translates to:
  /// **'Disponibilidad'**
  String get disponibilidadTitulo;

  /// No description provided for @disponibilidadIntro.
  ///
  /// In es, this message translates to:
  /// **'Ocupado o en trabajo, dejas de recibir notificaciones de solicitudes nuevas. Sigues viendo el mapa y puedes ofertar.'**
  String get disponibilidadIntro;

  /// No description provided for @disponibilidadDisponible.
  ///
  /// In es, this message translates to:
  /// **'Disponible'**
  String get disponibilidadDisponible;

  /// No description provided for @disponibilidadDisponibleDetalle.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos de las solicitudes nuevas.'**
  String get disponibilidadDisponibleDetalle;

  /// No description provided for @disponibilidadOcupado.
  ///
  /// In es, this message translates to:
  /// **'Ocupado'**
  String get disponibilidadOcupado;

  /// No description provided for @disponibilidadOcupadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'No te avisamos de solicitudes nuevas.'**
  String get disponibilidadOcupadoDetalle;

  /// No description provided for @disponibilidadEnTrabajo.
  ///
  /// In es, this message translates to:
  /// **'En trabajo'**
  String get disponibilidadEnTrabajo;

  /// No description provided for @disponibilidadEnTrabajoDetalle.
  ///
  /// In es, this message translates to:
  /// **'No te avisamos mientras estás trabajando.'**
  String get disponibilidadEnTrabajoDetalle;

  /// No description provided for @disponibilidadEmpresaTeMarco.
  ///
  /// In es, this message translates to:
  /// **'Tu empresa te marcó como {estado}'**
  String disponibilidadEmpresaTeMarco(String estado);

  /// No description provided for @disponibilidadEmpresaOcupada.
  ///
  /// In es, this message translates to:
  /// **'Tu empresa está {estado}: no recibes notificaciones de solicitudes nuevas aunque tú estés disponible.'**
  String disponibilidadEmpresaOcupada(String estado);

  /// No description provided for @disponibilidadSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tu disponibilidad no cambió: vuelve a intentarlo cuando tengas señal.'**
  String get disponibilidadSinRed;

  /// No description provided for @disponibilidadErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu disponibilidad'**
  String get disponibilidadErrorCarga;

  /// No description provided for @disponibilidadErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get disponibilidadErrorDetalle;

  /// No description provided for @disponibilidadTusAvisos.
  ///
  /// In es, this message translates to:
  /// **'Tus notificaciones'**
  String get disponibilidadTusAvisos;

  /// No description provided for @disponibilidadAvisosActivos.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones de solicitudes nuevas: activadas'**
  String get disponibilidadAvisosActivos;

  /// No description provided for @disponibilidadAvisosApagados.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones de solicitudes nuevas: desactivadas'**
  String get disponibilidadAvisosApagados;

  /// No description provided for @disponibilidadHectareasMinimas.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas mínimas: {hectareas}'**
  String disponibilidadHectareasMinimas(String hectareas);

  /// No description provided for @disponibilidadCualquiera.
  ///
  /// In es, this message translates to:
  /// **'cualquiera'**
  String get disponibilidadCualquiera;

  /// No description provided for @disponibilidadDepartamentosTrabajo.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Sin departamentos declarados} =1{Trabajas en 1 departamento} other{Trabajas en {cantidad} departamentos}}'**
  String disponibilidadDepartamentosTrabajo(int cantidad);

  /// No description provided for @operadorMercadoEnOtroDepartamento.
  ///
  /// In es, this message translates to:
  /// **'En otro departamento'**
  String get operadorMercadoEnOtroDepartamento;

  /// No description provided for @avisosDepartamentosTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Departamentos donde trabajo'**
  String get avisosDepartamentosTrabajo;

  /// No description provided for @avisosDepartamentosTrabajoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Recibes solicitudes de estos departamentos y las que el cliente amplíe a otros.'**
  String get avisosDepartamentosTrabajoAyuda;

  /// No description provided for @avisosDepartamentoMinimo.
  ///
  /// In es, this message translates to:
  /// **'Deja al menos un departamento donde trabajas.'**
  String get avisosDepartamentoMinimo;

  /// No description provided for @disponibilidadTiposExcluidos.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Sin tipos de aplicación excluidos} =1{1 tipo de aplicación excluido} other{{cantidad} tipos de aplicación excluidos}}'**
  String disponibilidadTiposExcluidos(int cantidad);

  /// No description provided for @disponibilidadAjustarAvisos.
  ///
  /// In es, this message translates to:
  /// **'Ajustar notificaciones'**
  String get disponibilidadAjustarAvisos;

  /// No description provided for @disponibilidadEstadoActual.
  ///
  /// In es, this message translates to:
  /// **'Estado actual: {estado}'**
  String disponibilidadEstadoActual(String estado);

  /// No description provided for @perfilCuentaDocumentos.
  ///
  /// In es, this message translates to:
  /// **'Mis documentos'**
  String get perfilCuentaDocumentos;

  /// No description provided for @perfilCuentaDocumentosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Selfie y cédula de identidad'**
  String get perfilCuentaDocumentosDetalle;

  /// No description provided for @perfilCuentaDisponibilidad.
  ///
  /// In es, this message translates to:
  /// **'Disponibilidad'**
  String get perfilCuentaDisponibilidad;

  /// No description provided for @perfilCuentaDisponibilidadDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ponte ocupado para no recibir notificaciones'**
  String get perfilCuentaDisponibilidadDetalle;

  /// No description provided for @listaPaginadaSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para ver esta lista.'**
  String get listaPaginadaSinRed;

  /// No description provided for @listaPaginadaReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get listaPaginadaReintentar;

  /// No description provided for @listaPaginadaVacia.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay nada para mostrar aquí.'**
  String get listaPaginadaVacia;

  /// No description provided for @listaPaginadaFin.
  ///
  /// In es, this message translates to:
  /// **'No hay más resultados'**
  String get listaPaginadaFin;

  /// No description provided for @botonEnvioExito.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get botonEnvioExito;

  /// No description provided for @botonEnvioError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar. Toca para reintentar'**
  String get botonEnvioError;

  /// No description provided for @menuAccionesMas.
  ///
  /// In es, this message translates to:
  /// **'Más acciones'**
  String get menuAccionesMas;

  /// No description provided for @mapaExpandibleAbrir.
  ///
  /// In es, this message translates to:
  /// **'Ver el mapa en pantalla completa'**
  String get mapaExpandibleAbrir;

  /// No description provided for @mapaExpandibleCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar el mapa'**
  String get mapaExpandibleCerrar;

  /// No description provided for @mapaExpandibleAcercar.
  ///
  /// In es, this message translates to:
  /// **'Acercar el mapa'**
  String get mapaExpandibleAcercar;

  /// No description provided for @mapaExpandibleAlejar.
  ///
  /// In es, this message translates to:
  /// **'Alejar el mapa'**
  String get mapaExpandibleAlejar;

  /// No description provided for @mapaExpandibleRecentrar.
  ///
  /// In es, this message translates to:
  /// **'Centrar en el lote'**
  String get mapaExpandibleRecentrar;

  /// No description provided for @mapaAbrirEnGoogleMaps.
  ///
  /// In es, this message translates to:
  /// **'Abrir en Google Maps'**
  String get mapaAbrirEnGoogleMaps;

  /// No description provided for @mapaNoSePudoAbrir.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir Google Maps'**
  String get mapaNoSePudoAbrir;

  /// No description provided for @mapaHojaAsa.
  ///
  /// In es, this message translates to:
  /// **'{titulo}. Arrastra para cambiar el alto'**
  String mapaHojaAsa(String titulo);

  /// No description provided for @mapaHojaMinima.
  ///
  /// In es, this message translates to:
  /// **'Contraída'**
  String get mapaHojaMinima;

  /// No description provided for @mapaHojaMedia.
  ///
  /// In es, this message translates to:
  /// **'A media pantalla'**
  String get mapaHojaMedia;

  /// No description provided for @mapaHojaCompleta.
  ///
  /// In es, this message translates to:
  /// **'A pantalla completa'**
  String get mapaHojaCompleta;

  /// No description provided for @mapaHojaVerCompleta.
  ///
  /// In es, this message translates to:
  /// **'Ver a pantalla completa'**
  String get mapaHojaVerCompleta;

  /// No description provided for @mapaHojaVerMapa.
  ///
  /// In es, this message translates to:
  /// **'Ver el mapa'**
  String get mapaHojaVerMapa;

  /// No description provided for @mapaAmpliar.
  ///
  /// In es, this message translates to:
  /// **'Ampliar mapa'**
  String get mapaAmpliar;

  /// No description provided for @mapaReducir.
  ///
  /// In es, this message translates to:
  /// **'Reducir mapa'**
  String get mapaReducir;

  /// No description provided for @buscadorLugarMarcador.
  ///
  /// In es, this message translates to:
  /// **'Municipio o localidad'**
  String get buscadorLugarMarcador;

  /// No description provided for @buscadorLugarEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Buscar un lugar para centrar el mapa'**
  String get buscadorLugarEtiqueta;

  /// No description provided for @buscadorLugarLimpiar.
  ///
  /// In es, this message translates to:
  /// **'Borrar la búsqueda'**
  String get buscadorLugarLimpiar;

  /// No description provided for @buscadorLugarSinResultados.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados para «{texto}»'**
  String buscadorLugarSinResultados(String texto);

  /// No description provided for @buscadorLugarSinResultadosAyuda.
  ///
  /// In es, this message translates to:
  /// **'Prueba con el nombre del municipio o de la provincia.'**
  String get buscadorLugarSinResultadosAyuda;

  /// No description provided for @buscadorLugarFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la lista de lugares. Mueve el mapa con el dedo.'**
  String get buscadorLugarFallo;

  /// No description provided for @buscadorLugarResultados.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 lugar encontrado} other{{cantidad} lugares encontrados}}'**
  String buscadorLugarResultados(int cantidad);

  /// No description provided for @buscadorLugarProvincia.
  ///
  /// In es, this message translates to:
  /// **'Provincia'**
  String get buscadorLugarProvincia;

  /// No description provided for @buscadorLugarMunicipio.
  ///
  /// In es, this message translates to:
  /// **'Municipio'**
  String get buscadorLugarMunicipio;

  /// No description provided for @buscadorLugarLocalidad.
  ///
  /// In es, this message translates to:
  /// **'Localidad'**
  String get buscadorLugarLocalidad;

  /// No description provided for @marcaNombre.
  ///
  /// In es, this message translates to:
  /// **'AgroYa'**
  String get marcaNombre;

  /// No description provided for @marcaDistintivoOperador.
  ///
  /// In es, this message translates to:
  /// **'Operador'**
  String get marcaDistintivoOperador;

  /// No description provided for @marcaDistintivoCliente.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get marcaDistintivoCliente;

  /// No description provided for @marcaEtiquetaOperador.
  ///
  /// In es, this message translates to:
  /// **'AgroYa, app para operadores'**
  String get marcaEtiquetaOperador;

  /// No description provided for @marcaEtiquetaCliente.
  ///
  /// In es, this message translates to:
  /// **'AgroYa, app para clientes'**
  String get marcaEtiquetaCliente;

  /// No description provided for @portadaOperadorLema.
  ///
  /// In es, this message translates to:
  /// **'Recibe solicitudes de fumigación y ofrece tu precio'**
  String get portadaOperadorLema;

  /// No description provided for @portadaClienteLema.
  ///
  /// In es, this message translates to:
  /// **'Publica tu solicitud de fumigación y elige a tu operador'**
  String get portadaClienteLema;

  /// No description provided for @portadaClienteRegistrarse.
  ///
  /// In es, this message translates to:
  /// **'Soy cliente y quiero registrarme'**
  String get portadaClienteRegistrarse;

  /// No description provided for @portadaOperadorPanelDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ofrece tu precio por hectárea, registra el trabajo en el lote y recibe tus calificaciones.'**
  String get portadaOperadorPanelDetalle;

  /// No description provided for @proveedorAccesoRegistrate.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get proveedorAccesoRegistrate;

  /// No description provided for @proveedorAccesoNombres.
  ///
  /// In es, this message translates to:
  /// **'Nombres'**
  String get proveedorAccesoNombres;

  /// No description provided for @proveedorAccesoApellidos.
  ///
  /// In es, this message translates to:
  /// **'Apellidos'**
  String get proveedorAccesoApellidos;

  /// No description provided for @proveedorAccesoMarca.
  ///
  /// In es, this message translates to:
  /// **'Marca'**
  String get proveedorAccesoMarca;

  /// No description provided for @proveedorAccesoModelo.
  ///
  /// In es, this message translates to:
  /// **'Modelo'**
  String get proveedorAccesoModelo;

  /// No description provided for @proveedorRegistroPasoDe.
  ///
  /// In es, this message translates to:
  /// **'{actual} de {total}'**
  String proveedorRegistroPasoDe(int actual, int total);

  /// No description provided for @proveedorRegistroPasoDatos.
  ///
  /// In es, this message translates to:
  /// **'Tus datos'**
  String get proveedorRegistroPasoDatos;

  /// No description provided for @proveedorRegistroPasoDron.
  ///
  /// In es, this message translates to:
  /// **'Dron'**
  String get proveedorRegistroPasoDron;

  /// No description provided for @proveedorRegistroPasoFotos.
  ///
  /// In es, this message translates to:
  /// **'Fotos'**
  String get proveedorRegistroPasoFotos;

  /// No description provided for @proveedorRegistroCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar el registro'**
  String get proveedorRegistroCerrar;

  /// No description provided for @capacidadesTituloOperador.
  ///
  /// In es, this message translates to:
  /// **'Qué puedes hacer como operador'**
  String get capacidadesTituloOperador;

  /// No description provided for @capacidadesOperadorMapa.
  ///
  /// In es, this message translates to:
  /// **'Mira en el mapa las solicitudes abiertas, con el lote, las hectáreas y las fotos del terreno.'**
  String get capacidadesOperadorMapa;

  /// No description provided for @capacidadesOperadorOfertar.
  ///
  /// In es, this message translates to:
  /// **'Ofrece tu precio por hectárea con tu dron, o contraoferta al cliente.'**
  String get capacidadesOperadorOfertar;

  /// No description provided for @capacidadesOperadorSinSenal.
  ///
  /// In es, this message translates to:
  /// **'Habla con el cliente por el chat y consulta los datos de tu trabajo.'**
  String get capacidadesOperadorSinSenal;

  /// No description provided for @capacidadesOperadorRegistro.
  ///
  /// In es, this message translates to:
  /// **'Pasa a «En trabajo» a mano y rescinde el trabajo si hace falta.'**
  String get capacidadesOperadorRegistro;

  /// No description provided for @capacidadesOperadorCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Consulta las calificaciones que recibes y califica al cliente.'**
  String get capacidadesOperadorCalificaciones;

  /// No description provided for @capacidadesTituloCliente.
  ///
  /// In es, this message translates to:
  /// **'Qué puedes hacer como cliente'**
  String get capacidadesTituloCliente;

  /// No description provided for @capacidadesVerCliente.
  ///
  /// In es, this message translates to:
  /// **'Qué puedes hacer'**
  String get capacidadesVerCliente;

  /// No description provided for @capacidadesClientePublicar.
  ///
  /// In es, this message translates to:
  /// **'Publica una solicitud con tu precio por hectárea.'**
  String get capacidadesClientePublicar;

  /// No description provided for @capacidadesClienteComparar.
  ///
  /// In es, this message translates to:
  /// **'Compara las ofertas de los operadores.'**
  String get capacidadesClienteComparar;

  /// No description provided for @capacidadesClienteElegir.
  ///
  /// In es, this message translates to:
  /// **'Elige, contraoferta o acepta la oferta que te convenga.'**
  String get capacidadesClienteElegir;

  /// No description provided for @capacidadesClienteSeguir.
  ///
  /// In es, this message translates to:
  /// **'Habla con el operador por el chat y sigue tu trabajo.'**
  String get capacidadesClienteSeguir;

  /// No description provided for @capacidadesClienteCalificar.
  ///
  /// In es, this message translates to:
  /// **'Califica al operador al terminar.'**
  String get capacidadesClienteCalificar;

  /// No description provided for @notificacionCanalOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas nuevas'**
  String get notificacionCanalOfertas;

  /// No description provided for @notificacionCanalServicio.
  ///
  /// In es, this message translates to:
  /// **'Estado del servicio'**
  String get notificacionCanalServicio;

  /// No description provided for @notificacionCanalSincronizacion.
  ///
  /// In es, this message translates to:
  /// **'Sincronización'**
  String get notificacionCanalSincronizacion;

  /// No description provided for @notificacionCanalSistema.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones de AgroYa'**
  String get notificacionCanalSistema;

  /// No description provided for @cuentaCanalCorreo.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get cuentaCanalCorreo;

  /// No description provided for @cuentaCanalCorreoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Al correo de respaldo de tu cuenta'**
  String get cuentaCanalCorreoDetalle;

  /// No description provided for @cuentaCanalNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'No disponible por ahora'**
  String get cuentaCanalNoDisponible;

  /// No description provided for @cuentaFallaSinConexion.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión. Revisa tu señal y vuelve a intentarlo: lo que escribiste se conserva.'**
  String get cuentaFallaSinConexion;

  /// No description provided for @cuentaFallaCodigoInvalido.
  ///
  /// In es, this message translates to:
  /// **'El código no es válido o ya venció. Revisa los 6 dígitos o pide uno nuevo.'**
  String get cuentaFallaCodigoInvalido;

  /// No description provided for @cuentaFallaSinCorreo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta no tiene un correo de respaldo. Elige otro medio.'**
  String get cuentaFallaSinCorreo;

  /// No description provided for @cuentaFallaEseMedio.
  ///
  /// In es, this message translates to:
  /// **'Ese medio'**
  String get cuentaFallaEseMedio;

  /// No description provided for @cuentaFallaCanalNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'{medio} no está disponible por ahora; no es un problema de tu cuenta. {sugerencia}'**
  String cuentaFallaCanalNoDisponible(String medio, String sugerencia);

  /// No description provided for @cuentaFallaReintentarEnUnMomento.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en un momento.'**
  String get cuentaFallaReintentarEnUnMomento;

  /// No description provided for @cuentaFallaRecibirPor.
  ///
  /// In es, this message translates to:
  /// **'Recibe el código por {medios}.'**
  String cuentaFallaRecibirPor(String medios);

  /// No description provided for @cuentaListaMediosO.
  ///
  /// In es, this message translates to:
  /// **'{anteriores} o {ultimo}'**
  String cuentaListaMediosO(String anteriores, String ultimo);

  /// No description provided for @cuentaFallaLimiteExcedido.
  ///
  /// In es, this message translates to:
  /// **'Pediste varios códigos seguidos. Espera un momento antes de pedir otro.'**
  String get cuentaFallaLimiteExcedido;

  /// No description provided for @cuentaFallaEliminacionBloqueada.
  ///
  /// In es, this message translates to:
  /// **'No puedes eliminar tu cuenta todavía. Resuelve lo pendiente y vuelve a intentarlo.'**
  String get cuentaFallaEliminacionBloqueada;

  /// No description provided for @cuentaFallaDatosInvalidos.
  ///
  /// In es, this message translates to:
  /// **'Revisa los datos y vuelve a intentarlo.'**
  String get cuentaFallaDatosInvalidos;

  /// No description provided for @cuentaFallaSesionVencida.
  ///
  /// In es, this message translates to:
  /// **'Tu sesión venció. Ingresa de nuevo.'**
  String get cuentaFallaSesionVencida;

  /// No description provided for @cuentaFallaEnEliminacion.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en proceso de eliminación. Puedes conservarla desde aquí.'**
  String get cuentaFallaEnEliminacion;

  /// No description provided for @cuentaFallaDesconocida.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar esto. Vuelve a intentarlo en un momento.'**
  String get cuentaFallaDesconocida;

  /// No description provided for @cuentaPendienteServicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tienes un trabajo en marcha'**
  String get cuentaPendienteServicioTitulo;

  /// No description provided for @cuentaPendienteReclamoPropioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tienes un reclamo abierto'**
  String get cuentaPendienteReclamoPropioTitulo;

  /// No description provided for @cuentaPendienteReclamoContraparteTitulo.
  ///
  /// In es, this message translates to:
  /// **'La otra parte tiene un reclamo abierto contigo'**
  String get cuentaPendienteReclamoContraparteTitulo;

  /// No description provided for @cuentaPendienteOperadoresTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu empresa tiene operadores vinculados'**
  String get cuentaPendienteOperadoresTitulo;

  /// No description provided for @cuentaPendienteDarDeBaja.
  ///
  /// In es, this message translates to:
  /// **'Puedes rescindir todos tus trabajos de una vez. Cada uno suma una penalización provisional que queda firme solo si conservas tu cuenta.'**
  String get cuentaPendienteDarDeBaja;

  /// No description provided for @cuentaPendienteFinalizar.
  ///
  /// In es, this message translates to:
  /// **'Rescíndelo desde el detalle de la solicitud y vuelve a esta pantalla. Si el trabajo ya se hizo, el operador lo marca como terminado.'**
  String get cuentaPendienteFinalizar;

  /// No description provided for @cuentaPendienteRetirarReclamo.
  ///
  /// In es, this message translates to:
  /// **'Retíralo desde el servicio o espera a que se resuelva; después podrás eliminar tu cuenta.'**
  String get cuentaPendienteRetirarReclamo;

  /// No description provided for @cuentaPendienteEsperarReclamo.
  ///
  /// In es, this message translates to:
  /// **'Espera a que se resuelva; después podrás eliminar tu cuenta.'**
  String get cuentaPendienteEsperarReclamo;

  /// No description provided for @cuentaPendienteCambioEncargado.
  ///
  /// In es, this message translates to:
  /// **'Pide a un administrador de AgroYa el cambio de encargado.'**
  String get cuentaPendienteCambioEncargado;

  /// No description provided for @cuentaPendienteSinAccion.
  ///
  /// In es, this message translates to:
  /// **'Resuélvelo y vuelve a esta pantalla.'**
  String get cuentaPendienteSinAccion;

  /// No description provided for @cuentaBajaBoton.
  ///
  /// In es, this message translates to:
  /// **'Rescindir todos mis trabajos'**
  String get cuentaBajaBoton;

  /// No description provided for @cuentaBajaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Rescindir todos mis trabajos'**
  String get cuentaBajaTitulo;

  /// No description provided for @cuentaBajaResumen.
  ///
  /// In es, this message translates to:
  /// **'{trabajos, plural, =1{Se dará de baja 1 trabajo.} other{Se darán de baja {trabajos} trabajos.}}'**
  String cuentaBajaResumen(int trabajos);

  /// No description provided for @cuentaBajaPenalizacion.
  ///
  /// In es, this message translates to:
  /// **'Penalización provisional: {puntos} puntos de reincidencia y {peso} calificaciones de 1 estrella. Queda firme si conservas tu cuenta y se descarta si la eliminación se ejecuta.'**
  String cuentaBajaPenalizacion(int puntos, int peso);

  /// No description provided for @cuentaBajaContraparte.
  ///
  /// In es, this message translates to:
  /// **'Avisaremos a cada cliente y su solicitud se volverá a publicar sola.'**
  String get cuentaBajaContraparte;

  /// No description provided for @cuentaBajaSinTrabajos.
  ///
  /// In es, this message translates to:
  /// **'No tienes trabajos en curso.'**
  String get cuentaBajaSinTrabajos;

  /// No description provided for @cuentaBajaMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo común'**
  String get cuentaBajaMotivo;

  /// No description provided for @cuentaBajaMotivoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Entre 10 y 500 caracteres. Lo verá el equipo de AgroYa, no los clientes.'**
  String get cuentaBajaMotivoAyuda;

  /// No description provided for @cuentaBajaConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Confirmar la baja'**
  String get cuentaBajaConfirmar;

  /// No description provided for @cuentaBajaEnviando.
  ///
  /// In es, this message translates to:
  /// **'Dando de baja…'**
  String get cuentaBajaEnviando;

  /// No description provided for @cuentaBajaHecha.
  ///
  /// In es, this message translates to:
  /// **'Listo: diste de baja todos tus trabajos.'**
  String get cuentaBajaHecha;

  /// No description provided for @cuentaBajaErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos calcular la baja'**
  String get cuentaBajaErrorTitulo;

  /// No description provided for @cuentaSeBorra1.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre, usuario, teléfono y correo.'**
  String get cuentaSeBorra1;

  /// No description provided for @cuentaSeBorra2.
  ///
  /// In es, this message translates to:
  /// **'Tu foto de perfil.'**
  String get cuentaSeBorra2;

  /// No description provided for @cuentaSeBorra3.
  ///
  /// In es, this message translates to:
  /// **'Tus lotes, fotos de terreno y datos de empresa que no estén en un servicio vigente.'**
  String get cuentaSeBorra3;

  /// No description provided for @cuentaSeBorra4.
  ///
  /// In es, this message translates to:
  /// **'Tus sesiones en todos los dispositivos.'**
  String get cuentaSeBorra4;

  /// No description provided for @cuentaSeBorra5.
  ///
  /// In es, this message translates to:
  /// **'El texto de los mensajes que escribiste.'**
  String get cuentaSeBorra5;

  /// No description provided for @cuentaSeConserva1.
  ///
  /// In es, this message translates to:
  /// **'El registro de cada servicio: precio acordado, hectáreas y fechas. Tu nombre aparece como «Cuenta eliminada».'**
  String get cuentaSeConserva1;

  /// No description provided for @cuentaSeConserva2.
  ///
  /// In es, this message translates to:
  /// **'El puntaje de las calificaciones, sin tu nombre y sin comentarios.'**
  String get cuentaSeConserva2;

  /// No description provided for @cuentaSeConserva3.
  ///
  /// In es, this message translates to:
  /// **'Lo que la ley o la prevención de fraude exigen, por un plazo limitado y declarado.'**
  String get cuentaSeConserva3;

  /// No description provided for @cuentaEfectosInmediatos.
  ///
  /// In es, this message translates to:
  /// **'Al confirmar, se cierran tus sesiones, se cancelan tus solicitudes abiertas y se retiran tus ofertas vigentes. Eso no se restaura si cambias de opinión.'**
  String get cuentaEfectosInmediatos;

  /// No description provided for @cuentaGraciaDias.
  ///
  /// In es, this message translates to:
  /// **'Tienes 7 días para arrepentirte. En ese plazo puedes iniciar sesión solo para conservar tu cuenta. Pasado el plazo, tus datos personales se borran y no se pueden recuperar.'**
  String get cuentaGraciaDias;

  /// No description provided for @cuentaCodigoPodrasPedirEn.
  ///
  /// In es, this message translates to:
  /// **'Podrás pedir otro código en {tiempo}'**
  String cuentaCodigoPodrasPedirEn(String tiempo);

  /// No description provided for @cuentaCodigoEnvioA.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un código de 6 dígitos a {destino}.'**
  String cuentaCodigoEnvioA(String destino);

  /// No description provided for @cuentaCodigoEnvioPor.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un código de 6 dígitos por {medio}.'**
  String cuentaCodigoEnvioPor(String medio);

  /// No description provided for @cuentaCodigoEnvio.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un código de 6 dígitos.'**
  String get cuentaCodigoEnvio;

  /// No description provided for @cuentaCodigoVence.
  ///
  /// In es, this message translates to:
  /// **'{envio} Vence en 10 minutos.'**
  String cuentaCodigoVence(String envio);

  /// No description provided for @cuentaCodigoEscribe.
  ///
  /// In es, this message translates to:
  /// **'Escribe el código'**
  String get cuentaCodigoEscribe;

  /// No description provided for @cuentaCodigoEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Código'**
  String get cuentaCodigoEtiqueta;

  /// No description provided for @cuentaCodigoEscribeSeisDigitos.
  ///
  /// In es, this message translates to:
  /// **'Escribe el código de 6 dígitos'**
  String get cuentaCodigoEscribeSeisDigitos;

  /// No description provided for @cuentaCodigoTieneSeisDigitos.
  ///
  /// In es, this message translates to:
  /// **'El código tiene 6 dígitos'**
  String get cuentaCodigoTieneSeisDigitos;

  /// No description provided for @cuentaCodigoReenviarEn.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código en {tiempo}'**
  String cuentaCodigoReenviarEn(String tiempo);

  /// No description provided for @cuentaCodigoReenviar.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código'**
  String get cuentaCodigoReenviar;

  /// No description provided for @cuentaCodigoOtroMedio.
  ///
  /// In es, this message translates to:
  /// **'No me llegó: probar por otro medio'**
  String get cuentaCodigoOtroMedio;

  /// No description provided for @cuentaIniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get cuentaIniciarSesion;

  /// No description provided for @cuentaListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get cuentaListo;

  /// No description provided for @cuentaCerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get cuentaCerrarSesion;

  /// No description provided for @cuentaAjustesPrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Privacidad y datos'**
  String get cuentaAjustesPrivacidad;

  /// No description provided for @cuentaEliminarMiCuenta.
  ///
  /// In es, this message translates to:
  /// **'Eliminar mi cuenta'**
  String get cuentaEliminarMiCuenta;

  /// No description provided for @cuentaAjustesEliminarDetalle.
  ///
  /// In es, this message translates to:
  /// **'Borra tus datos personales. Tienes 7 días para arrepentirte.'**
  String get cuentaAjustesEliminarDetalle;

  /// No description provided for @cuentaYaRegistradaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes una cuenta'**
  String get cuentaYaRegistradaTitulo;

  /// No description provided for @cuentaVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get cuentaVolver;

  /// No description provided for @cuentaEnEliminacionErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos revisar tu cuenta'**
  String get cuentaEnEliminacionErrorTitulo;

  /// No description provided for @cuentaEnEliminacionYaNoEnProceso.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta ya no está en proceso de eliminación.'**
  String get cuentaEnEliminacionYaNoEnProceso;

  /// No description provided for @cuentaEnEliminacionPospuesta.
  ///
  /// In es, this message translates to:
  /// **'Tu plazo ya terminó, pero algo pendiente frena la eliminación. Se vuelve a intentar cada día. Mientras tanto puedes conservar tu cuenta.'**
  String get cuentaEnEliminacionPospuesta;

  /// No description provided for @cuentaEnEliminacionSeBorrara.
  ///
  /// In es, this message translates to:
  /// **'Se borrará el {fecha} ({dias, plural, =1{queda 1 día} other{quedan {dias} días}}). Hasta entonces puedes arrepentirte.'**
  String cuentaEnEliminacionSeBorrara(String fecha, int dias);

  /// No description provided for @cuentaEnEliminacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta se está eliminando'**
  String get cuentaEnEliminacionTitulo;

  /// No description provided for @cuentaEnEliminacionSigueActiva.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta sigue activa'**
  String get cuentaEnEliminacionSigueActiva;

  /// No description provided for @cuentaEnEliminacionAviso.
  ///
  /// In es, this message translates to:
  /// **'Mientras tanto no puedes usar la app. Si conservas tu cuenta, las solicitudes y ofertas que se cancelaron al pedir la eliminación no se restauran.'**
  String get cuentaEnEliminacionAviso;

  /// No description provided for @cuentaConservarMiCuenta.
  ///
  /// In es, this message translates to:
  /// **'Conservar mi cuenta'**
  String get cuentaConservarMiCuenta;

  /// No description provided for @cuentaContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get cuentaContinuar;

  /// No description provided for @cuentaEliminarBloqueadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no puedes eliminar tu cuenta'**
  String get cuentaEliminarBloqueadaTitulo;

  /// No description provided for @cuentaEliminarBloqueadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Hay algo pendiente. Resuélvelo y vuelve a esta pantalla.'**
  String get cuentaEliminarBloqueadaDetalle;

  /// No description provided for @cuentaEliminarAntesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Antes de eliminar tu cuenta'**
  String get cuentaEliminarAntesTitulo;

  /// No description provided for @cuentaEliminarQueSeBorra.
  ///
  /// In es, this message translates to:
  /// **'Qué se borra'**
  String get cuentaEliminarQueSeBorra;

  /// No description provided for @cuentaEliminarQueSeConserva.
  ///
  /// In es, this message translates to:
  /// **'Qué se conserva'**
  String get cuentaEliminarQueSeConserva;

  /// No description provided for @cuentaBotonEnCurso.
  ///
  /// In es, this message translates to:
  /// **'{texto}, en curso'**
  String cuentaBotonEnCurso(String texto);

  /// No description provided for @cuentaEliminarConfirmaCodigoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Confirma con un código'**
  String get cuentaEliminarConfirmaCodigoTitulo;

  /// No description provided for @cuentaEliminarConfirmaCodigoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Elige por dónde recibir un código de 6 dígitos. Con él confirmas que eres tú. Tu cuenta se cerrará en todos tus dispositivos y quedará en espera 7 días antes de borrarse.'**
  String get cuentaEliminarConfirmaCodigoDetalle;

  /// No description provided for @cuentaEliminarSolicitadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta quedó en espera de eliminación'**
  String get cuentaEliminarSolicitadaTitulo;

  /// No description provided for @cuentaEliminarSolicitadaSinFecha.
  ///
  /// In es, this message translates to:
  /// **'Tienes 7 días para arrepentirte.'**
  String get cuentaEliminarSolicitadaSinFecha;

  /// No description provided for @cuentaEliminarSolicitadaConFecha.
  ///
  /// In es, this message translates to:
  /// **'Tienes hasta el {fecha} para arrepentirte. Inicia sesión y toca «Conservar mi cuenta».'**
  String cuentaEliminarSolicitadaConFecha(String fecha);

  /// No description provided for @cuentaEntendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get cuentaEntendido;

  /// No description provided for @cuentaConservadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Conservamos tu cuenta'**
  String get cuentaConservadaTitulo;

  /// No description provided for @cuentaConservadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ya puedes volver a usarla. Las solicitudes y ofertas que se cancelaron al pedir la eliminación no se restauran.'**
  String get cuentaConservadaDetalle;

  /// No description provided for @cuentaDemasiadosIntentosEn.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Podrás volver a intentarlo en {tiempo}.'**
  String cuentaDemasiadosIntentosEn(String tiempo);

  /// No description provided for @cuentaDemasiadosIntentosEspera.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Espera un momento y vuelve a intentarlo.'**
  String get cuentaDemasiadosIntentosEspera;

  /// No description provided for @cuentaDemasiadosIntentosBreve.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Espera un momento.'**
  String get cuentaDemasiadosIntentosBreve;

  /// No description provided for @cuentaVerificarMiTelefono.
  ///
  /// In es, this message translates to:
  /// **'Verificar mi teléfono'**
  String get cuentaVerificarMiTelefono;

  /// No description provided for @verifWaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Verifica tu número'**
  String get verifWaTitulo;

  /// No description provided for @verifWaCelularTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Cuál es tu celular?'**
  String get verifWaCelularTitulo;

  /// No description provided for @verifWaCelularEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Celular'**
  String get verifWaCelularEtiqueta;

  /// No description provided for @verifWaCelularAyuda.
  ///
  /// In es, this message translates to:
  /// **'Escribe los 8 dígitos. Se agrega el +591 de Bolivia.'**
  String get verifWaCelularAyuda;

  /// No description provided for @verifWaCelularVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu número de celular'**
  String get verifWaCelularVacio;

  /// No description provided for @verifWaCelularCorto.
  ///
  /// In es, this message translates to:
  /// **'El celular tiene muy pocos dígitos'**
  String get verifWaCelularCorto;

  /// No description provided for @verifWaContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get verifWaContinuar;

  /// No description provided for @verifWaCodigoEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Tu código'**
  String get verifWaCodigoEtiqueta;

  /// No description provided for @verifWaVence.
  ///
  /// In es, this message translates to:
  /// **'El código vence en {tiempo}'**
  String verifWaVence(String tiempo);

  /// No description provided for @verifWaEsperando.
  ///
  /// In es, this message translates to:
  /// **'Esperando tu mensaje. Al enviarlo, vuelve a esta pantalla.'**
  String get verifWaEsperando;

  /// No description provided for @verifWaCopiarCodigo.
  ///
  /// In es, this message translates to:
  /// **'Copiar código'**
  String get verifWaCopiarCodigo;

  /// No description provided for @verifWaCopiarNumero.
  ///
  /// In es, this message translates to:
  /// **'Copiar número'**
  String get verifWaCopiarNumero;

  /// No description provided for @verifWaCopiado.
  ///
  /// In es, this message translates to:
  /// **'Copiado'**
  String get verifWaCopiado;

  /// No description provided for @verifWaVerificado.
  ///
  /// In es, this message translates to:
  /// **'Número verificado'**
  String get verifWaVerificado;

  /// No description provided for @verifWaVerificadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ya puedes completar tu registro.'**
  String get verifWaVerificadoDetalle;

  /// No description provided for @verifWaVencidoTitulo.
  ///
  /// In es, this message translates to:
  /// **'El código venció'**
  String get verifWaVencidoTitulo;

  /// No description provided for @verifWaGenerarOtro.
  ///
  /// In es, this message translates to:
  /// **'Generar otro código'**
  String get verifWaGenerarOtro;

  /// No description provided for @verifWaCambiarNumero.
  ///
  /// In es, this message translates to:
  /// **'Cambiar el número'**
  String get verifWaCambiarNumero;

  /// No description provided for @verifWaReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get verifWaReintentar;

  /// No description provided for @verifWaPreparando.
  ///
  /// In es, this message translates to:
  /// **'Preparando tu código…'**
  String get verifWaPreparando;

  /// No description provided for @verifWaTokenVencido.
  ///
  /// In es, this message translates to:
  /// **'Tu verificación venció. Pide un código nuevo para crear tu cuenta.'**
  String get verifWaTokenVencido;

  /// No description provided for @verifWaNumeroVerificado.
  ///
  /// In es, this message translates to:
  /// **'Celular verificado'**
  String get verifWaNumeroVerificado;

  /// Fila de solo lectura del registro del operador con el correo que recibió el código (ADR 0053).
  ///
  /// In es, this message translates to:
  /// **'Correo verificado'**
  String get registroCorreoVerificado;

  /// No description provided for @verifWaPorSms.
  ///
  /// In es, this message translates to:
  /// **'Recibir un código por SMS'**
  String get verifWaPorSms;

  /// No description provided for @cuentaTerminaRegistroTitulo.
  ///
  /// In es, this message translates to:
  /// **'Termina tu registro'**
  String get cuentaTerminaRegistroTitulo;

  /// No description provided for @precioJustificacionEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Justificación del precio (opcional)'**
  String get precioJustificacionEtiqueta;

  /// No description provided for @precioJustificacionAyuda.
  ///
  /// In es, this message translates to:
  /// **'Explica por qué propones este precio. La otra parte lo verá.'**
  String get precioJustificacionAyuda;

  /// No description provided for @precioJustificacionContador.
  ///
  /// In es, this message translates to:
  /// **'{usados} de {maximo}'**
  String precioJustificacionContador(int usados, int maximo);

  /// No description provided for @precioJustificacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Justificación del precio'**
  String get precioJustificacionTitulo;

  /// No description provided for @precioTotalEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Total estimado'**
  String get precioTotalEtiqueta;

  /// No description provided for @precioTotalSinPrecio.
  ///
  /// In es, this message translates to:
  /// **'Escribe el precio'**
  String get precioTotalSinPrecio;

  /// No description provided for @precioTotalSoloLectura.
  ///
  /// In es, this message translates to:
  /// **'Se calcula con las hectáreas; no se escribe'**
  String get precioTotalSoloLectura;

  /// No description provided for @precioTotalCalculo.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} × {precio}'**
  String precioTotalCalculo(String hectareas, String precio);

  /// No description provided for @ofertasOrdenRecomendado.
  ///
  /// In es, this message translates to:
  /// **'Recomendado'**
  String get ofertasOrdenRecomendado;

  /// No description provided for @ofertasOrdenReciente.
  ///
  /// In es, this message translates to:
  /// **'Más reciente'**
  String get ofertasOrdenReciente;

  /// No description provided for @ofertasFiltros.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get ofertasFiltros;

  /// No description provided for @ofertasFiltrosConActivos.
  ///
  /// In es, this message translates to:
  /// **'Filtros ({cantidad})'**
  String ofertasFiltrosConActivos(int cantidad);

  /// No description provided for @ofertasFiltrosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Filtrar ofertas'**
  String get ofertasFiltrosTitulo;

  /// No description provided for @ofertasFiltrosOrdenarPor.
  ///
  /// In es, this message translates to:
  /// **'Ordenar por'**
  String get ofertasFiltrosOrdenarPor;

  /// No description provided for @ofertasFiltroPrecioMin.
  ///
  /// In es, this message translates to:
  /// **'Precio mínimo (Bs/ha)'**
  String get ofertasFiltroPrecioMin;

  /// No description provided for @ofertasFiltroPrecioMax.
  ///
  /// In es, this message translates to:
  /// **'Precio máximo (Bs/ha)'**
  String get ofertasFiltroPrecioMax;

  /// No description provided for @ofertasFiltroTotalMax.
  ///
  /// In es, this message translates to:
  /// **'Total máximo (Bs)'**
  String get ofertasFiltroTotalMax;

  /// No description provided for @ofertasFiltroCalificacionMin.
  ///
  /// In es, this message translates to:
  /// **'Calificación mínima'**
  String get ofertasFiltroCalificacionMin;

  /// No description provided for @ofertasFiltroCalificacionCualquiera.
  ///
  /// In es, this message translates to:
  /// **'Cualquiera'**
  String get ofertasFiltroCalificacionCualquiera;

  /// No description provided for @ofertasFiltroCalificacionDesde.
  ///
  /// In es, this message translates to:
  /// **'{minima} o más'**
  String ofertasFiltroCalificacionDesde(String minima);

  /// No description provided for @ofertasFiltroTanqueMin.
  ///
  /// In es, this message translates to:
  /// **'Tanque mínimo (litros)'**
  String get ofertasFiltroTanqueMin;

  /// No description provided for @ofertasFiltrosAplicar.
  ///
  /// In es, this message translates to:
  /// **'Ver ofertas'**
  String get ofertasFiltrosAplicar;

  /// No description provided for @ofertasFiltrosQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar filtros'**
  String get ofertasFiltrosQuitar;

  /// No description provided for @ofertasFiltrosNumeroInvalido.
  ///
  /// In es, this message translates to:
  /// **'Escribe un número, por ejemplo 120'**
  String get ofertasFiltrosNumeroInvalido;

  /// No description provided for @ofertasFiltrosRangoInvalido.
  ///
  /// In es, this message translates to:
  /// **'El máximo no puede ser menor que el mínimo'**
  String get ofertasFiltrosRangoInvalido;

  /// No description provided for @ofertasNuevaOferta.
  ///
  /// In es, this message translates to:
  /// **'Llegó una oferta nueva. Compárala con las demás.'**
  String get ofertasNuevaOferta;

  /// No description provided for @ofertasSinResultadosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ninguna oferta cumple tus filtros'**
  String get ofertasSinResultadosTitulo;

  /// No description provided for @ofertasSinResultadosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Quita algún filtro para ver las demás ofertas.'**
  String get ofertasSinResultadosDetalle;

  /// No description provided for @ofertasActualizandoLista.
  ///
  /// In es, this message translates to:
  /// **'Actualizando ofertas'**
  String get ofertasActualizandoLista;

  /// No description provided for @ofertasPorQueEsePrecio.
  ///
  /// In es, this message translates to:
  /// **'Por qué ese precio'**
  String get ofertasPorQueEsePrecio;

  /// No description provided for @ofertasTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ofertas'**
  String get ofertasTitulo;

  /// No description provided for @ofertasResumenSolicitud.
  ///
  /// In es, this message translates to:
  /// **'{cultivo} · {lote} · {hectareas}'**
  String ofertasResumenSolicitud(String cultivo, String lote, String hectareas);

  /// No description provided for @ofertasTuPrecio.
  ///
  /// In es, this message translates to:
  /// **'Tu precio'**
  String get ofertasTuPrecio;

  /// No description provided for @ofertasCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 oferta} other{{cantidad} ofertas}}'**
  String ofertasCantidad(int cantidad);

  /// No description provided for @ofertasOrdenar.
  ///
  /// In es, this message translates to:
  /// **'Ordenar ofertas'**
  String get ofertasOrdenar;

  /// No description provided for @ofertasOrdenSemantica.
  ///
  /// In es, this message translates to:
  /// **'Orden de las ofertas: {orden}. Toca para cambiarlo'**
  String ofertasOrdenSemantica(String orden);

  /// No description provided for @ofertasOrdenRecomendadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ordenadas por calificación y otros criterios del servicio'**
  String get ofertasOrdenRecomendadoDetalle;

  /// No description provided for @ofertasAlias.
  ///
  /// In es, this message translates to:
  /// **'Operador {letra}'**
  String ofertasAlias(String letra);

  /// No description provided for @ofertasEstadoTeContraoferto.
  ///
  /// In es, this message translates to:
  /// **'Te contraofertó · ronda {numero}'**
  String ofertasEstadoTeContraoferto(int numero);

  /// No description provided for @ofertasEstadoUltimaRonda.
  ///
  /// In es, this message translates to:
  /// **'Última ronda'**
  String get ofertasEstadoUltimaRonda;

  /// No description provided for @ofertasPorHa.
  ///
  /// In es, this message translates to:
  /// **'/ha'**
  String get ofertasPorHa;

  /// No description provided for @ofertasTotal.
  ///
  /// In es, this message translates to:
  /// **'Total'**
  String get ofertasTotal;

  /// No description provided for @ofertasCantidadCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'({cantidad})'**
  String ofertasCantidadCalificaciones(int cantidad);

  /// No description provided for @ofertasResumenTarjeta.
  ///
  /// In es, this message translates to:
  /// **'{alias}, {calificacion}. Ofrece {precioHa} por hectárea, total {total}. {estado}.'**
  String ofertasResumenTarjeta(
    String alias,
    String calificacion,
    String precioHa,
    String total,
    String estado,
  );

  /// No description provided for @ofertasCalificacionSemantica.
  ///
  /// In es, this message translates to:
  /// **'calificación {nota} de 5 en {cantidad, plural, =1{1 trabajo calificado} other{{cantidad} trabajos calificados}}'**
  String ofertasCalificacionSemantica(String nota, int cantidad);

  /// No description provided for @ofertasVerOferta.
  ///
  /// In es, this message translates to:
  /// **'Ver oferta'**
  String get ofertasVerOferta;

  /// No description provided for @ofertasAceptarYAdjudicar.
  ///
  /// In es, this message translates to:
  /// **'Aceptar y adjudicar'**
  String get ofertasAceptarYAdjudicar;

  /// No description provided for @ofertasNotaPrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Verás el nombre y teléfono del operador cuando adjudiques.'**
  String get ofertasNotaPrivacidad;

  /// No description provided for @ofertasConfirmarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Adjudicar a {alias}?'**
  String ofertasConfirmarTitulo(String alias);

  /// No description provided for @ofertasConfirmarDetalle.
  ///
  /// In es, this message translates to:
  /// **'Quedan acordados {precioHa} por hectárea: unos {total} por {hectareas}. Las demás ofertas se cierran y verás el nombre y teléfono del operador.'**
  String ofertasConfirmarDetalle(
    String precioHa,
    String total,
    String hectareas,
  );

  /// No description provided for @ofertasConfirmarAdjudicar.
  ///
  /// In es, this message translates to:
  /// **'Sí, adjudicar'**
  String get ofertasConfirmarAdjudicar;

  /// No description provided for @ofertasEnviandoRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Enviando tu respuesta…'**
  String get ofertasEnviandoRespuesta;

  /// No description provided for @ofertasSinRedAcciones.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Para aceptar, contraofertar o rechazar necesitas señal: desliza hacia abajo para volver a cargar.'**
  String get ofertasSinRedAcciones;

  /// No description provided for @ofertasCuentaPendiente.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en revisión. Puedes ver las ofertas; para aceptarlas o contraofertar necesitamos aprobar tu identidad.'**
  String get ofertasCuentaPendiente;

  /// No description provided for @ofertasCuentaRechazada.
  ///
  /// In es, this message translates to:
  /// **'No pudimos aprobar tu cuenta. Puedes ver las ofertas, pero no aceptarlas ni contraofertar. Escríbenos para revisarla.'**
  String get ofertasCuentaRechazada;

  /// No description provided for @ofertasCuentaSuspendida.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está suspendida: no puedes aceptar ni contraofertar ofertas.'**
  String get ofertasCuentaSuspendida;

  /// No description provided for @ofertasCambioMientrasDecidias.
  ///
  /// In es, this message translates to:
  /// **'La oferta cambió mientras decidías. {motivo} Actualizamos la lista.'**
  String ofertasCambioMientrasDecidias(String motivo);

  /// No description provided for @ofertasRondaLinea.
  ///
  /// In es, this message translates to:
  /// **'Ronda {numero} · {quien}: {precioHa}/ha'**
  String ofertasRondaLinea(int numero, String quien, String precioHa);

  /// No description provided for @ofertasTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get ofertasTu;

  /// No description provided for @contraofertaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar a {alias}'**
  String contraofertaTitulo(String alias);

  /// No description provided for @contraofertaRonda.
  ///
  /// In es, this message translates to:
  /// **'Ronda {numero} · tu respuesta reemplaza la oferta vigente'**
  String contraofertaRonda(int numero);

  /// No description provided for @contraofertaSuOferta.
  ///
  /// In es, this message translates to:
  /// **'Su oferta'**
  String get contraofertaSuOferta;

  /// No description provided for @contraofertaTuPrecioInicial.
  ///
  /// In es, this message translates to:
  /// **'Tu precio inicial'**
  String get contraofertaTuPrecioInicial;

  /// No description provided for @contraofertaLeyenda.
  ///
  /// In es, this message translates to:
  /// **'tu contraoferta por ha'**
  String get contraofertaLeyenda;

  /// No description provided for @contraofertaEtiquetaSelector.
  ///
  /// In es, this message translates to:
  /// **'Tu contraoferta por hectárea'**
  String get contraofertaEtiquetaSelector;

  /// No description provided for @contraofertaBajar.
  ///
  /// In es, this message translates to:
  /// **'Bajar Bs 1'**
  String get contraofertaBajar;

  /// No description provided for @contraofertaSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir Bs 1'**
  String get contraofertaSubir;

  /// No description provided for @contraofertaTotal.
  ///
  /// In es, this message translates to:
  /// **'Total · {hectareas} × {precioHa}'**
  String contraofertaTotal(String hectareas, String precioHa);

  /// No description provided for @contraofertaMensaje.
  ///
  /// In es, this message translates to:
  /// **'Mensaje'**
  String get contraofertaMensaje;

  /// No description provided for @contraofertaMensajeAyuda.
  ///
  /// In es, this message translates to:
  /// **'Explica tu precio; el operador lo lee junto a tu contraoferta.'**
  String get contraofertaMensajeAyuda;

  /// No description provided for @contraofertaTuPrecioReferencia.
  ///
  /// In es, this message translates to:
  /// **'Tu precio inicial: Bs {precio}/ha'**
  String contraofertaTuPrecioReferencia(String precio);

  /// No description provided for @contraofertaUnidad.
  ///
  /// In es, this message translates to:
  /// **'Bs por hectárea'**
  String get contraofertaUnidad;

  /// No description provided for @contraofertaTotalTitulo.
  ///
  /// In es, this message translates to:
  /// **'Total estimado'**
  String get contraofertaTotalTitulo;

  /// No description provided for @contraofertaTotalDetalle.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} × Bs {precio}'**
  String contraofertaTotalDetalle(String hectareas, String precio);

  /// No description provided for @contraofertaEnviarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Contraofertar Bs {precio}/ha'**
  String contraofertaEnviarPrecio(String precio);

  /// No description provided for @contraofertaAceptarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Aceptar Bs {precio}/ha'**
  String contraofertaAceptarPrecio(String precio);

  /// No description provided for @contraofertaMismoPrecio.
  ///
  /// In es, this message translates to:
  /// **'Es su mismo precio. Cámbialo para contraofertar.'**
  String get contraofertaMismoPrecio;

  /// No description provided for @avisosCanalNuevasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes nuevas'**
  String get avisosCanalNuevasSolicitudes;

  /// No description provided for @avisosCanalNuevasSolicitudesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes abiertas que puedes ofertar'**
  String get avisosCanalNuevasSolicitudesDetalle;

  /// No description provided for @avisosCanalOfertas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas y contraofertas'**
  String get avisosCanalOfertas;

  /// No description provided for @avisosCanalOfertasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Precios que recibes, respuestas, adjudicaciones y el cierre del trabajo'**
  String get avisosCanalOfertasDetalle;

  /// No description provided for @avisosCanalMensajes.
  ///
  /// In es, this message translates to:
  /// **'Mensajes'**
  String get avisosCanalMensajes;

  /// No description provided for @avisosCanalMensajesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Chat con la otra parte del servicio'**
  String get avisosCanalMensajesDetalle;

  /// No description provided for @avisosCanalCuenta.
  ///
  /// In es, this message translates to:
  /// **'Cuenta y notificaciones'**
  String get avisosCanalCuenta;

  /// No description provided for @avisosCanalCuentaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Aprobación, documentos, calificaciones y notificaciones del sistema'**
  String get avisosCanalCuentaDetalle;

  /// No description provided for @avisosTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get avisosTodos;

  /// No description provided for @avisosMarcarFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos marcar las notificaciones como leídas. Vuelve a intentarlo.'**
  String get avisosMarcarFallo;

  /// No description provided for @avisosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis notificaciones'**
  String get avisosTitulo;

  /// No description provided for @avisoSolicitudRepublicadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Volvimos a publicar tu solicitud'**
  String get avisoSolicitudRepublicadaTitulo;

  /// No description provided for @avisoSolicitudRepublicadaTexto.
  ///
  /// In es, this message translates to:
  /// **'El operador dejó el trabajo y rescindimos el acuerdo. Tu solicitud se volvió a publicar para recibir nuevas ofertas.'**
  String get avisoSolicitudRepublicadaTexto;

  /// No description provided for @avisosCampana.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get avisosCampana;

  /// No description provided for @avisosCampanaConPendientes.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones, {cantidad} sin leer'**
  String avisosCampanaConPendientes(int cantidad);

  /// No description provided for @avisosVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes notificaciones'**
  String get avisosVacioTitulo;

  /// No description provided for @avisosVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Aquí verás lo que pase con tus solicitudes y ofertas, apenas ocurra.'**
  String get avisosVacioDetalle;

  /// No description provided for @avisosVacioCanal.
  ///
  /// In es, this message translates to:
  /// **'No hay notificaciones en este grupo'**
  String get avisosVacioCanal;

  /// No description provided for @avisosErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus notificaciones'**
  String get avisosErrorTitulo;

  /// No description provided for @avisosErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu conexión y vuelve a intentar.'**
  String get avisosErrorDetalle;

  /// No description provided for @avisosSinLeer.
  ///
  /// In es, this message translates to:
  /// **'Sin leer'**
  String get avisosSinLeer;

  /// No description provided for @avisosLeida.
  ///
  /// In es, this message translates to:
  /// **'Leída'**
  String get avisosLeida;

  /// No description provided for @avisosSinLeerCantidad.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} sin leer'**
  String avisosSinLeerCantidad(int cantidad);

  /// No description provided for @avisosCanalesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Canales de notificación'**
  String get avisosCanalesTitulo;

  /// No description provided for @avisosCanalesIntro.
  ///
  /// In es, this message translates to:
  /// **'Elige si tus notificaciones suenan y vibran, y cuáles se muestran en este teléfono. Lo que se te avisa y el horario de silencio los decide el servidor con tus preferencias.'**
  String get avisosCanalesIntro;

  /// No description provided for @avisosCanalSeguridadSiempre.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones de seguridad de tu cuenta siempre te llegan.'**
  String get avisosCanalSeguridadSiempre;

  /// No description provided for @avisosCanalActivo.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get avisosCanalActivo;

  /// No description provided for @avisosSonidoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sonido'**
  String get avisosSonidoTitulo;

  /// No description provided for @avisosSonidoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ofertas, rescisiones y mensajes suenan al llegar. Vale para tu cuenta en todos tus teléfonos.'**
  String get avisosSonidoDetalle;

  /// No description provided for @avisosSonidoDetalleOperador.
  ///
  /// In es, this message translates to:
  /// **'Ofertas, rescisiones y mensajes suenan al llegar. Vale para tu cuenta en todos tus teléfonos. La alarma de solicitudes nuevas sigue sonando siempre.'**
  String get avisosSonidoDetalleOperador;

  /// No description provided for @avisosVibracionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Vibración'**
  String get avisosVibracionTitulo;

  /// No description provided for @avisosVibracionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones vibran al llegar. Vale para tu cuenta en todos tus teléfonos.'**
  String get avisosVibracionDetalle;

  /// No description provided for @avisosCanalSilenciado.
  ///
  /// In es, this message translates to:
  /// **'Silenciado'**
  String get avisosCanalSilenciado;

  /// No description provided for @avisosHorarioSilencio.
  ///
  /// In es, this message translates to:
  /// **'Horario de silencio'**
  String get avisosHorarioSilencio;

  /// No description provided for @avisosHorarioSilencioDetalle.
  ///
  /// In es, this message translates to:
  /// **'No suena ninguna notificación entre {desde} y {hasta}. Quedan en la campana.'**
  String avisosHorarioSilencioDetalle(String desde, String hasta);

  /// No description provided for @avisosHorarioSilencioApagado.
  ///
  /// In es, this message translates to:
  /// **'Sin horario de silencio. Pon la hora y actívalo cuando quieras descansar.'**
  String get avisosHorarioSilencioApagado;

  /// No description provided for @avisosHorarioDesde.
  ///
  /// In es, this message translates to:
  /// **'Desde'**
  String get avisosHorarioDesde;

  /// No description provided for @avisosHorarioHasta.
  ///
  /// In es, this message translates to:
  /// **'Hasta'**
  String get avisosHorarioHasta;

  /// No description provided for @avisosLlegaronNuevos.
  ///
  /// In es, this message translates to:
  /// **'Llegó una notificación nueva'**
  String get avisosLlegaronNuevos;

  /// No description provided for @avisosNotificacionDe.
  ///
  /// In es, this message translates to:
  /// **'{canal}: {titulo}'**
  String avisosNotificacionDe(String canal, String titulo);

  /// No description provided for @avisosVariosNuevos.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} notificaciones nuevas'**
  String avisosVariosNuevos(int cantidad);

  /// No description provided for @alarmaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Alarma de solicitudes nuevas'**
  String get alarmaSemantica;

  /// No description provided for @alarmaTituloUna.
  ///
  /// In es, this message translates to:
  /// **'Nueva solicitud'**
  String get alarmaTituloUna;

  /// No description provided for @alarmaTituloVarias.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} solicitudes nuevas'**
  String alarmaTituloVarias(int cantidad);

  /// No description provided for @alarmaSubtituloVarias.
  ///
  /// In es, this message translates to:
  /// **'Revisa la lista y ofrece tu precio'**
  String get alarmaSubtituloVarias;

  /// No description provided for @alarmaVerSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Ver solicitud'**
  String get alarmaVerSolicitud;

  /// No description provided for @alarmaVerSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Ver solicitudes'**
  String get alarmaVerSolicitudes;

  /// No description provided for @alarmaVerTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Ver trabajo'**
  String get alarmaVerTrabajo;

  /// No description provided for @alarmaOmitir.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get alarmaOmitir;

  /// No description provided for @alarmaEtiquetaHectareas.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas'**
  String get alarmaEtiquetaHectareas;

  /// No description provided for @alarmaEtiquetaPrecio.
  ///
  /// In es, this message translates to:
  /// **'Precio propuesto'**
  String get alarmaEtiquetaPrecio;

  /// No description provided for @alarmaEtiquetaFecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha deseada'**
  String get alarmaEtiquetaFecha;

  /// No description provided for @alarmaFotoSemantica.
  ///
  /// In es, this message translates to:
  /// **'Foto del terreno'**
  String get alarmaFotoSemantica;

  /// No description provided for @alarmaImagenCultivoSemantica.
  ///
  /// In es, this message translates to:
  /// **'Imagen de referencia del cultivo'**
  String get alarmaImagenCultivoSemantica;

  /// No description provided for @alarmaPrecioPorHa.
  ///
  /// In es, this message translates to:
  /// **'{precio} por ha'**
  String alarmaPrecioPorHa(String precio);

  /// No description provided for @alarmaVentana.
  ///
  /// In es, this message translates to:
  /// **'Del {desde} al {hasta}'**
  String alarmaVentana(String desde, String hasta);

  /// No description provided for @alarmaNotificacionUna.
  ///
  /// In es, this message translates to:
  /// **'Nueva solicitud en {lugar}'**
  String alarmaNotificacionUna(String lugar);

  /// No description provided for @alarmaLugarPorDefecto.
  ///
  /// In es, this message translates to:
  /// **'tu departamento'**
  String get alarmaLugarPorDefecto;

  /// No description provided for @alarmaNotificacionCuerpoUna.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} · {precio} por ha. Ábrela y ofrece tu precio.'**
  String alarmaNotificacionCuerpoUna(String hectareas, String precio);

  /// No description provided for @alarmaNotificacionCuerpoVarias.
  ///
  /// In es, this message translates to:
  /// **'Abre la app y ofrece tu precio.'**
  String get alarmaNotificacionCuerpoVarias;

  /// No description provided for @alarmaNoSePudoAbrir.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la solicitud. Revisa tu conexión y vuelve a intentarlo.'**
  String get alarmaNoSePudoAbrir;

  /// No description provided for @avisoCalificarTerminado.
  ///
  /// In es, this message translates to:
  /// **'Trabajo terminado'**
  String get avisoCalificarTerminado;

  /// No description provided for @avisoCalificarRescindido.
  ///
  /// In es, this message translates to:
  /// **'Trabajo rescindido'**
  String get avisoCalificarRescindido;

  /// No description provided for @avisoCalificarAccion.
  ///
  /// In es, this message translates to:
  /// **'Calificar'**
  String get avisoCalificarAccion;

  /// No description provided for @avisoCalificarSemantica.
  ///
  /// In es, this message translates to:
  /// **'Trabajo por calificar'**
  String get avisoCalificarSemantica;

  /// No description provided for @alertaVer.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get alertaVer;

  /// No description provided for @alertaCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar notificación'**
  String get alertaCerrar;

  /// No description provided for @alertaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Notificación nueva de tu negociación'**
  String get alertaSemantica;

  /// No description provided for @mapaExpandir.
  ///
  /// In es, this message translates to:
  /// **'Ver el mapa en pantalla completa'**
  String get mapaExpandir;

  /// No description provided for @mapaCerrarCompleto.
  ///
  /// In es, this message translates to:
  /// **'Cerrar el mapa'**
  String get mapaCerrarCompleto;

  /// No description provided for @mapaCompletoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Lote en el mapa'**
  String get mapaCompletoTitulo;

  /// No description provided for @proveedorNegociacionJustificacionCliente.
  ///
  /// In es, this message translates to:
  /// **'Por qué el cliente propone ese precio'**
  String get proveedorNegociacionJustificacionCliente;

  /// No description provided for @operadorMercadoAbiertas.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Sin solicitudes abiertas} =1{1 solicitud abierta} other{{cantidad} solicitudes abiertas}}'**
  String operadorMercadoAbiertas(int cantidad);

  /// No description provided for @operadorMercadoConFiltros.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{0 solicitudes con estos filtros} =1{1 solicitud con estos filtros} other{{cantidad} solicitudes con estos filtros}}'**
  String operadorMercadoConFiltros(int cantidad);

  /// No description provided for @operadorMercadoPinGrupo.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 solicitud} other{{cantidad} solicitudes}}'**
  String operadorMercadoPinGrupo(int cantidad);

  /// No description provided for @operadorMercadoHojaGrupo.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 solicitud en este lugar} other{{cantidad} solicitudes en este lugar}}'**
  String operadorMercadoHojaGrupo(int cantidad);

  /// No description provided for @operadorMercadoVerYOfertar.
  ///
  /// In es, this message translates to:
  /// **'Ver y ofertar'**
  String get operadorMercadoVerYOfertar;

  /// No description provided for @operadorMercadoVerSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Ver la solicitud'**
  String get operadorMercadoVerSolicitud;

  /// No description provided for @operadorMercadoDisponibilidad.
  ///
  /// In es, this message translates to:
  /// **'Tu disponibilidad: {estado}. Toca para cambiarla'**
  String operadorMercadoDisponibilidad(String estado);

  /// Pastilla de la tarjeta de una solicitud del mercado del operador con la disposición de los lotes (Continuos, Separados o Distantes).
  ///
  /// In es, this message translates to:
  /// **'Lotes: {disposicion}'**
  String operadorMercadoTarjetaLotes(String disposicion);

  /// No description provided for @operadorMercadoTarjetaDato.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} · {precio}/ha'**
  String operadorMercadoTarjetaDato(String hectareas, String precio);

  /// No description provided for @operadorMercadoTocaPin.
  ///
  /// In es, this message translates to:
  /// **'Toca un precio en el mapa para ver su solicitud en la lista.'**
  String get operadorMercadoTocaPin;

  /// No description provided for @operadorMercadoUrgente.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get operadorMercadoUrgente;

  /// No description provided for @operadorMercadoUrgenteFaltan.
  ///
  /// In es, this message translates to:
  /// **'{dias, plural, =0{Urgente · último día} =1{Urgente · falta 1 día} other{Urgente · faltan {dias} días}}'**
  String operadorMercadoUrgenteFaltan(int dias);

  /// No description provided for @operadorMercadoCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando las solicitudes abiertas…'**
  String get operadorMercadoCargando;

  /// No description provided for @operadorMercadoOcultas.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Por ahora no hay solicitudes abiertas} =1{Hay 1 solicitud abierta que no puedes ver hasta que te aprueben} other{Hay {cantidad} solicitudes abiertas que no puedes ver hasta que te aprueben}}'**
  String operadorMercadoOcultas(int cantidad);

  /// No description provided for @operadorMercadoOcultasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando un administrador apruebe tu cuenta verás el mapa, los lotes y podrás ofertar.'**
  String get operadorMercadoOcultasDetalle;

  /// No description provided for @operadorMercadoOcultasEn.
  ///
  /// In es, this message translates to:
  /// **'En {departamento}'**
  String operadorMercadoOcultasEn(String departamento);

  /// No description provided for @operadorDetalleOfertar.
  ///
  /// In es, this message translates to:
  /// **'Ofertar'**
  String get operadorDetalleOfertar;

  /// No description provided for @operadorDetalleEnviarOferta.
  ///
  /// In es, this message translates to:
  /// **'Enviar oferta'**
  String get operadorDetalleEnviarOferta;

  /// No description provided for @operadorDetalleQuePide.
  ///
  /// In es, this message translates to:
  /// **'Qué pide el cliente'**
  String get operadorDetalleQuePide;

  /// No description provided for @operadorDetalleElTerreno.
  ///
  /// In es, this message translates to:
  /// **'El terreno'**
  String get operadorDetalleElTerreno;

  /// No description provided for @operadorDetalleCultivo.
  ///
  /// In es, this message translates to:
  /// **'Cultivo, pasto o potrero'**
  String get operadorDetalleCultivo;

  /// No description provided for @operadorDetalleSuperficie.
  ///
  /// In es, this message translates to:
  /// **'Superficie'**
  String get operadorDetalleSuperficie;

  /// No description provided for @operadorDetalleTotalCliente.
  ///
  /// In es, this message translates to:
  /// **'Total al precio del cliente'**
  String get operadorDetalleTotalCliente;

  /// No description provided for @operadorDetalleNotaTotal.
  ///
  /// In es, this message translates to:
  /// **'Es una vista previa. El monto final lo calcula el servidor con las hectáreas que fumigues, y se paga fuera de la app.'**
  String get operadorDetalleNotaTotal;

  /// No description provided for @operadorDetalleAccionesCerrada.
  ///
  /// In es, this message translates to:
  /// **'Esta solicitud ya no recibe tu oferta.'**
  String get operadorDetalleAccionesCerrada;

  /// No description provided for @operadorOfertarTuPrecio.
  ///
  /// In es, this message translates to:
  /// **'Tu precio por hectárea'**
  String get operadorOfertarTuPrecio;

  /// No description provided for @operadorOfertarPorHectarea.
  ///
  /// In es, this message translates to:
  /// **'por hectárea'**
  String get operadorOfertarPorHectarea;

  /// No description provided for @operadorOfertarBajar.
  ///
  /// In es, this message translates to:
  /// **'Bajar el precio'**
  String get operadorOfertarBajar;

  /// No description provided for @operadorOfertarSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir el precio'**
  String get operadorOfertarSubir;

  /// No description provided for @operadorOfertarTotalTitulo.
  ///
  /// In es, this message translates to:
  /// **'Total estimado'**
  String get operadorOfertarTotalTitulo;

  /// No description provided for @operadorOfertarPrecioCliente.
  ///
  /// In es, this message translates to:
  /// **'Precio del cliente'**
  String get operadorOfertarPrecioCliente;

  /// No description provided for @operadorOfertarPrecioClienteValor.
  ///
  /// In es, this message translates to:
  /// **'{precio}/ha'**
  String operadorOfertarPrecioClienteValor(String precio);

  /// No description provided for @operadorColaEnCola.
  ///
  /// In es, this message translates to:
  /// **'Tu oferta está en cola'**
  String get operadorColaEnCola;

  /// No description provided for @operadorColaViendo.
  ///
  /// In es, this message translates to:
  /// **'El cliente la está viendo'**
  String get operadorColaViendo;

  /// No description provided for @operadorColaConversacion.
  ///
  /// In es, this message translates to:
  /// **'En conversación'**
  String get operadorColaConversacion;

  /// No description provided for @preparacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Preparación del equipo'**
  String get preparacionTitulo;

  /// No description provided for @preparacionIntro.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu equipo antes de salir al lote. Es una guía tuya: no te impide ofertar ni iniciar un servicio.'**
  String get preparacionIntro;

  /// No description provided for @preparacionProgreso.
  ///
  /// In es, this message translates to:
  /// **'{hechos} de {total} listos'**
  String preparacionProgreso(int hechos, int total);

  /// No description provided for @preparacionCompleta.
  ///
  /// In es, this message translates to:
  /// **'Todo listo para salir'**
  String get preparacionCompleta;

  /// No description provided for @preparacionReiniciar.
  ///
  /// In es, this message translates to:
  /// **'Empezar de nuevo'**
  String get preparacionReiniciar;

  /// No description provided for @preparacionNoGuardo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el último cambio en tu teléfono. Lo ves aquí, pero puede perderse al cerrar la app.'**
  String get preparacionNoGuardo;

  /// No description provided for @preparacionAcceso.
  ///
  /// In es, this message translates to:
  /// **'Antes de salir'**
  String get preparacionAcceso;

  /// No description provided for @preparacionAccesoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Revisa baterías, tanque, boquillas y clima'**
  String get preparacionAccesoDetalle;

  /// No description provided for @preparacionBaterias.
  ///
  /// In es, this message translates to:
  /// **'Baterías cargadas'**
  String get preparacionBaterias;

  /// No description provided for @preparacionBateriasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Las del dron y las de repuesto, con el cargador a mano'**
  String get preparacionBateriasDetalle;

  /// No description provided for @preparacionTanque.
  ///
  /// In es, this message translates to:
  /// **'Tanque limpio y con el producto'**
  String get preparacionTanque;

  /// No description provided for @preparacionTanqueDetalle.
  ///
  /// In es, this message translates to:
  /// **'Sin residuos de otra aplicación y con la mezcla lista'**
  String get preparacionTanqueDetalle;

  /// No description provided for @preparacionBoquillas.
  ///
  /// In es, this message translates to:
  /// **'Boquillas limpias'**
  String get preparacionBoquillas;

  /// No description provided for @preparacionBoquillasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Sin tapones y con el caudal que pide la aplicación'**
  String get preparacionBoquillasDetalle;

  /// No description provided for @preparacionMandoRc.
  ///
  /// In es, this message translates to:
  /// **'Mando RC cargado y enlazado'**
  String get preparacionMandoRc;

  /// No description provided for @preparacionMandoRcDetalle.
  ///
  /// In es, this message translates to:
  /// **'Con batería y conectado al dron'**
  String get preparacionMandoRcDetalle;

  /// No description provided for @preparacionDron.
  ///
  /// In es, this message translates to:
  /// **'Dron y hélices revisados'**
  String get preparacionDron;

  /// No description provided for @preparacionDronDetalle.
  ///
  /// In es, this message translates to:
  /// **'Hélices sin daño, brazos firmes y software al día'**
  String get preparacionDronDetalle;

  /// No description provided for @preparacionEpp.
  ///
  /// In es, this message translates to:
  /// **'Equipo de protección puesto'**
  String get preparacionEpp;

  /// No description provided for @preparacionEppDetalle.
  ///
  /// In es, this message translates to:
  /// **'Guantes, mascarilla, lentes y ropa adecuada'**
  String get preparacionEppDetalle;

  /// No description provided for @preparacionDocumentos.
  ///
  /// In es, this message translates to:
  /// **'Documentos al día'**
  String get preparacionDocumentos;

  /// No description provided for @preparacionDocumentosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Selfie y cédula de identidad'**
  String get preparacionDocumentosDetalle;

  /// No description provided for @preparacionClima.
  ///
  /// In es, this message translates to:
  /// **'Viento y lluvia revisados'**
  String get preparacionClima;

  /// No description provided for @preparacionClimaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Sin viento fuerte ni lluvia en el lote'**
  String get preparacionClimaDetalle;

  /// No description provided for @preparacionPronostico.
  ///
  /// In es, this message translates to:
  /// **'Pronóstico de las próximas horas'**
  String get preparacionPronostico;

  /// No description provided for @preparacionPronosticoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Que el clima aguante lo que dura la aplicación'**
  String get preparacionPronosticoDetalle;

  /// No description provided for @preparacionListaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Lista de revisión'**
  String get preparacionListaTitulo;

  /// No description provided for @trabajoServiciosEnCurso.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 en curso} other{{cantidad} en curso}}'**
  String trabajoServiciosEnCurso(int cantidad);

  /// No description provided for @trabajoOfertasPorResponder.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 por responder} other{{cantidad} por responder}}'**
  String trabajoOfertasPorResponder(int cantidad);

  /// No description provided for @trabajoEscribirAlCliente.
  ///
  /// In es, this message translates to:
  /// **'Escribir al cliente'**
  String get trabajoEscribirAlCliente;

  /// No description provided for @trabajoClienteTitulo.
  ///
  /// In es, this message translates to:
  /// **'Cliente'**
  String get trabajoClienteTitulo;

  /// No description provided for @trabajoDatosDelServicio.
  ///
  /// In es, this message translates to:
  /// **'Datos del servicio'**
  String get trabajoDatosDelServicio;

  /// No description provided for @trabajoChatAutorCliente.
  ///
  /// In es, this message translates to:
  /// **'El cliente'**
  String get trabajoChatAutorCliente;

  /// No description provided for @trabajoNotificacionesFiltros.
  ///
  /// In es, this message translates to:
  /// **'Qué solicitudes te llegan'**
  String get trabajoNotificacionesFiltros;

  /// No description provided for @trabajoNotificacionesGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando el cambio…'**
  String get trabajoNotificacionesGuardando;

  /// No description provided for @perfilUxCalificacionSemantica.
  ///
  /// In es, this message translates to:
  /// **'Calificación {valor} de 5, ver calificaciones'**
  String perfilUxCalificacionSemantica(String valor);

  /// No description provided for @perfilUxCalificacionesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Calificaciones'**
  String get perfilUxCalificacionesTitulo;

  /// No description provided for @perfilUxCalificacionesVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes calificaciones'**
  String get perfilUxCalificacionesVacioTitulo;

  /// No description provided for @perfilUxCalificacionesVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando termines un servicio, aquí verás lo que opinan de ti.'**
  String get perfilUxCalificacionesVacioDetalle;

  /// No description provided for @ajustesApariencia.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get ajustesApariencia;

  /// No description provided for @ajustesAparienciaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tema claro u oscuro'**
  String get ajustesAparienciaDetalle;

  /// No description provided for @ajustesCerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get ajustesCerrarSesion;

  /// No description provided for @ajustesCerrarSesionPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar sesión?'**
  String get ajustesCerrarSesionPregunta;

  /// No description provided for @ajustesCerrarSesionAviso.
  ///
  /// In es, this message translates to:
  /// **'Tendrás que volver a ingresar para usar la app.'**
  String get ajustesCerrarSesionAviso;

  /// No description provided for @ajustesCancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get ajustesCancelar;

  /// No description provided for @aparienciaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get aparienciaTitulo;

  /// No description provided for @aparienciaTema.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get aparienciaTema;

  /// No description provided for @aparienciaTemaClaro.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get aparienciaTemaClaro;

  /// No description provided for @aparienciaTemaOscuro.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get aparienciaTemaOscuro;

  /// No description provided for @aparienciaProporcionNeutros.
  ///
  /// In es, this message translates to:
  /// **'Neutros 60 %'**
  String get aparienciaProporcionNeutros;

  /// No description provided for @aparienciaProporcionVerde.
  ///
  /// In es, this message translates to:
  /// **'Verde 30 %'**
  String get aparienciaProporcionVerde;

  /// No description provided for @aparienciaProporcionAmbar.
  ///
  /// In es, this message translates to:
  /// **'Ámbar 10 %'**
  String get aparienciaProporcionAmbar;

  /// No description provided for @aparienciaProporcionAccesible.
  ///
  /// In es, this message translates to:
  /// **'Los dos temas usan 60 % de neutros, 30 % de verde y 10 % de ámbar, el color de la acción principal y de lo urgente.'**
  String get aparienciaProporcionAccesible;

  /// No description provided for @perfilCliMetricas.
  ///
  /// In es, this message translates to:
  /// **'Métricas'**
  String get perfilCliMetricas;

  /// No description provided for @perfilCliCalificacionesDetalle.
  ///
  /// In es, this message translates to:
  /// **'{promedio} · {n, plural, one{1 calificación} other{{n} calificaciones}}'**
  String perfilCliCalificacionesDetalle(String promedio, int n);

  /// No description provided for @perfilCliCalificacionesSinDatos.
  ///
  /// In es, this message translates to:
  /// **'Aún sin calificaciones'**
  String get perfilCliCalificacionesSinDatos;

  /// No description provided for @perfilPilMisDrones.
  ///
  /// In es, this message translates to:
  /// **'Mis drones'**
  String get perfilPilMisDrones;

  /// No description provided for @perfilPilDocumentosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Selfie y cédula de identidad'**
  String get perfilPilDocumentosDetalle;

  /// No description provided for @perfilPilCalificaciones.
  ///
  /// In es, this message translates to:
  /// **'Calificaciones'**
  String get perfilPilCalificaciones;

  /// No description provided for @perfilPilCalificacionesDetalle.
  ///
  /// In es, this message translates to:
  /// **'{promedio} · {total} calificaciones'**
  String perfilPilCalificacionesDetalle(String promedio, int total);

  /// No description provided for @perfilPilActividad.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas'**
  String get perfilPilActividad;

  /// No description provided for @perfilPilActividadDetalle.
  ///
  /// In es, this message translates to:
  /// **'Lo que trabajaste cada mes'**
  String get perfilPilActividadDetalle;

  /// No description provided for @perfilPilAjustesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Apariencia, notificaciones y cuenta'**
  String get perfilPilAjustesDetalle;

  /// No description provided for @permisosCamaraTitulo.
  ///
  /// In es, this message translates to:
  /// **'Usar la cámara'**
  String get permisosCamaraTitulo;

  /// No description provided for @permisosCamaraMotivo.
  ///
  /// In es, this message translates to:
  /// **'Necesitamos la cámara para tomar la foto que vas a subir. Solo se abre cuando tú lo pides y la foto la ve quien participa del servicio.'**
  String get permisosCamaraMotivo;

  /// No description provided for @permisosUbicacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Usar tu ubicación'**
  String get permisosUbicacionTitulo;

  /// No description provided for @permisosUbicacionMotivo.
  ///
  /// In es, this message translates to:
  /// **'Para centrar el mapa donde estás. Tu ubicación se usa solo en este teléfono mientras miras el mapa: no se envía ni se guarda. Si eliges la ubicación aproximada, el mapa se centra igual, con menos precisión.'**
  String get permisosUbicacionMotivo;

  /// No description provided for @permisosNotificacionesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Recibir notificaciones'**
  String get permisosNotificacionesTitulo;

  /// No description provided for @permisosNotificacionesMotivo.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos cuando hay una solicitud nueva, cuando el cliente responde tu oferta o cuando te escribe.'**
  String get permisosNotificacionesMotivo;

  /// No description provided for @permisosNotificacionesMotivoCliente.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos cuando un operador acepta tu solicitud o te hace una oferta, cuando avanza tu trabajo o cuando te escriben.'**
  String get permisosNotificacionesMotivoCliente;

  /// No description provided for @permisosContinuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get permisosContinuar;

  /// No description provided for @permisosAhoraNo.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get permisosAhoraNo;

  /// No description provided for @permisosDenegadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Permiso desactivado'**
  String get permisosDenegadoTitulo;

  /// No description provided for @permisosDenegadoCamara.
  ///
  /// In es, this message translates to:
  /// **'Sin la cámara no podemos tomar la foto. Puedes elegir una de tu galería o intentarlo de nuevo cuando quieras.'**
  String get permisosDenegadoCamara;

  /// No description provided for @permisosDenegadoGaleria.
  ///
  /// In es, this message translates to:
  /// **'Sin acceso a tus fotos no podemos abrir la galería. Actívalo en los ajustes del teléfono o toma una foto con la cámara.'**
  String get permisosDenegadoGaleria;

  /// No description provided for @permisosDenegadoUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Sin tu ubicación el mapa sigue funcionando, pero no se centra donde estás. Puedes intentarlo de nuevo cuando quieras.'**
  String get permisosDenegadoUbicacion;

  /// No description provided for @permisosDenegadoNotificaciones.
  ///
  /// In es, this message translates to:
  /// **'Sin este permiso no te avisamos de solicitudes nuevas. Puedes activarlo cuando quieras.'**
  String get permisosDenegadoNotificaciones;

  /// No description provided for @permisosBloqueadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Lo desactivaste en los ajustes del teléfono. Actívalo ahí para continuar.'**
  String get permisosBloqueadoDetalle;

  /// No description provided for @permisosAbrirAjustes.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get permisosAbrirAjustes;

  /// No description provided for @permisosEntendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get permisosEntendido;

  /// No description provided for @permisosMiUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Usar mi ubicación'**
  String get permisosMiUbicacion;

  /// No description provided for @permisosUbicacionNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer tu ubicación. Vuelve a intentarlo en un lugar abierto o mueve el mapa con el dedo.'**
  String get permisosUbicacionNoDisponible;

  /// No description provided for @mapaNoDisponibleTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mapa no disponible'**
  String get mapaNoDisponibleTitulo;

  /// No description provided for @mapaNoDisponibleDetalle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos mostrar el mapa en este dispositivo. Lo demás sigue funcionando.'**
  String get mapaNoDisponibleDetalle;

  /// No description provided for @mapaCapaMapa.
  ///
  /// In es, this message translates to:
  /// **'Mapa'**
  String get mapaCapaMapa;

  /// No description provided for @mapaCapaHibrido.
  ///
  /// In es, this message translates to:
  /// **'Híbrido'**
  String get mapaCapaHibrido;

  /// No description provided for @mapaCapaCambiarA.
  ///
  /// In es, this message translates to:
  /// **'Cambiar a {capa}'**
  String mapaCapaCambiarA(String capa);

  /// No description provided for @mapaCapaActual.
  ///
  /// In es, this message translates to:
  /// **'Capa actual: {capa}'**
  String mapaCapaActual(String capa);

  /// No description provided for @permisosMiUbicacionBuscando.
  ///
  /// In es, this message translates to:
  /// **'Buscando tu ubicación'**
  String get permisosMiUbicacionBuscando;

  /// No description provided for @permisosMiUbicacionCentrado.
  ///
  /// In es, this message translates to:
  /// **'Mapa centrado en tu ubicación'**
  String get permisosMiUbicacionCentrado;

  /// No description provided for @permisosUbicacionApagadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'La ubicación del teléfono está apagada'**
  String get permisosUbicacionApagadaTitulo;

  /// No description provided for @permisosUbicacionApagadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Actívala en los ajustes para centrar el mapa donde estás. Sin ella el mapa sigue funcionando: puedes moverlo con el dedo.'**
  String get permisosUbicacionApagadaDetalle;

  /// No description provided for @permisosUbicacionApagadaActivar.
  ///
  /// In es, this message translates to:
  /// **'Activar ubicación'**
  String get permisosUbicacionApagadaActivar;

  /// No description provided for @perfilCli2EstadHectareas.
  ///
  /// In es, this message translates to:
  /// **'hectáreas'**
  String get perfilCli2EstadHectareas;

  /// No description provided for @perfilPil2AvisosConfigDetalle.
  ///
  /// In es, this message translates to:
  /// **'Nuevas solicitudes según tus filtros'**
  String get perfilPil2AvisosConfigDetalle;

  /// No description provided for @perfilPil2DronesDetalle.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} · Dron'**
  String perfilPil2DronesDetalle(String cantidad);

  /// No description provided for @bandejaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get bandejaTitulo;

  /// No description provided for @bandejaFiltroTodas.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get bandejaFiltroTodas;

  /// No description provided for @bandejaFiltroMensajes.
  ///
  /// In es, this message translates to:
  /// **'Mensajes'**
  String get bandejaFiltroMensajes;

  /// No description provided for @bandejaFiltroSistema.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get bandejaFiltroSistema;

  /// No description provided for @bandejaGrupoHoy.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get bandejaGrupoHoy;

  /// No description provided for @bandejaGrupoAyer.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get bandejaGrupoAyer;

  /// No description provided for @bandejaGrupoAntes.
  ///
  /// In es, this message translates to:
  /// **'Antes'**
  String get bandejaGrupoAntes;

  /// No description provided for @bandejaMarcarTodas.
  ///
  /// In es, this message translates to:
  /// **'Marcar todas como leídas'**
  String get bandejaMarcarTodas;

  /// No description provided for @bandejaNoLeida.
  ///
  /// In es, this message translates to:
  /// **'No leída'**
  String get bandejaNoLeida;

  /// No description provided for @bandejaOrigenSistema.
  ///
  /// In es, this message translates to:
  /// **'AgroYa'**
  String get bandejaOrigenSistema;

  /// No description provided for @bandejaVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aquí te avisamos lo importante'**
  String get bandejaVacioTitulo;

  /// No description provided for @bandejaVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ofertas nuevas, mensajes de la otra parte y cambios en tus servicios aparecerán en esta lista.'**
  String get bandejaVacioDetalle;

  /// No description provided for @bandejaVacioMensajesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay mensajes'**
  String get bandejaVacioMensajesTitulo;

  /// No description provided for @bandejaVacioMensajesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando alguien te escriba por un servicio, lo verás aquí.'**
  String get bandejaVacioMensajesDetalle;

  /// No description provided for @bandejaVacioSistemaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sin notificaciones del sistema'**
  String get bandejaVacioSistemaTitulo;

  /// No description provided for @bandejaVacioSistemaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Te avisamos aquí cuando cambie el estado de tus servicios o de tu cuenta.'**
  String get bandejaVacioSistemaDetalle;

  /// No description provided for @bandejaErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus notificaciones'**
  String get bandejaErrorTitulo;

  /// No description provided for @bandejaErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu conexión y vuelve a intentarlo.'**
  String get bandejaErrorDetalle;

  /// No description provided for @perfilR3MiCuenta.
  ///
  /// In es, this message translates to:
  /// **'Mi cuenta'**
  String get perfilR3MiCuenta;

  /// No description provided for @perfilR3Servicios.
  ///
  /// In es, this message translates to:
  /// **'servicios'**
  String get perfilR3Servicios;

  /// No description provided for @perfilR3Hectareas.
  ///
  /// In es, this message translates to:
  /// **'hectáreas'**
  String get perfilR3Hectareas;

  /// No description provided for @perfilR3Cancelacion.
  ///
  /// In es, this message translates to:
  /// **'cancelación'**
  String get perfilR3Cancelacion;

  /// No description provided for @perfilR3DocumentosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Selfie y cédula de identidad'**
  String get perfilR3DocumentosDetalle;

  /// Tooltip del menú ⋮ de la cabecera del perfil, con la configuración de la app.
  ///
  /// In es, this message translates to:
  /// **'Configuración de la app'**
  String get ajustesMenuTooltip;

  /// No description provided for @ajustesNotificaciones.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get ajustesNotificaciones;

  /// No description provided for @ajustesAcercaDe.
  ///
  /// In es, this message translates to:
  /// **'Acerca de AgroYa'**
  String get ajustesAcercaDe;

  /// No description provided for @ajustesNombreOperador.
  ///
  /// In es, this message translates to:
  /// **'AgroYa Operador'**
  String get ajustesNombreOperador;

  /// No description provided for @acercaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Acerca de AgroYa'**
  String get acercaTitulo;

  /// No description provided for @acercaDescripcionCliente.
  ///
  /// In es, this message translates to:
  /// **'AgroYa te conecta con operadores de drones verificados para fumigar tus campos. Publica lo que necesitas, recibe ofertas con precio por hectárea y elige la que más te convenga, todo desde tu teléfono. Agrocom es el titular.'**
  String get acercaDescripcionCliente;

  /// No description provided for @acercaDescripcionOperador.
  ///
  /// In es, this message translates to:
  /// **'AgroYa te conecta con productores que necesitan fumigar sus campos con drones. Encuentra solicitudes cerca de ti, ofrece tu precio por hectárea y consigue nuevos clientes sin salir a buscarlos. Agrocom es el titular.'**
  String get acercaDescripcionOperador;

  /// No description provided for @acercaVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} (build {build})'**
  String acercaVersion(String version, String build);

  /// No description provided for @acercaVersionSinBuild.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String acercaVersionSinBuild(String version);

  /// No description provided for @acercaVersionCargando.
  ///
  /// In es, this message translates to:
  /// **'Leyendo la versión de la app'**
  String get acercaVersionCargando;

  /// No description provided for @acercaVersionNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer la versión de la app.'**
  String get acercaVersionNoDisponible;

  /// No description provided for @acercaGrupoLegal.
  ///
  /// In es, this message translates to:
  /// **'Información legal'**
  String get acercaGrupoLegal;

  /// No description provided for @acercaCopyright.
  ///
  /// In es, this message translates to:
  /// **'© 2026 Agrocom'**
  String get acercaCopyright;

  /// No description provided for @acercaLegalCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando…'**
  String get acercaLegalCargando;

  /// No description provided for @acercaLegalSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para leer los documentos y vuelve a intentarlo.'**
  String get acercaLegalSinConexion;

  /// No description provided for @acercaLegalError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos mostrar los documentos legales. Vuelve a intentarlo en unos minutos.'**
  String get acercaLegalError;

  /// No description provided for @perfilGrupoActividad.
  ///
  /// In es, this message translates to:
  /// **'Actividad'**
  String get perfilGrupoActividad;

  /// No description provided for @perfilGrupoMiTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Mi trabajo'**
  String get perfilGrupoMiTrabajo;

  /// No description provided for @perfilTelefono.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get perfilTelefono;

  /// No description provided for @perfilTelefonoReintentar.
  ///
  /// In es, this message translates to:
  /// **'{motivo} Toca para reintentar.'**
  String perfilTelefonoReintentar(String motivo);

  /// Fila «Teléfono» de Mi cuenta: el celular de contacto, de solo lectura.
  ///
  /// In es, this message translates to:
  /// **'{telefono} · Se cambia en Mis datos'**
  String perfilTelefonoContacto(String telefono);

  /// No description provided for @perfilVerificacionDocumentos.
  ///
  /// In es, this message translates to:
  /// **'Verificación y documentos'**
  String get perfilVerificacionDocumentos;

  /// No description provided for @perfilActividadDetalle.
  ///
  /// In es, this message translates to:
  /// **'Lo que trabajaste cada mes'**
  String get perfilActividadDetalle;

  /// No description provided for @perfilAvisosSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones de solicitudes'**
  String get perfilAvisosSolicitudes;

  /// No description provided for @perfilEstadoAprobado.
  ///
  /// In es, this message translates to:
  /// **'Aprobado'**
  String get perfilEstadoAprobado;

  /// No description provided for @perfilEstadoEnRevision.
  ///
  /// In es, this message translates to:
  /// **'En revisión'**
  String get perfilEstadoEnRevision;

  /// No description provided for @perfilEstadoRechazado.
  ///
  /// In es, this message translates to:
  /// **'Rechazado'**
  String get perfilEstadoRechazado;

  /// No description provided for @perfilEstadoSuspendido.
  ///
  /// In es, this message translates to:
  /// **'Suspendido'**
  String get perfilEstadoSuspendido;

  /// No description provided for @listaOfertasContador.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 oferta} other{{cantidad} ofertas}}'**
  String listaOfertasContador(int cantidad);

  /// No description provided for @listaDeHectareas.
  ///
  /// In es, this message translates to:
  /// **'de {total} ha'**
  String listaDeHectareas(String total);

  /// No description provided for @listaTotalSemantica.
  ///
  /// In es, this message translates to:
  /// **'Total: {monto}'**
  String listaTotalSemantica(String monto);

  /// No description provided for @serviciosFiltroTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get serviciosFiltroTodos;

  /// No description provided for @serviciosFiltroEnCurso.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get serviciosFiltroEnCurso;

  /// No description provided for @serviciosFiltroTerminados.
  ///
  /// In es, this message translates to:
  /// **'Terminados'**
  String get serviciosFiltroTerminados;

  /// No description provided for @serviciosFiltroVacioEnCurso.
  ///
  /// In es, this message translates to:
  /// **'No tienes servicios en curso'**
  String get serviciosFiltroVacioEnCurso;

  /// No description provided for @serviciosFiltroVacioEnCursoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando el cliente te elija, el trabajo aparece aquí con sus datos.'**
  String get serviciosFiltroVacioEnCursoDetalle;

  /// No description provided for @serviciosFiltroVacioTerminados.
  ///
  /// In es, this message translates to:
  /// **'Todavía no terminaste servicios'**
  String get serviciosFiltroVacioTerminados;

  /// No description provided for @serviciosFiltroVacioTerminadosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando un trabajo termina o se rescinde, queda aquí.'**
  String get serviciosFiltroVacioTerminadosDetalle;

  /// No description provided for @seguimientoContratoEnEjecucion.
  ///
  /// In es, this message translates to:
  /// **'Trabajo en marcha'**
  String get seguimientoContratoEnEjecucion;

  /// No description provided for @seguimientoContratoRescindido.
  ///
  /// In es, this message translates to:
  /// **'Trabajo rescindido'**
  String get seguimientoContratoRescindido;

  /// No description provided for @seguimientoPeriodoAcordado.
  ///
  /// In es, this message translates to:
  /// **'Del {desde} al {hasta}'**
  String seguimientoPeriodoAcordado(String desde, String hasta);

  /// No description provided for @seguimientoPrecioAcordadoEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Precio acordado'**
  String get seguimientoPrecioAcordadoEtiqueta;

  /// No description provided for @seguimientoPrecioAcordadoHa.
  ///
  /// In es, this message translates to:
  /// **'{precio} / ha'**
  String seguimientoPrecioAcordadoHa(String precio);

  /// No description provided for @seguimientoMontoAcordado.
  ///
  /// In es, this message translates to:
  /// **'Monto acordado'**
  String get seguimientoMontoAcordado;

  /// No description provided for @seguimientoMontoAcordadoApoyo.
  ///
  /// In es, this message translates to:
  /// **'{hectareas} × {precio} por hectárea. Lo pagas al operador fuera de la app.'**
  String seguimientoMontoAcordadoApoyo(String hectareas, String precio);

  /// No description provided for @seguimientoHectareasSolicitadas.
  ///
  /// In es, this message translates to:
  /// **'Hectáreas'**
  String get seguimientoHectareasSolicitadas;

  /// No description provided for @seguimientoFechas.
  ///
  /// In es, this message translates to:
  /// **'Fechas'**
  String get seguimientoFechas;

  /// No description provided for @seguimientoDron.
  ///
  /// In es, this message translates to:
  /// **'Dron'**
  String get seguimientoDron;

  /// No description provided for @seguimientoContacto.
  ///
  /// In es, this message translates to:
  /// **'Contacto'**
  String get seguimientoContacto;

  /// No description provided for @seguimientoAccionRescindir.
  ///
  /// In es, this message translates to:
  /// **'Rescindir trabajo'**
  String get seguimientoAccionRescindir;

  /// No description provided for @seguimientoRescindirTitulo.
  ///
  /// In es, this message translates to:
  /// **'Rescindir trabajo'**
  String get seguimientoRescindirTitulo;

  /// No description provided for @seguimientoRescindirAviso.
  ///
  /// In es, this message translates to:
  /// **'Rescindir baja tu calificación. El operador podrá calificarte.'**
  String get seguimientoRescindirAviso;

  /// No description provided for @seguimientoRescindirMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get seguimientoRescindirMotivo;

  /// No description provided for @seguimientoRescindirMotivoCorto.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos 10 caracteres.'**
  String get seguimientoRescindirMotivoCorto;

  /// No description provided for @seguimientoRescindirConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Rescindir'**
  String get seguimientoRescindirConfirmar;

  /// No description provided for @seguimientoRescindidoPorTi.
  ///
  /// In es, this message translates to:
  /// **'Rescindiste este trabajo: {motivo}'**
  String seguimientoRescindidoPorTi(String motivo);

  /// No description provided for @seguimientoRescindidoPorOperador.
  ///
  /// In es, this message translates to:
  /// **'El operador rescindió este trabajo.'**
  String get seguimientoRescindidoPorOperador;

  /// No description provided for @trabajoRescindidoPorCliente.
  ///
  /// In es, this message translates to:
  /// **'El cliente rescindió este trabajo.'**
  String get trabajoRescindidoPorCliente;

  /// No description provided for @trabajoTerminarAccion.
  ///
  /// In es, this message translates to:
  /// **'Trabajo terminado'**
  String get trabajoTerminarAccion;

  /// No description provided for @trabajoTerminarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Terminaste el trabajo?'**
  String get trabajoTerminarTitulo;

  /// No description provided for @trabajoTerminarCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Se cierra el chat con el cliente (los dos podrán leerlo, pero no escribir) y se abre la calificación. No se puede deshacer.'**
  String get trabajoTerminarCuerpo;

  /// No description provided for @trabajoTerminarSi.
  ///
  /// In es, this message translates to:
  /// **'Sí, terminé'**
  String get trabajoTerminarSi;

  /// No description provided for @trabajoLoMarcaElOperador.
  ///
  /// In es, this message translates to:
  /// **'El operador marcará «Trabajo terminado» cuando acabe. Si ya terminó y no lo marca, usa «Reportar un problema» y el equipo de AgroYa lo cerrará.'**
  String get trabajoLoMarcaElOperador;

  /// No description provided for @trabajoMensajes.
  ///
  /// In es, this message translates to:
  /// **'Mensajes'**
  String get trabajoMensajes;

  /// No description provided for @trabajoVerMensajes.
  ///
  /// In es, this message translates to:
  /// **'Ver mensajes'**
  String get trabajoVerMensajes;

  /// No description provided for @trabajoLlamar.
  ///
  /// In es, this message translates to:
  /// **'Llamar'**
  String get trabajoLlamar;

  /// No description provided for @trabajoLlamarFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir el teléfono. Marca {telefono}.'**
  String trabajoLlamarFallo(String telefono);

  /// No description provided for @avancesTitulo.
  ///
  /// In es, this message translates to:
  /// **'Fotos del avance'**
  String get avancesTitulo;

  /// No description provided for @avancesConteo.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} de {maximo}'**
  String avancesConteo(int cantidad, int maximo);

  /// No description provided for @avancesVacioCliente.
  ///
  /// In es, this message translates to:
  /// **'El operador subirá aquí fotos mientras trabaja.'**
  String get avancesVacioCliente;

  /// No description provided for @avancesVacioOperador.
  ///
  /// In es, this message translates to:
  /// **'Sube fotos para que el cliente vea cómo va el trabajo.'**
  String get avancesVacioOperador;

  /// No description provided for @avancesRecordatorio.
  ///
  /// In es, this message translates to:
  /// **'Evita que se vean personas o viviendas.'**
  String get avancesRecordatorio;

  /// No description provided for @avancesAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar foto'**
  String get avancesAgregar;

  /// No description provided for @avancesMaximo.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al máximo de {maximo} fotos. Quita una para subir otra.'**
  String avancesMaximo(int maximo);

  /// No description provided for @avancesErrorCargar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las fotos del avance.'**
  String get avancesErrorCargar;

  /// No description provided for @avancesVerTodas.
  ///
  /// In es, this message translates to:
  /// **'Ver las {cantidad} fotos'**
  String avancesVerTodas(int cantidad);

  /// No description provided for @avancesVerMenos.
  ///
  /// In es, this message translates to:
  /// **'Ver menos'**
  String get avancesVerMenos;

  /// No description provided for @avancesFecha.
  ///
  /// In es, this message translates to:
  /// **'{dia}, {hora}'**
  String avancesFecha(String dia, String hora);

  /// No description provided for @avancesFotoSemantica.
  ///
  /// In es, this message translates to:
  /// **'Foto del avance del {fecha}'**
  String avancesFotoSemantica(String fecha);

  /// No description provided for @avancesQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get avancesQuitar;

  /// No description provided for @avancesQuitarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar esta foto?'**
  String get avancesQuitarTitulo;

  /// No description provided for @avancesQuitarDetalle.
  ///
  /// In es, this message translates to:
  /// **'El cliente dejará de verla.'**
  String get avancesQuitarDetalle;

  /// No description provided for @avancesQuitando.
  ///
  /// In es, this message translates to:
  /// **'Quitando la foto…'**
  String get avancesQuitando;

  /// No description provided for @avancesErrorQuitar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos quitar la foto. Vuelve a intentarlo.'**
  String get avancesErrorQuitar;

  /// No description provided for @avancesNuevaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Nueva foto del avance'**
  String get avancesNuevaTitulo;

  /// No description provided for @avancesVistaPrevia.
  ///
  /// In es, this message translates to:
  /// **'Vista previa de la foto'**
  String get avancesVistaPrevia;

  /// No description provided for @avancesComentario.
  ///
  /// In es, this message translates to:
  /// **'Comentario (opcional)'**
  String get avancesComentario;

  /// No description provided for @avancesSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir foto'**
  String get avancesSubir;

  /// No description provided for @avancesReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get avancesReintentar;

  /// No description provided for @avancesSubiendo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo la foto…'**
  String get avancesSubiendo;

  /// No description provided for @avancesCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get avancesCambiar;

  /// No description provided for @avancesErrorSubir.
  ///
  /// In es, this message translates to:
  /// **'No pudimos subir la foto. Sigue aquí: vuelve a intentarlo.'**
  String get avancesErrorSubir;

  /// No description provided for @avancesSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. La foto sigue aquí: súbela cuando vuelva la señal.'**
  String get avancesSinConexion;

  /// No description provided for @avancesSalirTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Salir sin subir la foto?'**
  String get avancesSalirTitulo;

  /// No description provided for @avancesSalirDetalle.
  ///
  /// In es, this message translates to:
  /// **'Si sales, se pierde esta foto y su comentario.'**
  String get avancesSalirDetalle;

  /// No description provided for @avancesSalirSi.
  ///
  /// In es, this message translates to:
  /// **'Salir sin subir'**
  String get avancesSalirSi;

  /// No description provided for @avancesSalirNo.
  ///
  /// In es, this message translates to:
  /// **'Seguir aquí'**
  String get avancesSalirNo;

  /// No description provided for @seguimientoAccionSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se registró el cambio; vuelve a intentarlo cuando tengas red.'**
  String get seguimientoAccionSinConexion;

  /// No description provided for @seguimientoAccionNoPermitida.
  ///
  /// In es, this message translates to:
  /// **'Este trabajo ya no admite esta acción. Mira su estado actualizado.'**
  String get seguimientoAccionNoPermitida;

  /// No description provided for @seguimientoAccionFallo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la acción. Vuelve a intentarlo en un momento.'**
  String get seguimientoAccionFallo;

  /// No description provided for @galeriaContador.
  ///
  /// In es, this message translates to:
  /// **'{actual} de {total}'**
  String galeriaContador(int actual, int total);

  /// No description provided for @galeriaVerMas.
  ///
  /// In es, this message translates to:
  /// **'Ver {cantidad} fotos más'**
  String galeriaVerMas(int cantidad);

  /// No description provided for @galeriaCerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar las fotos'**
  String get galeriaCerrar;

  /// No description provided for @galeriaFotoNumero.
  ///
  /// In es, this message translates to:
  /// **'Foto {numero} de {total}'**
  String galeriaFotoNumero(int numero, int total);

  /// No description provided for @galeriaFotosPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Fotos de la propiedad'**
  String get galeriaFotosPropiedad;

  /// No description provided for @galeriaFotosDron.
  ///
  /// In es, this message translates to:
  /// **'Fotos del dron'**
  String get galeriaFotosDron;

  /// No description provided for @galeriaTiraSemantica.
  ///
  /// In es, this message translates to:
  /// **'Fotos, {total}. Desliza para ver más'**
  String galeriaTiraSemantica(int total);

  /// No description provided for @galeriaVerTodas.
  ///
  /// In es, this message translates to:
  /// **'Ver las {total} fotos'**
  String galeriaVerTodas(int total);

  /// No description provided for @galeriaTotalFotos.
  ///
  /// In es, this message translates to:
  /// **'{total} fotos'**
  String galeriaTotalFotos(int total);

  /// No description provided for @galeriaSinFotos.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay fotos para mostrar.'**
  String get galeriaSinFotos;

  /// No description provided for @galeriaCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando las fotos'**
  String get galeriaCargando;

  /// No description provided for @galeriaError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las fotos. Vuelve a intentarlo.'**
  String get galeriaError;

  /// No description provided for @galeriaSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para ver las fotos.'**
  String get galeriaSinRed;

  /// No description provided for @galeriaReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get galeriaReintentar;

  /// No description provided for @propiedadDetalleSinFotos.
  ///
  /// In es, this message translates to:
  /// **'Esta propiedad todavía no tiene fotos. Los operadores las ven antes de ofertar.'**
  String get propiedadDetalleSinFotos;

  /// No description provided for @propiedadDetalleEditar.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get propiedadDetalleEditar;

  /// No description provided for @propiedadDetallePublicar.
  ///
  /// In es, this message translates to:
  /// **'Publicar solicitud aquí'**
  String get propiedadDetallePublicar;

  /// No description provided for @propiedadDetalleDatos.
  ///
  /// In es, this message translates to:
  /// **'Datos de la propiedad'**
  String get propiedadDetalleDatos;

  /// No description provided for @propiedadDetalleUbicacion.
  ///
  /// In es, this message translates to:
  /// **'Ubicación'**
  String get propiedadDetalleUbicacion;

  /// No description provided for @propiedadDetalleSinDato.
  ///
  /// In es, this message translates to:
  /// **'Sin dato'**
  String get propiedadDetalleSinDato;

  /// No description provided for @propiedadDetalleMapa.
  ///
  /// In es, this message translates to:
  /// **'Mapa con la ubicación de la propiedad'**
  String get propiedadDetalleMapa;

  /// No description provided for @propiedadDetalleQueNoCargo.
  ///
  /// In es, this message translates to:
  /// **'esta propiedad'**
  String get propiedadDetalleQueNoCargo;

  /// No description provided for @propiedadDetalleActualizada.
  ///
  /// In es, this message translates to:
  /// **'Guardamos los cambios de «{nombre}».'**
  String propiedadDetalleActualizada(String nombre);

  /// No description provided for @nuevaPropiedadEditarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Editar propiedad'**
  String get nuevaPropiedadEditarTitulo;

  /// No description provided for @nuevaPropiedadGuardarCambios.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get nuevaPropiedadGuardarCambios;

  /// No description provided for @nuevaPropiedadSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get nuevaPropiedadSiguiente;

  /// No description provided for @paginaFalloSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu señal y vuelve a intentarlo.'**
  String get paginaFalloSinConexion;

  /// No description provided for @paginaFalloAvisos.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar más notificaciones. Vuelve a intentarlo.'**
  String get paginaFalloAvisos;

  /// No description provided for @paginaFalloOfertas.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar más ofertas. Vuelve a intentarlo.'**
  String get paginaFalloOfertas;

  /// No description provided for @paginaFalloSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar más solicitudes. Vuelve a intentarlo.'**
  String get paginaFalloSolicitudes;

  /// No description provided for @chatFalloMensajesAnteriores.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar los mensajes anteriores.'**
  String get chatFalloMensajesAnteriores;

  /// No description provided for @envioIngresando.
  ///
  /// In es, this message translates to:
  /// **'Ingresando…'**
  String get envioIngresando;

  /// No description provided for @envioCreandoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Creando tu cuenta…'**
  String get envioCreandoCuenta;

  /// No description provided for @envioCalificando.
  ///
  /// In es, this message translates to:
  /// **'Enviando calificación…'**
  String get envioCalificando;

  /// No description provided for @envioGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get envioGuardando;

  /// No description provided for @envioReportando.
  ///
  /// In es, this message translates to:
  /// **'Enviando reporte…'**
  String get envioReportando;

  /// No description provided for @envioConfirmando.
  ///
  /// In es, this message translates to:
  /// **'Confirmando…'**
  String get envioConfirmando;

  /// No description provided for @envioPublicando.
  ///
  /// In es, this message translates to:
  /// **'Publicando…'**
  String get envioPublicando;

  /// No description provided for @envioReabriendo.
  ///
  /// In es, this message translates to:
  /// **'Reabriendo…'**
  String get envioReabriendo;

  /// No description provided for @envioSincronizando.
  ///
  /// In es, this message translates to:
  /// **'Sincronizando…'**
  String get envioSincronizando;

  /// No description provided for @envioAceptando.
  ///
  /// In es, this message translates to:
  /// **'Aceptando…'**
  String get envioAceptando;

  /// No description provided for @envioQuitando.
  ///
  /// In es, this message translates to:
  /// **'Quitando contacto…'**
  String get envioQuitando;

  /// No description provided for @envioContraofertando.
  ///
  /// In es, this message translates to:
  /// **'Enviando…'**
  String get envioContraofertando;

  /// No description provided for @envioRechazando.
  ///
  /// In es, this message translates to:
  /// **'Rechazando…'**
  String get envioRechazando;

  /// No description provided for @envioEnviandoMensaje.
  ///
  /// In es, this message translates to:
  /// **'Enviando mensaje…'**
  String get envioEnviandoMensaje;

  /// No description provided for @envioReenviando.
  ///
  /// In es, this message translates to:
  /// **'Reenviando…'**
  String get envioReenviando;

  /// No description provided for @envioEliminando.
  ///
  /// In es, this message translates to:
  /// **'Eliminando tu cuenta…'**
  String get envioEliminando;

  /// No description provided for @envioPublicandoSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Publicando tu solicitud…'**
  String get envioPublicandoSolicitud;

  /// No description provided for @envioSubiendoFotos.
  ///
  /// In es, this message translates to:
  /// **'Subiendo fotos…'**
  String get envioSubiendoFotos;

  /// No description provided for @envioSubiendoDocumento.
  ///
  /// In es, this message translates to:
  /// **'Subiendo documento…'**
  String get envioSubiendoDocumento;

  /// No description provided for @proveedorDronAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar dron'**
  String get proveedorDronAgregar;

  /// No description provided for @proveedorDronEditar.
  ///
  /// In es, this message translates to:
  /// **'Editar dron'**
  String get proveedorDronEditar;

  /// No description provided for @proveedorDronCorregir.
  ///
  /// In es, this message translates to:
  /// **'Corregir dron'**
  String get proveedorDronCorregir;

  /// No description provided for @proveedorDronDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Datos del dron'**
  String get proveedorDronDatosTitulo;

  /// No description provided for @proveedorDronFotosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Fotos del dron'**
  String get proveedorDronFotosTitulo;

  /// No description provided for @proveedorDronFotosAyuda.
  ///
  /// In es, this message translates to:
  /// **'Sube las fotos que quieras de tu dron. No son obligatorias para trabajar, pero ayudan a que te elijan.'**
  String get proveedorDronFotosAyuda;

  /// No description provided for @proveedorDronFotosTrasRegistrar.
  ///
  /// In es, this message translates to:
  /// **'Primero registra tu dron. Después podrás subir sus fotos.'**
  String get proveedorDronFotosTrasRegistrar;

  /// No description provided for @proveedorDronVerFotos.
  ///
  /// In es, this message translates to:
  /// **'Fotos del dron'**
  String get proveedorDronVerFotos;

  /// No description provided for @proveedorDronFotoInstrucciones.
  ///
  /// In es, this message translates to:
  /// **'Una foto de tu dron con buena luz, donde se vea completo.'**
  String get proveedorDronFotoInstrucciones;

  /// No description provided for @proveedorDronFotoCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar la foto'**
  String get proveedorDronFotoCambiar;

  /// No description provided for @proveedorDronFotoTomar.
  ///
  /// In es, this message translates to:
  /// **'Agregar la foto'**
  String get proveedorDronFotoTomar;

  /// No description provided for @proveedorDronFotoQuitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar la foto'**
  String get proveedorDronFotoQuitar;

  /// No description provided for @proveedorDronFotoQuitarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar esta foto?'**
  String get proveedorDronFotoQuitarTitulo;

  /// No description provided for @proveedorDronFotoQuitarDetalle.
  ///
  /// In es, this message translates to:
  /// **'Se borra de tu dron. Puedes subir otra cuando quieras.'**
  String get proveedorDronFotoQuitarDetalle;

  /// No description provided for @proveedorDronFotoQuitarCancelar.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get proveedorDronFotoQuitarCancelar;

  /// No description provided for @proveedorDronFotoQuitando.
  ///
  /// In es, this message translates to:
  /// **'Quitando la foto…'**
  String get proveedorDronFotoQuitando;

  /// No description provided for @proveedorDronFotoAprobadaNota.
  ///
  /// In es, this message translates to:
  /// **'Esta foto está aprobada y ya no se cambia. Puedes agregar otras.'**
  String get proveedorDronFotoAprobadaNota;

  /// No description provided for @proveedorDronFotoErrorSubir.
  ///
  /// In es, this message translates to:
  /// **'No pudimos subir la foto. Vuelve a intentarlo.'**
  String get proveedorDronFotoErrorSubir;

  /// No description provided for @proveedorDronFotoErrorQuitar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos quitar la foto. Vuelve a intentarlo.'**
  String get proveedorDronFotoErrorQuitar;

  /// No description provided for @proveedorDronFotosErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las fotos de tu dron'**
  String get proveedorDronFotosErrorCarga;

  /// No description provided for @proveedorDronFotosSoloTitular.
  ///
  /// In es, this message translates to:
  /// **'Solo el titular de la cuenta puede ver y subir las fotos de este dron. Pídele que las suba desde su app.'**
  String get proveedorDronFotosSoloTitular;

  /// No description provided for @proveedorDronFotoNumero.
  ///
  /// In es, this message translates to:
  /// **'Foto {numero}'**
  String proveedorDronFotoNumero(int numero);

  /// No description provided for @proveedorDronAgregarFoto.
  ///
  /// In es, this message translates to:
  /// **'Agregar una foto'**
  String get proveedorDronAgregarFoto;

  /// No description provided for @proveedorDronAgregarOtraFoto.
  ///
  /// In es, this message translates to:
  /// **'Agregar otra foto'**
  String get proveedorDronAgregarOtraFoto;

  /// No description provided for @proveedorDronRegistrar.
  ///
  /// In es, this message translates to:
  /// **'Registrar dron'**
  String get proveedorDronRegistrar;

  /// No description provided for @proveedorDronGuardarCambios.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get proveedorDronGuardarCambios;

  /// No description provided for @proveedorDronCorregirReenviar.
  ///
  /// In es, this message translates to:
  /// **'Corregir y reenviar'**
  String get proveedorDronCorregirReenviar;

  /// No description provided for @proveedorDronEnviandoRegistro.
  ///
  /// In es, this message translates to:
  /// **'Enviando tu dron…'**
  String get proveedorDronEnviandoRegistro;

  /// No description provided for @proveedorDronGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando tu dron…'**
  String get proveedorDronGuardando;

  /// No description provided for @proveedorDronNoPudimosGuardar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar tu dron. Vuelve a intentarlo.'**
  String get proveedorDronNoPudimosGuardar;

  /// No description provided for @proveedorDronRegistradoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Dron en revisión'**
  String get proveedorDronRegistradoTitulo;

  /// No description provided for @proveedorDronRegistradoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Un administrador lo revisa. Mientras tanto, puedes subir sus fotos.'**
  String get proveedorDronRegistradoDetalle;

  /// No description provided for @proveedorDronGuardadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Cambios guardados'**
  String get proveedorDronGuardadoTitulo;

  /// No description provided for @proveedorDronGuardadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tu dron sigue en revisión.'**
  String get proveedorDronGuardadoDetalle;

  /// No description provided for @proveedorDronReenviadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Dron reenviado a revisión'**
  String get proveedorDronReenviadoTitulo;

  /// No description provided for @proveedorDronReenviadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Un administrador volverá a revisar tu dron con lo que corregiste.'**
  String get proveedorDronReenviadoDetalle;

  /// No description provided for @proveedorDronListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get proveedorDronListo;

  /// No description provided for @proveedorDronMotivoRechazo.
  ///
  /// In es, this message translates to:
  /// **'Motivo del rechazo: {motivo}'**
  String proveedorDronMotivoRechazo(String motivo);

  /// No description provided for @proveedorDronMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {motivo}'**
  String proveedorDronMotivo(String motivo);

  /// No description provided for @proveedorDronFotoRechazada.
  ///
  /// In es, this message translates to:
  /// **'Foto rechazada: {motivo}'**
  String proveedorDronFotoRechazada(String motivo);

  /// No description provided for @proveedorDronAgregaTuPrimero.
  ///
  /// In es, this message translates to:
  /// **'Agrega tu primer dron con el botón «+». Un administrador lo revisa y, al aprobarlo, podrás recibir ofertas.'**
  String get proveedorDronAgregaTuPrimero;

  /// No description provided for @proveedorDronAgregarPrimero.
  ///
  /// In es, this message translates to:
  /// **'Agregar mi dron'**
  String get proveedorDronAgregarPrimero;

  /// No description provided for @proveedorDronFotoDeServidor.
  ///
  /// In es, this message translates to:
  /// **'Foto {numero} del dron, {estado}'**
  String proveedorDronFotoDeServidor(int numero, String estado);

  /// No description provided for @soporteTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ayuda y soporte'**
  String get soporteTitulo;

  /// No description provided for @soporteGrupoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Ayuda'**
  String get soporteGrupoAyuda;

  /// No description provided for @soporteFilaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Escríbenos o revisa tus tickets'**
  String get soporteFilaDetalle;

  /// No description provided for @soporteIntro.
  ///
  /// In es, this message translates to:
  /// **'¿Necesitas ayuda? Cuéntanos qué pasa y te respondemos desde esta misma app.'**
  String get soporteIntro;

  /// No description provided for @soporteEscribir.
  ///
  /// In es, this message translates to:
  /// **'Escribir a soporte'**
  String get soporteEscribir;

  /// No description provided for @soporteMisTickets.
  ///
  /// In es, this message translates to:
  /// **'Mis tickets'**
  String get soporteMisTickets;

  /// No description provided for @soporteMisTicketsDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tus consultas y las respuestas de soporte'**
  String get soporteMisTicketsDetalle;

  /// No description provided for @soporteOtrosCanales.
  ///
  /// In es, this message translates to:
  /// **'Otros canales'**
  String get soporteOtrosCanales;

  /// No description provided for @soporteCanalCorreo.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get soporteCanalCorreo;

  /// No description provided for @soporteCanalTelefono.
  ///
  /// In es, this message translates to:
  /// **'Teléfono'**
  String get soporteCanalTelefono;

  /// No description provided for @soporteCopiado.
  ///
  /// In es, this message translates to:
  /// **'Copiado: {valor}'**
  String soporteCopiado(String valor);

  /// No description provided for @soporteSitioWeb.
  ///
  /// In es, this message translates to:
  /// **'Página de soporte'**
  String get soporteSitioWeb;

  /// No description provided for @soporteSitioWebDetalle.
  ///
  /// In es, this message translates to:
  /// **'Preguntas frecuentes y más ayuda en la web'**
  String get soporteSitioWebDetalle;

  /// No description provided for @soporteSitioNoAbre.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la página. Copiamos la dirección para que la abras tú.'**
  String get soporteSitioNoAbre;

  /// No description provided for @soporteSinCanales.
  ///
  /// In es, this message translates to:
  /// **'Por ahora, la forma de contactarnos es escribir a soporte desde la app.'**
  String get soporteSinCanales;

  /// No description provided for @soporteCanalesSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: no pudimos leer los canales de contacto.'**
  String get soporteCanalesSinRed;

  /// No description provided for @soporteCanalesError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos leer los canales de contacto.'**
  String get soporteCanalesError;

  /// No description provided for @soporteReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get soporteReintentar;

  /// No description provided for @soporteNuncaPedimos.
  ///
  /// In es, this message translates to:
  /// **'Soporte nunca te pedirá tu contraseña ni códigos de verificación.'**
  String get soporteNuncaPedimos;

  /// No description provided for @soporteNuevoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Escribir a soporte'**
  String get soporteNuevoTitulo;

  /// No description provided for @soporteCategoria.
  ///
  /// In es, this message translates to:
  /// **'¿De qué se trata?'**
  String get soporteCategoria;

  /// No description provided for @soporteCatReclamo.
  ///
  /// In es, this message translates to:
  /// **'Reclamo'**
  String get soporteCatReclamo;

  /// No description provided for @soporteCatQueja.
  ///
  /// In es, this message translates to:
  /// **'Queja'**
  String get soporteCatQueja;

  /// No description provided for @soporteCatSugerencia.
  ///
  /// In es, this message translates to:
  /// **'Sugerencia'**
  String get soporteCatSugerencia;

  /// No description provided for @soporteCatConsulta.
  ///
  /// In es, this message translates to:
  /// **'Consulta'**
  String get soporteCatConsulta;

  /// No description provided for @soporteCatProblemaTecnico.
  ///
  /// In es, this message translates to:
  /// **'Problema técnico'**
  String get soporteCatProblemaTecnico;

  /// No description provided for @soporteNotaReclamo.
  ///
  /// In es, this message translates to:
  /// **'¿Tu problema es sobre un trabajo? Usa «Reportar un problema» en el detalle del trabajo.'**
  String get soporteNotaReclamo;

  /// No description provided for @soporteCategoriaFalta.
  ///
  /// In es, this message translates to:
  /// **'Elige de qué se trata.'**
  String get soporteCategoriaFalta;

  /// No description provided for @soporteAsunto.
  ///
  /// In es, this message translates to:
  /// **'Asunto'**
  String get soporteAsunto;

  /// No description provided for @soporteAsuntoAyuda.
  ///
  /// In es, this message translates to:
  /// **'En pocas palabras, hasta 120 caracteres'**
  String get soporteAsuntoAyuda;

  /// No description provided for @soporteAsuntoVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribe el asunto.'**
  String get soporteAsuntoVacio;

  /// No description provided for @soporteAsuntoLargo.
  ///
  /// In es, this message translates to:
  /// **'El asunto admite hasta 120 caracteres.'**
  String get soporteAsuntoLargo;

  /// No description provided for @soporteDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos qué pasó'**
  String get soporteDetalle;

  /// No description provided for @soporteDetalleAyuda.
  ///
  /// In es, this message translates to:
  /// **'Entre 10 y 2000 caracteres'**
  String get soporteDetalleAyuda;

  /// No description provided for @soporteDetalleCorto.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos un poco más: mínimo 10 caracteres.'**
  String get soporteDetalleCorto;

  /// No description provided for @soporteDetalleLargo.
  ///
  /// In es, this message translates to:
  /// **'El detalle admite hasta 2000 caracteres.'**
  String get soporteDetalleLargo;

  /// No description provided for @soporteCapturas.
  ///
  /// In es, this message translates to:
  /// **'Capturas (opcional)'**
  String get soporteCapturas;

  /// No description provided for @soporteCapturasAyuda.
  ///
  /// In es, this message translates to:
  /// **'Hasta {maximo} imágenes. Sirven para mostrarnos lo que ves.'**
  String soporteCapturasAyuda(int maximo);

  /// No description provided for @soporteAgregarCaptura.
  ///
  /// In es, this message translates to:
  /// **'Agregar captura'**
  String get soporteAgregarCaptura;

  /// No description provided for @soporteCapturaCamara.
  ///
  /// In es, this message translates to:
  /// **'Tomar una foto'**
  String get soporteCapturaCamara;

  /// No description provided for @soporteCapturaGaleria.
  ///
  /// In es, this message translates to:
  /// **'Elegir de la galería'**
  String get soporteCapturaGaleria;

  /// No description provided for @soporteCapturaNumero.
  ///
  /// In es, this message translates to:
  /// **'Captura {numero}'**
  String soporteCapturaNumero(int numero);

  /// No description provided for @soporteQuitarCaptura.
  ///
  /// In es, this message translates to:
  /// **'Quitar la captura {numero}'**
  String soporteQuitarCaptura(int numero);

  /// No description provided for @soporteFalloMuyPesada.
  ///
  /// In es, this message translates to:
  /// **'La imagen es muy pesada, incluso comprimida. Prueba con otra.'**
  String get soporteFalloMuyPesada;

  /// No description provided for @soporteFalloSinPermiso.
  ///
  /// In es, this message translates to:
  /// **'AgroYa no puede usar la cámara. Actívala en los ajustes del teléfono o elige una imagen de la galería.'**
  String get soporteFalloSinPermiso;

  /// No description provided for @soporteFalloSinCamara.
  ///
  /// In es, this message translates to:
  /// **'Este teléfono no tiene cámara. Elige una imagen de la galería.'**
  String get soporteFalloSinCamara;

  /// No description provided for @soporteFalloLlenas.
  ///
  /// In es, this message translates to:
  /// **'Ya agregaste el máximo de {maximo} capturas.'**
  String soporteFalloLlenas(int maximo);

  /// No description provided for @soporteFalloOtro.
  ///
  /// In es, this message translates to:
  /// **'No pudimos agregar la imagen. Prueba con otra.'**
  String get soporteFalloOtro;

  /// No description provided for @soporteEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar a soporte'**
  String get soporteEnviar;

  /// No description provided for @soporteErrorSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate y vuelve a enviarlo: no guardamos nada hasta entonces.'**
  String get soporteErrorSinRed;

  /// No description provided for @soporteErrorGeneral.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la acción. Vuelve a intentarlo en un momento.'**
  String get soporteErrorGeneral;

  /// No description provided for @soporteErrorLimite.
  ///
  /// In es, this message translates to:
  /// **'Tienes muchos tickets sin cerrar o enviaste varios seguidos. Cierra alguno o espera un rato.'**
  String get soporteErrorLimite;

  /// No description provided for @soporteEnviadoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mensaje enviado'**
  String get soporteEnviadoTitulo;

  /// No description provided for @soporteEnviadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Soporte lo revisará. Cuando responda, te avisaremos en la campana y verás la respuesta en tu ticket.'**
  String get soporteEnviadoDetalle;

  /// No description provided for @soporteVerTicket.
  ///
  /// In es, this message translates to:
  /// **'Ver mi ticket'**
  String get soporteVerTicket;

  /// No description provided for @soporteListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get soporteListo;

  /// No description provided for @soporteListaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis tickets'**
  String get soporteListaTitulo;

  /// No description provided for @soporteFiltroTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get soporteFiltroTodos;

  /// No description provided for @soporteEstadoAbierto.
  ///
  /// In es, this message translates to:
  /// **'Abierto'**
  String get soporteEstadoAbierto;

  /// No description provided for @soporteEstadoEnAtencion.
  ///
  /// In es, this message translates to:
  /// **'En atención'**
  String get soporteEstadoEnAtencion;

  /// No description provided for @soporteEstadoRespondido.
  ///
  /// In es, this message translates to:
  /// **'Respondido'**
  String get soporteEstadoRespondido;

  /// No description provided for @soporteEstadoCerrado.
  ///
  /// In es, this message translates to:
  /// **'Cerrado'**
  String get soporteEstadoCerrado;

  /// No description provided for @soporteListaVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Aún no escribiste a soporte'**
  String get soporteListaVacioTitulo;

  /// No description provided for @soporteListaVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando lo hagas, tu ticket y su respuesta aparecerán aquí.'**
  String get soporteListaVacioDetalle;

  /// No description provided for @soporteListaVacioFiltroTitulo.
  ///
  /// In es, this message translates to:
  /// **'No hay tickets con este estado'**
  String get soporteListaVacioFiltroTitulo;

  /// No description provided for @soporteListaVacioFiltroDetalle.
  ///
  /// In es, this message translates to:
  /// **'Prueba con otro estado o mira todos.'**
  String get soporteListaVacioFiltroDetalle;

  /// No description provided for @soporteListaError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus tickets. Vuelve a intentarlo.'**
  String get soporteListaError;

  /// No description provided for @soporteListaErrorPagina.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar más tickets.'**
  String get soporteListaErrorPagina;

  /// No description provided for @soporteTicketNumero.
  ///
  /// In es, this message translates to:
  /// **'Ticket n.º {id}'**
  String soporteTicketNumero(int id);

  /// No description provided for @soporteTicketSemantica.
  ///
  /// In es, this message translates to:
  /// **'{asunto}. {categoria}. {estado}. {cuando}'**
  String soporteTicketSemantica(
    String asunto,
    String categoria,
    String estado,
    String cuando,
  );

  /// No description provided for @soporteDetalleTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu ticket'**
  String get soporteDetalleTitulo;

  /// No description provided for @soporteDetalleError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir el ticket. Vuelve a intentarlo.'**
  String get soporteDetalleError;

  /// No description provided for @soporteAutorTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get soporteAutorTu;

  /// No description provided for @soporteAutorSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte de AgroYa'**
  String get soporteAutorSoporte;

  /// No description provided for @soporteMensajeSemantica.
  ///
  /// In es, this message translates to:
  /// **'{autor}, {cuando}: {texto}'**
  String soporteMensajeSemantica(String autor, String cuando, String texto);

  /// No description provided for @soporteMetaApp.
  ///
  /// In es, this message translates to:
  /// **'Escrito desde la app {app}, versión {version}'**
  String soporteMetaApp(String app, String version);

  /// No description provided for @soporteMetaAppSinVersion.
  ///
  /// In es, this message translates to:
  /// **'Escrito desde la app {app}'**
  String soporteMetaAppSinVersion(String app);

  /// No description provided for @soporteAppCliente.
  ///
  /// In es, this message translates to:
  /// **'cliente'**
  String get soporteAppCliente;

  /// No description provided for @soporteAppOperador.
  ///
  /// In es, this message translates to:
  /// **'operador'**
  String get soporteAppOperador;

  /// No description provided for @soporteAvisoRespondido.
  ///
  /// In es, this message translates to:
  /// **'Soporte respondió. Escribe aquí si necesitas algo más.'**
  String get soporteAvisoRespondido;

  /// No description provided for @soporteResponderCampo.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu respuesta'**
  String get soporteResponderCampo;

  /// No description provided for @soporteResponderEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar respuesta'**
  String get soporteResponderEnviar;

  /// No description provided for @soporteResponderVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribe algo para responder.'**
  String get soporteResponderVacio;

  /// No description provided for @soporteCerrarAccion.
  ///
  /// In es, this message translates to:
  /// **'Marcar como resuelto'**
  String get soporteCerrarAccion;

  /// No description provided for @soporteCerrarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar el ticket?'**
  String get soporteCerrarTitulo;

  /// No description provided for @soporteCerrarAviso.
  ///
  /// In es, this message translates to:
  /// **'Lo das por resuelto. Podrás reabrirlo por un tiempo si el problema sigue.'**
  String get soporteCerrarAviso;

  /// No description provided for @soporteCerrarConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar ticket'**
  String get soporteCerrarConfirmar;

  /// No description provided for @soporteCancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get soporteCancelar;

  /// No description provided for @soporteReabrir.
  ///
  /// In es, this message translates to:
  /// **'Reabrir ticket'**
  String get soporteReabrir;

  /// No description provided for @soporteCerradoEl.
  ///
  /// In es, this message translates to:
  /// **'Cerrado el {fecha}.'**
  String soporteCerradoEl(String fecha);

  /// No description provided for @soporteReabribleHasta.
  ///
  /// In es, this message translates to:
  /// **'Puedes reabrirlo hasta el {fecha}.'**
  String soporteReabribleHasta(String fecha);

  /// No description provided for @soporteYaNoReabrible.
  ///
  /// In es, this message translates to:
  /// **'Pasó el plazo para reabrirlo. Si el problema sigue, escribe un ticket nuevo.'**
  String get soporteYaNoReabrible;

  /// No description provided for @soporteVerCaptura.
  ///
  /// In es, this message translates to:
  /// **'Ver la captura {numero}'**
  String soporteVerCaptura(int numero);

  /// No description provided for @soporteCapturaNoCarga.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la captura'**
  String get soporteCapturaNoCarga;

  /// No description provided for @soporteCapturaDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Captura {numero}'**
  String soporteCapturaDescripcion(int numero);

  /// No description provided for @trabajoCausaFuerzaMayor.
  ///
  /// In es, this message translates to:
  /// **'Por fuerza mayor'**
  String get trabajoCausaFuerzaMayor;

  /// No description provided for @trabajoCausaIncumplimiento.
  ///
  /// In es, this message translates to:
  /// **'Porque la otra parte incumplió'**
  String get trabajoCausaIncumplimiento;

  /// No description provided for @trabajoCausaPropia.
  ///
  /// In es, this message translates to:
  /// **'Por una razón propia'**
  String get trabajoCausaPropia;

  /// No description provided for @trabajoConsecuenciaCambio.
  ///
  /// In es, this message translates to:
  /// **'La consecuencia cambió mientras mirabas. Revisa la nueva y confirma otra vez.'**
  String get trabajoConsecuenciaCambio;

  /// No description provided for @trabajoConsecuenciaEvidencia.
  ///
  /// In es, this message translates to:
  /// **'{horas, plural, =1{Tienes 1 hora para subir evidencia.} other{Tienes {horas} horas para subir evidencia.}}'**
  String trabajoConsecuenciaEvidencia(int horas);

  /// No description provided for @trabajoConsecuenciaNivel.
  ///
  /// In es, this message translates to:
  /// **'Nivel de tu cuenta: de {actual} a {resultante}.'**
  String trabajoConsecuenciaNivel(String actual, String resultante);

  /// No description provided for @trabajoConsecuenciaPeso.
  ///
  /// In es, this message translates to:
  /// **'{peso, plural, =1{Suma 1 calificación de 1 estrella a tu promedio.} other{Suma {peso} calificaciones de 1 estrella a tu promedio.}}'**
  String trabajoConsecuenciaPeso(int peso);

  /// No description provided for @trabajoConsecuenciaPromedio.
  ///
  /// In es, this message translates to:
  /// **'Tu promedio pasaría de {actual} a {resultante}.'**
  String trabajoConsecuenciaPromedio(String actual, String resultante);

  /// No description provided for @trabajoConsecuenciaProvisional.
  ///
  /// In es, this message translates to:
  /// **'Es provisional: cuenta en tu promedio, pero no suma puntos hasta que un administrador la revise.'**
  String get trabajoConsecuenciaProvisional;

  /// No description provided for @trabajoConsecuenciaPuntos.
  ///
  /// In es, this message translates to:
  /// **'{puntos, plural, =0{No suma puntos de reincidencia.} =1{Suma 1 punto de reincidencia: tus puntos en 90 días pasarían de {actual} a {resultante}.} other{Suma {puntos} puntos de reincidencia: tus puntos en 90 días pasarían de {actual} a {resultante}.}}'**
  String trabajoConsecuenciaPuntos(int puntos, int actual, int resultante);

  /// No description provided for @trabajoConsecuenciaSinPenalizacion.
  ///
  /// In es, this message translates to:
  /// **'Rescindir ahora no te penaliza: no suma calificaciones ni puntos.'**
  String get trabajoConsecuenciaSinPenalizacion;

  /// No description provided for @trabajoConsecuenciaSuspension.
  ///
  /// In es, this message translates to:
  /// **'Con estos puntos el sistema propondría suspender tu cuenta. Lo confirma un administrador; no es automático.'**
  String get trabajoConsecuenciaSuspension;

  /// No description provided for @trabajoConsecuenciaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Qué pasará, según el servidor'**
  String get trabajoConsecuenciaTitulo;

  /// No description provided for @trabajoEnviando.
  ///
  /// In es, this message translates to:
  /// **'Confirmando…'**
  String get trabajoEnviando;

  /// No description provided for @trabajoFalloGenerico.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la acción. Vuelve a intentarlo en un momento.'**
  String get trabajoFalloGenerico;

  /// No description provided for @trabajoFalloRescisionEstado.
  ///
  /// In es, this message translates to:
  /// **'Este trabajo ya no se puede rescindir. Mira su estado actual.'**
  String get trabajoFalloRescisionEstado;

  /// No description provided for @trabajoFalloSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se registró nada: conéctate y vuelve a intentarlo.'**
  String get trabajoFalloSinRed;

  /// No description provided for @trabajoFalloUsarRescindir.
  ///
  /// In es, this message translates to:
  /// **'Este trabajo ya está en marcha: ya no se cancela ni se retira. La única salida es rescindirlo.'**
  String get trabajoFalloUsarRescindir;

  /// No description provided for @trabajoListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get trabajoListo;

  /// No description provided for @trabajoMotivoCorto.
  ///
  /// In es, this message translates to:
  /// **'Escribe al menos 10 caracteres.'**
  String get trabajoMotivoCorto;

  /// No description provided for @trabajoNivelAviso.
  ///
  /// In es, this message translates to:
  /// **'advertencia'**
  String get trabajoNivelAviso;

  /// No description provided for @trabajoNivelNinguno.
  ///
  /// In es, this message translates to:
  /// **'sin sanciones'**
  String get trabajoNivelNinguno;

  /// No description provided for @trabajoNivelPrioridadBaja.
  ///
  /// In es, this message translates to:
  /// **'prioridad baja'**
  String get trabajoNivelPrioridadBaja;

  /// No description provided for @trabajoNivelRevision.
  ///
  /// In es, this message translates to:
  /// **'revisión'**
  String get trabajoNivelRevision;

  /// No description provided for @trabajoNivelSuspensionPropuesta.
  ///
  /// In es, this message translates to:
  /// **'suspensión propuesta'**
  String get trabajoNivelSuspensionPropuesta;

  /// No description provided for @trabajoReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get trabajoReintentar;

  /// No description provided for @trabajoRescindida.
  ///
  /// In es, this message translates to:
  /// **'Trabajo rescindido.'**
  String get trabajoRescindida;

  /// No description provided for @trabajoRescindidaApoyo.
  ///
  /// In es, this message translates to:
  /// **'La otra parte podrá calificarte.'**
  String get trabajoRescindidaApoyo;

  /// No description provided for @trabajoRescindirCargando.
  ///
  /// In es, this message translates to:
  /// **'Calculando qué pasaría al rescindir…'**
  String get trabajoRescindirCargando;

  /// No description provided for @trabajoRescindirCausa.
  ///
  /// In es, this message translates to:
  /// **'¿Por qué rescindes?'**
  String get trabajoRescindirCausa;

  /// No description provided for @trabajoRescindirConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Rescindir trabajo'**
  String get trabajoRescindirConfirmar;

  /// No description provided for @trabajoRescindirConfirmarDeNuevo.
  ///
  /// In es, this message translates to:
  /// **'Confirmar con la consecuencia nueva'**
  String get trabajoRescindirConfirmarDeNuevo;

  /// No description provided for @trabajoRescindirErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Sin eso no se puede rescindir. Vuelve a intentarlo.'**
  String get trabajoRescindirErrorDetalle;

  /// No description provided for @trabajoRescindirErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos ver qué pasaría'**
  String get trabajoRescindirErrorTitulo;

  /// No description provided for @trabajoRescindirMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo'**
  String get trabajoRescindirMotivo;

  /// No description provided for @trabajoRescindirMotivoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cuéntale al equipo de AgroYa por qué rescindes (10 a 500 caracteres). La otra parte no lo verá.'**
  String get trabajoRescindirMotivoAyuda;

  /// No description provided for @trabajoRescindirSinRedDetalle.
  ///
  /// In es, this message translates to:
  /// **'Conéctate a internet y vuelve a intentarlo. No se registró nada.'**
  String get trabajoRescindirSinRedDetalle;

  /// No description provided for @trabajoRescindirTitulo.
  ///
  /// In es, this message translates to:
  /// **'Rescindir trabajo'**
  String get trabajoRescindirTitulo;

  /// No description provided for @trabajoTramoAnticipada.
  ///
  /// In es, this message translates to:
  /// **'Tramo: anticipada'**
  String get trabajoTramoAnticipada;

  /// No description provided for @trabajoTramoCercana.
  ///
  /// In es, this message translates to:
  /// **'Tramo: cercana al inicio'**
  String get trabajoTramoCercana;

  /// No description provided for @trabajoTramoGracia.
  ///
  /// In es, this message translates to:
  /// **'Tramo: gracia'**
  String get trabajoTramoGracia;

  /// No description provided for @trabajoTramoIniciada.
  ///
  /// In es, this message translates to:
  /// **'Tramo: con el trabajo iniciado'**
  String get trabajoTramoIniciada;

  /// No description provided for @trabajoTramoSinTramo.
  ///
  /// In es, this message translates to:
  /// **'Sin tramo'**
  String get trabajoTramoSinTramo;

  /// No description provided for @trabajoVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get trabajoVolver;

  /// No description provided for @calificarClienteTituloNombre.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo fue trabajar con {nombre}?'**
  String calificarClienteTituloNombre(String nombre);

  /// No description provided for @calificarClientePlazo.
  ///
  /// In es, this message translates to:
  /// **'Tienes hasta el {fecha} para calificar.'**
  String calificarClientePlazo(String fecha);

  /// No description provided for @calificarClienteYaCalificaste.
  ///
  /// In es, this message translates to:
  /// **'Ya calificaste este trabajo. Tu calificación no se puede cambiar.'**
  String get calificarClienteYaCalificaste;

  /// No description provided for @calificarClienteAunNo.
  ///
  /// In es, this message translates to:
  /// **'Podrás calificar cuando el trabajo termine.'**
  String get calificarClienteAunNo;

  /// No description provided for @calificarClientePlazoVencido.
  ///
  /// In es, this message translates to:
  /// **'El plazo para calificar terminó el {fecha}.'**
  String calificarClientePlazoVencido(String fecha);

  /// No description provided for @calificarClienteSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Tu calificación no se envió; vuelve a intentarlo cuando tengas señal.'**
  String get calificarClienteSinRed;

  /// No description provided for @calificarClienteCargaSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para calificar.'**
  String get calificarClienteCargaSinRed;

  /// No description provided for @calificarClienteCargaError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar la calificación. Vuelve a intentarlo.'**
  String get calificarClienteCargaError;

  /// No description provided for @calificarEtiquetaPuntualidad.
  ///
  /// In es, this message translates to:
  /// **'Puntualidad'**
  String get calificarEtiquetaPuntualidad;

  /// No description provided for @calificarEtiquetaCoberturaPareja.
  ///
  /// In es, this message translates to:
  /// **'Cobertura pareja'**
  String get calificarEtiquetaCoberturaPareja;

  /// No description provided for @calificarEtiquetaComunicacion.
  ///
  /// In es, this message translates to:
  /// **'Comunicación'**
  String get calificarEtiquetaComunicacion;

  /// No description provided for @calificarEtiquetaCuidadoEntorno.
  ///
  /// In es, this message translates to:
  /// **'Cuidado del entorno'**
  String get calificarEtiquetaCuidadoEntorno;

  /// No description provided for @calificarEtiquetaOrdenLote.
  ///
  /// In es, this message translates to:
  /// **'Orden en el lote'**
  String get calificarEtiquetaOrdenLote;

  /// No description provided for @calificarEtiquetaAccesoLote.
  ///
  /// In es, this message translates to:
  /// **'Acceso al lote'**
  String get calificarEtiquetaAccesoLote;

  /// No description provided for @calificarEtiquetaClaridadPedido.
  ///
  /// In es, this message translates to:
  /// **'Claridad de la solicitud'**
  String get calificarEtiquetaClaridadPedido;

  /// No description provided for @reclamoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Reclamo'**
  String get reclamoTitulo;

  /// No description provided for @reclamoEntradaNuevo.
  ///
  /// In es, this message translates to:
  /// **'Hacer un reclamo'**
  String get reclamoEntradaNuevo;

  /// No description provided for @reclamoEntradaVer.
  ///
  /// In es, this message translates to:
  /// **'Ver mi reclamo'**
  String get reclamoEntradaVer;

  /// No description provided for @reclamoIntro.
  ///
  /// In es, this message translates to:
  /// **'Si el trabajo no salió como acordaron, cuéntanos qué pasó. Un administrador de AgroYa lo revisa y la otra parte puede responder.'**
  String get reclamoIntro;

  /// No description provided for @reclamoNoEsSoporte.
  ///
  /// In es, this message translates to:
  /// **'Este reclamo es sobre este trabajo. Si tu duda es sobre la app, escribe a soporte desde el Perfil.'**
  String get reclamoNoEsSoporte;

  /// No description provided for @reclamoPlazo.
  ///
  /// In es, this message translates to:
  /// **'Se puede reclamar solo durante un plazo después de que el trabajo termina. Si ya pasó, te lo diremos al enviar.'**
  String get reclamoPlazo;

  /// No description provided for @reclamoMotivoPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Qué pasó?'**
  String get reclamoMotivoPregunta;

  /// No description provided for @reclamoDetalleCampo.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos qué pasó'**
  String get reclamoDetalleCampo;

  /// No description provided for @reclamoDetalleVacio.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos qué pasó para poder revisarlo.'**
  String get reclamoDetalleVacio;

  /// No description provided for @reclamoElegirMotivo.
  ///
  /// In es, this message translates to:
  /// **'Elige qué pasó.'**
  String get reclamoElegirMotivo;

  /// No description provided for @reclamoEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar reclamo'**
  String get reclamoEnviar;

  /// No description provided for @reclamoEnviando.
  ///
  /// In es, this message translates to:
  /// **'Enviando reclamo…'**
  String get reclamoEnviando;

  /// No description provided for @reclamoMotivoCoberturaIncompleta.
  ///
  /// In es, this message translates to:
  /// **'Cobertura incompleta'**
  String get reclamoMotivoCoberturaIncompleta;

  /// No description provided for @reclamoMotivoMalaAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Mala aplicación'**
  String get reclamoMotivoMalaAplicacion;

  /// No description provided for @reclamoMotivoDanoACultivosOTerceros.
  ///
  /// In es, this message translates to:
  /// **'Daño a cultivos o a terceros'**
  String get reclamoMotivoDanoACultivosOTerceros;

  /// No description provided for @reclamoMotivoProductoDistinto.
  ///
  /// In es, this message translates to:
  /// **'Producto distinto al pactado'**
  String get reclamoMotivoProductoDistinto;

  /// No description provided for @reclamoMotivoEquipoAusente.
  ///
  /// In es, this message translates to:
  /// **'Equipo ausente'**
  String get reclamoMotivoEquipoAusente;

  /// No description provided for @reclamoMotivoEvidenciaFaltante.
  ///
  /// In es, this message translates to:
  /// **'Falta evidencia'**
  String get reclamoMotivoEvidenciaFaltante;

  /// No description provided for @reclamoMotivoCobroIndebido.
  ///
  /// In es, this message translates to:
  /// **'Cobro indebido'**
  String get reclamoMotivoCobroIndebido;

  /// No description provided for @reclamoMotivoTratoInadecuado.
  ///
  /// In es, this message translates to:
  /// **'Trato inadecuado'**
  String get reclamoMotivoTratoInadecuado;

  /// No description provided for @reclamoMotivoCobroPendiente.
  ///
  /// In es, this message translates to:
  /// **'Cobro pendiente'**
  String get reclamoMotivoCobroPendiente;

  /// No description provided for @reclamoMotivoAccesoNegado.
  ///
  /// In es, this message translates to:
  /// **'Acceso negado al lote'**
  String get reclamoMotivoAccesoNegado;

  /// No description provided for @reclamoMotivoCalificacionAbusiva.
  ///
  /// In es, this message translates to:
  /// **'Calificación abusiva'**
  String get reclamoMotivoCalificacionAbusiva;

  /// No description provided for @reclamoMotivoDesconocido.
  ///
  /// In es, this message translates to:
  /// **'Reclamo'**
  String get reclamoMotivoDesconocido;

  /// No description provided for @reclamoEstadoAbierta.
  ///
  /// In es, this message translates to:
  /// **'Abierto'**
  String get reclamoEstadoAbierta;

  /// No description provided for @reclamoEstadoEnRevision.
  ///
  /// In es, this message translates to:
  /// **'En revisión'**
  String get reclamoEstadoEnRevision;

  /// No description provided for @reclamoEstadoResuelta.
  ///
  /// In es, this message translates to:
  /// **'Resuelto'**
  String get reclamoEstadoResuelta;

  /// No description provided for @reclamoEstadoRetirada.
  ///
  /// In es, this message translates to:
  /// **'Retirado'**
  String get reclamoEstadoRetirada;

  /// No description provided for @reclamoEnviado.
  ///
  /// In es, this message translates to:
  /// **'Recibimos tu reclamo. La otra parte puede responder y un administrador lo revisa.'**
  String get reclamoEnviado;

  /// No description provided for @reclamoRespondeAntes.
  ///
  /// In es, this message translates to:
  /// **'La otra parte responde antes del {fecha}.'**
  String reclamoRespondeAntes(String fecha);

  /// No description provided for @reclamoAbiertoHace.
  ///
  /// In es, this message translates to:
  /// **'Abierto el {fecha}'**
  String reclamoAbiertoHace(String fecha);

  /// No description provided for @reclamoMontoEnReclamo.
  ///
  /// In es, this message translates to:
  /// **'Monto en reclamo: {monto}'**
  String reclamoMontoEnReclamo(String monto);

  /// No description provided for @reclamoAutorTu.
  ///
  /// In es, this message translates to:
  /// **'Tú'**
  String get reclamoAutorTu;

  /// No description provided for @reclamoAutorSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte de AgroYa'**
  String get reclamoAutorSoporte;

  /// No description provided for @reclamoAutorOtraParte.
  ///
  /// In es, this message translates to:
  /// **'La otra parte'**
  String get reclamoAutorOtraParte;

  /// No description provided for @reclamoTipoInformacion.
  ///
  /// In es, this message translates to:
  /// **'Soporte pide información'**
  String get reclamoTipoInformacion;

  /// No description provided for @reclamoTipoApelacion.
  ///
  /// In es, this message translates to:
  /// **'Apelación'**
  String get reclamoTipoApelacion;

  /// No description provided for @reclamoMensajeSemantica.
  ///
  /// In es, this message translates to:
  /// **'{autor}, {cuando}: {texto}'**
  String reclamoMensajeSemantica(String autor, String cuando, String texto);

  /// No description provided for @reclamoEscribirCampo.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu mensaje'**
  String get reclamoEscribirCampo;

  /// No description provided for @reclamoEscribirEnviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar mensaje'**
  String get reclamoEscribirEnviar;

  /// No description provided for @reclamoEscribirVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribe algo para enviar.'**
  String get reclamoEscribirVacio;

  /// No description provided for @reclamoRetirar.
  ///
  /// In es, this message translates to:
  /// **'Retirar reclamo'**
  String get reclamoRetirar;

  /// No description provided for @reclamoRetirarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Retirar el reclamo?'**
  String get reclamoRetirarTitulo;

  /// No description provided for @reclamoRetirarAviso.
  ///
  /// In es, this message translates to:
  /// **'El reclamo se cierra sin que un administrador lo resuelva.'**
  String get reclamoRetirarAviso;

  /// No description provided for @reclamoRetirarConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Retirar reclamo'**
  String get reclamoRetirarConfirmar;

  /// No description provided for @reclamoCancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get reclamoCancelar;

  /// No description provided for @reclamoCerrado.
  ///
  /// In es, this message translates to:
  /// **'Este reclamo ya no admite mensajes.'**
  String get reclamoCerrado;

  /// No description provided for @reclamoResolucionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Decisión de soporte'**
  String get reclamoResolucionTitulo;

  /// No description provided for @reclamoResultadoAFavorCliente.
  ///
  /// In es, this message translates to:
  /// **'A favor del cliente'**
  String get reclamoResultadoAFavorCliente;

  /// No description provided for @reclamoResultadoAFavorProveedor.
  ///
  /// In es, this message translates to:
  /// **'A favor del operador'**
  String get reclamoResultadoAFavorProveedor;

  /// No description provided for @reclamoResultadoParcial.
  ///
  /// In es, this message translates to:
  /// **'Resuelto en parte'**
  String get reclamoResultadoParcial;

  /// No description provided for @reclamoResultadoSinLugar.
  ///
  /// In es, this message translates to:
  /// **'Sin lugar: no cambia nada'**
  String get reclamoResultadoSinLugar;

  /// No description provided for @reclamoReembolso.
  ///
  /// In es, this message translates to:
  /// **'Reembolso: {monto}'**
  String reclamoReembolso(String monto);

  /// No description provided for @reclamoLiquidaFuera.
  ///
  /// In es, this message translates to:
  /// **'El reembolso se liquida entre las partes, fuera de la app.'**
  String get reclamoLiquidaFuera;

  /// No description provided for @reclamoSeguro.
  ///
  /// In es, this message translates to:
  /// **'El daño se deriva al seguro del operador. AgroYa facilita el expediente.'**
  String get reclamoSeguro;

  /// No description provided for @reclamoErrorSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No se envió nada; vuelve a intentarlo cuando tengas señal.'**
  String get reclamoErrorSinRed;

  /// No description provided for @reclamoErrorGeneral.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la acción. Vuelve a intentarlo en un momento.'**
  String get reclamoErrorGeneral;

  /// No description provided for @reclamoCargaError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar el reclamo. Vuelve a intentarlo.'**
  String get reclamoCargaError;

  /// No description provided for @reclamoCargaSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Conéctate para ver o hacer un reclamo.'**
  String get reclamoCargaSinRed;

  /// No description provided for @verificacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Verificación de identidad'**
  String get verificacionTitulo;

  /// No description provided for @verificacionFilaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Selfie y cédula por los dos lados'**
  String get verificacionFilaDetalle;

  /// No description provided for @verificacionBoton.
  ///
  /// In es, this message translates to:
  /// **'Verificar mi identidad'**
  String get verificacionBoton;

  /// No description provided for @verificacionIntro.
  ///
  /// In es, this message translates to:
  /// **'Necesitamos tu selfie y tu cédula de identidad por los dos lados. Se envían por conexión segura y no se guardan en tu teléfono.'**
  String get verificacionIntro;

  /// No description provided for @verificacionPasoSubirTitulo.
  ///
  /// In es, this message translates to:
  /// **'Falta verificar tu identidad'**
  String get verificacionPasoSubirTitulo;

  /// No description provided for @verificacionPasoRevisionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Estamos revisando tus fotos'**
  String get verificacionPasoRevisionTitulo;

  /// No description provided for @verificacionPasoRevisionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Un administrador revisa tu selfie y tu cédula. Te enviamos una notificación cuando termine.'**
  String get verificacionPasoRevisionDetalle;

  /// No description provided for @verificacionPasoCorregirTitulo.
  ///
  /// In es, this message translates to:
  /// **'Corrige lo que observamos'**
  String get verificacionPasoCorregirTitulo;

  /// No description provided for @verificacionPasoCorregirDetalle.
  ///
  /// In es, this message translates to:
  /// **'Toma de nuevo lo que se rechazó. Cuando lo completes, tu cuenta vuelve a revisión.'**
  String get verificacionPasoCorregirDetalle;

  /// No description provided for @verificacionPasoListoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu identidad está verificada'**
  String get verificacionPasoListoTitulo;

  /// No description provided for @verificacionPasoListoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está aprobada. No tienes nada más que hacer aquí.'**
  String get verificacionPasoListoDetalle;

  /// No description provided for @verificacionPasoSuspendidoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está suspendida'**
  String get verificacionPasoSuspendidoTitulo;

  /// No description provided for @verificacionPasoSuspendidoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Por ahora no puedes subir fotos. Escríbenos desde Ayuda y soporte para saber cómo seguir.'**
  String get verificacionPasoSuspendidoDetalle;

  /// No description provided for @verificacionPasoBajaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta fue dada de baja'**
  String get verificacionPasoBajaTitulo;

  /// No description provided for @verificacionPasoBajaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ya no se pueden subir fotos a esta cuenta.'**
  String get verificacionPasoBajaDetalle;

  /// No description provided for @verificacionOficinaAviso.
  ///
  /// In es, this message translates to:
  /// **'La oficina comprobó tu identidad en persona. Aun así, completa tu selfie y tu documento para dejar tu cuenta al día.'**
  String get verificacionOficinaAviso;

  /// No description provided for @verificacionTipoSelfie.
  ///
  /// In es, this message translates to:
  /// **'Selfie'**
  String get verificacionTipoSelfie;

  /// No description provided for @verificacionDescripcionSelfie.
  ///
  /// In es, this message translates to:
  /// **'Tómala ahora con la cámara frontal, con buena luz y sin lentes oscuros. No se puede elegir de la galería ni usar tu foto de perfil.'**
  String get verificacionDescripcionSelfie;

  /// No description provided for @verificacionTipoDocumento.
  ///
  /// In es, this message translates to:
  /// **'Documento de identidad'**
  String get verificacionTipoDocumento;

  /// No description provided for @verificacionDescripcionDocumento.
  ///
  /// In es, this message translates to:
  /// **'Tu documento de identidad, ya enviado y aprobado.'**
  String get verificacionDescripcionDocumento;

  /// No description provided for @verificacionTipoCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'Cédula, anverso'**
  String get verificacionTipoCedulaAnverso;

  /// No description provided for @verificacionDescripcionCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'El lado de la cédula con tu foto. Tómala con la cámara, legible y sin reflejos. No se puede elegir de la galería.'**
  String get verificacionDescripcionCedulaAnverso;

  /// No description provided for @verificacionTipoCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'Cédula, reverso'**
  String get verificacionTipoCedulaReverso;

  /// No description provided for @verificacionDescripcionCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'El otro lado de la cédula. Tómala con la cámara, legible y sin reflejos. No se puede elegir de la galería.'**
  String get verificacionDescripcionCedulaReverso;

  /// No description provided for @verificacionAccionCedulaAnverso.
  ///
  /// In es, this message translates to:
  /// **'Fotografiar el anverso'**
  String get verificacionAccionCedulaAnverso;

  /// No description provided for @verificacionAccionCedulaReverso.
  ///
  /// In es, this message translates to:
  /// **'Fotografiar el reverso'**
  String get verificacionAccionCedulaReverso;

  /// No description provided for @verificacionAccionSelfie.
  ///
  /// In es, this message translates to:
  /// **'Tomar selfie'**
  String get verificacionAccionSelfie;

  /// No description provided for @verificacionAccionSelfieRepetir.
  ///
  /// In es, this message translates to:
  /// **'Volver a tomar la selfie'**
  String get verificacionAccionSelfieRepetir;

  /// No description provided for @verificacionAccionDocumento.
  ///
  /// In es, this message translates to:
  /// **'Fotografiar documento'**
  String get verificacionAccionDocumento;

  /// No description provided for @verificacionAccionDocumentoRepetir.
  ///
  /// In es, this message translates to:
  /// **'Volver a fotografiar'**
  String get verificacionAccionDocumentoRepetir;

  /// No description provided for @verificacionErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir tu verificación'**
  String get verificacionErrorCarga;

  /// No description provided for @verificacionEnvioSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: la foto no se envió ni se guardó. Tómala de nuevo cuando tengas señal.'**
  String get verificacionEnvioSinRed;

  /// No description provided for @verificacionEnvioError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar la foto. Tómala de nuevo.'**
  String get verificacionEnvioError;

  /// No description provided for @verificacionAnularError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos anular el archivo. Vuelve a intentarlo.'**
  String get verificacionAnularError;

  /// No description provided for @preguntarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Preguntar por este precio'**
  String get preguntarPrecio;

  /// No description provided for @preguntarPrecioSemantica.
  ///
  /// In es, this message translates to:
  /// **'Abrir el chat para preguntar por este precio'**
  String get preguntarPrecioSemantica;

  /// No description provided for @citaOfertaPrecio.
  ///
  /// In es, this message translates to:
  /// **'Sobre el precio de {precio} por hectárea:'**
  String citaOfertaPrecio(String precio);

  /// No description provided for @citaOfertaMotivo.
  ///
  /// In es, this message translates to:
  /// **'«{motivo}»'**
  String citaOfertaMotivo(String motivo);

  /// No description provided for @clienteAlarmaSemantica.
  ///
  /// In es, this message translates to:
  /// **'Alarma: un operador aceptó tu solicitud'**
  String get clienteAlarmaSemantica;

  /// No description provided for @clienteAlarmaSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Revisa la oferta y decide si la aceptas.'**
  String get clienteAlarmaSubtitulo;

  /// No description provided for @clienteAlarmaVerOferta.
  ///
  /// In es, this message translates to:
  /// **'Ver oferta'**
  String get clienteAlarmaVerOferta;

  /// No description provided for @clienteAlarmaAhoraNo.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get clienteAlarmaAhoraNo;

  /// No description provided for @clienteAlarmaTituloAcepta.
  ///
  /// In es, this message translates to:
  /// **'{proveedor} aceptó tu precio'**
  String clienteAlarmaTituloAcepta(String proveedor);

  /// No description provided for @clienteAlarmaTituloOferta.
  ///
  /// In es, this message translates to:
  /// **'{proveedor} te ofrece un precio'**
  String clienteAlarmaTituloOferta(String proveedor);

  /// No description provided for @clienteAvisoNuevaOferta.
  ///
  /// In es, this message translates to:
  /// **'Nueva oferta'**
  String get clienteAvisoNuevaOferta;

  /// No description provided for @clienteAvisoContraoferta.
  ///
  /// In es, this message translates to:
  /// **'Contraoferta'**
  String get clienteAvisoContraoferta;

  /// No description provided for @clienteAvisoDetalle.
  ///
  /// In es, this message translates to:
  /// **'{proveedor} ofrece {precio}/ha'**
  String clienteAvisoDetalle(String proveedor, String precio);

  /// No description provided for @misDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis datos'**
  String get misDatosTitulo;

  /// No description provided for @misDatosVolver.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get misDatosVolver;

  /// No description provided for @misDatosErrorTitulo.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus datos'**
  String get misDatosErrorTitulo;

  /// No description provided for @misDatosErrorSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu señal y vuelve a intentarlo.'**
  String get misDatosErrorSinConexion;

  /// No description provided for @misDatosErrorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a intentarlo en unos segundos.'**
  String get misDatosErrorDetalle;

  /// No description provided for @misDatosEliminacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está en proceso de eliminación'**
  String get misDatosEliminacionTitulo;

  /// No description provided for @misDatosEliminacionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Por eso no mostramos tus datos. Si fue un error, escríbenos desde Ayuda y soporte antes de que se cumplan los 7 días.'**
  String get misDatosEliminacionDetalle;

  /// No description provided for @misDatosEliminacionSalida.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get misDatosEliminacionSalida;

  /// No description provided for @misDatosEditarPerfil.
  ///
  /// In es, this message translates to:
  /// **'Editar datos'**
  String get misDatosEditarPerfil;

  /// No description provided for @misDatosFilaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis datos'**
  String get misDatosFilaTitulo;

  /// No description provided for @misDatosFilaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Lo que tu cuenta tiene registrado'**
  String get misDatosFilaDetalle;

  /// Botón de la hoja que edita la empresa de referencia en «Mis datos».
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get misDatosEmpresaGuardar;

  /// Ayuda bajo el campo de la empresa de referencia en «Mis datos».
  ///
  /// In es, this message translates to:
  /// **'Es un dato de referencia. Déjalo vacío si no tienes una.'**
  String get misDatosEmpresaAyuda;

  /// Error al guardar la empresa de referencia en «Mis datos» sin un motivo del servidor.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar. Vuelve a intentarlo.'**
  String get misDatosEmpresaErrorGuardar;

  /// No description provided for @datoSinRegistrar.
  ///
  /// In es, this message translates to:
  /// **'Sin registrar'**
  String get datoSinRegistrar;

  /// No description provided for @datoNoEditable.
  ///
  /// In es, this message translates to:
  /// **'No editable'**
  String get datoNoEditable;

  /// No description provided for @registroOperadorAgregarDespues.
  ///
  /// In es, this message translates to:
  /// **'Agregar después'**
  String get registroOperadorAgregarDespues;

  /// No description provided for @registroOperadorGuardarDron.
  ///
  /// In es, this message translates to:
  /// **'Guardar dron'**
  String get registroOperadorGuardarDron;

  /// No description provided for @registroOperadorTerminar.
  ///
  /// In es, this message translates to:
  /// **'Terminar'**
  String get registroOperadorTerminar;

  /// No description provided for @avisosCategoriaNuevasSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes nuevas'**
  String get avisosCategoriaNuevasSolicitudes;

  /// No description provided for @avisosCategoriaNuevasSolicitudesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Alarma cuando llega una solicitud que puedes ofertar'**
  String get avisosCategoriaNuevasSolicitudesDetalle;

  /// No description provided for @avisosCategoriaOfertasRecibidas.
  ///
  /// In es, this message translates to:
  /// **'Ofertas recibidas'**
  String get avisosCategoriaOfertasRecibidas;

  /// No description provided for @avisosCategoriaOfertasRecibidasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Precios y contraofertas que te llegan'**
  String get avisosCategoriaOfertasRecibidasDetalle;

  /// No description provided for @avisosCategoriaEstadoDeMisOfertas.
  ///
  /// In es, this message translates to:
  /// **'Estado de tus ofertas'**
  String get avisosCategoriaEstadoDeMisOfertas;

  /// No description provided for @avisosCategoriaEstadoDeMisOfertasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando una oferta se rechaza, se retira, vence o no se adjudica'**
  String get avisosCategoriaEstadoDeMisOfertasDetalle;

  /// No description provided for @avisosCategoriaCambiosDeSolicitud.
  ///
  /// In es, this message translates to:
  /// **'Cambios en solicitudes'**
  String get avisosCategoriaCambiosDeSolicitud;

  /// No description provided for @avisosCategoriaCambiosDeSolicitudDetalle.
  ///
  /// In es, this message translates to:
  /// **'Precio o datos que cambian en una solicitud'**
  String get avisosCategoriaCambiosDeSolicitudDetalle;

  /// No description provided for @avisosCategoriaAdjudicacion.
  ///
  /// In es, this message translates to:
  /// **'Adjudicación'**
  String get avisosCategoriaAdjudicacion;

  /// No description provided for @avisosCategoriaAdjudicacionDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando se adjudica o se reasigna un trabajo'**
  String get avisosCategoriaAdjudicacionDetalle;

  /// No description provided for @avisosCategoriaCancelaciones.
  ///
  /// In es, this message translates to:
  /// **'Cancelaciones'**
  String get avisosCategoriaCancelaciones;

  /// No description provided for @avisosCategoriaCancelacionesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Cuando se cancela una solicitud o se queda sin operador'**
  String get avisosCategoriaCancelacionesDetalle;

  /// No description provided for @avisosCategoriaRescisiones.
  ///
  /// In es, this message translates to:
  /// **'Rescisiones'**
  String get avisosCategoriaRescisiones;

  /// No description provided for @avisosCategoriaRescisionesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Trabajos rescindidos y su penalización'**
  String get avisosCategoriaRescisionesDetalle;

  /// No description provided for @avisosCategoriaMensajes.
  ///
  /// In es, this message translates to:
  /// **'Mensajes'**
  String get avisosCategoriaMensajes;

  /// No description provided for @avisosCategoriaMensajesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Chat con la otra parte del servicio'**
  String get avisosCategoriaMensajesDetalle;

  /// No description provided for @avisosCategoriaTrabajo.
  ///
  /// In es, this message translates to:
  /// **'Trabajo'**
  String get avisosCategoriaTrabajo;

  /// No description provided for @avisosCategoriaTrabajoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Inicio, reprogramación, cierre y calificaciones del trabajo'**
  String get avisosCategoriaTrabajoDetalle;

  /// No description provided for @avisosCategoriaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get avisosCategoriaCuenta;

  /// No description provided for @avisosCategoriaCuentaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Aprobación, documentos y restricciones de tu cuenta'**
  String get avisosCategoriaCuentaDetalle;

  /// No description provided for @avisosCategoriaSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte'**
  String get avisosCategoriaSoporte;

  /// No description provided for @avisosCategoriaSoporteDetalle.
  ///
  /// In es, this message translates to:
  /// **'Respuestas a tus consultas de soporte'**
  String get avisosCategoriaSoporteDetalle;

  /// No description provided for @avisosCanalOmitidasNombre.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes omitidas'**
  String get avisosCanalOmitidasNombre;

  /// No description provided for @avisosCanalOmitidasDetalle.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes nuevas que omitiste: quedan en la bandeja, sin sonido'**
  String get avisosCanalOmitidasDetalle;

  /// No description provided for @avisosAlarmaOmitirAccion.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get avisosAlarmaOmitirAccion;

  /// No description provided for @prefAvisosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get prefAvisosTitulo;

  /// No description provided for @prefAvisosIntro.
  ///
  /// In es, this message translates to:
  /// **'Elige qué notificaciones suenan en tu teléfono. Si apagas una, sigue en la campana de la app.'**
  String get prefAvisosIntro;

  /// No description provided for @prefAvisosGeneral.
  ///
  /// In es, this message translates to:
  /// **'Recibir notificaciones'**
  String get prefAvisosGeneral;

  /// No description provided for @prefAvisosGeneralDetalle.
  ///
  /// In es, this message translates to:
  /// **'Apagado, ninguna suena, salvo las de seguridad de tu cuenta.'**
  String get prefAvisosGeneralDetalle;

  /// No description provided for @prefAvisosIgnoraGeneral.
  ///
  /// In es, this message translates to:
  /// **'Siempre te llega, aunque las apagues'**
  String get prefAvisosIgnoraGeneral;

  /// No description provided for @prefAvisosErrorCargar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus preferencias. Revisa tu conexión y vuelve a intentarlo.'**
  String get prefAvisosErrorCargar;

  /// No description provided for @prefAvisosErrorGuardar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el cambio. Vuelve a intentarlo.'**
  String get prefAvisosErrorGuardar;

  /// No description provided for @prefAvisosAjustesSistema.
  ///
  /// In es, this message translates to:
  /// **'Ajustes del sistema'**
  String get prefAvisosAjustesSistema;

  /// No description provided for @prefAvisosHorarios.
  ///
  /// In es, this message translates to:
  /// **'Canales de este teléfono'**
  String get prefAvisosHorarios;

  /// No description provided for @permisosAlarmaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Activa las alarmas'**
  String get permisosAlarmaTitulo;

  /// No description provided for @permisosAlarmaActivar.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get permisosAlarmaActivar;

  /// No description provided for @permisosAlarmaNotificacionesDetalle.
  ///
  /// In es, this message translates to:
  /// **'Permite las notificaciones para no perder solicitudes.'**
  String get permisosAlarmaNotificacionesDetalle;

  /// No description provided for @permisosAlarmaPantallaCompletaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Permite verlas con el teléfono bloqueado.'**
  String get permisosAlarmaPantallaCompletaDetalle;

  /// No description provided for @permisosAlarmaSobreOtrasAppsDetalle.
  ///
  /// In es, this message translates to:
  /// **'Permite verlas aunque uses otra app.'**
  String get permisosAlarmaSobreOtrasAppsDetalle;

  /// No description provided for @permisosAlarmaBateriaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Quita el ahorro de batería para que suenen.'**
  String get permisosAlarmaBateriaDetalle;

  /// No description provided for @permisosAlarmaCanalSilenciadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Activa el sonido de las solicitudes nuevas.'**
  String get permisosAlarmaCanalSilenciadoDetalle;

  /// No description provided for @republicarBoton.
  ///
  /// In es, this message translates to:
  /// **'Volver a publicar'**
  String get republicarBoton;

  /// No description provided for @republicarPublicando.
  ///
  /// In es, this message translates to:
  /// **'Publicando…'**
  String get republicarPublicando;

  /// No description provided for @republicarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Volver a publicar esta solicitud?'**
  String get republicarTitulo;

  /// No description provided for @republicarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Usaremos los mismos datos: el terreno, las hectáreas, el producto y el precio. Se publica como una solicitud nueva y la cancelada queda como está. Después podrás revisarla y, mientras no se adjudique, editarla.'**
  String get republicarExplicacion;

  /// No description provided for @republicarConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Publicar de nuevo'**
  String get republicarConfirmar;

  /// No description provided for @republicadaDesde.
  ///
  /// In es, this message translates to:
  /// **'Republicada desde la solicitud #{id}'**
  String republicadaDesde(String id);

  /// No description provided for @republicadaEn.
  ///
  /// In es, this message translates to:
  /// **'Ya la volviste a publicar como la solicitud #{id}.'**
  String republicadaEn(String id);

  /// No description provided for @republicarErrorNoPermitido.
  ///
  /// In es, this message translates to:
  /// **'Esta solicitud ya no se puede volver a publicar. Actualiza la pantalla para ver cómo está.'**
  String get republicarErrorNoPermitido;

  /// No description provided for @republicarErrorNoEncontrada.
  ///
  /// In es, this message translates to:
  /// **'No encontramos esta solicitud. Puede haber cambiado.'**
  String get republicarErrorNoEncontrada;

  /// No description provided for @republicarErrorCuentaNoAprobada.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta todavía no está aprobada, así que no puedes publicar. Completa la verificación y vuelve a intentarlo.'**
  String get republicarErrorCuentaNoAprobada;

  /// No description provided for @republicarErrorRegla.
  ///
  /// In es, this message translates to:
  /// **'No pudimos publicarla: {motivo}. Corrígelo y vuelve a intentarlo; no se creará otra copia.'**
  String republicarErrorRegla(String motivo);

  /// No description provided for @editarBoton.
  ///
  /// In es, this message translates to:
  /// **'Editar solicitud'**
  String get editarBoton;

  /// No description provided for @editarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Editar solicitud'**
  String get editarTitulo;

  /// No description provided for @editarGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get editarGuardar;

  /// No description provided for @editarGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get editarGuardando;

  /// No description provided for @editarCultivo.
  ///
  /// In es, this message translates to:
  /// **'Cultivo'**
  String get editarCultivo;

  /// No description provided for @editarProducto.
  ///
  /// In es, this message translates to:
  /// **'Producto a aplicar'**
  String get editarProducto;

  /// No description provided for @editarObservaciones.
  ///
  /// In es, this message translates to:
  /// **'Observaciones para los operadores'**
  String get editarObservaciones;

  /// No description provided for @editarPrecio.
  ///
  /// In es, this message translates to:
  /// **'Precio por hectárea'**
  String get editarPrecio;

  /// No description provided for @editarJustificacion.
  ///
  /// In es, this message translates to:
  /// **'¿Por qué este precio?'**
  String get editarJustificacion;

  /// No description provided for @editarHectareasInvalidas.
  ///
  /// In es, this message translates to:
  /// **'Escribe las hectáreas a fumigar, mayores que cero.'**
  String get editarHectareasInvalidas;

  /// No description provided for @editarPrecioInvalido.
  ///
  /// In es, this message translates to:
  /// **'Escribe un precio por hectárea mayor que cero.'**
  String get editarPrecioInvalido;

  /// No description provided for @editarConfirmarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Guardar los cambios?'**
  String get editarConfirmarTitulo;

  /// No description provided for @editarConfirmarOfertas.
  ///
  /// In es, this message translates to:
  /// **'Esta solicitud ya tiene ofertas. Si cambias la propiedad, las hectáreas, el tipo de aplicación, el cultivo, el número de aplicaciones o el tipo de insumo, las ofertas se anularán. Cualquier otro cambio las deja vigentes.'**
  String get editarConfirmarOfertas;

  /// No description provided for @editarConfirmarFondo.
  ///
  /// In es, this message translates to:
  /// **'Las ofertas recibidas se anularán y avisaremos a los operadores para que vuelvan a ofertar.'**
  String get editarConfirmarFondo;

  /// No description provided for @editarConfirmarMenor.
  ///
  /// In es, this message translates to:
  /// **'Los operadores que ya ofertaron verán el cambio y sus ofertas siguen vigentes.'**
  String get editarConfirmarMenor;

  /// No description provided for @editarPropiedad.
  ///
  /// In es, this message translates to:
  /// **'Propiedad'**
  String get editarPropiedad;

  /// No description provided for @editarTipoAplicacion.
  ///
  /// In es, this message translates to:
  /// **'Tipo de aplicación'**
  String get editarTipoAplicacion;

  /// No description provided for @editarAplicacionHerbicida.
  ///
  /// In es, this message translates to:
  /// **'Herbicida'**
  String get editarAplicacionHerbicida;

  /// No description provided for @editarAplicacionInsecticida.
  ///
  /// In es, this message translates to:
  /// **'Insecticida'**
  String get editarAplicacionInsecticida;

  /// No description provided for @editarAplicacionFungicida.
  ///
  /// In es, this message translates to:
  /// **'Fungicida'**
  String get editarAplicacionFungicida;

  /// No description provided for @editarAplicacionFertilizanteFoliar.
  ///
  /// In es, this message translates to:
  /// **'Fertilizante foliar'**
  String get editarAplicacionFertilizanteFoliar;

  /// No description provided for @editarAplicacionDesecante.
  ///
  /// In es, this message translates to:
  /// **'Desecante'**
  String get editarAplicacionDesecante;

  /// No description provided for @editarAplicacionOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get editarAplicacionOtro;

  /// No description provided for @editarAportaProducto.
  ///
  /// In es, this message translates to:
  /// **'Quién pone el producto'**
  String get editarAportaProducto;

  /// No description provided for @editarAportaCliente.
  ///
  /// In es, this message translates to:
  /// **'Lo pongo yo'**
  String get editarAportaCliente;

  /// No description provided for @editarAportaProveedor.
  ///
  /// In es, this message translates to:
  /// **'Lo pone el operador'**
  String get editarAportaProveedor;

  /// No description provided for @editarFechaLimiteElegir.
  ///
  /// In es, this message translates to:
  /// **'Elegir fecha'**
  String get editarFechaLimiteElegir;

  /// No description provided for @editarNoEditable.
  ///
  /// In es, this message translates to:
  /// **'Ya no se puede cambiar'**
  String get editarNoEditable;

  /// No description provided for @editarOfertasAnuladas.
  ///
  /// In es, this message translates to:
  /// **'Las ofertas recibidas se anularán y avisaremos a los operadores.'**
  String get editarOfertasAnuladas;

  /// No description provided for @editarErrorNoPermitida.
  ///
  /// In es, this message translates to:
  /// **'Esta solicitud ya no se puede editar. Actualiza la pantalla para ver cómo está.'**
  String get editarErrorNoPermitida;

  /// No description provided for @editarErrorNoEncontrada.
  ///
  /// In es, this message translates to:
  /// **'No encontramos esta solicitud o el terreno elegido. Puede haber cambiado.'**
  String get editarErrorNoEncontrada;

  /// No description provided for @editarErrorCuentaNoAprobada.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta no puede gestionar solicitudes por ahora. Revisa el estado de la verificación.'**
  String get editarErrorCuentaNoAprobada;

  /// No description provided for @editarErrorRegla.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar: {motivo}. Corrígelo y vuelve a intentarlo.'**
  String editarErrorRegla(String motivo);

  /// No description provided for @moderacionMenu.
  ///
  /// In es, this message translates to:
  /// **'Más opciones del chat'**
  String get moderacionMenu;

  /// No description provided for @moderacionReportarConversacion.
  ///
  /// In es, this message translates to:
  /// **'Reportar conversación'**
  String get moderacionReportarConversacion;

  /// No description provided for @moderacionBloquear.
  ///
  /// In es, this message translates to:
  /// **'Bloquear'**
  String get moderacionBloquear;

  /// No description provided for @moderacionReportarMensaje.
  ///
  /// In es, this message translates to:
  /// **'Reportar mensaje'**
  String get moderacionReportarMensaje;

  /// No description provided for @moderacionReportarMensajeFoto.
  ///
  /// In es, this message translates to:
  /// **'Reportar foto'**
  String get moderacionReportarMensajeFoto;

  /// No description provided for @moderacionYaReportasteMensaje.
  ///
  /// In es, this message translates to:
  /// **'Ya reportaste este mensaje'**
  String get moderacionYaReportasteMensaje;

  /// No description provided for @moderacionMensajeOculto.
  ///
  /// In es, this message translates to:
  /// **'Mensaje oculto por moderación.'**
  String get moderacionMensajeOculto;

  /// No description provided for @moderacionTituloReportarMensaje.
  ///
  /// In es, this message translates to:
  /// **'Reportar este mensaje'**
  String get moderacionTituloReportarMensaje;

  /// No description provided for @moderacionTituloReportarConversacion.
  ///
  /// In es, this message translates to:
  /// **'Reportar esta conversación'**
  String get moderacionTituloReportarConversacion;

  /// No description provided for @moderacionIntroReporte.
  ///
  /// In es, this message translates to:
  /// **'Elige qué pasó. No le diremos a la otra persona quién reportó.'**
  String get moderacionIntroReporte;

  /// No description provided for @moderacionMotivoAcoso.
  ///
  /// In es, this message translates to:
  /// **'Acoso o insultos'**
  String get moderacionMotivoAcoso;

  /// No description provided for @moderacionMotivoAmenazas.
  ///
  /// In es, this message translates to:
  /// **'Amenazas'**
  String get moderacionMotivoAmenazas;

  /// No description provided for @moderacionMotivoContenidoSexualOViolento.
  ///
  /// In es, this message translates to:
  /// **'Contenido sexual o violento'**
  String get moderacionMotivoContenidoSexualOViolento;

  /// No description provided for @moderacionMotivoDatosDeTerceros.
  ///
  /// In es, this message translates to:
  /// **'Datos de terceros sin permiso'**
  String get moderacionMotivoDatosDeTerceros;

  /// No description provided for @moderacionMotivoEstafa.
  ///
  /// In es, this message translates to:
  /// **'Estafa o solicitud de pago fuera de la app'**
  String get moderacionMotivoEstafa;

  /// No description provided for @moderacionMotivoSuplantacion.
  ///
  /// In es, this message translates to:
  /// **'Se hace pasar por otra persona'**
  String get moderacionMotivoSuplantacion;

  /// No description provided for @moderacionMotivoOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro motivo'**
  String get moderacionMotivoOtro;

  /// No description provided for @moderacionDetalleEtiqueta.
  ///
  /// In es, this message translates to:
  /// **'Detalle (opcional)'**
  String get moderacionDetalleEtiqueta;

  /// No description provided for @moderacionDetalleAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cuéntanos qué pasó, si quieres.'**
  String get moderacionDetalleAyuda;

  /// No description provided for @moderacionConsentimiento.
  ///
  /// In es, this message translates to:
  /// **'Soporte podrá leer los mensajes reportados'**
  String get moderacionConsentimiento;

  /// No description provided for @moderacionConsentimientoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Al reportar, aceptas que el equipo de soporte lea solo lo que reportas y los mensajes cercanos, para revisarlo.'**
  String get moderacionConsentimientoDetalle;

  /// No description provided for @moderacionEnviarReporte.
  ///
  /// In es, this message translates to:
  /// **'Enviar reporte'**
  String get moderacionEnviarReporte;

  /// No description provided for @moderacionReporteEnviado.
  ///
  /// In es, this message translates to:
  /// **'Reporte enviado. Soporte lo revisará.'**
  String get moderacionReporteEnviado;

  /// No description provided for @moderacionBloquearTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Bloquear a esta persona?'**
  String get moderacionBloquearTitulo;

  /// No description provided for @moderacionBloquearExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Se cierra este chat para los dos y dejan de verse sus solicitudes, ofertas y notificaciones. La otra parte no recibe ninguna notificación del bloqueo. Un trabajo en marcha sigue su curso.'**
  String get moderacionBloquearExplicacion;

  /// No description provided for @moderacionBloquearConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Bloquear'**
  String get moderacionBloquearConfirmar;

  /// No description provided for @moderacionBloqueado.
  ///
  /// In es, this message translates to:
  /// **'Listo, bloqueaste a esta persona.'**
  String get moderacionBloqueado;

  /// No description provided for @moderacionDesbloquear.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear'**
  String get moderacionDesbloquear;

  /// No description provided for @moderacionDesbloqueado.
  ///
  /// In es, this message translates to:
  /// **'Desbloqueaste a esta persona.'**
  String get moderacionDesbloqueado;

  /// No description provided for @moderacionChatCerrado.
  ///
  /// In es, this message translates to:
  /// **'Este chat está cerrado.'**
  String get moderacionChatCerrado;

  /// No description provided for @moderacionErrorSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Revisa tu señal y vuelve a intentarlo.'**
  String get moderacionErrorSinConexion;

  /// No description provided for @moderacionErrorChatCerrado.
  ///
  /// In es, this message translates to:
  /// **'El chat ya está cerrado. Lo actualizamos.'**
  String get moderacionErrorChatCerrado;

  /// No description provided for @moderacionErrorMensajeNoReportable.
  ///
  /// In es, this message translates to:
  /// **'Este mensaje no se puede reportar.'**
  String get moderacionErrorMensajeNoReportable;

  /// No description provided for @moderacionErrorConsentimiento.
  ///
  /// In es, this message translates to:
  /// **'Marca la casilla para que soporte pueda leer lo que reportas.'**
  String get moderacionErrorConsentimiento;

  /// No description provided for @moderacionErrorMotivo.
  ///
  /// In es, this message translates to:
  /// **'Elige un motivo de la lista.'**
  String get moderacionErrorMotivo;

  /// No description provided for @moderacionErrorLimite.
  ///
  /// In es, this message translates to:
  /// **'Hiciste muchos intentos seguidos. Espera un momento y vuelve a intentarlo.'**
  String get moderacionErrorLimite;

  /// No description provided for @moderacionErrorNoEncontrado.
  ///
  /// In es, this message translates to:
  /// **'Ya no encontramos esto. Actualiza el chat.'**
  String get moderacionErrorNoEncontrado;

  /// No description provided for @moderacionErrorOtro.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completarlo. Vuelve a intentarlo en un momento.'**
  String get moderacionErrorOtro;

  /// No description provided for @bloqueadosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Usuarios bloqueados'**
  String get bloqueadosTitulo;

  /// No description provided for @bloqueadosDetalle.
  ///
  /// In es, this message translates to:
  /// **'Personas que bloqueaste en el chat'**
  String get bloqueadosDetalle;

  /// No description provided for @bloqueadosVacioTitulo.
  ///
  /// In es, this message translates to:
  /// **'No bloqueaste a nadie'**
  String get bloqueadosVacioTitulo;

  /// No description provided for @bloqueadosVacioDetalle.
  ///
  /// In es, this message translates to:
  /// **'Para bloquear a alguien, abre el chat de un trabajo, toca el menú ⋮ y elige «Bloquear». Aquí verás a esa persona y podrás desbloquearla cuando quieras.'**
  String get bloqueadosVacioDetalle;

  /// No description provided for @bloqueadosDesde.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado el {fecha}'**
  String bloqueadosDesde(String fecha);

  /// No description provided for @bloqueadosDesbloquearSemantica.
  ///
  /// In es, this message translates to:
  /// **'Desbloquear a {nombre}'**
  String bloqueadosDesbloquearSemantica(String nombre);

  /// No description provided for @bloqueadosQueNoCargo.
  ///
  /// In es, this message translates to:
  /// **'los usuarios bloqueados'**
  String get bloqueadosQueNoCargo;

  /// No description provided for @versionesVigente.
  ///
  /// In es, this message translates to:
  /// **'Vigente'**
  String get versionesVigente;

  /// No description provided for @versionesPendiente.
  ///
  /// In es, this message translates to:
  /// **'Pendiente de verificación'**
  String get versionesPendiente;

  /// No description provided for @versionesRechazado.
  ///
  /// In es, this message translates to:
  /// **'Rechazado'**
  String get versionesRechazado;

  /// No description provided for @versionesSinRevisar.
  ///
  /// In es, this message translates to:
  /// **'En revisión'**
  String get versionesSinRevisar;

  /// No description provided for @versionesVencido.
  ///
  /// In es, this message translates to:
  /// **'Vencido'**
  String get versionesVencido;

  /// No description provided for @versionesVigenteSigue.
  ///
  /// In es, this message translates to:
  /// **'Tu documento vigente sigue siendo válido hasta que la oficina verifique el nuevo.'**
  String get versionesVigenteSigue;

  /// No description provided for @versionesTamano.
  ///
  /// In es, this message translates to:
  /// **'{tamano} MB'**
  String versionesTamano(String tamano);

  /// No description provided for @versionesAnular.
  ///
  /// In es, this message translates to:
  /// **'Anular'**
  String get versionesAnular;

  /// No description provided for @versionesPdf.
  ///
  /// In es, this message translates to:
  /// **'Archivo PDF'**
  String get versionesPdf;

  /// No description provided for @versionesImagen.
  ///
  /// In es, this message translates to:
  /// **'Imagen'**
  String get versionesImagen;

  /// No description provided for @versionesMotivo.
  ///
  /// In es, this message translates to:
  /// **'Motivo: {motivo}'**
  String versionesMotivo(String motivo);

  /// Título de la pantalla 1 del registro.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo te llamas?'**
  String get registroCelularNombreTitulo;

  /// Texto de apoyo de la pantalla del nombre: explica por qué se pide y dónde queda hasta crear la cuenta.
  ///
  /// In es, this message translates to:
  /// **'Lo usamos para tu cuenta. Por ahora solo se guarda en este teléfono.'**
  String get registroCelularNombreApoyo;

  /// Etiqueta del campo de nombre del registro.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get registroCelularNombreEtiqueta;

  /// Etiqueta del campo de apellido del registro.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get registroCelularApellidoEtiqueta;

  /// Error bajo el campo de nombre cuando está vacío.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu nombre.'**
  String get registroCelularNombreVacio;

  /// Error bajo el campo de apellido cuando está vacío.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu apellido.'**
  String get registroCelularApellidoVacio;

  /// Error bajo el campo de nombre o apellido que pasa el máximo de 80 caracteres.
  ///
  /// In es, this message translates to:
  /// **'Es muy largo. Usa {maximo} caracteres o menos.'**
  String registroCelularDemasiadoLargo(int maximo);

  /// Etiqueta del campo de correo del acceso.
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get accesoCorreoEtiqueta;

  /// Ayuda bajo el campo de correo del acceso.
  ///
  /// In es, this message translates to:
  /// **'Te llegará un correo con el código.'**
  String get accesoCorreoAyuda;

  /// Error bajo el campo de correo cuando está vacío.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu correo.'**
  String get accesoCorreoVacio;

  /// Error bajo el campo de correo cuando la forma no es válida.
  ///
  /// In es, this message translates to:
  /// **'Revisa el correo: debe tener la forma nombre@dominio.com.'**
  String get accesoCorreoNoValido;

  /// Título del paso del registro donde se escribe el correo que recibe el código (ADR 0053).
  ///
  /// In es, this message translates to:
  /// **'¿Cuál es tu correo?'**
  String get registroCelularTitulo;

  /// Texto de apoyo del paso del correo del registro.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código a tu correo. Tu celular queda como dato de contacto.'**
  String get registroCelularApoyo;

  /// Etiqueta del campo de celular del registro.
  ///
  /// In es, this message translates to:
  /// **'Tu número de celular'**
  String get registroCelularEtiqueta;

  /// No description provided for @registroCelularContactoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Lo verá la otra parte solo cuando acuerden un trabajo.'**
  String get registroCelularContactoAyuda;

  /// No description provided for @registroContactoTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo te contactamos?'**
  String get registroContactoTitulo;

  /// No description provided for @registroDatosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tus datos'**
  String get registroDatosTitulo;

  /// No description provided for @registroContactoApoyo.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código a tu correo.'**
  String get registroContactoApoyo;

  /// No description provided for @registroContactoYaRegistrado.
  ///
  /// In es, this message translates to:
  /// **'Este celular, correo o cédula ya tiene una cuenta en esta app. Ingresa con ella o usa otros datos.'**
  String get registroContactoYaRegistrado;

  /// No description provided for @editarDatosCelularEnUso.
  ///
  /// In es, this message translates to:
  /// **'Este celular ya tiene una cuenta en esta app. Ingresa con ella o usa otro número.'**
  String get editarDatosCelularEnUso;

  /// Prefijo de Bolivia que se muestra antes del campo de celular.
  ///
  /// In es, this message translates to:
  /// **'+591'**
  String get registroCelularPrefijo;

  /// Ayuda bajo el campo de celular: cómo escribir un número de otro país.
  ///
  /// In es, this message translates to:
  /// **'Escribe los 8 dígitos. Para otro país, empieza con + y el código del país.'**
  String get registroCelularAyuda;

  /// Error bajo el campo de celular cuando está vacío.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu número de celular.'**
  String get registroCelularVacio;

  /// Error bajo el campo de celular cuando el servidor dice que el número no es válido.
  ///
  /// In es, this message translates to:
  /// **'Revisa el número: escribe los 8 dígitos o empieza con + y el código del país.'**
  String get registroCelularNoValido;

  /// Ayuda bajo el campo obligatorio del celular de contacto en el registro: no se verifica (ADR 0053).
  ///
  /// In es, this message translates to:
  /// **'Es tu número de contacto. No necesitas verificarlo.'**
  String get registroOtroContactoAyuda;

  /// Botón principal de la pantalla del celular: pide el envío del código.
  ///
  /// In es, this message translates to:
  /// **'Enviar código'**
  String get registroCelularEnviarCodigo;

  /// Texto de apoyo de «Escribe el código»; el número va como placeholder.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un código de 6 dígitos a {telefono}.'**
  String codigoCelularApoyo(String telefono);

  /// Etiqueta semántica (lector de pantalla) del campo de los 6 dígitos.
  ///
  /// In es, this message translates to:
  /// **'Código de 6 dígitos'**
  String get codigoCelularCampoSemantica;

  /// Etiqueta semántica de cada casilla del código de verificación.
  ///
  /// In es, this message translates to:
  /// **'Dígito {numero} de {total}'**
  String codigoCasillaSemantica(int numero, int total);

  /// Botón para pedir un código nuevo; se habilita cuando lo indica el servidor.
  ///
  /// In es, this message translates to:
  /// **'Enviar otro código'**
  String get codigoCelularEnviarOtro;

  /// Cuenta regresiva del reenvío; los segundos los entrega el servidor.
  ///
  /// In es, this message translates to:
  /// **'Podrás pedir otro código en {segundos, plural, =1{1 segundo} other{{segundos} segundos}}'**
  String codigoCelularReenvioEn(int segundos);

  /// Acción de «Escribe el código»: vuelve a escribir el correo.
  ///
  /// In es, this message translates to:
  /// **'Cambiar correo'**
  String get codigoCelularCambiarNumero;

  /// Estado de carga al pedir el envío del código.
  ///
  /// In es, this message translates to:
  /// **'Enviando código…'**
  String get codigoCelularEnviando;

  /// Estado de carga al verificar el código.
  ///
  /// In es, this message translates to:
  /// **'Verificando tu código…'**
  String get codigoCelularVerificando;

  /// Error 429 cuando la espera se expresa en minutos (Retry-After).
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Podrás volver a intentarlo en {minutos, plural, =1{1 minuto} other{{minutos} minutos}}.'**
  String codigoCelularDemasiadosMinutos(int minutos);

  /// Error 429 cuando la espera se expresa en segundos (Retry-After).
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Podrás volver a intentarlo en {segundos, plural, =1{1 segundo} other{{segundos} segundos}}.'**
  String codigoCelularDemasiadosSegundos(int segundos);

  /// Error 503 canal_no_disponible. Va con «Reintentar» y, si el servidor ofrece otro canal, esa opción.
  ///
  /// In es, this message translates to:
  /// **'No pudimos enviar el código por ahora; no es un problema de tu cuenta.'**
  String get codigoCelularCanalNoDisponible;

  /// Botón principal tras un código rechazado o una falla al verificarlo
  ///
  /// In es, this message translates to:
  /// **'Verificar código'**
  String get codigoCelularVerificar;

  /// Bajo las casillas cuando pasó el vencimiento que dio el servidor
  ///
  /// In es, this message translates to:
  /// **'El código venció. Pide uno nuevo.'**
  String get codigoCelularVencido;

  /// Aviso de vencimiento; el tiempo restante lo formatea la pantalla.
  ///
  /// In es, this message translates to:
  /// **'El código vence en {tiempo}.'**
  String codigoCelularVence(String tiempo);

  /// Aviso bajo el campo de celular cuando el servidor pide verificar el celular de nuevo antes de crear la cuenta.
  ///
  /// In es, this message translates to:
  /// **'Tu verificación venció. Pide un código nuevo para crear tu cuenta.'**
  String get registroCelularTokenInvalido;

  /// Título de la pantalla de ingreso: el código llega solo al correo (ADR 0053).
  ///
  /// In es, this message translates to:
  /// **'Ingresa con tu correo'**
  String get entradaCelularTitulo;

  /// Texto de apoyo de la entrada por celular.
  ///
  /// In es, this message translates to:
  /// **'Te enviaremos un código a tu correo para confirmar que es tuyo.'**
  String get entradaCelularApoyo;

  /// Enlace de la entrada por celular que abre el registro (nombre, celular y código).
  ///
  /// In es, this message translates to:
  /// **'¿No tienes cuenta? Crear cuenta'**
  String get entradaCelularCrearCuenta;

  /// Aviso bajo el campo de celular cuando el servidor pide verificar el celular de nuevo antes de entrar.
  ///
  /// In es, this message translates to:
  /// **'Tu verificación venció. Pide un código nuevo para ingresar.'**
  String get entradaCelularTokenInvalido;

  /// 403 cuenta_deshabilitada al entrar con el celular.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta está deshabilitada. Escribe a soporte para revisarla.'**
  String get entradaCelularCuentaDeshabilitada;

  /// 409 telefono_en_conflicto al entrar con el celular.
  ///
  /// In es, this message translates to:
  /// **'No se puede ingresar con este correo. Escribe a soporte para resolverlo.'**
  String get entradaCelularTelefonoEnConflicto;

  /// El número tiene cuenta, pero de otra app (p. ej. operador).
  ///
  /// In es, this message translates to:
  /// **'Este correo no tiene una cuenta en esta app.'**
  String get entradaCelularCuentaAjena;

  /// Etiqueta del campo opcional de la empresa en el registro del cliente.
  ///
  /// In es, this message translates to:
  /// **'Razón social (opcional)'**
  String get registroEmpresaCliente;

  /// Etiqueta del campo opcional de la empresa en el registro del operador.
  ///
  /// In es, this message translates to:
  /// **'Empresa (opcional)'**
  String get registroEmpresaOperador;

  /// Al abrir la app con un registro a medias guardado en el teléfono.
  ///
  /// In es, this message translates to:
  /// **'¿Deseas continuar con el registro de {nombre}?'**
  String registroRetomarTitulo(String nombre);

  /// Apoyo del aviso para retomar el registro.
  ///
  /// In es, this message translates to:
  /// **'Guardamos tus datos en este teléfono para que no tengas que escribirlos otra vez.'**
  String get registroRetomarApoyo;

  /// Retoma el registro en la verificación del celular guardado.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get registroRetomarContinuar;

  /// Retoma el registro corrigiendo nombre y apellido.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get registroRetomarEditar;

  /// Borra el registro guardado y muestra la entrada por celular.
  ///
  /// In es, this message translates to:
  /// **'No soy yo'**
  String get registroRetomarNoSoyYo;

  /// Fila del perfil y título de la pantalla con el celular y el correo de la cuenta.
  ///
  /// In es, this message translates to:
  /// **'Recuperar tu cuenta'**
  String get recuperarCuentaTitulo;

  /// Detalle de la fila «Recuperar tu cuenta» del perfil.
  ///
  /// In es, this message translates to:
  /// **'Tu correo para ingresar y tu celular de contacto'**
  String get recuperarCuentaFilaDetalle;

  /// Para qué sirve tener celular y correo verificados.
  ///
  /// In es, this message translates to:
  /// **'Entras con un código que llega a tu correo. Tu celular es el dato de contacto: para cambiarlo, comunícate con la oficina.'**
  String get recuperarCuentaExplicacion;

  /// Rótulo de la fila del celular en «Recuperar tu cuenta».
  ///
  /// In es, this message translates to:
  /// **'Celular'**
  String get recuperarCuentaCelular;

  /// Rótulo de la fila del correo en «Recuperar tu cuenta».
  ///
  /// In es, this message translates to:
  /// **'Correo'**
  String get recuperarCuentaCorreo;

  /// Estado: el servidor marcó el contacto como verificado.
  ///
  /// In es, this message translates to:
  /// **'Verificado'**
  String get recuperarCuentaVerificado;

  /// Estado: el contacto existe pero falta confirmarlo con un código.
  ///
  /// In es, this message translates to:
  /// **'Sin verificar'**
  String get recuperarCuentaSinVerificar;

  /// Estado: la cuenta no tiene ese contacto.
  ///
  /// In es, this message translates to:
  /// **'Sin agregar'**
  String get recuperarCuentaSinAgregar;

  /// Detalle de la fila: el contacto y su estado.
  ///
  /// In es, this message translates to:
  /// **'{contacto} · {estado}'**
  String recuperarCuentaContactoEstado(String contacto, String estado);

  /// Estado del celular en «Recuperar tu cuenta»: no se verifica, es solo contacto.
  ///
  /// In es, this message translates to:
  /// **'Dato de contacto'**
  String get recuperarCuentaCelularContacto;

  /// Título del paso para agregar, cambiar o verificar el correo.
  ///
  /// In es, this message translates to:
  /// **'Tu correo'**
  String get recuperarCuentaCorreoTitulo;

  /// Explica el paso del correo.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu correo. Te enviamos un código para confirmar que es tuyo.'**
  String get recuperarCuentaCorreoDetalle;

  /// Botón que confirma el código del contacto.
  ///
  /// In es, this message translates to:
  /// **'Confirmar'**
  String get recuperarCuentaConfirmar;

  /// Éxito al verificar el correo.
  ///
  /// In es, this message translates to:
  /// **'Tu correo quedó verificado'**
  String get recuperarCuentaCorreoListo;

  /// Botón que cierra el paso verificado.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get recuperarCuentaVolverAlPerfil;

  /// Error al leer el celular y el correo; toca para reintentar.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tus datos. {motivo}'**
  String recuperarCuentaReintentar(String motivo);

  /// 409 correo_en_uso.
  ///
  /// In es, this message translates to:
  /// **'Este correo ya tiene una cuenta en esta app. Ingresa con ella o usa otro correo.'**
  String get cuentaFallaCorreoEnUso;

  /// 409 correo_ya_verificado.
  ///
  /// In es, this message translates to:
  /// **'Ese correo ya está verificado en tu cuenta.'**
  String get cuentaFallaCorreoYaVerificado;

  /// Título de la pantalla que bloquea una versión de la app más vieja que la mínima.
  ///
  /// In es, this message translates to:
  /// **'Actualiza AgroYa'**
  String get versionActualizaTitulo;

  /// No description provided for @versionActualizaTexto.
  ///
  /// In es, this message translates to:
  /// **'Esta versión ya no funciona. Actualiza la app para seguir.'**
  String get versionActualizaTexto;

  /// No description provided for @versionActualizaAccion.
  ///
  /// In es, this message translates to:
  /// **'Actualizar'**
  String get versionActualizaAccion;

  /// Aviso no bloqueante de versión recomendada.
  ///
  /// In es, this message translates to:
  /// **'Hay una versión nueva de AgroYa'**
  String get versionNuevaTitulo;

  /// No description provided for @versionNuevaAhoraNo.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get versionNuevaAhoraNo;

  /// No description provided for @estadoCuentaTerminaRegistroDetalle.
  ///
  /// In es, this message translates to:
  /// **'Completa lo que falta para que la oficina de AgroYa pueda aprobar tu cuenta.'**
  String get estadoCuentaTerminaRegistroDetalle;

  /// No description provided for @estadoCuentaPastillaFaltaAlgo.
  ///
  /// In es, this message translates to:
  /// **'Falta completar'**
  String get estadoCuentaPastillaFaltaAlgo;

  /// No description provided for @estadoCuentaEnRevisionOficinaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ya enviaste todo lo que se pide. La oficina de AgroYa está revisando tu cuenta y no tienes que hacer nada más. Te avisamos cuando termine.'**
  String get estadoCuentaEnRevisionOficinaDetalle;

  /// No description provided for @estadoCuentaRechazadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Corrige lo que te indicamos y vuelve a subir lo que haga falta.'**
  String get estadoCuentaRechazadaDetalle;

  /// No description provided for @estadoCuentaSuspendidaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Mientras dure la suspensión no puedes operar en AgroYa. Escríbenos si necesitas ayuda.'**
  String get estadoCuentaSuspendidaDetalle;

  /// No description provided for @estadoCuentaAprobadaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta está aprobada'**
  String get estadoCuentaAprobadaTitulo;

  /// No description provided for @estadoCuentaAprobadaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ya puedes usar todo en AgroYa.'**
  String get estadoCuentaAprobadaDetalle;

  /// No description provided for @estadoCuentaNadaFalta.
  ///
  /// In es, this message translates to:
  /// **'No te falta nada'**
  String get estadoCuentaNadaFalta;

  /// No description provided for @estadoCuentaNadaPorAhora.
  ///
  /// In es, this message translates to:
  /// **'Nada por ahora'**
  String get estadoCuentaNadaPorAhora;

  /// No description provided for @estadoCuentaNadaPorAhoraDetalle.
  ///
  /// In es, this message translates to:
  /// **'La oficina está revisando tu cuenta. No tienes que hacer nada más.'**
  String get estadoCuentaNadaPorAhoraDetalle;

  /// No description provided for @estadoCuentaSinDocumentosPendientes.
  ///
  /// In es, this message translates to:
  /// **'No tienes documentos por subir.'**
  String get estadoCuentaSinDocumentosPendientes;

  /// No description provided for @estadoCuentaEnviadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Enviado. La oficina lo está revisando.'**
  String get estadoCuentaEnviadoDetalle;

  /// No description provided for @estadoCuentaDocumentoIdentidad.
  ///
  /// In es, this message translates to:
  /// **'Documento de identidad'**
  String get estadoCuentaDocumentoIdentidad;

  /// No description provided for @cuentaEnRevisionPublicar.
  ///
  /// In es, this message translates to:
  /// **'Podrás publicar solicitudes cuando la oficina apruebe tu cuenta. Mientras tanto puedes ver tus propiedades y preparar lo que necesites.'**
  String get cuentaEnRevisionPublicar;

  /// No description provided for @estadoCuentaRechazadoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Rechazado: {motivo}. Tócalo para enviarlo de nuevo.'**
  String estadoCuentaRechazadoDetalle(String motivo);

  /// No description provided for @estadoCuentaRechazadoSinMotivo.
  ///
  /// In es, this message translates to:
  /// **'Rechazado. Tócalo para enviarlo de nuevo.'**
  String get estadoCuentaRechazadoSinMotivo;

  /// No description provided for @estadoCuentaTusDrones.
  ///
  /// In es, this message translates to:
  /// **'Tus drones'**
  String get estadoCuentaTusDrones;

  /// No description provided for @estadoCuentaDronSinFotos.
  ///
  /// In es, this message translates to:
  /// **'Falta subir sus fotos'**
  String get estadoCuentaDronSinFotos;

  /// No description provided for @estadoCuentaDronSinFotosNoImpide.
  ///
  /// In es, this message translates to:
  /// **'Falta subir sus fotos. No te impide trabajar'**
  String get estadoCuentaDronSinFotosNoImpide;

  /// No description provided for @estadoCuentaDronRechazado.
  ///
  /// In es, this message translates to:
  /// **'Rechazado. Tócalo para corregirlo'**
  String get estadoCuentaDronRechazado;

  /// No description provided for @estadoCuentaDronRechazadoMotivo.
  ///
  /// In es, this message translates to:
  /// **'Rechazado: {motivo}. Tócalo para corregirlo'**
  String estadoCuentaDronRechazadoMotivo(String motivo);

  /// No description provided for @estadoCuentaDronEnRevision.
  ///
  /// In es, this message translates to:
  /// **'En revisión. Tu cuenta sigue aprobada: solo se revisa este dron'**
  String get estadoCuentaDronEnRevision;

  /// No description provided for @estadoCuentaNoAptoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Por qué todavía no puedes ofertar'**
  String get estadoCuentaNoAptoTitulo;

  /// No description provided for @estadoCuentaNoAptoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Todavía no puedes ofertar. Abajo te decimos por qué.'**
  String get estadoCuentaNoAptoDetalle;

  /// No description provided for @cuentaAvisoNoAptoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no puedes ofertar'**
  String get cuentaAvisoNoAptoTitulo;

  /// No description provided for @cuentaNoAptoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta de operador todavía no está aprobada.'**
  String get cuentaNoAptoCuenta;

  /// No description provided for @cuentaNoAptoDron.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes un dron aprobado para ofertar.'**
  String get cuentaNoAptoDron;

  /// No description provided for @cuentaNoAptoDocumentos.
  ///
  /// In es, this message translates to:
  /// **'La oficina todavía no aprobó todos tus documentos.'**
  String get cuentaNoAptoDocumentos;

  /// No description provided for @cuentaNoAptoSinDron.
  ///
  /// In es, this message translates to:
  /// **'Falta registrar tu dron.'**
  String get cuentaNoAptoSinDron;

  /// No description provided for @cuentaNoAptoSinEquipo.
  ///
  /// In es, this message translates to:
  /// **'Tu dron todavía no está asignado a un operador. Escribe a soporte.'**
  String get cuentaNoAptoSinEquipo;

  /// No description provided for @cuentaNoAptoVigencia.
  ///
  /// In es, this message translates to:
  /// **'Tu equipo de operador y dron no está vigente. Escribe a soporte.'**
  String get cuentaNoAptoVigencia;

  /// No description provided for @cuentaNoAptoOtro.
  ///
  /// In es, this message translates to:
  /// **'Falta algo en tu cuenta. Escribe a soporte.'**
  String get cuentaNoAptoOtro;

  /// No description provided for @proveedorDronPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Principal'**
  String get proveedorDronPrincipal;

  /// No description provided for @proveedorDronPrincipalSemantica.
  ///
  /// In es, this message translates to:
  /// **'Dron principal'**
  String get proveedorDronPrincipalSemantica;

  /// No description provided for @proveedorDronPrincipalExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Con tu dron principal ofertas y es el que ve el cliente. Cambiarlo no afecta tus ofertas enviadas ni tus trabajos en marcha.'**
  String get proveedorDronPrincipalExplicacion;

  /// No description provided for @proveedorDronUsarPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Usar como principal'**
  String get proveedorDronUsarPrincipal;

  /// No description provided for @proveedorDronCambiandoPrincipal.
  ///
  /// In es, this message translates to:
  /// **'Cambiando…'**
  String get proveedorDronCambiandoPrincipal;

  /// No description provided for @proveedorDronPrincipalCambiado.
  ///
  /// In es, this message translates to:
  /// **'Ahora ofertas con {dron}.'**
  String proveedorDronPrincipalCambiado(String dron);

  /// No description provided for @proveedorDronSoloEsteEnRevision.
  ///
  /// In es, this message translates to:
  /// **'Solo este dron está en revisión. Mientras tanto sigues ofertando con tu dron principal.'**
  String get proveedorDronSoloEsteEnRevision;

  /// No description provided for @proveedorDronPrincipalNoAprobado.
  ///
  /// In es, this message translates to:
  /// **'Este dron ya no está aprobado. Solo un dron aprobado puede ser el principal.'**
  String get proveedorDronPrincipalNoAprobado;

  /// No description provided for @proveedorDronPrincipalEnOtroEquipo.
  ///
  /// In es, this message translates to:
  /// **'Este dron lo usa otro operador de tu empresa. Elige otro.'**
  String get proveedorDronPrincipalEnOtroEquipo;

  /// No description provided for @proveedorDronPrincipalCuentaNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta no puede cambiar de dron principal en este momento. Revisa el estado de tu cuenta.'**
  String get proveedorDronPrincipalCuentaNoDisponible;

  /// No description provided for @proveedorDronPrincipalNoEncontrado.
  ///
  /// In es, this message translates to:
  /// **'No encontramos este dron entre los tuyos.'**
  String get proveedorDronPrincipalNoEncontrado;

  /// No description provided for @proveedorDronPrincipalSoloTitular.
  ///
  /// In es, this message translates to:
  /// **'Solo el titular de la cuenta puede elegir el dron principal.'**
  String get proveedorDronPrincipalSoloTitular;

  /// No description provided for @proveedorDronPrincipalSinRed.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. No pudimos confirmar el cambio. Vuelve a intentarlo cuando tengas señal.'**
  String get proveedorDronPrincipalSinRed;

  /// No description provided for @proveedorDronPrincipalError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cambiar tu dron principal. Vuelve a intentarlo.'**
  String get proveedorDronPrincipalError;

  /// No description provided for @estadoCuentaVer.
  ///
  /// In es, this message translates to:
  /// **'Estado de tu cuenta'**
  String get estadoCuentaVer;

  /// No description provided for @estadoCuentaVerDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tu aprobación y lo que falta'**
  String get estadoCuentaVerDetalle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
