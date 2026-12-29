// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get editarDatosNombreTitulo => 'Tu nombre';

  @override
  String get editarDatosNombreApoyo =>
      'Escríbelo como figura en tu cédula de identidad.';

  @override
  String get editarDatosCedulaTitulo => 'Cédula y número celular';

  @override
  String get editarDatosCedulaApoyo =>
      'Tu cédula de identidad y el número celular donde te contactamos.';

  @override
  String get editarDatosCompletar =>
      'Completa tu nombre y tu cédula de identidad para guardar tus datos.';

  @override
  String get editarDatosSolicitudAbierta =>
      'Tienes un cambio pendiente de revisión en la oficina. Cuando responda podrás pedir otro.';

  @override
  String get editarDatosMotivoEtiqueta => '¿Por qué lo cambias?';

  @override
  String get editarDatosMotivoAyuda =>
      'Tu cuenta ya está aprobada: la oficina revisa el cambio.';

  @override
  String get editarDatosMotivoCorto => 'Escribe al menos 10 caracteres.';

  @override
  String get editarDatosGuardar => 'Guardar';

  @override
  String get editarDatosEnviarSolicitud => 'Enviar a revisión';

  @override
  String get editarDatosGuardado => 'Datos guardados';

  @override
  String get editarDatosErrorGuardar =>
      'No pudimos guardar. Vuelve a intentarlo.';

  @override
  String get editarDatosPendienteTitulo => 'Cambio enviado a la oficina';

  @override
  String get editarDatosPendienteDetalle =>
      'Te avisaremos cuando lo revise. Mientras tanto, tus datos siguen como estaban.';

  @override
  String get editarDatosListo => 'Listo';

  @override
  String get registroCedulaEtiqueta => 'Cédula de identidad';

  @override
  String get registroCedulaMarcador => '1234567-1A LP';

  @override
  String get registroCedulaVacia => 'Escribe tu cédula de identidad.';

  @override
  String get registroCedulaNoValida => 'Escribe entre 4 y 20 caracteres.';

  @override
  String editarDatosRechazada(String motivo) {
    return 'La oficina rechazó tu último cambio: $motivo';
  }

  @override
  String get problemaTitulo => 'Reportar un problema';

  @override
  String get problemaPregunta => '¿Qué pasó?';

  @override
  String get problemaMotivoSemantica => 'Motivo del problema';

  @override
  String get problemaDetalleEtiqueta => 'Cuéntanos qué viste';

  @override
  String get problemaDetalleAyuda =>
      'Al menos una oración: dónde, cuándo y qué.';

  @override
  String get problemaSinConexion =>
      'Sin conexión. El reporte no se envió; vuelve a intentarlo cuando tengas señal.';

  @override
  String get problemaErrorEnvio =>
      'No pudimos enviar el reporte. Vuelve a intentarlo.';

  @override
  String get problemaAvisoSoporte =>
      'Soporte te responde en 24 horas hábiles. El operador también ve el reporte y puede responder.';

  @override
  String get problemaBotonEnviar => 'Enviar reporte';

  @override
  String get problemaBotonReintentar => 'Reintentar';

  @override
  String get problemaBotonVolver => 'Volver al servicio';

  @override
  String get problemaEnviadoTitulo => 'Recibimos tu reporte';

  @override
  String problemaEnviadoCaso(String numero, String motivo) {
    return 'Caso $numero · $motivo';
  }

  @override
  String get problemaEnviadoMensaje =>
      'Soporte te responde en 24 horas hábiles. Mientras tanto, el servicio queda en revisión.';

  @override
  String get problemaMotivoCoberturaIncompleta => 'Cobertura incompleta';

  @override
  String get problemaMotivoCoberturaIncompletaAyuda =>
      'Quedaron partes del lote sin aplicar.';

  @override
  String get problemaMotivoMalaAplicacion => 'Mala aplicación';

  @override
  String get problemaMotivoMalaAplicacionAyuda =>
      'Franjas sin cubrir o con doble pasada.';

  @override
  String get problemaMotivoDanoCultivos => 'Daño a cultivos o a terceros';

  @override
  String get problemaMotivoDanoCultivosAyuda =>
      'La aplicación afectó tu cultivo o un lote vecino.';

  @override
  String get problemaMotivoProductoDistinto => 'Producto distinto al pactado';

  @override
  String get problemaMotivoProductoDistintoAyuda =>
      'Se aplicó otro producto u otra dosis.';

  @override
  String get problemaMotivoEquipoAusente => 'El equipo no se presentó';

  @override
  String get problemaMotivoEquipoAusenteAyuda =>
      'Nadie llegó en la fecha pactada.';

  @override
  String get problemaMotivoEvidenciaFaltante => 'Faltan evidencias';

  @override
  String get problemaMotivoEvidenciaFaltanteAyuda =>
      'No están las fotos o el registro del vuelo.';

  @override
  String get problemaMotivoCobroIndebido => 'Cobro indebido';

  @override
  String get problemaMotivoCobroIndebidoAyuda =>
      'El monto no coincide con lo estimado.';

  @override
  String get problemaMotivoTratoInadecuado => 'Trato inadecuado';

  @override
  String get problemaMotivoTratoInadecuadoAyuda =>
      'Hubo una falta de respeto o de cuidado.';

  @override
  String get navInicio => 'Inicio';

  @override
  String get navLotes => 'Propiedades';

  @override
  String get navServicios => 'Servicios';

  @override
  String get navSolicitudes => 'Solicitudes';

  @override
  String get navPerfil => 'Perfil';

  @override
  String get navOfertas => 'Ofertas';

  @override
  String get temaTitulo => 'Tema';

  @override
  String get temaClaro => 'Claro';

  @override
  String get temaOscuro => 'Oscuro';

  @override
  String get publicarLote => 'Publicar lote';

  @override
  String get publicarLoteCerrar => 'Cerrar';

  @override
  String get perfilClienteRol => 'Cliente';

  @override
  String perfilClienteEstadLotes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'propiedades',
      one: 'propiedad',
    );
    return '$_temp0';
  }

  @override
  String perfilClienteEstadServicios(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'servicios',
      one: 'servicio',
    );
    return '$_temp0';
  }

  @override
  String get perfilClienteEstadCalificacion => 'como cliente';

  @override
  String get perfilMisCampos => 'Mis lotes';

  @override
  String get perfilAgregarCampo => '+ Agregar';

  @override
  String get perfilMisCamposVacio =>
      'Todavía no tienes lotes. Se guardan al publicar tu primera solicitud.';

  @override
  String perfilHectareasUnidad(String hectareas) {
    return '$hectareas ha';
  }

  @override
  String get perfilLoDicen => 'Lo que dicen de ti';

  @override
  String get perfilCerrarSesion => 'Cerrar sesión';

  @override
  String get perfilErrorCargaTitulo => 'No pudimos cargar tu perfil';

  @override
  String get perfilErrorCargaDetalle =>
      'Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get propiedadesTitulo => 'Mis propiedades';

  @override
  String propiedadesResumen(int cantidad, String hectareas) {
    return '$cantidad · $hectareas';
  }

  @override
  String propiedadesResumenAccesible(int cantidad, String hectareas) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad propiedades',
      one: '1 propiedad',
    );
    return '$_temp0, $hectareas en total';
  }

  @override
  String get propiedadesAgregar => 'Agregar propiedad';

  @override
  String propiedadesMapaAccesible(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'tus $cantidad propiedades',
      one: 'tu propiedad',
    );
    return 'Mapa con $_temp0';
  }

  @override
  String get propiedadesMapaTocaPin => 'Toca un pin para ver la propiedad.';

  @override
  String get propiedadesCargando => 'Cargando tus propiedades…';

  @override
  String get propiedadesQueNoCargo => 'tus propiedades';

  @override
  String get propiedadesVacioTitulo => 'Todavía no tienes propiedades';

  @override
  String get propiedadesVacioDetalle =>
      'Marca en el mapa la entrada de tu campo y anota sus hectáreas. Queda guardada para publicar solicitudes cuando quieras.';

  @override
  String propiedadesGuardada(String nombre) {
    return 'Guardamos «$nombre» en tus propiedades.';
  }

  @override
  String get nuevaPropiedadUbicarTitulo => 'Ubica tu propiedad';

  @override
  String get nuevaPropiedadDatosTitulo => 'Datos de la propiedad';

  @override
  String nuevaPropiedadPaso(int paso, int total) {
    return 'Paso $paso de $total';
  }

  @override
  String get nuevaPropiedadUsarPunto => 'Usar este punto';

  @override
  String get nuevaPropiedadCambiarUbicacion => 'Cambiar ubicación';

  @override
  String get nuevaPropiedadMiniaturaAccesible => 'Punto elegido en el mapa';

  @override
  String get nuevaPropiedadFaltaNombre => 'Escribe el nombre de la propiedad.';

  @override
  String get nuevaPropiedadFaltaHectareas => 'Escribe las hectáreas.';

  @override
  String get nuevaPropiedadSalirPregunta => '¿Salir sin guardar?';

  @override
  String get nuevaPropiedadSalirAviso =>
      'Lo que escribiste de esta propiedad se perderá.';

  @override
  String get nuevaPropiedadSeguir => 'Seguir aquí';

  @override
  String get nuevaPropiedadSalir => 'Salir';

  @override
  String get nuevaPropiedadAyudaMapa =>
      'Mueve el mapa hasta que el pin quede sobre la entrada del campo.';

  @override
  String get nuevaPropiedadMapaAccesible =>
      'Mapa para ubicar la propiedad: el pin del centro marca el punto. Mueve el mapa con el buscador o con «Usar mi ubicación» hasta dejar el pin en la entrada del campo.';

  @override
  String nuevaPropiedadCoordenadasAccesible(String coordenadas) {
    return 'Coordenadas del punto: $coordenadas';
  }

  @override
  String get nuevaPropiedadUbicacionMarcada => 'Ubicación marcada';

  @override
  String get nuevaPropiedadNombre => 'Nombre';

  @override
  String get nuevaPropiedadNombreEjemplo => 'El Palmar';

  @override
  String get nuevaPropiedadHectareas => 'Hectáreas';

  @override
  String get nuevaPropiedadHa => 'ha';

  @override
  String get nuevaPropiedadHectareasInvalidas =>
      'Escribe un número mayor que 0, por ejemplo 120 o 85,5.';

  @override
  String get nuevaPropiedadDepartamento => 'Departamento';

  @override
  String get nuevaPropiedadProvincia => 'Provincia';

  @override
  String get nuevaPropiedadDepartamentoElegir => 'Elige';

  @override
  String get nuevaPropiedadProvinciaElegir => 'Elige';

  @override
  String get nuevaPropiedadProvinciaPrimero => 'Elige primero el departamento';

  @override
  String get nuevaPropiedadDepartamentoPregunta =>
      '¿En qué departamento queda?';

  @override
  String get nuevaPropiedadProvinciaPregunta => '¿En qué provincia queda?';

  @override
  String get nuevaPropiedadFaltaDepartamento => 'Elige el departamento.';

  @override
  String get nuevaPropiedadFaltaProvincia => 'Elige la provincia.';

  @override
  String get nuevaPropiedadMunicipio => 'Municipio';

  @override
  String get nuevaPropiedadMunicipioElegir => 'Elige';

  @override
  String get nuevaPropiedadMunicipioPregunta => '¿En qué municipio queda?';

  @override
  String get nuevaPropiedadUbicacionAyuda =>
      'Se completan con el punto del mapa. Cámbialos si no son los correctos.';

  @override
  String get nuevaPropiedadZonaDesconocida =>
      'No reconocimos la zona de este punto. Elige el departamento y la provincia.';

  @override
  String get nuevaPropiedadUbicacionCargando =>
      'Cargando departamentos y provincias…';

  @override
  String get nuevaPropiedadUbicacionError =>
      'No pudimos cargar los departamentos y provincias. Revisa tu conexión y vuelve a intentarlo: sin la ubicación no se puede guardar la propiedad.';

  @override
  String get nuevaPropiedadUbicacionReintentar => 'Reintentar';

  @override
  String get nuevaPropiedadComoLlegar => 'Cómo se llega';

  @override
  String get nuevaPropiedadComoLlegarEjemplo => 'Tranca, camino, referencias…';

  @override
  String get nuevaPropiedadGuardar => 'Guardar propiedad';

  @override
  String get nuevaPropiedadSinRed =>
      'No hay conexión y la propiedad no se guardó. Revisa tu señal y vuelve a intentarlo: lo que escribiste se conserva.';

  @override
  String get nuevaPropiedadErrorGeneral =>
      'No pudimos guardar la propiedad. Vuelve a intentarlo en un momento.';

  @override
  String get perfilProveedorRolOperador => 'Operador';

  @override
  String get perfilProveedorAjustes => 'Ajustes';

  @override
  String get perfilProveedorSinCalificaciones => 'Todavía sin calificaciones';

  @override
  String perfilProveedorServicios(int n) {
    return '$n servicios';
  }

  @override
  String get perfilProveedorDronesUno => '1 dron';

  @override
  String perfilProveedorDronesVarios(int n) {
    return '$n drones';
  }

  @override
  String get perfilProveedorHectareasMes => 'Hectáreas por mes';

  @override
  String get perfilProveedorHectareasVacioTitulo =>
      'Todavía no tienes hectáreas';

  @override
  String get perfilProveedorHectareasVacioDetalle =>
      'Cuando termines un trabajo, verás aquí cuántas hectáreas hiciste cada mes.';

  @override
  String get perfilProveedorHectareasVerSolicitudes => 'Ver solicitudes';

  @override
  String perfilProveedorHectareasTotal(String hectareas, int meses) {
    return '$hectareas en los últimos $meses meses';
  }

  @override
  String get perfilProveedorCalificaciones => 'Calificaciones recibidas';

  @override
  String get perfilProveedorResenasVacio =>
      'Las calificaciones de tus clientes aparecen aquí después de cada servicio.';

  @override
  String get perfilProveedorErrorTitulo => 'No pudimos cargar tu perfil';

  @override
  String get perfilProveedorErrorDetalle =>
      'Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get perfilProveedorAvisosDetalle =>
      'Nuevas solicitudes, mensajes y ofertas';

  @override
  String get perfilPublicoTitulo => 'Perfil del operador';

  @override
  String perfilPublicoOfertaPara(String lote) {
    return 'Oferta para $lote';
  }

  @override
  String get perfilPublicoEstadCalificacion => 'calificación';

  @override
  String get perfilPublicoEstadResenas => 'calificaciones';

  @override
  String get perfilPublicoEstadCumplimiento => 'cancelaciones';

  @override
  String get perfilPublicoEquipo => 'EQUIPO';

  @override
  String perfilPublicoDron(String dron, String litros) {
    return '$dron · $litros L';
  }

  @override
  String get perfilPublicoSinDron => 'Este operador aún no muestra su dron.';

  @override
  String get perfilPublicoSuOferta => 'Su oferta';

  @override
  String perfilPublicoTotal(String monto) {
    return 'total $monto';
  }

  @override
  String get perfilPublicoElegir => 'Elegir';

  @override
  String get perfilPublicoVerPerfil => 'Ver perfil';

  @override
  String perfilPublicoFotoDe(String nombre) {
    return 'Foto de $nombre';
  }

  @override
  String get contactosTitulo => 'Contactos de referencia';

  @override
  String get contactosIntro =>
      'Números a los que también te pueden llamar. Solo los ve la otra parte cuando acuerdan un trabajo.';

  @override
  String get contactosAvisar => 'Avisa a esa persona antes de registrarla.';

  @override
  String get contactosVacio =>
      'Todavía no tienes contactos. Agrega a un ayudante o tu otro número, por si no contestas.';

  @override
  String contactosContador(int n, int maximo) {
    return '$n de $maximo';
  }

  @override
  String contactosLleno(int maximo) {
    return 'Ya tienes $maximo contactos, el máximo. Para agregar otro, elimina uno.';
  }

  @override
  String get contactosAgregar => 'Agregar contacto';

  @override
  String get contactosEditar => 'Editar contacto';

  @override
  String get contactosNuevo => 'Nuevo contacto';

  @override
  String get contactosNombre => 'Nombre';

  @override
  String get contactosCelular => 'Número de celular';

  @override
  String get contactosGuardar => 'Guardar';

  @override
  String get contactosCancelar => 'Cancelar';

  @override
  String get contactosQuitar => 'Eliminar contacto';

  @override
  String contactosQuitarPregunta(String nombre) {
    return '¿Eliminar a $nombre?';
  }

  @override
  String get contactosQuitarAviso => 'La otra parte ya no verá este número.';

  @override
  String get contactosErrorNombre => 'Escribe el nombre.';

  @override
  String get contactosSinConexion =>
      'Sin conexión. No se guardó nada; vuelve a intentarlo cuando tengas señal.';

  @override
  String get contactosErrorGuardar =>
      'No pudimos guardar el contacto. Vuelve a intentarlo.';

  @override
  String contactosFilaSemantica(String nombre, String celular) {
    return '$nombre, $celular';
  }

  @override
  String get contactosPerfilFila => 'Contactos de referencia';

  @override
  String get contactosPerfilDetalle => 'Otros números para ubicarte';

  @override
  String get tratoNoDisponible =>
      'Este trato no está disponible por ahora. Elige otra opción.';

  @override
  String get operadorDronTrabajoTitulo => 'Dron para este trabajo';

  @override
  String get operadorDronTrabajoCambiar => 'Cambiar';

  @override
  String get operadorDronTrabajoAyuda =>
      'El dron que elijas quedará como principal.';

  @override
  String get operadorTrabajoEnMarchaAviso =>
      'Tienes un trabajo en marcha. Podrás tomar este cuando lo termines.';

  @override
  String operadorTrabajoEnMarchaHasta(String fecha) {
    return 'Por ahora solo puedes ofertar en trabajos que terminen hasta el $fecha.';
  }

  @override
  String get operadorTrabajoEnMarchaVer => 'Ver mi trabajo';

  @override
  String get operadorTrabajoEnMarchaNoAbre =>
      'No pudimos abrir tu trabajo. Vuelve a intentarlo.';

  @override
  String get operadorOfertaRetiradaPorOtroTrato =>
      'Se retiró porque cerraste otro trato';

  @override
  String get clienteOperadorNoDisponible =>
      'Este operador ya no está disponible';

  @override
  String get clienteOperadorNoDisponibleElige =>
      'Este operador ya no está disponible. Puedes elegir otra oferta.';

  @override
  String get trabajoOtrosNumeros => 'Otros números';

  @override
  String get numeroCopiar => 'Copiar número';

  @override
  String get numeroCopiado => 'Número copiado';

  @override
  String get numeroWhatsApp => 'Escribir por WhatsApp';

  @override
  String numeroWhatsAppFallo(String telefono) {
    return 'No pudimos abrir WhatsApp. Copia el número $telefono.';
  }

  @override
  String get detalleHectareasCampo => 'Detalle de tus hectáreas';

  @override
  String get detalleHectareasEjemplo =>
      'Ejemplo: son 3 lotes, dos juntos de 20 ha y uno aparte de 10 ha cruzando el camino.';

  @override
  String get detalleHectareasRotulo => 'Detalle de las hectáreas';

  @override
  String get registroClienteTitulo => 'Registro de cliente';

  @override
  String get registroClientePasoDatos => 'Tus datos';

  @override
  String get registroClienteApoyoDatos =>
      'Cómo te llamas y con qué ingresarás. Toma menos de un minuto.';

  @override
  String get registroClienteContinuar => 'Continuar';

  @override
  String get registroCorreoEtiqueta => 'Correo de respaldo';

  @override
  String get registroCorreoVacio => 'Escribe un correo de respaldo.';

  @override
  String get registroCorreoInvalido =>
      'Revisa el correo. Ejemplo: ana.roca@correo.bo';

  @override
  String get registroLegalTitulo => 'Antes de crear tu cuenta';

  @override
  String registroLegalMayorDeEdad(int edad) {
    return 'Soy mayor de $edad años';
  }

  @override
  String registroLegalMayorDeEdadFalta(int edad) {
    return 'Para usar AgroYa debes ser mayor de $edad años.';
  }

  @override
  String registroLegalAcepto(String terminos, String privacidad) {
    return 'Acepto los $terminos y la $privacidad';
  }

  @override
  String get registroLegalAceptoTerminos => 'Términos';

  @override
  String get registroLegalAceptoFalta =>
      'Acepta los Términos y la Política de privacidad para crear tu cuenta.';

  @override
  String get registroLegalTerminos => 'Términos y condiciones';

  @override
  String get registroLegalPrivacidad => 'Política de privacidad';

  @override
  String registroLegalVersion(String version, String fecha) {
    return 'Versión $version · vigente desde el $fecha';
  }

  @override
  String registroLegalVersionSinFecha(String version) {
    return 'Versión $version';
  }

  @override
  String get registroLegalAbrirEnNavegador =>
      'Para leerla, copia la dirección y ábrela en el navegador de tu teléfono.';

  @override
  String get registroLegalCopiar => 'Copiar la dirección';

  @override
  String get registroLegalCopiada => 'Dirección copiada';

  @override
  String get registroLegalCargando =>
      'Cargando los términos y la política de privacidad';

  @override
  String get registroLegalSinConexion =>
      'Necesitas conexión para registrarte. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get registroLegalError =>
      'No pudimos cargar los términos y la política de privacidad. Vuelve a intentarlo.';

  @override
  String get registroLegalReintentar => 'Reintentar';

  @override
  String get documentoLegalCargando => 'Cargando el documento';

  @override
  String get documentoLegalSinConexion =>
      'Sin conexión no podemos mostrar este documento. Conéctate a internet y vuelve a intentarlo.';

  @override
  String get documentoLegalError =>
      'No pudimos cargar el documento. Vuelve a intentarlo.';

  @override
  String get documentoLegalDesdeCache =>
      'Sin conexión: ves la última versión guardada en tu teléfono. Conéctate para ver si hay una más reciente.';

  @override
  String get reaceptacionTitulo => 'Antes de empezar';

  @override
  String get reaceptacionDetalle =>
      'Lee y acepta los términos y la política de privacidad para usar AgroYa. Te lo pedimos una sola vez.';

  @override
  String get reaceptacionCambiaron =>
      'Los textos cambiaron mientras los leías. Revisa las versiones nuevas y acéptalas.';

  @override
  String get reaceptacionAlContinuar =>
      'Al tocar «Aceptar y continuar» aceptas los documentos de arriba.';

  @override
  String get reaceptacionAceptar => 'Aceptar y continuar';

  @override
  String get reaceptacionAceptando => 'Guardando';

  @override
  String get reaceptacionVerificando => 'Revisando tu cuenta';

  @override
  String get reaceptacionSinConexion =>
      'Sin conexión. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get reaceptacionError =>
      'No pudimos guardar tu aceptación. Vuelve a intentarlo.';

  @override
  String get registroLegalCambiaron =>
      'Los términos cambiaron, revísalos y acéptalos de nuevo.';

  @override
  String get chatTitulo => 'Chat con el operador';

  @override
  String get chatHoy => 'HOY';

  @override
  String chatCabecera(String lote, String estado) {
    return '$lote · $estado';
  }

  @override
  String chatFotoDe(String nombre) {
    return 'Foto de $nombre';
  }

  @override
  String get chatVacioTitulo => 'Todavía no hay mensajes';

  @override
  String get chatVacioDetalle =>
      'Escríbele al operador para coordinar el día de la visita y los accesos al lote.';

  @override
  String get chatVacioCerradoTitulo => 'Este chat quedó sin mensajes';

  @override
  String get chatVacioCerradoDetalle =>
      'Nadie escribió antes de que se cerrara.';

  @override
  String get chatSinConexionAviso =>
      'Sin conexión. Los mensajes nuevos llegan cuando vuelva la señal.';

  @override
  String get chatCerradoAviso =>
      'Este chat quedó como historial: puedes leerlo, pero ya no escribir. Si algo salió mal, reclama a soporte; revisará esta conversación como prueba.';

  @override
  String get chatCerradoAvisoSinReclamo =>
      'Este chat quedó como historial: ya no se puede escribir.';

  @override
  String get chatReclamarSoporte => 'Reclamar a soporte';

  @override
  String get chatEscribe => 'Escribe un mensaje';

  @override
  String get chatEnviar => 'Enviar';

  @override
  String get chatEnviarSemantica => 'Enviar mensaje';

  @override
  String get chatEnviando => 'Enviando';

  @override
  String get chatAdjuntar => 'Enviar una foto';

  @override
  String get chatFotoCamara => 'Tomar una foto';

  @override
  String get chatFotoGaleria => 'Elegir de la galería';

  @override
  String get chatFalloSinConexion =>
      'Sin conexión. Tu mensaje sigue aquí; envíalo cuando vuelva la señal.';

  @override
  String get chatFalloCerrado => 'El chat se cerró y no se envió tu mensaje.';

  @override
  String get chatFalloDesconocido =>
      'No pudimos enviarlo. Tu mensaje sigue aquí; vuelve a intentarlo.';

  @override
  String get chatFalloFoto => 'No pudimos enviar la foto. Vuelve a intentarlo.';

  @override
  String get chatAutorTu => 'Tú';

  @override
  String get chatAutorOperador => 'Operador';

  @override
  String chatMensajeSemantica(String autor, String hora, String texto) {
    return '$autor, $hora: $texto';
  }

  @override
  String chatFotoSemantica(String autor, String hora, String pie) {
    return '$autor, $hora: foto. $pie';
  }

  @override
  String get contactoOperadorTitulo => 'Persona de contacto';

  @override
  String get estadoReintentarAhora => 'Reintentar ahora';

  @override
  String get estadoSinSenalBanner => 'reintentando';

  @override
  String get estadoSinConexionTitulo => 'Sin conexión';

  @override
  String estadoSinConexionDetalle(String queNoCargo) {
    return 'Necesitamos señal para cargar $queNoCargo. Revisa tu conexión y vuelve a intentarlo.';
  }

  @override
  String get estadoErrorTitulo => 'Algo salió mal';

  @override
  String estadoErrorDetalle(String queNoCargo) {
    return 'No pudimos cargar $queNoCargo. Vuelve a intentarlo en un momento.';
  }

  @override
  String get estadoTablaTitulo => 'Qué funciona sin red';

  @override
  String get estadoTablaFotos => 'Fotos y avance';

  @override
  String get estadoTablaFuncionan => 'Funcionan sin red';

  @override
  String get estadoTablaOfertas => 'Ofertas y chat';

  @override
  String get estadoTablaRequieren => 'Requieren red';

  @override
  String get estadoErrorEstaPantalla => 'esta pantalla';

  @override
  String get envioErrorTitulo => 'No se envió tu solicitud';

  @override
  String get envioErrorDetalleSinRed =>
      'Lo que escribiste sigue aquí. Cuando vuelva la señal, toca «Reintentar ahora»: no se publica dos veces.';

  @override
  String get envioErrorDetalleRechazo =>
      'No pudimos publicarla. Lo que escribiste sigue aquí.';

  @override
  String get envioErrorUbicacionTitulo => 'Falta la ubicación de tu propiedad';

  @override
  String get envioErrorUbicacionDetalle =>
      'Para publicar necesitamos el departamento y la provincia de la propiedad. Complétalos y vuelve a publicar: lo que escribiste sigue aquí.';

  @override
  String get envioErrorUbicacionAccion => 'Completar ubicación';

  @override
  String get envioErrorUbicacionNoEncontrada =>
      'No pudimos abrir la propiedad. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get envioErrorVolver => 'Volver al formulario';

  @override
  String get listaVerLotesMapa => 'Ver lotes en el mapa';

  @override
  String get redSinSenalTitulo => 'Sin señal';

  @override
  String get redSinSenalMensaje =>
      'lo que ya cargaste sigue a la vista. Publicar u ofertar necesita red.';

  @override
  String componentesCalificacion(int valor) {
    return 'Calificación: $valor de 5';
  }

  @override
  String componentesPorHectarea(String valor) {
    return 'Bs $valor por hectárea';
  }

  @override
  String componentesBs(String valor) {
    return 'Bs $valor';
  }

  @override
  String componentesRonda(int hechas, int total) {
    return 'Ronda $hechas de $total';
  }

  @override
  String componentesRonda2(int hechas, int total) {
    return 'RONDA $hechas/$total';
  }

  @override
  String get componentesVolver => 'Volver';

  @override
  String get componentesCargando => 'Cargando';

  @override
  String componentesSincronizacion(String texto) {
    return 'Sincronización: $texto';
  }

  @override
  String get componentesArrastraParaVerMas => 'Arrastra para ver más o menos';

  @override
  String get componentesAgroya => 'AgroYa';

  @override
  String componentesOfertaServicioQuedanPara(
    String titulo,
    String monto,
    String tiempo,
  ) {
    return 'Oferta de servicio: $titulo, $monto, quedan $tiempo para responder';
  }

  @override
  String get componentesPago => 'PAGO';

  @override
  String get componentesSinConexionParaResponder =>
      'Sin conexión. Para responder necesitas red.';

  @override
  String get componentesRechazar => 'Rechazar';

  @override
  String get componentesVerDetalleMapa => 'Ver detalle y mapa';

  @override
  String get componentesElegido => 'ELEGIDO';

  @override
  String componentesPedido(String numero, String estado) {
    return 'Solicitud $numero, $estado';
  }

  @override
  String componentesRondaSemantica(
    Object ronda,
    Object totalRondas,
    String autor,
    Object precio,
    Object total,
    String nota,
    String turno,
  ) {
    return 'Ronda $ronda de $totalRondas, $autor: $precio bolivianos por hectárea, total $total bolivianos$nota$turno';
  }

  @override
  String componentesNotaSufijo(String nota) {
    return ', $nota';
  }

  @override
  String get componentesTurnoSufijo => ', turno de responder';

  @override
  String get componentesOperadorMinuscula => 'operador';

  @override
  String get componentesClienteMinuscula => 'cliente';

  @override
  String get componentesOperadorMayuscula => 'OPERADOR';

  @override
  String get componentesClienteMayuscula => 'CLIENTE';

  @override
  String componentesHistorialRonda(int numero) {
    return 'Ronda $numero';
  }

  @override
  String get componentesHistorialTotal => 'Total Bs';

  @override
  String get componentesHistorialVigente => 'Vigente';

  @override
  String componentesHistorialSemantica(
    int numero,
    String quien,
    String precio,
    String total,
    String vigente,
    String nota,
  ) {
    return 'Ronda $numero, $quien: $precio bolivianos por hectárea$total$vigente$nota';
  }

  @override
  String componentesHistorialTotalSufijo(String total) {
    return ', total $total bolivianos';
  }

  @override
  String get componentesHistorialVigenteSufijo => ', oferta vigente';

  @override
  String componentesOfertaSemantica(
    String operador,
    Object precio,
    Object total,
    String elegida,
  ) {
    return 'Oferta de $operador: $precio bolivianos por hectárea, total $total bolivianos$elegida';
  }

  @override
  String get componentesElegidaSufijo => ', elegida';

  @override
  String componentesCalificacionPromedioSemantica(
    String valor,
    String detalle,
  ) {
    return 'Calificación $valor de 5$detalle';
  }

  @override
  String componentesStepperSemantica(
    String etiqueta,
    Object valor,
    String unidad,
  ) {
    return '$etiqueta: $valor$unidad';
  }

  @override
  String componentesStepperUnidad(String unidad) {
    return ' $unidad';
  }

  @override
  String get accesoFumigacionConDronesPedido =>
      'Fumigación con drones cuando la necesites';

  @override
  String get accesoSolicitaServicioSigueVuelo =>
      'Solicita el servicio, sigue el vuelo en vivo y califica al operador.';

  @override
  String get accesoIngresaCuenta => 'Ingresa a tu cuenta';

  @override
  String get accesoSolicitaServicioSigueloVivo =>
      'Solicita un servicio y acuerda el precio con el operador.';

  @override
  String get accesoIngresar => 'Ingresar';

  @override
  String get accesoPrimeraVezAgroya => '¿Primera vez en AgroYa?';

  @override
  String get accesoCrearCuenta => 'Crear cuenta';

  @override
  String get accesoNoTienesCuenta => '¿No tienes cuenta?';

  @override
  String get accesoComenzar => 'Comenzar';

  @override
  String get accesoTengoCuenta => 'Ya tengo cuenta';

  @override
  String get accesoSaltar => 'Saltar';

  @override
  String accesoPortada(int i, int _portadas) {
    return 'Portada $i de $_portadas';
  }

  @override
  String get accesoHectareasPublicadas => 'hectáreas publicadas';

  @override
  String get accesoPudimosAbrirSesion => 'No pudimos abrir tu sesión';

  @override
  String get accesoIntentaNuevoMomento => 'Vuelve a intentarlo en un momento.';

  @override
  String get accesoReintentar => 'Reintentar';

  @override
  String get accesoSinSenalSesionAbierta =>
      'Tu sesión sigue abierta. Cuando vuelva la señal, toca «Reintentar» para ingresar.';

  @override
  String get accesoCreaCuenta => 'Crea tu cuenta';

  @override
  String get accesoTomaMenosMinuto => 'Toma menos de un minuto.';

  @override
  String get accesoNombreCompleto => 'Nombre completo';

  @override
  String get accesoTelefono => 'Teléfono';

  @override
  String get calificarGraciasPorCalificarServicio =>
      'Gracias por calificar el servicio';

  @override
  String get calificarOmitir => 'Omitir';

  @override
  String get calificarComentarioOpcional => 'Comentario opcional';

  @override
  String comunAvance(String etiqueta) {
    return 'Avance: $etiqueta';
  }

  @override
  String get comunPrecioPorHectarea => 'Precio por hectárea';

  @override
  String get comunBsHa => 'Bs/ha';

  @override
  String get comunMensajeParaOperadorOpcional =>
      'Mensaje para el operador (opcional)';

  @override
  String get comunAvanceSolicitud => 'Avance de la solicitud';

  @override
  String get inicioSolicitudActiva => 'Solicitud activa';

  @override
  String get inicioCompararOfertas => 'Comparar ofertas';

  @override
  String get inicioVerContrato => 'Ver trabajo';

  @override
  String get inicioCalificar => 'Calificar';

  @override
  String get menuAbrir => 'Abrir menú';

  @override
  String get menuMisPropiedades => 'Mis propiedades';

  @override
  String get menuMisServicios => 'Mis solicitudes';

  @override
  String get menuCalificaciones => 'Calificaciones';

  @override
  String get menuPreferencias => 'Preferencias';

  @override
  String get inicioPublicarSolicitud => 'Publicar solicitud';

  @override
  String get inicioPublicarSolicitudDetalle =>
      'Marca el terreno y propón tu precio';

  @override
  String get inicioAccesosRapidos => 'Accesos rápidos';

  @override
  String get inicioNotificacionesAcceso => 'Notificaciones';

  @override
  String get inicioAyudaCliente =>
      'Publica tu solicitud y recibe ofertas de operadores.';

  @override
  String get inicioQueQuieresFumigar => '¿Qué quieres fumigar?';

  @override
  String get inicioHistorial => 'Historial';

  @override
  String get menuMisCalificaciones => 'Mis calificaciones';

  @override
  String get menuMisCultivos => 'Mis cultivos';

  @override
  String get cultivosTitulo => 'Mis cultivos';

  @override
  String get cultivosErrorTitulo => 'No pudimos cargar tus cultivos';

  @override
  String get cultivosVacioTitulo => 'Aún no tienes cultivos';

  @override
  String get cultivosVacioDetalle =>
      'Cuando publiques una solicitud, el cultivo que elijas aparecerá aquí.';

  @override
  String cultivosSolicitudes(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes',
      one: '1 solicitud',
    );
    return '$_temp0';
  }

  @override
  String get cultivosDetalleSolicitudes => 'Solicitudes con este cultivo';

  @override
  String get cultivosSeccionCultivos => 'Cultivos';

  @override
  String get cultivosSeccionPasturas => 'Pastos y potreros';

  @override
  String cultivosDetalleResumen(String solicitudes, String hectareas) {
    return '$solicitudes · $hectareas';
  }

  @override
  String inicioHola(String nombre) {
    return 'Hola, $nombre';
  }

  @override
  String get inicioPerfil => 'Abrir mi perfil';

  @override
  String get inicioPerfilSinFoto => 'Abrir mi perfil y agregar tu foto';

  @override
  String get inicioPublicarLote => 'Publicar lote';

  @override
  String get inicioTienesSolicitudesCurso => 'No tienes solicitudes en curso';

  @override
  String get inicioTocaPublicarLoteMarca =>
      'Toca «Publicar solicitud», marca tu terreno y compara las ofertas de los operadores.';

  @override
  String get inicioDescartarAviso => 'Descartar notificación';

  @override
  String inicioCalificasteCon(int puntajeDelCliente) {
    return 'Calificaste con $puntajeDelCliente de 5';
  }

  @override
  String get inicioReintentar => 'Reintentar';

  @override
  String get ofertasCompararOfertas => 'Comparar ofertas';

  @override
  String get ofertasEncontramosEstaSolicitud => 'No encontramos esta solicitud';

  @override
  String get ofertasVuelveSolicitudesAbrelaNuevo =>
      'Vuelve a «Solicitudes» y ábrela de nuevo.';

  @override
  String ofertasElegir(String nombre) {
    return '¿Elegir a $nombre?';
  }

  @override
  String ofertasQuedanAcordadosPorHectarea(
    String precioHa,
    String montoEstimado,
  ) {
    return 'Quedan acordados $precioHa por hectárea ($montoEstimado estimados). Las demás ofertas se cierran y el operador recibe tu contacto.';
  }

  @override
  String get ofertasVolver => 'Volver';

  @override
  String get ofertasElegirOperador => 'Elegir operador';

  @override
  String ofertasPideProponPrecioOperador(String precioHa) {
    return 'Pide $precioHa/ha. Propón tu precio; el operador puede aceptar o responder.';
  }

  @override
  String get ofertasSinConexionVesUltimo =>
      'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.';

  @override
  String ofertasOfertasOrden(String etiqueta) {
    return 'OFERTAS · ORDEN: $etiqueta';
  }

  @override
  String ofertasElegir2(String primerNombre, String montoEstimado) {
    return 'Elegir a $primerNombre · $montoEstimado';
  }

  @override
  String get ofertasContraofertar => 'Contraofertar';

  @override
  String get ofertasRechazar => 'Rechazar';

  @override
  String get ofertasUltimaRondaSoloPuedes =>
      'Última ronda: solo puedes aceptarla o rechazarla.';

  @override
  String ofertasEsperandoRespuesta(String primerNombre) {
    return 'Esperando la respuesta de $primerNombre';
  }

  @override
  String get ofertasTodaviaHayOfertas => 'Todavía no hay ofertas';

  @override
  String get ofertasLosOperadoresYaVen =>
      'Los operadores ya ven tu solicitud. Cuando alguno ofrezca, te avisamos. Si tarda, puedes subir tu precio.';

  @override
  String ofertasFoto(String nombre) {
    return 'Foto de $nombre';
  }

  @override
  String ofertasFotoDelDron(String dron) {
    return 'Foto del dron $dron';
  }

  @override
  String get ofertasRondas => 'Rondas';

  @override
  String ofertasRonda(String precioHa, int numero) {
    return '$precioHa/ha · ronda $numero';
  }

  @override
  String ofertasBsHa(String precioHa) {
    return 'Bs $precioHa/ha';
  }

  @override
  String get seguimientoCalificarOperador => 'Calificar al operador';

  @override
  String get seguimientoSinConexionVesUltimo =>
      'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.';

  @override
  String seguimientoFoto(String nombre) {
    return 'Foto de $nombre';
  }

  @override
  String get seguimientoOperador => 'Tu operador';

  @override
  String get seguimientoChat => 'Chat';

  @override
  String ofertasContraofertarA(String nombre) {
    return 'Contraofertar a $nombre';
  }

  @override
  String get ofertasOfertaRecibida => '1 oferta recibida';

  @override
  String ofertasOfertasRecibidas(int recibidas) {
    return '$recibidas ofertas recibidas';
  }

  @override
  String get ofertasLasOfertas => 'las ofertas';

  @override
  String get ofertasEnviarContraoferta => 'Enviar contraoferta';

  @override
  String ofertasPedido(String id) {
    return 'SOLICITUD #$id';
  }

  @override
  String get ofertasSolicitudExpiroAbrelaNuevo =>
      'La solicitud expiró. Ábrela de nuevo para recibir ofertas.';

  @override
  String get ofertasSolicitudCancelo => 'La solicitud se canceló.';

  @override
  String get ofertasElegisteOperadorParaEsta =>
      'Ya elegiste a un operador para esta solicitud.';

  @override
  String get ofertasOfertasCerradas => 'Ofertas cerradas';

  @override
  String get ofertasSinCalificaciones => 'Sin calificaciones';

  @override
  String get ofertasAceptoPrecio => 'Aceptó tu precio';

  @override
  String ofertasContraoferta(int numero, int maximo) {
    return 'Tu contraoferta · R$numero/$maximo';
  }

  @override
  String get ofertasEnviamosContraofertaOperadorTiene =>
      'Enviamos tu contraoferta. El operador tiene que responder.';

  @override
  String get ofertasRechazasteOfertaLasDemas =>
      'Rechazaste la oferta. Las demás siguen abiertas.';

  @override
  String get ofertasSinConexionEnviamosRespuesta =>
      'Sin conexión. No se envió tu respuesta; vuelve a intentarlo cuando tengas señal.';

  @override
  String get ofertasPudimosEnviarRespuesta =>
      'No pudimos enviar tu respuesta. Vuelve a intentarlo.';

  @override
  String ofertasContraofertaRonda(int numero) {
    return 'Tu contraoferta · ronda $numero';
  }

  @override
  String get ofertasAceptaPrecio => 'Acepta tu precio';

  @override
  String ofertasPideMasQuePrecio(String dif) {
    return 'Pide $dif/ha más que tu precio';
  }

  @override
  String get ofertasIgualaPrecio => 'Iguala tu precio';

  @override
  String ofertasOfreceMenosQuePrecio(String dif) {
    return 'Ofrece $dif/ha menos que tu precio';
  }

  @override
  String ofertasCanceloSusServicios(int porcentaje) {
    return 'Canceló $porcentaje % de sus servicios';
  }

  @override
  String get ofertasOfertaVencio => 'La oferta venció';

  @override
  String ofertasVence(String inMinutes) {
    return 'Vence en $inMinutes';
  }

  @override
  String get ofertasVencida => 'Vencida';

  @override
  String get seguimientoChat2 => 'el chat';

  @override
  String ofertasRondaCorta(int numero, int maximo) {
    return 'R$numero/$maximo';
  }

  @override
  String ofertasNotaCalificaciones(String nota, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad calificaciones',
      one: '1 calificación',
    );
    return '$nota/5 · $_temp0';
  }

  @override
  String get ofertasOrdenPrecio => 'Menor precio';

  @override
  String get ofertasOrdenCalificacion => 'Mejor calificación';

  @override
  String get ofertasOfertaCambio => 'La oferta cambió.';

  @override
  String ofertasActualizamosLista(String motivo) {
    return '$motivo Actualizamos la lista.';
  }

  @override
  String get solicitarHectareasFumigar => 'Hectáreas a fumigar';

  @override
  String get solicitarHa => 'ha';

  @override
  String get solicitarComoLlegaLoteOpcional =>
      'Cómo se llega al lote (opcional)';

  @override
  String get solicitarCaminoPortonReferencias => 'Camino, portón, referencias';

  @override
  String get solicitarObservacionesOpcional => 'Observaciones (opcional)';

  @override
  String get solicitarObservacionesAyuda =>
      'Cuenta si cerca hay apiarios, cultivos orgánicos, viviendas o fuentes de agua. El operador lo ve antes de ofertar.';

  @override
  String get solicitarPrecioPorHectarea => 'Precio por hectárea';

  @override
  String get solicitarTotalEstimado => 'Total estimado';

  @override
  String get solicitarBs2 => 'Bs —';

  @override
  String get solicitarPasoAnterior => 'Paso anterior';

  @override
  String get solicitarMapaParaMarcarUbicacion =>
      'Mapa para marcar la ubicación de la propiedad. Toca donde está el terreno.';

  @override
  String get solicitarUbicacionMarcada => 'Ubicación marcada';

  @override
  String get solicitarTusPropiedades => 'Tus propiedades';

  @override
  String get solicitarAgregarPropiedad => 'Agregar propiedad';

  @override
  String get solicitarSinPropiedadesTitulo => 'Aún no tienes propiedades';

  @override
  String get solicitarSinPropiedadesDetalle =>
      'Marca en el mapa dónde está tu terreno y ponle un nombre.';

  @override
  String get solicitarMarcaUbicacionTitulo => 'Marca la ubicación';

  @override
  String get solicitarMarcaUbicacionAyuda =>
      'Toca el mapa donde está el terreno. Si te equivocas, toca otra vez.';

  @override
  String get solicitarNombrePropiedad => 'Nombre de la propiedad';

  @override
  String get solicitarNombrePropiedadEjemplo => 'Ej. Lote Norte';

  @override
  String get solicitarUsarUbicacion => 'Usar esta ubicación';

  @override
  String get solicitarCancelarUbicacion => 'Cancelar';

  @override
  String get solicitarPropiedadNueva => 'Propiedad nueva';

  @override
  String get solicitarTipoTerreno => 'Obstáculos en el terreno';

  @override
  String get solicitarTerrenoLimpio => 'Ninguno';

  @override
  String get solicitarTerrenoAlgunos => 'Algunos';

  @override
  String get solicitarTerrenoMuchos => 'Muchos';

  @override
  String get solicitarFaltaTerreno =>
      'Elige si hay obstáculos: árboles, postes o cables que el operador debe esquivar.';

  @override
  String get solicitarDisposicionLotes => 'Disposición de los lotes';

  @override
  String get solicitarLotesContinuos => 'Continuos';

  @override
  String get solicitarLotesSeparados => 'Separados';

  @override
  String get solicitarLotesDistantes => 'Distantes';

  @override
  String get detalleSolicitudLotes => 'Lotes';

  @override
  String get detalleSolicitudObstaculos => 'Obstáculos';

  @override
  String get detalleObstaculosNinguno => 'Ninguno';

  @override
  String get detalleObstaculosAlgunos => 'Algunos';

  @override
  String get detalleObstaculosMuchos => 'Muchos';

  @override
  String get detalleObservacionesCliente => 'Observaciones del cliente';

  @override
  String get solicitarTipoProducto => 'Tipo de producto';

  @override
  String get solicitarProductoLiquido => 'Líquido';

  @override
  String get solicitarProductoSolido => 'Sólido';

  @override
  String get solicitarNumeroAplicaciones => 'Número de aplicaciones';

  @override
  String get solicitarNuevaPropiedad => 'Nueva propiedad';

  @override
  String get solicitarHectareasPropiedad => 'Hectáreas de la propiedad';

  @override
  String get solicitarHectareasInvalidas =>
      'Escribe las hectáreas, por ejemplo 120 o 85,5.';

  @override
  String get solicitarGuardarPropiedad => 'Guardar propiedad';

  @override
  String get solicitarPudimosCargarTusLotes => 'No pudimos cargar tus lotes';

  @override
  String get solicitarPublicarUnaSolicitudNecesita =>
      'Publicar una solicitud necesita conexión. Revisa la señal y vuelve a intentarlo.';

  @override
  String get solicitarReintentar => 'Reintentar';

  @override
  String solicitarSuperficie(String texto) {
    return 'Superficie: $texto';
  }

  @override
  String get solicitudesSuperficie => 'Superficie';

  @override
  String get solicitudesTotal => 'Total';

  @override
  String solicitudesCalificasteEstrellas(int puntajeDelCliente) {
    return 'Calificaste con $puntajeDelCliente de 5 estrellas';
  }

  @override
  String get solicitudesSolicitud => 'Solicitud';

  @override
  String get solicitudesEncontramosEstaSolicitud =>
      'No encontramos esta solicitud';

  @override
  String get solicitudesVuelveSolicitudesAbrelaNuevo =>
      'Vuelve a «Solicitudes» y ábrela de nuevo.';

  @override
  String get solicitudesCambiarPrecio => 'Cambiar tu precio';

  @override
  String get solicitudesLasOfertasQueRecibiste =>
      'Las ofertas que ya recibiste no cambian; los operadores que negocian contigo reciben una notificación.';

  @override
  String get solicitudesVerLasOfertas => 'Ver las ofertas';

  @override
  String get solicitudesCalificarOperador => 'Calificar al operador';

  @override
  String get solicitudesVolverAbrirSolicitud => 'Volver a abrir la solicitud';

  @override
  String get solicitudesEditarPrecio => 'Editar precio';

  @override
  String solicitudesVence(String venceEn) {
    return 'Vence el $venceEn';
  }

  @override
  String get solicitudesCultivo => 'Cultivo, pasto o potrero';

  @override
  String get solicitudesDesde => 'Desde';

  @override
  String get solicitudesReintentar => 'Reintentar';

  @override
  String get solicitudesCancelarSolicitud => 'Cancelar la solicitud';

  @override
  String get solicitudesReportarProblema => 'Reportar un problema';

  @override
  String get solicitudesVolver => 'Volver';

  @override
  String solicitudesReportasteProblemaCasoSoporte(
    String etiqueta,
    String numeroCaso,
    String etiqueta2,
  ) {
    return 'Reportaste un problema: $etiqueta. Caso $numeroCaso, $etiqueta2. Soporte te responde en 24 horas hábiles.';
  }

  @override
  String get solicitudesCancelarSolicitud2 => '¿Cancelar la solicitud?';

  @override
  String get solicitudesGratisLosOperadoresCon =>
      'Es gratis. Los operadores con ofertas verán que se cerró.';

  @override
  String get solicitudesMotivo => 'Motivo';

  @override
  String get solicitudesCancelarSolicitud3 => 'Cancelar solicitud';

  @override
  String get solicitudesMisSolicitudes => 'Mis solicitudes';

  @override
  String get solicitudesSinConexionVesUltimo =>
      'Sin conexión. Ves lo último que cargamos; puede estar desactualizado.';

  @override
  String get solicitudesTodos => 'Todas';

  @override
  String get solicitudesActivos => 'Activas';

  @override
  String get solicitudesListos => 'Terminadas';

  @override
  String get solicitudesFumigadoConAgroya => 'Fumigado con AgroYa';

  @override
  String get solicitarQueLoteFumigamos => '¿Dónde fumigamos?';

  @override
  String get solicitarCultivo => 'Cultivo, pasto o potrero';

  @override
  String get solicitarFaltaCultivo =>
      'Elige qué hay sembrado en el lote a fumigar.';

  @override
  String get solicitarProducto => 'Productos';

  @override
  String get solicitarEscribePrecioParaVer =>
      'Escribe un precio para ver cuánto sería.';

  @override
  String get solicitarPublicarSolicitud => 'Publicar solicitud';

  @override
  String get solicitarContinuar => 'Continuar';

  @override
  String solicitarMapaLoteElegido(String nombre, String ubicacion) {
    return 'Mapa. Lote elegido: $nombre, $ubicacion.';
  }

  @override
  String get solicitarMapaTusLotesToca =>
      'Mapa de tus lotes. Toca uno para elegirlo.';

  @override
  String get calificarComoFueServicio => '¿Cómo fue el servicio?';

  @override
  String calificarComoFueServicio2(String primerNombre) {
    return '¿Cómo fue el servicio de $primerNombre?';
  }

  @override
  String get calificarSinConexionCalificacionEnvio =>
      'Sin conexión. Tu calificación no se envió; vuelve a intentarlo cuando tengas señal.';

  @override
  String get calificarPudimosEnviarCalificacionPrueba =>
      'No pudimos enviar tu calificación. Vuelve a intentarlo.';

  @override
  String get calificarReintentar => 'Reintentar';

  @override
  String get calificarEnviarCalificacion => 'Enviar calificación';

  @override
  String get calificarQueDestacas => '¿Qué destacas?';

  @override
  String get calificarQuePuedeMejorar => '¿Qué se puede mejorar?';

  @override
  String get accesoSesionVencioEntraNuevo =>
      'Tu sesión venció. Ingresa de nuevo.';

  @override
  String get accesoTusDatos => 'Tus datos';

  @override
  String get accesoAcceso => 'Tu acceso';

  @override
  String get acceso118 => '118 ha × 64';

  @override
  String get acceso552 => 'Bs 7.552';

  @override
  String get inicioVerOtraSolicitudActiva => 'Ver la otra solicitud activa';

  @override
  String inicioVerLasOtrasSolicitudes(int otrosActivos) {
    return 'Ver las otras $otrosActivos solicitudes activas';
  }

  @override
  String get inicioPorCalificar => 'Por calificar';

  @override
  String get inicioAvisos => 'Notificaciones';

  @override
  String get inicioHistorialReciente => 'Historial reciente';

  @override
  String get inicioVerTodo => 'Ver todo';

  @override
  String get inicioSinConexion => 'Sin conexión';

  @override
  String get inicioPudimosCargarInicio => 'No pudimos cargar tu inicio';

  @override
  String get inicioRevisaSenalIntentaNuevo =>
      'Revisa tu señal y vuelve a intentarlo. Publicar una solicitud requiere conexión.';

  @override
  String get inicioIntentaNuevoMomento => 'Vuelve a intentarlo en un momento.';

  @override
  String get inicioBuenosDias => 'Buenos días';

  @override
  String get inicioBuenasTardes => 'Buenas tardes';

  @override
  String get inicioBuenasNoches => 'Buenas noches';

  @override
  String get inicioMisCampos => 'Mis campos';

  @override
  String inicioResumenCampos(int propiedades, String hectareas) {
    String _temp0 = intl.Intl.pluralLogic(
      propiedades,
      locale: localeName,
      other: '$propiedades propiedades',
      one: '1 propiedad',
    );
    return '$_temp0 · $hectareas';
  }

  @override
  String get inicioCargandoSolicitudes => 'Cargando tus solicitudes…';

  @override
  String inicioHectareasDe(String ejecutadas, String total) {
    return '$ejecutadas de $total';
  }

  @override
  String inicioPorcentaje(String valor) {
    return '$valor %';
  }

  @override
  String inicioDetalleSolicitud(String hectareas, String precio) {
    return '$hectareas · $precio/ha';
  }

  @override
  String get inicioVerSolicitud => 'Ver solicitud';

  @override
  String get inicioCuentaPendiente =>
      'Tu cuenta está en revisión. Podrás publicar solicitudes cuando la aprobemos.';

  @override
  String get inicioCuentaRechazada =>
      'Tu cuenta no fue aprobada. Revisa tu verificación de identidad para poder publicar solicitudes.';

  @override
  String get cuentaEsperaTitulo => 'Tu cuenta está en espera';

  @override
  String get cuentaEsperaCliente =>
      'Puedes usar la app, pero no publicar solicitudes nuevas hasta que completes tus documentos. Tus solicitudes en curso siguen igual.';

  @override
  String get cuentaEsperaOperador =>
      'Puedes usar la app, pero no recibes solicitudes nuevas hasta que completes tus documentos. Tus trabajos en curso siguen igual.';

  @override
  String cuentaEsperaMotivo(String motivo) {
    return 'Motivo: $motivo';
  }

  @override
  String get cuentaAvisoVerificar => 'Verificar identidad';

  @override
  String get cuentaAvisoFaltaTitulo => 'Falta completar tu cuenta';

  @override
  String get cuentaAvisoDronRechazadoTitulo => 'Hay un dron por corregir';

  @override
  String get cuentaAvisoDocumentosEnRevision =>
      'Tus documentos están en revisión';

  @override
  String cuentaAvisoFaltaEnviar(String documentos) {
    return 'Falta enviar: $documentos.';
  }

  @override
  String cuentaAvisoRechazado(String documento) {
    return 'Rechazado: $documento.';
  }

  @override
  String cuentaAvisoRechazadoMotivo(String documento, String motivo) {
    return 'Rechazado: $documento. Motivo: $motivo';
  }

  @override
  String cuentaAvisoEnRevision(String documentos) {
    return 'En revisión: $documentos.';
  }

  @override
  String get cuentaAvisoFaltaDron => 'Falta registrar tu dron.';

  @override
  String get cuentaAvisoQueSigueCliente =>
      'Cuando envíes todos tus documentos, tu cuenta entrará en revisión. Al aprobarla podrás publicar solicitudes.';

  @override
  String get cuentaAvisoQueSigueOperador =>
      'Cuando envíes todo, tu cuenta entrará en revisión. Al aprobarla podrás ofertar.';

  @override
  String get cuentaAvisoTodoEnviadoCliente =>
      'Ya enviaste todo. Te avisamos cuando puedas publicar solicitudes.';

  @override
  String get cuentaAvisoTodoEnviadoOperador =>
      'Ya enviaste todo. Te avisamos cuando puedas ofertar.';

  @override
  String get cuentaAvisoFotosDronTitulo => 'Falta subir fotos de tu dron';

  @override
  String get cuentaAvisoFotosDronDetalle =>
      'Puedes seguir trabajando sin ellas, pero ayudan a que te elijan.';

  @override
  String get cuentaDocumentosSelfie => 'tu selfie';

  @override
  String get cuentaDocumentosCedulaAnverso => 'el anverso de tu cédula';

  @override
  String get cuentaDocumentosCedulaReverso => 'el reverso de tu cédula';

  @override
  String get cuentaDocumentosIdentidad => 'tu documento de identidad';

  @override
  String get inicioCuentaSuspendida =>
      'Tu cuenta está suspendida y no puede publicar solicitudes. Escríbenos para saber cómo seguir.';

  @override
  String inicioMisCamposLista(int propiedades) {
    String _temp0 = intl.Intl.pluralLogic(
      propiedades,
      locale: localeName,
      other: '$propiedades propiedades',
      one: '1 propiedad',
    );
    return 'Mis campos, $_temp0';
  }

  @override
  String get inicioVerTodas => 'Ver todas';

  @override
  String get inicioVerTodasPropiedades => 'Ver todas las propiedades';

  @override
  String get inicioVerTodasSolicitudes => 'Ver todas las solicitudes';

  @override
  String get inicioRecientes => 'Recientes';

  @override
  String inicioRecienteDetalle(String fecha, String hectareas) {
    return '$fecha · $hectareas';
  }

  @override
  String inicioRecienteSemantica(String nombre, String detalle) {
    return '$nombre, $detalle';
  }

  @override
  String inicioRecienteCalificada(String nombre, String detalle, int puntaje) {
    return '$nombre, $detalle, calificaste con $puntaje de 5';
  }

  @override
  String componentesPasoDe(int indice, int total, String etiqueta) {
    return 'Paso $indice de $total: $etiqueta';
  }

  @override
  String componentesPasoCompletado(String etiqueta) {
    return '$etiqueta, completado';
  }

  @override
  String get uiOpcional => '(opcional)';

  @override
  String get comunFoto => 'Foto';

  @override
  String get comunEscribePrecioParaVer =>
      'Escribe un precio para ver el total.';

  @override
  String comunTotalEstimadoPor(String valor, String hectareas) {
    return 'Total estimado: $valor por $hectareas';
  }

  @override
  String get solicitudesPrecioAcordado => 'Precio acordado';

  @override
  String get solicitudesPrecio => 'Tu precio';

  @override
  String get solicitudesSolicitud2 => 'la solicitud';

  @override
  String get solicitudesGuardarPrecio => 'Guardar precio';

  @override
  String solicitudesPublicada(String ubicacion, String publicadaEn) {
    return '$ubicacion · publicada el $publicadaEn';
  }

  @override
  String get solicitudesSinConexionGuardoCambio =>
      'Sin conexión. No se guardó el cambio; vuelve a intentarlo cuando tengas señal.';

  @override
  String get solicitudesPudimosCompletarOperacion =>
      'No pudimos completar la operación. Vuelve a intentarlo.';

  @override
  String get solicitudesSinConexionFaltanCargar =>
      'Sin conexión. No pudimos cargar tu calificación ni el reclamo.';

  @override
  String get solicitudesPudimosCargarCalificacionReclamo =>
      'No pudimos cargar tu calificación y el reclamo.';

  @override
  String get solicitudesCancelasteEstaSolicitudPuedes =>
      'Cancelaste esta solicitud. Puedes publicar otra desde «Solicitar».';

  @override
  String solicitudesCancelasteEstaSolicitudPuedes2(String motivoCancelacion) {
    return 'Cancelaste esta solicitud: $motivoCancelacion. Puedes publicar otra desde «Solicitar».';
  }

  @override
  String get solicitudesEstado => 'Estado';

  @override
  String get solicitudesQuePediste => 'Lo que solicitaste';

  @override
  String get solicitudesProducto => 'Producto';

  @override
  String get solicitudesFechaDeseada => 'Fecha deseada';

  @override
  String get solicitudesAccesos => 'Accesos';

  @override
  String get solicitudesObservaciones => 'Observaciones';

  @override
  String get solicitudesCalificacion => 'Tu calificación';

  @override
  String get solicitudesTusSolicitudes => 'tus solicitudes';

  @override
  String get solicitudesTodaviaPublicasteSolicitudes =>
      'Todavía no publicaste solicitudes';

  @override
  String get solicitudesHaySolicitudesCurso => 'No hay solicitudes en curso';

  @override
  String get solicitudesTodaviaHayServiciosTerminados =>
      'Todavía no hay servicios terminados';

  @override
  String get solicitudesCuandoOperadorTerminaQueda =>
      'Cuando un servicio termina, queda guardado aquí con el monto acordado.';

  @override
  String get solicitudesPublicaLoteComparaLas =>
      'Publica un lote, compara las ofertas de los operadores y elige.';

  @override
  String get solicitarErrorHectareasVacio =>
      'Indica cuántas hectáreas quieres fumigar.';

  @override
  String get solicitarErrorNoEsNumeroHectareas =>
      'Escribe un número, por ejemplo 85,5.';

  @override
  String get solicitarErrorHectareasNoPositivas =>
      'La superficie tiene que ser mayor a 0.';

  @override
  String get solicitarErrorDosDecimales => 'Usa como máximo dos decimales.';

  @override
  String solicitarErrorHectareasMaximas(String maximo) {
    return 'Una solicitud admite hasta $maximo ha.';
  }

  @override
  String solicitarErrorHectareasSobreLote(String tope) {
    return 'El lote tiene $tope ha: no puedes solicitar más.';
  }

  @override
  String get solicitarErrorPrecioVacio =>
      'Propón cuánto pagarías por hectárea.';

  @override
  String get solicitarErrorNoEsNumeroPrecio =>
      'Escribe un número, por ejemplo 120.';

  @override
  String get solicitarErrorPrecioNoPositivo =>
      'El precio tiene que ser mayor a 0.';

  @override
  String solicitarHectareasDelLote(String hectareas) {
    return 'El lote tiene $hectareas. Ajústalas si vas a fumigar otra superficie.';
  }

  @override
  String get solicitarPasoLote => 'Propiedad';

  @override
  String get solicitarPasoAplicacion => 'Aplicación';

  @override
  String get solicitarPasoCuando => 'Cuándo';

  @override
  String get solicitarPasoPrecio => 'Precio';

  @override
  String publicarPasoDe(int actual, int total) {
    return '$actual de $total';
  }

  @override
  String publicarHectareasDe(String hectareas) {
    return 'de $hectareas';
  }

  @override
  String get publicarProductosVarios => '(puedes marcar varios)';

  @override
  String get publicarAplicacionesRango => 'De 1 a 3';

  @override
  String get publicarFechaDeseada => 'Fecha deseada';

  @override
  String get publicarMapaHojaAyuda => 'Toca una propiedad para elegirla.';

  @override
  String get publicarEsUrgente => 'Es urgente';

  @override
  String get publicarUrgenteAyuda =>
      'Avisaremos a los operadores más seguido y verán que es urgente. No cambia el precio: lo acuerdas con el operador.';

  @override
  String get publicarFechaLimite => 'Fecha límite';

  @override
  String get publicarFechaLimiteAyuda =>
      'El último día en que te sirve el trabajo.';

  @override
  String get publicarMotivo => 'Motivo';

  @override
  String get publicarMotivoPlaga => 'Plaga';

  @override
  String get publicarMotivoSiembra => 'Siembra';

  @override
  String get publicarMotivoCosecha => 'Cosecha';

  @override
  String get publicarMotivoClima => 'Clima';

  @override
  String get publicarMotivoOtro => 'Otro';

  @override
  String get publicarErrorFechaLimiteRequerida => 'Elige la fecha límite.';

  @override
  String get publicarErrorFechaLimitePasada =>
      'Esa fecha límite ya pasó. Elige otra.';

  @override
  String publicarErrorFechaLimiteFueraDeRango(int dias) {
    return 'Elige una fecha límite dentro de los próximos $dias días.';
  }

  @override
  String get publicarErrorFechaLimiteAnterior =>
      'La fecha límite no puede ser anterior a la fecha deseada.';

  @override
  String get publicarObservaciones => 'Observaciones';

  @override
  String get publicarPrecioPregunta => '¿Cuánto propones por hectárea?';

  @override
  String get publicarPorHectarea => 'por hectárea';

  @override
  String get publicarPrecioAyuda =>
      'Los operadores pueden aceptar o contraofertar. Tú eliges.';

  @override
  String get publicarJustificacion => 'Justificación';

  @override
  String publicarTotalDetalle(String hectareas, String precio) {
    return '$hectareas × $precio';
  }

  @override
  String get publicarNotaPago =>
      'El pago se hace fuera de la app. El monto será las hectáreas × el precio acordado.';

  @override
  String get publicarResumenAplicacion => 'Aplicación';

  @override
  String get publicarResumenCuando => 'Cuándo';

  @override
  String publicarAplicacionVeces(String productos, int veces) {
    String _temp0 = intl.Intl.pluralLogic(
      veces,
      locale: localeName,
      other: '$veces veces',
      one: '1 vez',
    );
    return '$productos · $_temp0';
  }

  @override
  String publicarCuandoUrgente(String fecha, String limite) {
    return '$fecha · urgente hasta $limite';
  }

  @override
  String get publicarCuentaEnEspera =>
      'Tu cuenta está en espera. Sube los documentos que faltan o consulta el motivo en el Inicio y vuelve a intentarlo.';

  @override
  String get publicarCuentaNoAprobada =>
      'Tu cuenta todavía no está aprobada. Podrás publicar solicitudes cuando la aprobemos.';

  @override
  String get publicarConfirmacionTitulo => 'Tu solicitud está publicada';

  @override
  String get publicarConfirmacionTexto =>
      'Te avisaremos cuando lleguen ofertas de operadores. Puedes negociar con hasta 3 a la vez.';

  @override
  String publicarConfirmacionResumen(
    String hectareas,
    String fecha,
    String precio,
  ) {
    return '$hectareas · $fecha · $precio/ha';
  }

  @override
  String publicarConfirmacionEstimado(String monto) {
    return '$monto estimado';
  }

  @override
  String get publicarVerMiSolicitud => 'Ver mi solicitud';

  @override
  String get publicarVolverAlInicio => 'Volver al inicio';

  @override
  String componentesCantidadMenos(String etiqueta) {
    return '$etiqueta: restar';
  }

  @override
  String componentesCantidadMas(String etiqueta) {
    return '$etiqueta: sumar';
  }

  @override
  String publicarFechaLimiteSinOpciones(int dias) {
    return 'Tu fecha deseada queda a más de $dias días: una solicitud urgente necesita su fecha límite dentro de ese plazo. Elige una fecha deseada más cercana o quita la urgencia.';
  }

  @override
  String get componentesCalendarioAnio => 'Año';

  @override
  String get componentesCalendarioMes => 'Mes';

  @override
  String get componentesCalendarioDia => 'Día';

  @override
  String componentesMesCorto(String mes) {
    String _temp0 = intl.Intl.selectLogic(mes, {
      '1': 'ene',
      '2': 'feb',
      '3': 'mar',
      '4': 'abr',
      '5': 'may',
      '6': 'jun',
      '7': 'jul',
      '8': 'ago',
      '9': 'sept',
      '10': 'oct',
      '11': 'nov',
      '12': 'dic',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String componentesMesLargo(String mes) {
    String _temp0 = intl.Intl.selectLogic(mes, {
      '1': 'enero',
      '2': 'febrero',
      '3': 'marzo',
      '4': 'abril',
      '5': 'mayo',
      '6': 'junio',
      '7': 'julio',
      '8': 'agosto',
      '9': 'septiembre',
      '10': 'octubre',
      '11': 'noviembre',
      '12': 'diciembre',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get componentesFechaSinElegir => '—';

  @override
  String componentesFechaCuadro(String cuadro, String valor) {
    return '$cuadro, $valor. Cambiar';
  }

  @override
  String componentesFechaCuadroVacio(String cuadro) {
    return '$cuadro, sin elegir. Elegir';
  }

  @override
  String get componentesFechaHojaAnio => 'Elige el año';

  @override
  String get componentesFechaHojaMes => 'Elige el mes';

  @override
  String get componentesFechaHojaDia => 'Elige el día';

  @override
  String get accesoErrorSinConexion =>
      'Sin conexión. Lo que escribiste sigue aquí: vuelve a intentarlo cuando tengas señal.';

  @override
  String get accesoErrorDesconocido =>
      'No pudimos completar la operación. Vuelve a intentarlo en un momento.';

  @override
  String get accesoPortadaPublicaTitulo => 'Publica tu solicitud';

  @override
  String get accesoPortadaPublicaDetalle =>
      'Marca tu propiedad en el mapa, define tu precio por hectárea y recibe ofertas de operadores.';

  @override
  String get accesoPortadaNegociaTitulo => 'Negocia el precio';

  @override
  String get accesoPortadaNegociaDetalle =>
      'Cada operador acepta tu precio o contraoferta. Tú eliges con quién trabajar.';

  @override
  String get accesoPortadaPagasTitulo => 'Pagas lo acordado';

  @override
  String get accesoPortadaPagasDetalle =>
      'El monto es las hectáreas solicitadas por el precio acordado. El pago es directo con el operador.';

  @override
  String get accesoPortadaOperadorRecibeTitulo => 'Recibe solicitudes';

  @override
  String get accesoPortadaOperadorRecibeDetalle =>
      'Te avisamos de las solicitudes de fumigación de los departamentos donde trabajas, con las hectáreas, el cultivo y las fotos del terreno.';

  @override
  String get accesoPortadaOperadorOfreceTitulo => 'Ofrece tu precio';

  @override
  String get accesoPortadaOperadorOfreceDetalle =>
      'Acepta el precio por hectárea del cliente o envía tu contraoferta. El cliente elige con quién trabajar.';

  @override
  String get accesoPortadaOperadorCobraTitulo => 'Cobras lo acordado';

  @override
  String get accesoPortadaOperadorCobraDetalle =>
      'El monto es las hectáreas solicitadas por el precio acordado. El cliente te paga directo, fuera de la app.';

  @override
  String get historialMesEne => 'Ene';

  @override
  String get historialMesFeb => 'Feb';

  @override
  String get historialMesMar => 'Mar';

  @override
  String get historialMesAbr => 'Abr';

  @override
  String get historialMesMay => 'May';

  @override
  String get historialMesJun => 'Jun';

  @override
  String get historialMesJul => 'Jul';

  @override
  String get historialMesAgo => 'Ago';

  @override
  String get historialMesSep => 'Sep';

  @override
  String get historialMesOct => 'Oct';

  @override
  String get historialMesNov => 'Nov';

  @override
  String get historialMesDic => 'Dic';

  @override
  String solicitudesVerOfertas(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ofertas',
      one: '1 oferta',
    );
    return 'Ver $_temp0';
  }

  @override
  String solicitudesOperadoresOfertaron(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad operadores ofertaron',
      one: '1 operador ofertó',
    );
    return '$_temp0. Compáralas y elige la que prefieras.';
  }

  @override
  String solicitudesComentarioEntreComillas(String comentario) {
    return '«$comentario»';
  }

  @override
  String historialEnServicios(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad servicios',
      one: '1 servicio',
    );
    return 'en $_temp0';
  }

  @override
  String historialSemanticaHectareasPorMes(String detalle) {
    return 'Hectáreas fumigadas por mes: $detalle';
  }

  @override
  String get calificarTocaEstrella => 'Toca una estrella';

  @override
  String get calificarMalo => 'Malo';

  @override
  String get calificarRegular => 'Regular';

  @override
  String get calificarBueno => 'Bueno';

  @override
  String get calificarMuyBueno => 'Muy bueno';

  @override
  String get calificarExcelente => 'Excelente';

  @override
  String get terrenosSubePublicar => 'se sube al publicar';

  @override
  String get terrenosPudoSubir => 'no se pudo subir';

  @override
  String get terrenosFotosDelTerreno => 'Fotos del terreno';

  @override
  String get terrenosClienteSubioFotosDel =>
      'El cliente no subió fotos del terreno. Si te eligen, pregúntale por el estado del lote en el chat.';

  @override
  String terrenosFoto(int _actual, int fotos) {
    return 'Foto $_actual de $fotos';
  }

  @override
  String get terrenosCerrar => 'Cerrar';

  @override
  String terrenosFotos(int fotos, int maximo) {
    return '$fotos de $maximo fotos';
  }

  @override
  String get terrenosSubenCuandoPubliquesSolicitud =>
      'Se suben cuando publiques la solicitud.';

  @override
  String get terrenosOperadorLasAntesOfertar =>
      'El operador las ve antes de ofertar.';

  @override
  String get terrenosTomarUnaFoto => 'Tomar una foto';

  @override
  String get terrenosElegirGaleria => 'Elegir de la galería';

  @override
  String get terrenosAgregarUnaFotoDel => 'Agregar una foto de la propiedad';

  @override
  String get terrenosAgregar => 'Agregar';

  @override
  String get proveedorDronDronRegistrado => '1 dron registrado';

  @override
  String proveedorDronDronesRegistrados(int drones) {
    return '$drones drones registrados';
  }

  @override
  String get proveedorDronMisDrones => 'Mis drones';

  @override
  String get proveedorDronPudimosCargarTusDrones =>
      'No pudimos cargar tus drones';

  @override
  String get proveedorDronRevisaConexionVolveIntentar =>
      'Revisa la conexión y vuelve a intentarlo.';

  @override
  String get proveedorDronTodaviaRegistrasteDrones =>
      'Todavía no registraste drones';

  @override
  String get proveedorDronSinDronAprobadoLlegan =>
      'Sin un dron aprobado no llegan ofertas. Cada dron lo aprueba un administrador.';

  @override
  String get marketplaceAccesoFumigacionConDron => 'Fumigación con dron';

  @override
  String get marketplaceAccesoFumigacionConDronPrecio =>
      'Fumigación con dron, al precio que acuerdes';

  @override
  String get marketplaceAccesoPublicaLoteRecibeOfertas =>
      'Publica tu lote, recibe ofertas de operadores y elige. El pago es directo con el operador.';

  @override
  String get marketplaceAccesoComoVasUsarAgroya => '¿Cómo vas a usar AgroYa?';

  @override
  String get marketplaceAccesoEligeRol => 'Elige tu rol';

  @override
  String marketplaceAccesoContinuarComo(String enBoton) {
    return 'Continuar como $enBoton';
  }

  @override
  String get marketplaceAccesoTengoCuenta => 'Ya tengo cuenta';

  @override
  String fotoPerfilFotoPerfilTocaPara(String nombre) {
    return 'Foto de perfil de $nombre. Toca para verla o cambiarla';
  }

  @override
  String get fotoPerfilSinFotoPerfilToca =>
      'Sin foto de perfil. Toca para agregar una';

  @override
  String get fotoPerfilSubiendoFoto => 'Subiendo foto…';

  @override
  String get fotoPerfilCambiarFoto => 'Cambiar foto';

  @override
  String get fotoPerfilAgregarFoto => 'Agregar foto';

  @override
  String get fotoPerfilQuitar => 'Quitar';

  @override
  String get fotoPerfilConUnaFotoCliente =>
      'Con una foto, el cliente te reconoce al llegar al lote.';

  @override
  String get fotoPerfilReintentar => 'Reintentar';

  @override
  String get fotoPerfilVer => 'Ver foto';

  @override
  String get fotoPerfilVerDescripcion => 'Tu foto de perfil';

  @override
  String get fotoPerfilVerCargando => 'Cargando tu foto';

  @override
  String get fotoPerfilVerError =>
      'No pudimos cargar tu foto. Vuelve a intentarlo.';

  @override
  String get fotoPerfilVerSinRed => 'Sin conexión. Conéctate para ver tu foto.';

  @override
  String get fotoPerfilTomarUnaFoto => 'Tomar una foto';

  @override
  String get fotoPerfilElegirGaleria => 'Elegir de la galería';

  @override
  String get fotoPerfilQuitarFoto => 'Quitar la foto';

  @override
  String get fotoSinConexionReintentar =>
      'Sin conexión. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get fotoPerfilNoPreparada =>
      'No pudimos preparar la foto. Prueba con otra.';

  @override
  String get fotoPerfilQuitada => 'Quitamos tu foto. Verás tus iniciales.';

  @override
  String get fotoPerfilNoQuitada =>
      'No pudimos quitar la foto. Vuelve a intentarlo.';

  @override
  String get fotoPerfilActualizada =>
      'Listo: tu foto de perfil está actualizada.';

  @override
  String get fotoPerfilNoSubida =>
      'No pudimos subir la foto. Vuelve a intentarlo.';

  @override
  String terrenosFotosMaximo(int maximo) {
    return 'Ya tienes $maximo fotos, el máximo. Quita una para agregar otra.';
  }

  @override
  String get terrenosFotoNoPreparada =>
      'No pudimos preparar la foto. Prueba con otra.';

  @override
  String get terrenosFotoGuardada => 'Foto guardada.';

  @override
  String get terrenosFotoNoSubida =>
      'No pudimos subir la foto. Vuelve a intentarlo.';

  @override
  String get terrenosFotoQuitada => 'Quitamos la foto.';

  @override
  String get terrenosQuitarDetalle =>
      'Se borra de la propiedad. Los operadores dejarán de verla, también en las solicitudes que ya publicaste.';

  @override
  String get terrenosFotoEstadoGuardada => 'guardada';

  @override
  String get terrenosFotoEstadoSubiendo => 'subiendo';

  @override
  String get terrenosFotoEstadoQuitando => 'quitando';

  @override
  String get terrenosFotoNoQuitada =>
      'No pudimos quitar la foto. Vuelve a intentarlo.';

  @override
  String get fotoMuyPesada =>
      'La foto es muy pesada. Elige otra o toma una nueva.';

  @override
  String get fotoNoProcesable =>
      'No pudimos procesar la foto. Vuelve a tomarla; si sigue fallando, cierra y abre la app.';

  @override
  String get fotoPermisoCamaraDenegado =>
      'AgroYa no tiene permiso para usar la cámara. Actívalo en los ajustes del teléfono.';

  @override
  String get componentesEnviando => 'Enviando…';

  @override
  String get componentesAceptarServicio => 'Aceptar servicio';

  @override
  String uiMapaDelLote(String nombre, String ubicacion) {
    return 'Mapa del lote $nombre, $ubicacion';
  }

  @override
  String get uiMapaLotes => 'Mapa de lotes';

  @override
  String uiEstado(String etiqueta) {
    return 'Estado: $etiqueta';
  }

  @override
  String uiCurso(String texto) {
    return '$texto, en curso';
  }

  @override
  String get uiMostrarContrasena => 'Mostrar contraseña';

  @override
  String get uiOcultarContrasena => 'Ocultar contraseña';

  @override
  String proveedorDronBateriaCiclosPorCiento(
    int ciclosBateria,
    int cicloMaximoBateria,
    int porcentaje,
  ) {
    return 'Batería: $ciclosBateria de $cicloMaximoBateria ciclos, $porcentaje por ciento de la vida útil';
  }

  @override
  String get proveedorDronCiclosBateria => 'Ciclos de batería';

  @override
  String proveedorDronDe(int cicloMaximoBateria) {
    return '/$cicloMaximoBateria';
  }

  @override
  String get proveedorDronBateriaCumplioVidaUtil =>
      'La batería cumplió su vida útil. Hay que cambiarla.';

  @override
  String proveedorDronQuedanCiclosPlanificaRecambio(int ciclosRestantes) {
    return 'Quedan $ciclosRestantes ciclos. Planifica el recambio.';
  }

  @override
  String proveedorDronQuedanCiclosVidaUtil(int ciclosRestantes) {
    return 'Quedan $ciclosRestantes ciclos de vida útil.';
  }

  @override
  String get proveedorPerfilEstasHabilitadoParaRecibir =>
      'Estás habilitado para recibir ofertas.';

  @override
  String get proveedorPerfilAdministradorEstaRevisandoTus =>
      'Un administrador está revisando tus datos. Te avisamos cuando puedas recibir ofertas.';

  @override
  String get proveedorPerfilRecibisOfertasMientrasDure =>
      'No recibes ofertas mientras dure la suspensión.';

  @override
  String get proveedorPerfilSolicitudAproboPodesCorregir =>
      'Tu registro no se aprobó. Puedes corregir los datos y reenviarlo.';

  @override
  String proveedorPerfilMotivo(String motivo) {
    return 'Motivo: $motivo';
  }

  @override
  String get proveedorPerfilServicios => 'SERVICIOS';

  @override
  String get proveedorPerfilHectareas => 'HECTÁREAS';

  @override
  String get proveedorPerfilCancelacion => 'CANCELACIÓN';

  @override
  String proveedorPerfilCalificacionPromedioSobreCalificaciones(
    String promedio,
    int total,
  ) {
    return 'Calificación promedio $promedio de 5, sobre $total calificaciones';
  }

  @override
  String get proveedorPerfilCalificacion => '1 calificación';

  @override
  String proveedorPerfilCalificaciones(int total) {
    return '$total calificaciones';
  }

  @override
  String terrenosFotoDelTerreno(int numero, String estado) {
    return 'Foto $numero de la propiedad, $estado';
  }

  @override
  String get terrenosReintentar => 'Reintentar';

  @override
  String terrenosQuitarFoto(int numero) {
    return 'Quitar la foto $numero';
  }

  @override
  String get proveedorAccesoEntrar => 'Ingresar';

  @override
  String get proveedorAccesoSoyOperadorQuieroRegistrarme =>
      'Soy operador y quiero registrarme';

  @override
  String get proveedorAccesoDatosPersonales => 'Datos personales';

  @override
  String get proveedorAccesoEquipo => 'Tu equipo';

  @override
  String get proveedorAccesoFotosDelDron => 'Fotos del dron';

  @override
  String get proveedorAccesoAsiIdentificamosContactanLos =>
      'Así te identificamos y te contactan los clientes.';

  @override
  String get proveedorAccesoDronVehiculoRevisamosAntes =>
      'Opcional: puedes agregar tu dron ahora o después. Lo revisamos antes de aprobarlo.';

  @override
  String get proveedorAccesoFotosDronApoyo =>
      'Sube las fotos que quieras. También puedes hacerlo después.';

  @override
  String get proveedorAccesoTelefono => 'Teléfono';

  @override
  String get proveedorAccesoRevisionTerminarRegistro =>
      'En revisión al terminar el registro';

  @override
  String get proveedorAccesoCapacidadDelTanqueLitros =>
      'Capacidad del tanque (litros)';

  @override
  String get proveedorAccesoRegistroOperador => 'Registro de operador';

  @override
  String get proveedorAccesoPasoAnterior => 'Paso anterior';

  @override
  String get proveedorAccesoContinuar => 'Continuar';

  @override
  String get proveedorAccesoCrearCuenta => 'Crear cuenta';

  @override
  String proveedorAccesoPaso(int paso, int total, String titulo) {
    return 'Paso $paso de $total, $titulo';
  }

  @override
  String proveedorAccesoPaso2(int paso, int total) {
    return 'PASO $paso DE $total';
  }

  @override
  String get proveedorAccesoTomarOtra => 'Tomar otra';

  @override
  String get proveedorAccesoQuitar => 'Quitar';

  @override
  String get proveedorAccesoRegistroEstaRevision =>
      'Tu registro está en revisión';

  @override
  String get proveedorAccesoAdministradorRevisaDron =>
      'Un administrador revisa tu dron. Mientras tanto no verás solicitudes; te avisamos cuando estés aprobado.';

  @override
  String get proveedorAccesoEntrarApp => 'Ingresar a la app';

  @override
  String get proveedorNegociacionLasSolicitudesLasOfertas =>
      'las solicitudes y las ofertas necesitan red.';

  @override
  String get proveedorNegociacionBuscarUbicacion => 'Buscar lugar o cultivo';

  @override
  String get proveedorNegociacionVenceHoy => 'Vence hoy';

  @override
  String get operadorMercadoFiltroTodos => 'Todos';

  @override
  String get operadorMercadoFiltroUrgente => 'Urgente';

  @override
  String get operadorMercadoFiltroHasta100 => '-100 ha';

  @override
  String get operadorMercadoFiltroHasta200 => '-200 ha';

  @override
  String get operadorMercadoFiltroMas200 => '+200 ha';

  @override
  String get operadorMercadoFiltroSoya => 'Soya';

  @override
  String get operadorMercadoFiltroMaiz => 'Maíz';

  @override
  String get operadorMercadoFiltroPotrero => 'Potrero';

  @override
  String operadorMercadoVacioConFiltro(String filtros) {
    return 'Ninguna solicitud con «$filtros»';
  }

  @override
  String get operadorMercadoVerTodas => 'Ver todas';

  @override
  String get proveedorNegociacionAbierta => 'Abierta';

  @override
  String get proveedorNegociacionSolicitudAbierta => 'Solicitud abierta';

  @override
  String proveedorNegociacionLote(String cultivo) {
    return 'Lote de $cultivo';
  }

  @override
  String get proveedorNegociacionAceptarNecesitaRedReintenta =>
      'aceptar necesita red. Vuelve a intentarlo con señal.';

  @override
  String proveedorNegociacionOfertaEnviadaPorSigues(String precioHa) {
    return 'Oferta enviada a $precioHa por ha. La sigues en «Ofertas».';
  }

  @override
  String get proveedorNegociacionNegociacionEstaSolicitudCerro =>
      'Tu negociación en esta solicitud ya se cerró. No puedes ofertar de nuevo.';

  @override
  String get proveedorNegociacionOfertasteAquiSigueNegociacion =>
      'Ya ofertaste aquí. Sigue la negociación en «Ofertas».';

  @override
  String get proveedorNegociacionContraofertar => 'Contraofertar';

  @override
  String proveedorNegociacionAceptar(String precioHaPropuesto) {
    return 'Aceptar $precioHaPropuesto';
  }

  @override
  String get proveedorNegociacionVerDetalleDelLote => 'Ver detalle del lote';

  @override
  String get proveedorNegociacionSinConexion => 'Sin conexión';

  @override
  String get proveedorNegociacionMapaSolicitudesNecesitaSenal =>
      'El mapa de solicitudes necesita señal para mostrar lo que hay disponible. Vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionPudimosCargarLasSolicitudes =>
      'No pudimos cargar las solicitudes';

  @override
  String get proveedorNegociacionIntentaNuevoMomento =>
      'Vuelve a intentarlo en un momento.';

  @override
  String get proveedorNegociacionNingunaSolicitudConEstos =>
      'Ninguna solicitud con estos filtros';

  @override
  String get proveedorNegociacionHaySolicitudesAbiertasAhora =>
      'No hay solicitudes abiertas ahora';

  @override
  String get proveedorNegociacionQuitaAlgunFiltroPrueba =>
      'Quita algún filtro o prueba con otra búsqueda.';

  @override
  String get proveedorNegociacionActivaLosAvisosPerfil =>
      'Activa las notificaciones en tu perfil y te avisamos cuando llegue una que te corresponda.';

  @override
  String get proveedorNegociacionCargando => 'Cargando…';

  @override
  String get proveedorNegociacionVerMasSolicitudes => 'Ver más solicitudes';

  @override
  String proveedorNegociacionSolicitudes(
    String nombre,
    int cuantas,
    String ha,
  ) {
    return '$nombre: $cuantas solicitudes, $ha';
  }

  @override
  String get proveedorNegociacionOfertaste => 'Ofertaste';

  @override
  String get proveedorNegociacionCerrada => 'Cerrada';

  @override
  String proveedorNegociacionTotal(String montoPropuesto) {
    return 'total $montoPropuesto';
  }

  @override
  String get proveedorNegociacionSinOfertas => 'sin ofertas';

  @override
  String get proveedorNegociacionAvisos => 'Notificaciones';

  @override
  String get proveedorNegociacionPudimosCargarTusAvisos =>
      'No pudimos cargar tus notificaciones';

  @override
  String get proveedorNegociacionNuevasSolicitudes => 'Nuevas solicitudes';

  @override
  String get proveedorNegociacionAvisamosCuandoClientePublica =>
      'Te avisamos cuando un cliente publica una solicitud que te corresponde. Así ofertas antes que los demás.';

  @override
  String get proveedorNegociacionRegiones => 'Regiones';

  @override
  String get proveedorNegociacionTodasLasRegiones => 'Todas las regiones';

  @override
  String get proveedorNegociacionHectareasMinimas => 'Hectáreas mínimas';

  @override
  String get proveedorNegociacionCualquiera => 'Cualquiera';

  @override
  String proveedorNegociacionHa2(String ha) {
    return '$ha ha';
  }

  @override
  String get proveedorNegociacionSuperficie => 'Superficie';

  @override
  String get proveedorNegociacionPrecioOfrecido => 'Precio ofrecido';

  @override
  String get proveedorNegociacionSinConexionVesLos =>
      'Sin conexión. Ves los mensajes que ya recibimos; los nuevos llegan cuando vuelva la señal.';

  @override
  String get proveedorNegociacionTodaviaHayMensajes =>
      'Todavía no hay mensajes';

  @override
  String get proveedorNegociacionEscribeleClienteParaCoordinar =>
      'Escríbele al cliente para coordinar cómo llegar al lote y a qué hora.';

  @override
  String get proveedorNegociacionServicioCerroPuedesLeer =>
      'El servicio ya cerró: puedes leer la conversación pero no escribir.';

  @override
  String get proveedorNegociacionEscribeMensaje => 'Escribe un mensaje';

  @override
  String get proveedorNegociacionEnviarMensaje => 'Enviar mensaje';

  @override
  String get proveedorNegociacionSolicitud => 'Solicitud';

  @override
  String get proveedorNegociacionPudimosAbrirSolicitud =>
      'No pudimos abrir la solicitud';

  @override
  String get proveedorNegociacionParaVerDetalleOfertar =>
      'Para ver el detalle y ofertar necesitas señal. Vuelve a intentarlo cuando tengas señal.';

  @override
  String proveedorNegociacionPor(String precioHaPropuesto) {
    return '$precioHaPropuesto por ha';
  }

  @override
  String proveedorNegociacionTotalEstimado(String montoPropuesto) {
    return 'Total estimado $montoPropuesto';
  }

  @override
  String get proveedorNegociacionTodaviaTieneOfertasPrimero =>
      'Todavía no tiene ofertas: sé el primero.';

  @override
  String get proveedorNegociacionTieneOfertaVigente =>
      'Ya tiene 1 oferta vigente.';

  @override
  String proveedorNegociacionTieneOfertasVigentes(int ofertasVigentes) {
    return 'Ya tiene $ofertasVigentes ofertas vigentes.';
  }

  @override
  String get proveedorNegociacionContactoConClienteLlega =>
      'Los datos de contacto del cliente se muestran solo si te elige. Hasta entonces no ves su nombre, teléfono ni dirección.';

  @override
  String proveedorNegociacionOfertaEnviadaPorVes(String precioHa) {
    return 'Oferta enviada: $precioHa por ha. La ves en «Mis ofertas».';
  }

  @override
  String get proveedorNegociacionFechaDeseada => 'Fecha deseada';

  @override
  String proveedorNegociacionAl(String ventanaDesde, String ventanaHasta) {
    return '$ventanaDesde al $ventanaHasta';
  }

  @override
  String get proveedorNegociacionAplicacion => 'Aplicación';

  @override
  String get proveedorNegociacionProducto => 'Producto';

  @override
  String get proveedorNegociacionPoneProducto => 'Quién aporta el producto';

  @override
  String get proveedorNegociacionCliente => 'El cliente';

  @override
  String get proveedorNegociacionTu => 'Tú';

  @override
  String get proveedorNegociacionUrgencia => 'Urgencia';

  @override
  String get proveedorNegociacionPideAtencionPronta => 'Lo necesita pronto';

  @override
  String get proveedorNegociacionComoLlegar => 'Cómo llegar';

  @override
  String get proveedorNegociacionCuidar => 'Colindantes sensibles';

  @override
  String get proveedorNegociacionAbiertaHasta => 'Abierta hasta';

  @override
  String proveedorNegociacionContraofertarPrecio(String precio) {
    return 'Contraofertar Bs $precio/ha';
  }

  @override
  String get proveedorNegociacionEscribePrecioMayorCero =>
      'Escribe un precio mayor a cero.';

  @override
  String get proveedorNegociacionMismoPrecioCambialoAcepta =>
      'Es el mismo precio. Cámbialo o acepta el actual.';

  @override
  String proveedorNegociacionPor2(
    String etiquetaReferencia,
    String precioReferencia,
  ) {
    return '$etiquetaReferencia: $precioReferencia por ha';
  }

  @override
  String get proveedorNegociacionPrecioPorHectarea =>
      'Tu precio por hectárea (Bs)';

  @override
  String get proveedorNegociacionTotalApareceCuandoEscribes =>
      'El total aparece cuando escribes el precio.';

  @override
  String get proveedorNegociacionMensajeParaClienteOpcional =>
      'Mensaje para el cliente (opcional)';

  @override
  String get proveedorNegociacionTusOfertasVenCon =>
      'tus ofertas se ven con red.';

  @override
  String get proveedorNegociacionQueVesPuedeEstar =>
      'lo que ves puede estar desactualizado.';

  @override
  String get proveedorNegociacionMisOfertas => 'Mis ofertas';

  @override
  String get proveedorNegociacionDisponibles => 'Disponibles';

  @override
  String get proveedorNegociacionActivas => 'Activas';

  @override
  String get proveedorNegociacionGanadas => 'Ganadas';

  @override
  String get proveedorNegociacionCerradas => 'Cerradas';

  @override
  String get proveedorNegociacionParaVerResponderTus =>
      'Para ver y responder tus ofertas necesitas señal. Vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionPudimosCargarTusOfertas =>
      'No pudimos cargar tus ofertas';

  @override
  String get proveedorNegociacionTodaviaHicisteOfertas =>
      'Todavía no hiciste ofertas';

  @override
  String get proveedorNegociacionAbreUnaSolicitudMapa =>
      'En Solicitudes, abre una y acepta el precio del cliente o propón el tuyo.';

  @override
  String get proveedorNegociacionTienesNegociacionesActivas =>
      'No tienes negociaciones activas';

  @override
  String get proveedorNegociacionCuandoOfertesMapaConversacion =>
      'Cuando ofertes en Solicitudes, la conversación aparece aquí.';

  @override
  String get proveedorNegociacionAunGanasteNinguna => 'Aún no ganaste ninguna';

  @override
  String get proveedorNegociacionLasSolicitudesLasQue =>
      'Las solicitudes en las que el cliente te elige quedan aquí.';

  @override
  String get proveedorNegociacionNadaCerradoTodavia => 'Nada cerrado todavía';

  @override
  String get proveedorNegociacionLasOfertasRechazadasRetiradas =>
      'Las ofertas rechazadas, retiradas o vencidas se guardan aquí.';

  @override
  String proveedorNegociacionTurno(int rondaQueSigue) {
    return 'Tu turno · R$rondaQueSigue/5';
  }

  @override
  String proveedorNegociacionEsperando(int rondaQueSigue) {
    return 'Esperando · R$rondaQueSigue/5';
  }

  @override
  String get proveedorNegociacionAceptada => 'Aceptada';

  @override
  String get proveedorNegociacionRechazada => 'Rechazada';

  @override
  String proveedorNegociacionSolicitud2(int solicitudId) {
    return 'Solicitud $solicitudId';
  }

  @override
  String proveedorNegociacionHa3(String hectareas) {
    return '$hectareas ha';
  }

  @override
  String get proveedorNegociacionCliente2 => 'Cliente';

  @override
  String proveedorNegociacionVenceLas(String venceEn, String venceEn2) {
    return 'Vence $venceEn a las $venceEn2';
  }

  @override
  String get proveedorNegociacionOfertarNecesitaRedPrecio =>
      'ofertar necesita red. Tu precio se conserva y no se envió nada.';

  @override
  String get proveedorNegociacionVolver => 'Volver';

  @override
  String get proveedorNegociacionYaNoDisponible =>
      'Esta solicitud ya no está disponible';

  @override
  String get proveedorNegociacionYaNoDisponibleDetalle =>
      'El cliente la cerró o se la dieron a otro operador. Puedes ver otras en Solicitudes.';

  @override
  String get proveedorNegociacionNegociacionConCliente =>
      'Negociación con el cliente';

  @override
  String proveedorNegociacionRonda(int ronda, int total) {
    return 'Ronda $ronda de $total';
  }

  @override
  String get proveedorNegociacionAbrirNegociacionNecesitaRed =>
      'abrir la negociación necesita red.';

  @override
  String get proveedorNegociacionNegociarEntreDosPersonas =>
      'Negociar necesita señal. No se perdió nada: vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionPudimosAbrirNegociacion =>
      'No pudimos abrir la negociación';

  @override
  String get proveedorNegociacionTu2 => 'TÚ';

  @override
  String get proveedorNegociacionPublicado => 'Publicado';

  @override
  String get proveedorNegociacionAceptasteSolicitudTuyaContacto =>
      'Aceptaste la oferta: la solicitud es tuya. Los datos del cliente aparecen en «Servicio».';

  @override
  String get proveedorNegociacionRechazasteOfertaNegociacionCerro =>
      'Rechazaste la oferta. La negociación se cerró.';

  @override
  String get proveedorNegociacionRetirasteOfertaNegociacionCerro =>
      'Retiraste tu oferta. La negociación se cerró.';

  @override
  String get proveedorNegociacionEsperandoClienteAvisamosCuando =>
      'Esperando al cliente · te avisamos cuando responda';

  @override
  String get proveedorNegociacionEstaNegociacionCerroPuede =>
      'Esta negociación ya se cerró. No se puede ofertar de nuevo.';

  @override
  String get proveedorNegociacionTurnoRondaFinalAceptas =>
      'Tu turno · es la ronda final: aceptas o la negociación se cierra';

  @override
  String proveedorNegociacionTurnoDespuesSoloQueda(int rondasMaximas) {
    return 'Tu turno · después solo queda la ronda $rondasMaximas';
  }

  @override
  String proveedorNegociacionTurnoRonda(int ronda, int rondasMaximas) {
    return 'Tu turno · ronda $ronda de $rondasMaximas';
  }

  @override
  String get proveedorNegociacionVerMisOfertas => 'Ver mis ofertas';

  @override
  String get proveedorNegociacionRetirarOferta => 'Retirar mi oferta';

  @override
  String get proveedorNegociacionPrecioPorHectarea2 => 'Tu precio por hectárea';

  @override
  String proveedorNegociacionTotal2(String total) {
    return 'total $total';
  }

  @override
  String get proveedorNegociacionAceptar2 => 'Aceptar';

  @override
  String proveedorNegociacionAceptar3(String aceptable) {
    return 'Aceptar $aceptable';
  }

  @override
  String proveedorNegociacionReintentar(int precio) {
    return 'Reintentar $precio';
  }

  @override
  String proveedorNegociacionEnviar(int precio) {
    return 'Enviar $precio';
  }

  @override
  String get proveedorNegociacionRechazar => 'Rechazar';

  @override
  String get proveedorNegociacionTitulo => 'Negociación';

  @override
  String get proveedorNegociacionTuTurno => 'Tu turno';

  @override
  String get proveedorNegociacionHistorial => 'Ofertas';

  @override
  String get proveedorNegociacionQuienCliente => 'Cliente';

  @override
  String get proveedorNegociacionQuienTu => 'Tú';

  @override
  String proveedorNegociacionNotaPenultima(int rondasMaximas) {
    return 'Después de esta solo queda la ronda $rondasMaximas.';
  }

  @override
  String get proveedorNegociacionNotaFinal =>
      'Es la ronda final: aceptas o la negociación se cierra.';

  @override
  String get proveedorNegociacionUnidadPrecio => 'Bs por hectárea';

  @override
  String proveedorNegociacionAceptarPrecio(String precio) {
    return 'Aceptar Bs $precio/ha';
  }

  @override
  String proveedorNegociacionReintentarPrecio(String precio) {
    return 'Reintentar Bs $precio/ha';
  }

  @override
  String get proveedorNegociacionCambiaPrecio =>
      'Es el precio del cliente. Cámbialo para contraofertar.';

  @override
  String proveedorNegociacionTotalDetalle(String hectareas, String precio) {
    return '$hectareas × Bs $precio';
  }

  @override
  String proveedorNegociacionPrecioClienteDetalle(
    String total,
    String hectareas,
  ) {
    return 'Total Bs $total · $hectareas';
  }

  @override
  String get negociacionNotaTotal =>
      'Vista previa: el monto final lo calcula el servidor y se paga fuera de la app.';

  @override
  String get proveedorEjecucionServicio => 'Servicio';

  @override
  String get contratosErrorTitulo => 'No pudimos leer tus trabajos';

  @override
  String get contratosErrorDetalle =>
      'Algo falló de nuestro lado. Vuelve a intentarlo en un momento.';

  @override
  String get contratosErrorSinRed =>
      'Necesitamos señal para ver tus trabajos. Conéctate y vuelve a intentarlo.';

  @override
  String get contratosActualizacionFallo =>
      'No pudimos actualizar. Estás viendo lo último que cargó; desliza hacia abajo para reintentar.';

  @override
  String get proveedorEjecucionTodaviaTienesServicioAdjudicado =>
      'Todavía no tienes un trabajo en marcha';

  @override
  String get proveedorEjecucionCuandoClienteElijaServicio =>
      'Cuando un cliente te elija, el servicio aparece aquí con sus datos de contacto. Desliza hacia abajo para actualizar.';

  @override
  String get proveedorEjecucionPrecioAcordado => 'Precio acordado';

  @override
  String proveedorEjecucionPor(String precioHaAcordado) {
    return '$precioHaAcordado por ha';
  }

  @override
  String proveedorEjecucionAl(String ventanaDesde, String ventanaHasta) {
    return '$ventanaDesde al $ventanaHasta';
  }

  @override
  String get proveedorEjecucionProducto => 'Producto';

  @override
  String get proveedorEjecucionPoneProducto => 'Quién aporta el producto';

  @override
  String get proveedorEjecucionCliente => 'El cliente';

  @override
  String get proveedorEjecucionTu => 'Tú';

  @override
  String get proveedorEjecucionComoLlegar => 'Cómo llegar';

  @override
  String get proveedorEjecucionCuidar => 'Colindantes sensibles';

  @override
  String get contratoRescindidoEstado => 'Trabajo rescindido';

  @override
  String get contratoElAcuerdo => 'Lo acordado';

  @override
  String get contratoMontoAcordado => 'Monto acordado';

  @override
  String get contratoPeriodo => 'Periodo';

  @override
  String get contratoAcuerdoEnPersona =>
      'Cómo y cuándo se trabaja el lote lo acuerdas en persona con el cliente. AgroYa registra lo acordado, no acompaña el trabajo.';

  @override
  String get contratoPasarEnTrabajo => 'Pasar a «En trabajo»';

  @override
  String get contratoYaEnTrabajo =>
      'Estás en «En trabajo»: no recibes notificaciones de nuevas solicitudes hasta que vuelvas a «Disponible».';

  @override
  String get contratoRescindir => 'Rescindir trabajo';

  @override
  String get contratoRescindirTitulo => '¿Rescindir el trabajo?';

  @override
  String get contratoRescindirAviso =>
      'Rescindir baja tu calificación. El cliente podrá calificarte.';

  @override
  String get contratoMotivo => 'Motivo';

  @override
  String contratoMotivoCorto(int minimo) {
    return 'Escribe al menos $minimo caracteres.';
  }

  @override
  String get contratoVolver => 'Volver';

  @override
  String get contratoRescindidoAviso =>
      'Rescindiste el trabajo. Ya puedes calificar al cliente.';

  @override
  String get contratoSinRed =>
      'No hay conexión. No se guardó nada: conéctate y vuelve a intentarlo.';

  @override
  String get contratoErrorGenerico =>
      'No pudimos completar la acción. Vuelve a intentarlo en un momento.';

  @override
  String get contratoNoPermiteRescindir =>
      'Este trabajo ya no se puede rescindir. Vuelve a la lista de servicios y actualiza.';

  @override
  String get contratoCalificarCliente => 'Calificar al cliente';

  @override
  String get contratoCalificarTitulo => '¿Cómo fue el trabajo?';

  @override
  String get contratoCalificarEtiquetas => '¿Qué destacas? (opcional)';

  @override
  String get contratoCalificarComentario => 'Comentario (opcional)';

  @override
  String get contratoCalificarEnviar => 'Enviar calificación';

  @override
  String get contratoCalificarVerTrabajo => 'Ver el trabajo';

  @override
  String get contratoCalificarReintentar => 'Reintentar';

  @override
  String get contratoCalificarGracias =>
      'Gracias. Tu calificación quedó registrada.';

  @override
  String get contratoCalificado => 'Ya calificaste a este cliente';

  @override
  String contratoServiciosEnEjecucion(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad trabajos en marcha',
      one: '1 trabajo en marcha',
    );
    return '$_temp0';
  }

  @override
  String get proveedorAccesoSinConexionQueEscribiste =>
      'Sin conexión. Lo que escribiste se conserva: vuelve a intentarlo con señal y seguimos donde quedó.';

  @override
  String get proveedorAccesoPudimosCompletarRegistroIntenta =>
      'No pudimos completar el registro. Vuelve a intentarlo.';

  @override
  String get proveedorAccesoSesionVencioEntraNuevo =>
      'Tu sesión venció. Ingresa de nuevo.';

  @override
  String get proveedorAccesoSinConexionNecesitasSenal =>
      'Sin conexión. Necesitas señal para ingresar; lo que ya guardaste en el teléfono sigue ahí.';

  @override
  String get proveedorAccesoEstaCuentaEstaApp =>
      'Esta cuenta no es de esta app.';

  @override
  String get proveedorAccesoPudimosEntrarIntentaNuevo =>
      'No pudimos ingresar. Vuelve a intentarlo en un momento.';

  @override
  String get proveedorEntradaVerificacionVencida =>
      'Tu verificación venció. Pide un código nuevo para ingresar.';

  @override
  String get proveedorEntradaCuentaDeshabilitada =>
      'Esta cuenta está deshabilitada. Escribe a soporte para revisarla.';

  @override
  String get proveedorEntradaTelefonoEnConflicto =>
      'No es posible ingresar con este correo. Escribe a soporte para resolverlo.';

  @override
  String get proveedorEntradaNoDisponible =>
      'El ingreso con el correo no está disponible ahora. Vuelve a intentarlo más tarde.';

  @override
  String get proveedorNegociacionSinConexionPuedeQue =>
      'Sin conexión: puede que lo que ves esté desactualizado.';

  @override
  String get proveedorNegociacionListoClienteEligioPuedes =>
      '¡Listo! El cliente te eligió. Ya puedes escribirle desde «Servicio».';

  @override
  String get proveedorNegociacionRechazasteOfertaDelCliente =>
      'Rechazaste la oferta del cliente.';

  @override
  String get proveedorNegociacionRetirasteOferta => 'Retiraste tu oferta.';

  @override
  String get proveedorNegociacionEnviasteContraoferta =>
      'Enviaste tu contraoferta.';

  @override
  String get proveedorNegociacionHayConexionEnvioNada =>
      'Sin conexión. No se envió nada: vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionEsaOfertaEstaVigente =>
      'Esa oferta ya no está vigente: el cliente respondió o venció. Actualizamos tu lista.';

  @override
  String get proveedorNegociacionClienteEligioOtroOperador =>
      'El cliente ya eligió a otro operador para esta solicitud.';

  @override
  String get proveedorNegociacionEquipoEstaDisponiblePara =>
      'Tu equipo no está disponible para esas fechas. Revisa tus drones.';

  @override
  String get proveedorNegociacionSinConexionMensajeSigue =>
      'Sin conexión. Tu mensaje sigue aquí: vuelve a intentarlo.';

  @override
  String get proveedorNegociacionRetiroReintentaCuandoTengas =>
      'No se retiró. Vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionEnvioPrecioSigueAqui =>
      'No se envió. Tu precio sigue aquí: vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorNegociacionEsaOfertaEstaVigente2 =>
      'Esa oferta ya no está vigente: el cliente respondió o venció.';

  @override
  String get proveedorNegociacionHayConexionQueEscribiste =>
      'Sin conexión. Lo que escribiste se conserva: vuelve a intentarlo cuando tengas señal.';

  @override
  String proveedorDronFotosEnRevision(int n) {
    return '$n en revisión';
  }

  @override
  String proveedorDronFotosAprobadas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n aprobadas',
      one: '1 aprobada',
    );
    return '$_temp0';
  }

  @override
  String proveedorDronFotosRechazadas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rechazadas',
      one: '1 rechazada',
    );
    return '$_temp0';
  }

  @override
  String proveedorDronFotos(String detalle) {
    return 'Fotos: $detalle';
  }

  @override
  String proveedorEjecucionServicioSemantica(
    String hectareas,
    String cultivo,
    String estado,
    String pendientes,
  ) {
    return '$hectareas$cultivo, $estado$pendientes';
  }

  @override
  String proveedorEjecucionDeCultivo(String cultivo) {
    return ' de $cultivo';
  }

  @override
  String proveedorPerfilGraficoBarras(String detalle) {
    return 'Gráfico de barras de hectáreas por mes: $detalle';
  }

  @override
  String proveedorNegociacionTotalPrecioCliente(String monto, String ofertas) {
    return 'Total al precio del cliente: $monto$ofertas';
  }

  @override
  String proveedorNegociacionOfertasSufijo(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ofertas',
      one: '1 oferta',
    );
    return ' · $_temp0';
  }

  @override
  String proveedorNegociacionSolicitudSemantica(
    String ubicacion,
    String hectareas,
    String precio,
    int cantidad,
    String vence,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ofertas',
      one: '1 oferta',
    );
    return 'Solicitud en $ubicacion, $hectareas, $precio por hectárea, $_temp0$vence';
  }

  @override
  String get proveedorNegociacionUbicacionSinIndicar => 'ubicación sin indicar';

  @override
  String get proveedorNegociacionAvisosSinConexion =>
      'Sin conexión. Las notificaciones se configuran con señal.';

  @override
  String get proveedorNegociacionAvisosNoGuardado =>
      'No se guardó: no hay conexión. Vuelve a intentarlo con señal.';

  @override
  String proveedorNegociacionMapaSemantica(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes',
      one: '1 solicitud',
    );
    return 'Mapa de solicitudes abiertas, $_temp0';
  }

  @override
  String get proveedorNegociacionChatConCliente => 'Chat con el cliente';

  @override
  String get proveedorNegociacionEnviarContraoferta => 'Enviar contraoferta';

  @override
  String proveedorNegociacionOfertaSemantica(
    String titulo,
    String detalle,
    String etiqueta,
    String cliente,
    String mia,
  ) {
    return '$titulo, $detalle, $etiqueta$cliente$mia';
  }

  @override
  String proveedorNegociacionPrecioClienteSufijo(String precio) {
    return ', cliente $precio bolivianos por hectárea';
  }

  @override
  String proveedorNegociacionPrecioMioSufijo(String precio) {
    return ', tú $precio';
  }

  @override
  String proveedorNegociacionRondaSemantica(
    int ronda,
    int total,
    String turno,
  ) {
    return 'Ronda $ronda de $total$turno';
  }

  @override
  String get proveedorNegociacionEsTuTurno => ', es tu turno';

  @override
  String terrenosFotoSemantica(int numero, int total, String descripcion) {
    return 'Foto $numero de $total del terreno$descripcion';
  }

  @override
  String terrenosFotoDescripcionSufijo(String descripcion) {
    return ': $descripcion';
  }

  @override
  String get accesoRolCliente => 'Cliente';

  @override
  String get accesoRolClienteDetalle => 'Publico lotes y elijo al operador';

  @override
  String get accesoRolClienteBoton => 'cliente';

  @override
  String get accesoRolOperador => 'Operador';

  @override
  String get accesoRolOperadorDetalle => 'Busco lotes y negocio el precio';

  @override
  String get accesoRolOperadorBoton => 'operador';

  @override
  String get proveedorNegociacionVenceHoySufijo => ', vence hoy';

  @override
  String get proveedorAccesoDatoObligatorio => 'Este dato es obligatorio.';

  @override
  String get proveedorAccesoNumeroMayorCero =>
      'Escribe un número mayor a cero.';

  @override
  String get componentesSinSenal => 'Sin señal';

  @override
  String get componentesNuevoServicio => 'NUEVO SERVICIO';

  @override
  String get componentesTotal => 'Total';

  @override
  String get componentesSyncEnDispositivo => 'En este teléfono';

  @override
  String get componentesSyncSincronizando => 'Sincronizando';

  @override
  String get componentesSyncSincronizado => 'Sincronizado';

  @override
  String get componentesSyncSinSincronizar => 'Sin sincronizar';

  @override
  String get permisosCamaraQuienVe =>
      'Solo las ve el equipo de AgroYa que las revisa y, en las fotos del chat, la otra parte del servicio.';

  @override
  String get permisosCamaraSin =>
      'Sin la cámara no puedes enviar fotos desde la app.';

  @override
  String get permisosUbicacionQuienVe =>
      'Nadie más la ve: no sale de este teléfono ni se envía a AgroYa ni a la otra parte.';

  @override
  String get permisosUbicacionSin =>
      'Sin la ubicación no podrás centrar el mapa donde estás.';

  @override
  String get permisosNotificacionesQuienVe =>
      'Las notificaciones solo llegan a este teléfono. En Notificaciones puedes apagar las que no quieras.';

  @override
  String get permisosNotificacionesSin =>
      'Sin notificaciones solo te enteras de las novedades al abrir la app.';

  @override
  String get permisosDenegadoAjustes =>
      'Puedes activarlo en los ajustes del teléfono. Al volver, la app lo toma al instante.';

  @override
  String get permisosDenegadoReintento =>
      'Si cambias de idea, te lo volvemos a pedir cuando lo necesites.';

  @override
  String get permisosCerrar => 'Cerrar';

  @override
  String get cuentaEnRevisionTitulo => 'Tu cuenta está en revisión';

  @override
  String get cuentaRechazadaTitulo => 'Tu cuenta fue rechazada';

  @override
  String get cuentaSuspendidaTitulo => 'Tu cuenta está suspendida';

  @override
  String get cuentaEnRevisionOfertar =>
      'Podrás ofertar cuando un administrador apruebe tu cuenta. Mientras tanto puedes ver las solicitudes y sus detalles.';

  @override
  String get cuentaVerEstado => 'Ver estado de cuenta';

  @override
  String cuentaMotivo(String motivo) {
    return 'Motivo: $motivo';
  }

  @override
  String get cuentaQueFalta => 'Qué falta';

  @override
  String get cuentaFaltaDocumentoDetalle => 'Falta. Tócalo para tomar la foto.';

  @override
  String get cuentaFaltaDron => 'Tu dron';

  @override
  String get cuentaFaltaDronDetalle => 'Falta. Tócalo para registrar tu dron.';

  @override
  String get cuentaFaltanFotosDron => 'Fotos de tu dron';

  @override
  String get cuentaFaltanFotosDronDetalle =>
      'Faltan. No te impide trabajar. Tócalo para subirlas.';

  @override
  String get cuentaReenviar => 'Volver a enviar a revisión';

  @override
  String get cuentaErrorCarga => 'No pudimos revisar el estado de tu cuenta';

  @override
  String get cuentaErrorDetalle => 'Vuelve a intentarlo en un momento.';

  @override
  String get cuentaSinRed =>
      'Sin conexión. Necesitamos señal para revisar tu cuenta.';

  @override
  String get cuentaEstadoTitulo => 'Estado de tu cuenta';

  @override
  String get documentosTitulo => 'Mis documentos';

  @override
  String get documentosIntro =>
      'Necesitamos tu selfie y las dos caras de tu cédula. Se envían por conexión segura y no se guardan en tu teléfono.';

  @override
  String get documentosTipoSelfie => 'Selfie';

  @override
  String get documentosTipoCedulaAnverso => 'Cédula de identidad, anverso';

  @override
  String get documentosTipoCedulaReverso => 'Cédula de identidad, reverso';

  @override
  String get documentosDescripcionSelfie =>
      'Toma una foto de tu rostro, con buena luz y sin lentes oscuros.';

  @override
  String get documentosDescripcionCedulaAnverso =>
      'Foto del frente de tu cédula, legible y sin reflejos.';

  @override
  String get documentosDescripcionCedulaReverso =>
      'Foto del dorso de tu cédula, legible y sin reflejos.';

  @override
  String get documentosAccionSelfie => 'Tomar selfie';

  @override
  String get documentosAccionSelfieRepetir => 'Volver a tomar la selfie';

  @override
  String get documentosAccionCedula => 'Agregar foto';

  @override
  String get documentosAccionCedulaCambiar => 'Cambiar foto';

  @override
  String get documentosFilaPista => 'Abre el documento para verlo o enviarlo';

  @override
  String get documentosDetallePrivacidad =>
      'Se envía por conexión segura y no se guarda en tu teléfono.';

  @override
  String get documentosDetalleTocaParaAmpliar =>
      'Toca la foto para verla en grande.';

  @override
  String documentosVerEnviado(String documento) {
    return 'Ver en grande la foto enviada de $documento';
  }

  @override
  String get documentosSubiendo => 'Enviando tu foto…';

  @override
  String get documentosSelfieSinCamara =>
      'Sin la cámara no podemos tomar tu selfie, y es obligatoria. La foto no se puede elegir de la galería.';

  @override
  String get documentosCamaraNoDisponible =>
      'La cámara no está disponible en este dispositivo';

  @override
  String get documentosVolverATomar => 'Volver a tomar';

  @override
  String get documentosEtapaFaltante => 'Falta';

  @override
  String get documentosEtapaSubiendo => 'Subiendo';

  @override
  String get documentosEtapaEnRevision => 'En revisión';

  @override
  String get documentosEtapaAprobado => 'Aprobado';

  @override
  String get documentosEtapaRechazado => 'Rechazado';

  @override
  String get documentosEtapaVencido => 'Vencido';

  @override
  String get documentosEtapaError => 'No se envió';

  @override
  String get documentosReintentar => 'Reintentar';

  @override
  String documentosVence(String fecha) {
    return 'Vence el $fecha';
  }

  @override
  String get documentosErrorSinRed =>
      'Sin conexión. La foto sigue aquí: vuelve a intentarlo cuando tengas señal.';

  @override
  String get documentosErrorEnvio =>
      'No pudimos enviar la foto. Vuelve a intentarlo.';

  @override
  String get documentosErrorCarga => 'No pudimos abrir tus documentos';

  @override
  String get documentosVacio => 'No te pedimos ningún documento por ahora.';

  @override
  String get documentosVacioDetalle => 'Si falta algo, te lo mostramos aquí.';

  @override
  String documentosSemantica(String documento, String estado) {
    return '$documento, $estado';
  }

  @override
  String documentosVencio(String fecha) {
    return 'Venció el $fecha';
  }

  @override
  String documentosResumenPendientes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Te faltan $n documentos',
      one: 'Te falta 1 documento',
    );
    return '$_temp0';
  }

  @override
  String documentosResumenAvance(int enviados, int total) {
    return '$enviados de $total enviados';
  }

  @override
  String get documentosResumenListo => 'Enviaste todos tus documentos';

  @override
  String get documentosResumenListoDetalle =>
      'Un administrador los revisa. Te avisamos cuando los apruebe.';

  @override
  String get cuentaPasoRegistro => 'Registro';

  @override
  String get cuentaPasoDocumentos => 'Documentos';

  @override
  String get cuentaPasoRevision => 'Revisión';

  @override
  String get disponibilidadTitulo => 'Disponibilidad';

  @override
  String get disponibilidadIntro =>
      'Ocupado o en trabajo, dejas de recibir notificaciones de solicitudes nuevas. Sigues viendo el mapa y puedes ofertar.';

  @override
  String get disponibilidadDisponible => 'Disponible';

  @override
  String get disponibilidadDisponibleDetalle =>
      'Te avisamos de las solicitudes nuevas.';

  @override
  String get disponibilidadOcupado => 'Ocupado';

  @override
  String get disponibilidadOcupadoDetalle =>
      'No te avisamos de solicitudes nuevas.';

  @override
  String get disponibilidadEnTrabajo => 'En trabajo';

  @override
  String get disponibilidadEnTrabajoDetalle =>
      'No te avisamos mientras estás trabajando.';

  @override
  String disponibilidadTeMarcaron(String estado) {
    String _temp0 = intl.Intl.selectLogic(estado, {
      'ocupado': 'Te marcaron como ocupado',
      'en_trabajo': 'Te marcaron en trabajo',
      'other': 'Te marcaron como disponible',
    });
    return '$_temp0';
  }

  @override
  String disponibilidadEncargadoOcupado(String estado) {
    String _temp0 = intl.Intl.selectLogic(estado, {
      'en_trabajo': 'Tu encargado está en un trabajo',
      'other': 'Tu encargado está ocupado',
    });
    return '$_temp0: no recibes notificaciones de solicitudes nuevas aunque tú estés disponible.';
  }

  @override
  String get disponibilidadSinRed =>
      'Sin conexión. Tu disponibilidad no cambió: vuelve a intentarlo cuando tengas señal.';

  @override
  String get disponibilidadErrorCarga => 'No pudimos cargar tu disponibilidad';

  @override
  String get disponibilidadErrorDetalle => 'Vuelve a intentarlo en un momento.';

  @override
  String get disponibilidadTusAvisos => 'Tus notificaciones';

  @override
  String get disponibilidadAvisosActivos =>
      'Notificaciones de solicitudes nuevas: activadas';

  @override
  String get disponibilidadAvisosApagados =>
      'Notificaciones de solicitudes nuevas: desactivadas';

  @override
  String disponibilidadHectareasMinimas(String hectareas) {
    return 'Hectáreas mínimas: $hectareas';
  }

  @override
  String get disponibilidadCualquiera => 'cualquiera';

  @override
  String disponibilidadDepartamentosTrabajo(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Trabajas en $cantidad departamentos',
      one: 'Trabajas en 1 departamento',
      zero: 'Sin departamentos declarados',
    );
    return '$_temp0';
  }

  @override
  String get operadorMercadoEnOtroDepartamento => 'En otro departamento';

  @override
  String get avisosDepartamentosTrabajo => 'Departamentos donde trabajo';

  @override
  String get avisosDepartamentosTrabajoAyuda =>
      'Recibes solicitudes de estos departamentos y las que el cliente amplíe a otros.';

  @override
  String get avisosDepartamentoMinimo =>
      'Deja al menos un departamento donde trabajas.';

  @override
  String disponibilidadTiposExcluidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad tipos de aplicación excluidos',
      one: '1 tipo de aplicación excluido',
      zero: 'Sin tipos de aplicación excluidos',
    );
    return '$_temp0';
  }

  @override
  String get disponibilidadAjustarAvisos => 'Ajustar notificaciones';

  @override
  String disponibilidadEstadoActual(String estado) {
    return 'Estado actual: $estado';
  }

  @override
  String get perfilCuentaDocumentos => 'Mis documentos';

  @override
  String get perfilCuentaDocumentosDetalle => 'Selfie y cédula de identidad';

  @override
  String get perfilCuentaDisponibilidad => 'Disponibilidad';

  @override
  String get perfilCuentaDisponibilidadDetalle =>
      'Ponte ocupado para no recibir notificaciones';

  @override
  String get listaPaginadaSinRed =>
      'Sin conexión. Conéctate para ver esta lista.';

  @override
  String get listaPaginadaReintentar => 'Reintentar';

  @override
  String get listaPaginadaVacia => 'Todavía no hay nada para mostrar aquí.';

  @override
  String get listaPaginadaFin => 'No hay más resultados';

  @override
  String get botonEnvioExito => 'Listo';

  @override
  String get botonEnvioError => 'No se pudo enviar. Toca para reintentar';

  @override
  String get menuAccionesMas => 'Más acciones';

  @override
  String get mapaExpandibleAbrir => 'Ver el mapa en pantalla completa';

  @override
  String get mapaExpandibleCerrar => 'Cerrar el mapa';

  @override
  String get mapaExpandibleAcercar => 'Acercar el mapa';

  @override
  String get mapaExpandibleAlejar => 'Alejar el mapa';

  @override
  String get mapaExpandibleRecentrar => 'Centrar en el lote';

  @override
  String get mapaAbrirEnGoogleMaps => 'Abrir en Google Maps';

  @override
  String get mapaNoSePudoAbrir => 'No se pudo abrir Google Maps';

  @override
  String mapaHojaAsa(String titulo) {
    return '$titulo. Arrastra para cambiar el alto';
  }

  @override
  String get mapaHojaMinima => 'Contraída';

  @override
  String get mapaHojaMedia => 'A media pantalla';

  @override
  String get mapaHojaCompleta => 'A pantalla completa';

  @override
  String get mapaHojaVerCompleta => 'Ver a pantalla completa';

  @override
  String get mapaHojaVerMapa => 'Ver el mapa';

  @override
  String get mapaAmpliar => 'Ampliar mapa';

  @override
  String get mapaReducir => 'Reducir mapa';

  @override
  String get buscadorLugarMarcador => 'Municipio o localidad';

  @override
  String get buscadorLugarEtiqueta => 'Buscar un lugar para centrar el mapa';

  @override
  String get buscadorLugarLimpiar => 'Borrar la búsqueda';

  @override
  String buscadorLugarSinResultados(String texto) {
    return 'Sin resultados para «$texto»';
  }

  @override
  String get buscadorLugarSinResultadosAyuda =>
      'Prueba con el nombre del municipio o de la provincia.';

  @override
  String get buscadorLugarFallo =>
      'No pudimos abrir la lista de lugares. Mueve el mapa con el dedo.';

  @override
  String buscadorLugarResultados(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad lugares encontrados',
      one: '1 lugar encontrado',
    );
    return '$_temp0';
  }

  @override
  String get buscadorLugarProvincia => 'Provincia';

  @override
  String get buscadorLugarMunicipio => 'Municipio';

  @override
  String get buscadorLugarLocalidad => 'Localidad';

  @override
  String get marcaNombre => 'AgroYa';

  @override
  String get marcaDistintivoOperador => 'Operador';

  @override
  String get marcaDistintivoCliente => 'Cliente';

  @override
  String get marcaEtiquetaOperador => 'AgroYa, app para operadores';

  @override
  String get marcaEtiquetaCliente => 'AgroYa, app para clientes';

  @override
  String get portadaOperadorLema =>
      'Recibe solicitudes de fumigación y ofrece tu precio';

  @override
  String get portadaClienteLema =>
      'Publica tu solicitud de fumigación y elige a tu operador';

  @override
  String get portadaClienteRegistrarse => 'Soy cliente y quiero registrarme';

  @override
  String get portadaOperadorPanelDetalle =>
      'Ofrece tu precio por hectárea, registra el trabajo en el lote y recibe tus calificaciones.';

  @override
  String get proveedorAccesoRegistrate => 'Regístrate';

  @override
  String get proveedorAccesoNombres => 'Nombres';

  @override
  String get proveedorAccesoApellidos => 'Apellidos';

  @override
  String get proveedorAccesoMarca => 'Marca';

  @override
  String get proveedorAccesoModelo => 'Modelo';

  @override
  String proveedorRegistroPasoDe(int actual, int total) {
    return '$actual de $total';
  }

  @override
  String get proveedorRegistroPasoDatos => 'Tus datos';

  @override
  String get proveedorRegistroPasoDron => 'Dron';

  @override
  String get proveedorRegistroPasoFotos => 'Fotos';

  @override
  String get proveedorRegistroCerrar => 'Cerrar el registro';

  @override
  String get capacidadesTituloOperador => 'Qué puedes hacer como operador';

  @override
  String get capacidadesOperadorMapa =>
      'Mira en el mapa las solicitudes abiertas, con el lote, las hectáreas y las fotos del terreno.';

  @override
  String get capacidadesOperadorOfertar =>
      'Ofrece tu precio por hectárea con tu dron, o contraoferta al cliente.';

  @override
  String get capacidadesOperadorSinSenal =>
      'Habla con el cliente por el chat y consulta los datos de tu trabajo.';

  @override
  String get capacidadesOperadorRegistro =>
      'Pasa a «En trabajo» a mano y rescinde el trabajo si hace falta.';

  @override
  String get capacidadesOperadorCalificaciones =>
      'Consulta las calificaciones que recibes y califica al cliente.';

  @override
  String get capacidadesTituloCliente => 'Qué puedes hacer como cliente';

  @override
  String get capacidadesVerCliente => 'Qué puedes hacer';

  @override
  String get capacidadesClientePublicar =>
      'Publica una solicitud con tu precio por hectárea.';

  @override
  String get capacidadesClienteComparar =>
      'Compara las ofertas de los operadores.';

  @override
  String get capacidadesClienteElegir =>
      'Elige, contraoferta o acepta la oferta que te convenga.';

  @override
  String get capacidadesClienteSeguir =>
      'Habla con el operador por el chat y sigue tu trabajo.';

  @override
  String get capacidadesClienteCalificar => 'Califica al operador al terminar.';

  @override
  String get notificacionCanalOfertas => 'Ofertas nuevas';

  @override
  String get notificacionCanalServicio => 'Estado del servicio';

  @override
  String get notificacionCanalSincronizacion => 'Sincronización';

  @override
  String get notificacionCanalSistema => 'Notificaciones de AgroYa';

  @override
  String get cuentaCanalCorreo => 'Correo';

  @override
  String get cuentaCanalCorreoDetalle => 'Al correo de respaldo de tu cuenta';

  @override
  String get cuentaCanalNoDisponible => 'No disponible por ahora';

  @override
  String get cuentaFallaSinConexion =>
      'No hay conexión. Revisa tu señal y vuelve a intentarlo: lo que escribiste se conserva.';

  @override
  String get cuentaFallaCodigoInvalido =>
      'El código no es válido o ya venció. Revisa los 6 dígitos o pide uno nuevo.';

  @override
  String get cuentaFallaSinCorreo =>
      'Tu cuenta no tiene un correo de respaldo. Elige otro medio.';

  @override
  String get cuentaFallaEseMedio => 'Ese medio';

  @override
  String cuentaFallaCanalNoDisponible(String medio, String sugerencia) {
    return '$medio no está disponible por ahora; no es un problema de tu cuenta. $sugerencia';
  }

  @override
  String get cuentaFallaReintentarEnUnMomento =>
      'Vuelve a intentarlo en un momento.';

  @override
  String cuentaFallaRecibirPor(String medios) {
    return 'Recibe el código por $medios.';
  }

  @override
  String cuentaListaMediosO(String anteriores, String ultimo) {
    return '$anteriores o $ultimo';
  }

  @override
  String get cuentaFallaLimiteExcedido =>
      'Pediste varios códigos seguidos. Espera un momento antes de pedir otro.';

  @override
  String get cuentaFallaEliminacionBloqueada =>
      'No puedes eliminar tu cuenta todavía. Resuelve lo pendiente y vuelve a intentarlo.';

  @override
  String get cuentaFallaDatosInvalidos =>
      'Revisa los datos y vuelve a intentarlo.';

  @override
  String get cuentaFallaSesionVencida => 'Tu sesión venció. Ingresa de nuevo.';

  @override
  String get cuentaFallaEnEliminacion =>
      'Tu cuenta está en proceso de eliminación. Puedes conservarla desde aquí.';

  @override
  String get cuentaFallaDesconocida =>
      'No pudimos completar esto. Vuelve a intentarlo en un momento.';

  @override
  String get cuentaPendienteServicioTitulo => 'Tienes un trabajo en marcha';

  @override
  String get cuentaPendienteReclamoPropioTitulo => 'Tienes un reclamo abierto';

  @override
  String get cuentaPendienteReclamoContraparteTitulo =>
      'La otra parte tiene un reclamo abierto contigo';

  @override
  String get cuentaPendienteOperadoresTitulo => 'Tienes operadores vinculados';

  @override
  String get cuentaPendienteDarDeBaja =>
      'Puedes rescindir todos tus trabajos de una vez. Cada uno suma una penalización provisional que queda firme solo si conservas tu cuenta.';

  @override
  String get cuentaPendienteFinalizar =>
      'Rescíndelo desde el detalle de la solicitud y vuelve a esta pantalla. Si el trabajo ya se hizo, el operador lo marca como terminado.';

  @override
  String get cuentaPendienteRetirarReclamo =>
      'Retíralo desde el servicio o espera a que se resuelva; después podrás eliminar tu cuenta.';

  @override
  String get cuentaPendienteEsperarReclamo =>
      'Espera a que se resuelva; después podrás eliminar tu cuenta.';

  @override
  String get cuentaPendienteCambioEncargado =>
      'Pide a un administrador de AgroYa el cambio de encargado.';

  @override
  String get cuentaPendienteSinAccion => 'Resuélvelo y vuelve a esta pantalla.';

  @override
  String get cuentaBajaBoton => 'Rescindir todos mis trabajos';

  @override
  String get cuentaBajaTitulo => 'Rescindir todos mis trabajos';

  @override
  String cuentaBajaResumen(int trabajos) {
    String _temp0 = intl.Intl.pluralLogic(
      trabajos,
      locale: localeName,
      other: 'Se darán de baja $trabajos trabajos.',
      one: 'Se dará de baja 1 trabajo.',
    );
    return '$_temp0';
  }

  @override
  String cuentaBajaPenalizacion(int puntos, int peso) {
    return 'Penalización provisional: $puntos puntos de reincidencia y $peso calificaciones de 1 estrella. Queda firme si conservas tu cuenta y se descarta si la eliminación se ejecuta.';
  }

  @override
  String get cuentaBajaContraparte =>
      'Avisaremos a cada cliente y su solicitud se volverá a publicar sola.';

  @override
  String get cuentaBajaSinTrabajos => 'No tienes trabajos en curso.';

  @override
  String get cuentaBajaMotivo => 'Motivo común';

  @override
  String get cuentaBajaMotivoAyuda =>
      'Entre 10 y 500 caracteres. Lo verá el equipo de AgroYa, no los clientes.';

  @override
  String get cuentaBajaConfirmar => 'Confirmar la baja';

  @override
  String get cuentaBajaEnviando => 'Dando de baja…';

  @override
  String get cuentaBajaHecha => 'Listo: diste de baja todos tus trabajos.';

  @override
  String get cuentaBajaErrorTitulo => 'No pudimos calcular la baja';

  @override
  String get cuentaSeBorra1 => 'Tu nombre, usuario, teléfono y correo.';

  @override
  String get cuentaSeBorra2 => 'Tu foto de perfil.';

  @override
  String get cuentaSeBorra3 =>
      'Tus lotes y fotos de terreno que no estén en un servicio vigente.';

  @override
  String get cuentaSeBorra4 => 'Tus sesiones en todos los dispositivos.';

  @override
  String get cuentaSeBorra5 => 'El texto de los mensajes que escribiste.';

  @override
  String get cuentaSeConserva1 =>
      'El registro de cada servicio: precio acordado, hectáreas y fechas. Tu nombre aparece como «Cuenta eliminada».';

  @override
  String get cuentaSeConserva2 =>
      'El puntaje de las calificaciones, sin tu nombre y sin comentarios.';

  @override
  String get cuentaSeConserva3 =>
      'Lo que la ley o la prevención de fraude exigen, por un plazo limitado y declarado.';

  @override
  String get cuentaEfectosInmediatos =>
      'Al confirmar, se cierran tus sesiones, se cancelan tus solicitudes abiertas y se retiran tus ofertas vigentes. Eso no se restaura si cambias de opinión.';

  @override
  String get cuentaGraciaDias =>
      'Tienes 7 días para arrepentirte. En ese plazo puedes iniciar sesión solo para conservar tu cuenta. Pasado el plazo, tus datos personales se borran y no se pueden recuperar.';

  @override
  String cuentaCodigoPodrasPedirEn(String tiempo) {
    return 'Podrás pedir otro código en $tiempo';
  }

  @override
  String cuentaCodigoEnvioA(String destino) {
    return 'Te enviamos un código de 6 dígitos a $destino.';
  }

  @override
  String cuentaCodigoEnvioPor(String medio) {
    return 'Te enviamos un código de 6 dígitos por $medio.';
  }

  @override
  String get cuentaCodigoEnvio => 'Te enviamos un código de 6 dígitos.';

  @override
  String cuentaCodigoVence(String envio) {
    return '$envio Vence en 10 minutos.';
  }

  @override
  String get cuentaCodigoEscribe => 'Escribe el código';

  @override
  String get cuentaCodigoEtiqueta => 'Código';

  @override
  String get cuentaCodigoEscribeSeisDigitos => 'Escribe el código de 6 dígitos';

  @override
  String get cuentaCodigoTieneSeisDigitos => 'El código tiene 6 dígitos';

  @override
  String cuentaCodigoReenviarEn(String tiempo) {
    return 'Reenviar código en $tiempo';
  }

  @override
  String get cuentaCodigoReenviar => 'Reenviar código';

  @override
  String get cuentaCodigoOtroMedio => 'No me llegó: probar por otro medio';

  @override
  String get cuentaIniciarSesion => 'Iniciar sesión';

  @override
  String get cuentaListo => 'Listo';

  @override
  String get cuentaCerrarSesion => 'Cerrar sesión';

  @override
  String get cuentaAjustesPrivacidad => 'Privacidad y datos';

  @override
  String get cuentaEliminarMiCuenta => 'Eliminar mi cuenta';

  @override
  String get cuentaAjustesEliminarDetalle =>
      'Borra tus datos personales. Tienes 7 días para arrepentirte.';

  @override
  String get cuentaYaRegistradaTitulo => 'Ya tienes una cuenta';

  @override
  String get cuentaVolver => 'Volver';

  @override
  String get cuentaEnEliminacionErrorTitulo => 'No pudimos revisar tu cuenta';

  @override
  String get cuentaEnEliminacionYaNoEnProceso =>
      'Tu cuenta ya no está en proceso de eliminación.';

  @override
  String get cuentaEnEliminacionPospuesta =>
      'Tu plazo ya terminó, pero algo pendiente frena la eliminación. Se vuelve a intentar cada día. Mientras tanto puedes conservar tu cuenta.';

  @override
  String cuentaEnEliminacionSeBorrara(String fecha, int dias) {
    String _temp0 = intl.Intl.pluralLogic(
      dias,
      locale: localeName,
      other: 'quedan $dias días',
      one: 'queda 1 día',
    );
    return 'Se borrará el $fecha ($_temp0). Hasta entonces puedes arrepentirte.';
  }

  @override
  String get cuentaEnEliminacionTitulo => 'Tu cuenta se está eliminando';

  @override
  String get cuentaEnEliminacionSigueActiva => 'Tu cuenta sigue activa';

  @override
  String get cuentaEnEliminacionAviso =>
      'Mientras tanto no puedes usar la app. Si conservas tu cuenta, las solicitudes y ofertas que se cancelaron al pedir la eliminación no se restauran.';

  @override
  String get cuentaConservarMiCuenta => 'Conservar mi cuenta';

  @override
  String get cuentaContinuar => 'Continuar';

  @override
  String get cuentaEliminarBloqueadaTitulo =>
      'Todavía no puedes eliminar tu cuenta';

  @override
  String get cuentaEliminarBloqueadaDetalle =>
      'Hay algo pendiente. Resuélvelo y vuelve a esta pantalla.';

  @override
  String get cuentaEliminarAntesTitulo => 'Antes de eliminar tu cuenta';

  @override
  String get cuentaEliminarQueSeBorra => 'Qué se borra';

  @override
  String get cuentaEliminarQueSeConserva => 'Qué se conserva';

  @override
  String cuentaBotonEnCurso(String texto) {
    return '$texto, en curso';
  }

  @override
  String get cuentaEliminarConfirmaCodigoTitulo => 'Confirma con un código';

  @override
  String get cuentaEliminarConfirmaCodigoDetalle =>
      'Elige por dónde recibir un código de 6 dígitos. Con él confirmas que eres tú. Tu cuenta se cerrará en todos tus dispositivos y quedará en espera 7 días antes de borrarse.';

  @override
  String get cuentaEliminarSolicitadaTitulo =>
      'Tu cuenta quedó en espera de eliminación';

  @override
  String get cuentaEliminarSolicitadaSinFecha =>
      'Tienes 7 días para arrepentirte.';

  @override
  String cuentaEliminarSolicitadaConFecha(String fecha) {
    return 'Tienes hasta el $fecha para arrepentirte. Inicia sesión y toca «Conservar mi cuenta».';
  }

  @override
  String get cuentaEntendido => 'Entendido';

  @override
  String get cuentaConservadaTitulo => 'Conservamos tu cuenta';

  @override
  String get cuentaConservadaDetalle =>
      'Ya puedes volver a usarla. Las solicitudes y ofertas que se cancelaron al pedir la eliminación no se restauran.';

  @override
  String cuentaDemasiadosIntentosEn(String tiempo) {
    return 'Demasiados intentos. Podrás volver a intentarlo en $tiempo.';
  }

  @override
  String get cuentaDemasiadosIntentosEspera =>
      'Demasiados intentos. Espera un momento y vuelve a intentarlo.';

  @override
  String get cuentaDemasiadosIntentosBreve =>
      'Demasiados intentos. Espera un momento.';

  @override
  String get cuentaVerificarMiTelefono => 'Verificar mi teléfono';

  @override
  String get verifWaTitulo => 'Verifica tu número';

  @override
  String get verifWaCelularTitulo => '¿Cuál es tu celular?';

  @override
  String get verifWaCelularEtiqueta => 'Celular';

  @override
  String get verifWaCelularAyuda =>
      'Escribe los 8 dígitos. Se agrega el +591 de Bolivia.';

  @override
  String get verifWaCelularVacio => 'Escribe tu número de celular';

  @override
  String get verifWaCelularCorto => 'El celular tiene muy pocos dígitos';

  @override
  String get verifWaContinuar => 'Continuar';

  @override
  String get verifWaCodigoEtiqueta => 'Tu código';

  @override
  String verifWaVence(String tiempo) {
    return 'El código vence en $tiempo';
  }

  @override
  String get verifWaEsperando =>
      'Esperando tu mensaje. Al enviarlo, vuelve a esta pantalla.';

  @override
  String get verifWaCopiarCodigo => 'Copiar código';

  @override
  String get verifWaCopiarNumero => 'Copiar número';

  @override
  String get verifWaCopiado => 'Copiado';

  @override
  String get verifWaVerificado => 'Número verificado';

  @override
  String get verifWaVerificadoDetalle => 'Ya puedes completar tu registro.';

  @override
  String get verifWaVencidoTitulo => 'El código venció';

  @override
  String get verifWaGenerarOtro => 'Generar otro código';

  @override
  String get verifWaCambiarNumero => 'Cambiar el número';

  @override
  String get verifWaReintentar => 'Reintentar';

  @override
  String get verifWaPreparando => 'Preparando tu código…';

  @override
  String get verifWaTokenVencido =>
      'Tu verificación venció. Pide un código nuevo para crear tu cuenta.';

  @override
  String get verifWaNumeroVerificado => 'Celular verificado';

  @override
  String get registroCorreoVerificado => 'Correo verificado';

  @override
  String get verifWaPorSms => 'Recibir un código por SMS';

  @override
  String get cuentaTerminaRegistroTitulo => 'Termina tu registro';

  @override
  String get precioJustificacionEtiqueta =>
      'Justificación del precio (opcional)';

  @override
  String get precioJustificacionAyuda =>
      'Explica por qué propones este precio. La otra parte lo verá.';

  @override
  String precioJustificacionContador(int usados, int maximo) {
    return '$usados de $maximo';
  }

  @override
  String get precioJustificacionTitulo => 'Justificación del precio';

  @override
  String get precioTotalEtiqueta => 'Total estimado';

  @override
  String get precioTotalSinPrecio => 'Escribe el precio';

  @override
  String get precioTotalSoloLectura =>
      'Se calcula con las hectáreas; no se escribe';

  @override
  String precioTotalCalculo(String hectareas, String precio) {
    return '$hectareas × $precio';
  }

  @override
  String get ofertasOrdenRecomendado => 'Recomendado';

  @override
  String get ofertasOrdenReciente => 'Más reciente';

  @override
  String get ofertasFiltros => 'Filtros';

  @override
  String ofertasFiltrosConActivos(int cantidad) {
    return 'Filtros ($cantidad)';
  }

  @override
  String get ofertasFiltrosTitulo => 'Filtrar ofertas';

  @override
  String get ofertasFiltrosOrdenarPor => 'Ordenar por';

  @override
  String get ofertasFiltroPrecioMin => 'Precio mínimo (Bs/ha)';

  @override
  String get ofertasFiltroPrecioMax => 'Precio máximo (Bs/ha)';

  @override
  String get ofertasFiltroTotalMax => 'Total máximo (Bs)';

  @override
  String get ofertasFiltroCalificacionMin => 'Calificación mínima';

  @override
  String get ofertasFiltroCalificacionCualquiera => 'Cualquiera';

  @override
  String ofertasFiltroCalificacionDesde(String minima) {
    return '$minima o más';
  }

  @override
  String get ofertasFiltroTanqueMin => 'Tanque mínimo (litros)';

  @override
  String get ofertasFiltrosAplicar => 'Ver ofertas';

  @override
  String get ofertasFiltrosQuitar => 'Quitar filtros';

  @override
  String get ofertasFiltrosNumeroInvalido =>
      'Escribe un número, por ejemplo 120';

  @override
  String get ofertasFiltrosRangoInvalido =>
      'El máximo no puede ser menor que el mínimo';

  @override
  String get ofertasNuevaOferta =>
      'Llegó una oferta nueva. Compárala con las demás.';

  @override
  String get ofertasSinResultadosTitulo => 'Ninguna oferta cumple tus filtros';

  @override
  String get ofertasSinResultadosDetalle =>
      'Quita algún filtro para ver las demás ofertas.';

  @override
  String get ofertasActualizandoLista => 'Actualizando ofertas';

  @override
  String get ofertasPorQueEsePrecio => 'Por qué ese precio';

  @override
  String get ofertasTitulo => 'Ofertas';

  @override
  String ofertasResumenSolicitud(
    String cultivo,
    String lote,
    String hectareas,
  ) {
    return '$cultivo · $lote · $hectareas';
  }

  @override
  String get ofertasTuPrecio => 'Tu precio';

  @override
  String ofertasCantidad(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ofertas',
      one: '1 oferta',
    );
    return '$_temp0';
  }

  @override
  String get ofertasOrdenar => 'Ordenar ofertas';

  @override
  String ofertasOrdenSemantica(String orden) {
    return 'Orden de las ofertas: $orden. Toca para cambiarlo';
  }

  @override
  String get ofertasOrdenRecomendadoDetalle =>
      'Ordenadas por calificación y otros criterios del servicio';

  @override
  String ofertasAlias(String letra) {
    return 'Operador $letra';
  }

  @override
  String ofertasEstadoTeContraoferto(int numero) {
    return 'Te contraofertó · ronda $numero';
  }

  @override
  String get ofertasEstadoUltimaRonda => 'Última ronda';

  @override
  String get ofertasPorHa => '/ha';

  @override
  String get ofertasTotal => 'Total';

  @override
  String ofertasCantidadCalificaciones(int cantidad) {
    return '($cantidad)';
  }

  @override
  String ofertasResumenTarjeta(
    String alias,
    String calificacion,
    String precioHa,
    String total,
    String estado,
  ) {
    return '$alias, $calificacion. Ofrece $precioHa por hectárea, total $total. $estado.';
  }

  @override
  String ofertasCalificacionSemantica(String nota, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad trabajos calificados',
      one: '1 trabajo calificado',
    );
    return 'calificación $nota de 5 en $_temp0';
  }

  @override
  String get ofertasVerOferta => 'Ver oferta';

  @override
  String get ofertasAceptarYAdjudicar => 'Aceptar y adjudicar';

  @override
  String get ofertasNotaPrivacidad =>
      'Verás el nombre y teléfono del operador cuando adjudiques.';

  @override
  String ofertasConfirmarTitulo(String alias) {
    return '¿Adjudicar a $alias?';
  }

  @override
  String ofertasConfirmarDetalle(
    String precioHa,
    String total,
    String hectareas,
  ) {
    return 'Quedan acordados $precioHa por hectárea: unos $total por $hectareas. Las demás ofertas se cierran y verás el nombre y teléfono del operador.';
  }

  @override
  String get ofertasConfirmarAdjudicar => 'Sí, adjudicar';

  @override
  String get ofertasEnviandoRespuesta => 'Enviando tu respuesta…';

  @override
  String get ofertasSinRedAcciones =>
      'Sin conexión. Para aceptar, contraofertar o rechazar necesitas señal: desliza hacia abajo para volver a cargar.';

  @override
  String get ofertasCuentaPendiente =>
      'Tu cuenta está en revisión. Puedes ver las ofertas; para aceptarlas o contraofertar necesitamos aprobar tu identidad.';

  @override
  String get ofertasCuentaRechazada =>
      'No pudimos aprobar tu cuenta. Puedes ver las ofertas, pero no aceptarlas ni contraofertar. Escríbenos para revisarla.';

  @override
  String get ofertasCuentaSuspendida =>
      'Tu cuenta está suspendida: no puedes aceptar ni contraofertar ofertas.';

  @override
  String ofertasCambioMientrasDecidias(String motivo) {
    return 'La oferta cambió mientras decidías. $motivo Actualizamos la lista.';
  }

  @override
  String ofertasRondaLinea(int numero, String quien, String precioHa) {
    return 'Ronda $numero · $quien: $precioHa/ha';
  }

  @override
  String get ofertasTu => 'Tú';

  @override
  String contraofertaTitulo(String alias) {
    return 'Contraofertar a $alias';
  }

  @override
  String contraofertaRonda(int numero) {
    return 'Ronda $numero · tu respuesta reemplaza la oferta vigente';
  }

  @override
  String get contraofertaSuOferta => 'Su oferta';

  @override
  String get contraofertaTuPrecioInicial => 'Tu precio inicial';

  @override
  String get contraofertaLeyenda => 'tu contraoferta por ha';

  @override
  String get contraofertaEtiquetaSelector => 'Tu contraoferta por hectárea';

  @override
  String get contraofertaBajar => 'Bajar Bs 1';

  @override
  String get contraofertaSubir => 'Subir Bs 1';

  @override
  String contraofertaTotal(String hectareas, String precioHa) {
    return 'Total · $hectareas × $precioHa';
  }

  @override
  String get contraofertaMensaje => 'Mensaje';

  @override
  String get contraofertaMensajeAyuda =>
      'Explica tu precio; el operador lo lee junto a tu contraoferta.';

  @override
  String contraofertaTuPrecioReferencia(String precio) {
    return 'Tu precio inicial: Bs $precio/ha';
  }

  @override
  String get contraofertaUnidad => 'Bs por hectárea';

  @override
  String get contraofertaTotalTitulo => 'Total estimado';

  @override
  String contraofertaTotalDetalle(String hectareas, String precio) {
    return '$hectareas × Bs $precio';
  }

  @override
  String contraofertaEnviarPrecio(String precio) {
    return 'Contraofertar Bs $precio/ha';
  }

  @override
  String contraofertaAceptarPrecio(String precio) {
    return 'Aceptar Bs $precio/ha';
  }

  @override
  String get contraofertaMismoPrecio =>
      'Es su mismo precio. Cámbialo para contraofertar.';

  @override
  String get avisosCanalNuevasSolicitudes => 'Solicitudes nuevas';

  @override
  String get avisosCanalNuevasSolicitudesDetalle =>
      'Solicitudes abiertas que puedes ofertar';

  @override
  String get avisosCanalOfertas => 'Ofertas y contraofertas';

  @override
  String get avisosCanalOfertasDetalle =>
      'Precios que recibes, respuestas, adjudicaciones y el cierre del trabajo';

  @override
  String get avisosCanalMensajes => 'Mensajes';

  @override
  String get avisosCanalMensajesDetalle =>
      'Chat con la otra parte del servicio';

  @override
  String get avisosCanalCuenta => 'Cuenta y notificaciones';

  @override
  String get avisosCanalCuentaDetalle =>
      'Aprobación, documentos, calificaciones y notificaciones del sistema';

  @override
  String get avisosTodos => 'Todos';

  @override
  String get avisosMarcarFallo =>
      'No pudimos marcar las notificaciones como leídas. Vuelve a intentarlo.';

  @override
  String get avisosTitulo => 'Mis notificaciones';

  @override
  String get avisoSolicitudRepublicadaTitulo =>
      'Volvimos a publicar tu solicitud';

  @override
  String get avisoSolicitudRepublicadaTexto =>
      'El operador dejó el trabajo y rescindimos el acuerdo. Tu solicitud se volvió a publicar para recibir nuevas ofertas.';

  @override
  String get avisosCampana => 'Notificaciones';

  @override
  String avisosCampanaConPendientes(int cantidad) {
    return 'Notificaciones, $cantidad sin leer';
  }

  @override
  String get avisosVacioTitulo => 'Todavía no tienes notificaciones';

  @override
  String get avisosVacioDetalle =>
      'Aquí verás lo que pase con tus solicitudes y ofertas, apenas ocurra.';

  @override
  String get avisosVacioCanal => 'No hay notificaciones en este grupo';

  @override
  String get avisosErrorTitulo => 'No pudimos cargar tus notificaciones';

  @override
  String get avisosErrorDetalle => 'Revisa tu conexión y vuelve a intentar.';

  @override
  String get avisosSinLeer => 'Sin leer';

  @override
  String get avisosLeida => 'Leída';

  @override
  String avisosSinLeerCantidad(int cantidad) {
    return '$cantidad sin leer';
  }

  @override
  String get avisosCanalesTitulo => 'Canales de notificación';

  @override
  String get avisosCanalesIntro =>
      'Elige si tus notificaciones suenan y vibran, y cuáles se muestran en este teléfono. Lo que se te avisa y el horario de silencio los decide el servidor con tus preferencias.';

  @override
  String get avisosCanalSeguridadSiempre =>
      'Las notificaciones de seguridad de tu cuenta siempre te llegan.';

  @override
  String get avisosCanalActivo => 'Activo';

  @override
  String get avisosSonidoTitulo => 'Sonido';

  @override
  String get avisosSonidoDetalle =>
      'Ofertas, rescisiones y mensajes suenan al llegar. Vale para tu cuenta en todos tus teléfonos.';

  @override
  String get avisosSonidoDetalleOperador =>
      'Ofertas, rescisiones y mensajes suenan al llegar. Vale para tu cuenta en todos tus teléfonos. La alarma de solicitudes nuevas sigue sonando siempre.';

  @override
  String get avisosVibracionTitulo => 'Vibración';

  @override
  String get avisosVibracionDetalle =>
      'Las notificaciones vibran al llegar. Vale para tu cuenta en todos tus teléfonos.';

  @override
  String get avisosCanalSilenciado => 'Silenciado';

  @override
  String get avisosHorarioSilencio => 'Horario de silencio';

  @override
  String avisosHorarioSilencioDetalle(String desde, String hasta) {
    return 'No suena ninguna notificación entre $desde y $hasta. Quedan en la campana.';
  }

  @override
  String get avisosHorarioSilencioApagado =>
      'Sin horario de silencio. Pon la hora y actívalo cuando quieras descansar.';

  @override
  String get avisosHorarioDesde => 'Desde';

  @override
  String get avisosHorarioHasta => 'Hasta';

  @override
  String get avisosLlegaronNuevos => 'Llegó una notificación nueva';

  @override
  String avisosNotificacionDe(String canal, String titulo) {
    return '$canal: $titulo';
  }

  @override
  String avisosVariosNuevos(int cantidad) {
    return '$cantidad notificaciones nuevas';
  }

  @override
  String get alarmaSemantica => 'Alarma de solicitudes nuevas';

  @override
  String get alarmaTituloUna => 'Nueva solicitud';

  @override
  String alarmaTituloVarias(int cantidad) {
    return '$cantidad solicitudes nuevas';
  }

  @override
  String get alarmaSubtituloVarias => 'Revisa la lista y ofrece tu precio';

  @override
  String get alarmaVerSolicitud => 'Ver solicitud';

  @override
  String get alarmaVerSolicitudes => 'Ver solicitudes';

  @override
  String get alarmaVerTrabajo => 'Ver trabajo';

  @override
  String get alarmaOmitir => 'Omitir';

  @override
  String get alarmaEtiquetaHectareas => 'Hectáreas';

  @override
  String get alarmaEtiquetaPrecio => 'Precio propuesto';

  @override
  String get alarmaEtiquetaFecha => 'Fecha deseada';

  @override
  String get alarmaFotoSemantica => 'Foto del terreno';

  @override
  String get alarmaImagenCultivoSemantica => 'Imagen de referencia del cultivo';

  @override
  String alarmaPrecioPorHa(String precio) {
    return '$precio por ha';
  }

  @override
  String alarmaVentana(String desde, String hasta) {
    return 'Del $desde al $hasta';
  }

  @override
  String alarmaNotificacionUna(String lugar) {
    return 'Nueva solicitud en $lugar';
  }

  @override
  String get alarmaLugarPorDefecto => 'tu departamento';

  @override
  String alarmaNotificacionCuerpoUna(String hectareas, String precio) {
    return '$hectareas · $precio por ha. Ábrela y ofrece tu precio.';
  }

  @override
  String get alarmaNotificacionCuerpoVarias =>
      'Abre la app y ofrece tu precio.';

  @override
  String get alarmaNoSePudoAbrir =>
      'No pudimos abrir la solicitud. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get avisoCalificarTerminado => 'Trabajo terminado';

  @override
  String get avisoCalificarRescindido => 'Trabajo rescindido';

  @override
  String get avisoCalificarAccion => 'Calificar';

  @override
  String get avisoCalificarSemantica => 'Trabajo por calificar';

  @override
  String get alertaVer => 'Ver';

  @override
  String get alertaCerrar => 'Cerrar notificación';

  @override
  String get alertaSemantica => 'Notificación nueva de tu negociación';

  @override
  String get mapaExpandir => 'Ver el mapa en pantalla completa';

  @override
  String get mapaCerrarCompleto => 'Cerrar el mapa';

  @override
  String get mapaCompletoTitulo => 'Lote en el mapa';

  @override
  String get proveedorNegociacionJustificacionCliente =>
      'Por qué el cliente propone ese precio';

  @override
  String operadorMercadoAbiertas(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes abiertas',
      one: '1 solicitud abierta',
      zero: 'Sin solicitudes abiertas',
    );
    return '$_temp0';
  }

  @override
  String operadorMercadoConFiltros(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes con estos filtros',
      one: '1 solicitud con estos filtros',
      zero: '0 solicitudes con estos filtros',
    );
    return '$_temp0';
  }

  @override
  String operadorMercadoPinGrupo(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes',
      one: '1 solicitud',
    );
    return '$_temp0';
  }

  @override
  String operadorMercadoHojaGrupo(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad solicitudes en este lugar',
      one: '1 solicitud en este lugar',
    );
    return '$_temp0';
  }

  @override
  String get operadorMercadoVerYOfertar => 'Ver y ofertar';

  @override
  String get operadorMercadoVerSolicitud => 'Ver la solicitud';

  @override
  String operadorMercadoDisponibilidad(String estado) {
    return 'Tu disponibilidad: $estado. Toca para cambiarla';
  }

  @override
  String operadorMercadoTarjetaLotes(String disposicion) {
    return 'Lotes: $disposicion';
  }

  @override
  String operadorMercadoTarjetaDato(String hectareas, String precio) {
    return '$hectareas · $precio/ha';
  }

  @override
  String get operadorMercadoTocaPin =>
      'Toca un precio en el mapa para ver su solicitud en la lista.';

  @override
  String get operadorMercadoUrgente => 'Urgente';

  @override
  String operadorMercadoUrgenteFaltan(int dias) {
    String _temp0 = intl.Intl.pluralLogic(
      dias,
      locale: localeName,
      other: 'Urgente · faltan $dias días',
      one: 'Urgente · falta 1 día',
      zero: 'Urgente · último día',
    );
    return '$_temp0';
  }

  @override
  String get operadorMercadoCargando => 'Cargando las solicitudes abiertas…';

  @override
  String operadorMercadoOcultas(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other:
          'Hay $cantidad solicitudes abiertas que no puedes ver hasta que te aprueben',
      one: 'Hay 1 solicitud abierta que no puedes ver hasta que te aprueben',
      zero: 'Por ahora no hay solicitudes abiertas',
    );
    return '$_temp0';
  }

  @override
  String get operadorMercadoOcultasDetalle =>
      'Cuando un administrador apruebe tu cuenta verás el mapa, los lotes y podrás ofertar.';

  @override
  String operadorMercadoOcultasEn(String departamento) {
    return 'En $departamento';
  }

  @override
  String get operadorDetalleOfertar => 'Ofertar';

  @override
  String get operadorDetalleEnviarOferta => 'Enviar oferta';

  @override
  String get operadorDetalleQuePide => 'Qué pide el cliente';

  @override
  String get operadorDetalleElTerreno => 'El terreno';

  @override
  String get operadorDetalleCultivo => 'Cultivo, pasto o potrero';

  @override
  String get operadorDetalleSuperficie => 'Superficie';

  @override
  String get operadorDetalleTotalCliente => 'Total al precio del cliente';

  @override
  String get operadorDetalleNotaTotal =>
      'Es una vista previa. El monto final lo calcula el servidor con las hectáreas que fumigues, y se paga fuera de la app.';

  @override
  String get operadorDetalleAccionesCerrada =>
      'Esta solicitud ya no recibe tu oferta.';

  @override
  String get operadorOfertarTuPrecio => 'Tu precio por hectárea';

  @override
  String get operadorOfertarPorHectarea => 'por hectárea';

  @override
  String get operadorOfertarBajar => 'Bajar el precio';

  @override
  String get operadorOfertarSubir => 'Subir el precio';

  @override
  String get operadorOfertarTotalTitulo => 'Total estimado';

  @override
  String get operadorOfertarPrecioCliente => 'Precio del cliente';

  @override
  String operadorOfertarPrecioClienteValor(String precio) {
    return '$precio/ha';
  }

  @override
  String get operadorColaEnCola => 'Tu oferta está en cola';

  @override
  String get operadorColaViendo => 'El cliente la está viendo';

  @override
  String get operadorColaConversacion => 'En conversación';

  @override
  String get preparacionTitulo => 'Preparación del equipo';

  @override
  String get preparacionIntro =>
      'Revisa tu equipo antes de salir al lote. Es una guía tuya: no te impide ofertar ni iniciar un servicio.';

  @override
  String preparacionProgreso(int hechos, int total) {
    return '$hechos de $total listos';
  }

  @override
  String get preparacionCompleta => 'Todo listo para salir';

  @override
  String get preparacionReiniciar => 'Empezar de nuevo';

  @override
  String get preparacionNoGuardo =>
      'No pudimos guardar el último cambio en tu teléfono. Lo ves aquí, pero puede perderse al cerrar la app.';

  @override
  String get preparacionAcceso => 'Antes de salir';

  @override
  String get preparacionAccesoDetalle =>
      'Revisa baterías, tanque, boquillas y clima';

  @override
  String get preparacionBaterias => 'Baterías cargadas';

  @override
  String get preparacionBateriasDetalle =>
      'Las del dron y las de repuesto, con el cargador a mano';

  @override
  String get preparacionTanque => 'Tanque limpio y con el producto';

  @override
  String get preparacionTanqueDetalle =>
      'Sin residuos de otra aplicación y con la mezcla lista';

  @override
  String get preparacionBoquillas => 'Boquillas limpias';

  @override
  String get preparacionBoquillasDetalle =>
      'Sin tapones y con el caudal que pide la aplicación';

  @override
  String get preparacionMandoRc => 'Mando RC cargado y enlazado';

  @override
  String get preparacionMandoRcDetalle => 'Con batería y conectado al dron';

  @override
  String get preparacionDron => 'Dron y hélices revisados';

  @override
  String get preparacionDronDetalle =>
      'Hélices sin daño, brazos firmes y software al día';

  @override
  String get preparacionEpp => 'Equipo de protección puesto';

  @override
  String get preparacionEppDetalle =>
      'Guantes, mascarilla, lentes y ropa adecuada';

  @override
  String get preparacionDocumentos => 'Documentos al día';

  @override
  String get preparacionDocumentosDetalle => 'Selfie y cédula de identidad';

  @override
  String get preparacionClima => 'Viento y lluvia revisados';

  @override
  String get preparacionClimaDetalle =>
      'Sin viento fuerte ni lluvia en el lote';

  @override
  String get preparacionPronostico => 'Pronóstico de las próximas horas';

  @override
  String get preparacionPronosticoDetalle =>
      'Que el clima aguante lo que dura la aplicación';

  @override
  String get preparacionListaTitulo => 'Lista de revisión';

  @override
  String trabajoServiciosEnCurso(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad en curso',
      one: '1 en curso',
    );
    return '$_temp0';
  }

  @override
  String trabajoOfertasPorResponder(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad por responder',
      one: '1 por responder',
    );
    return '$_temp0';
  }

  @override
  String get trabajoEscribirAlCliente => 'Escribir al cliente';

  @override
  String get trabajoClienteTitulo => 'Cliente';

  @override
  String get trabajoDatosDelServicio => 'Datos del servicio';

  @override
  String get trabajoChatAutorCliente => 'El cliente';

  @override
  String get trabajoNotificacionesFiltros => 'Qué solicitudes te llegan';

  @override
  String get trabajoNotificacionesGuardando => 'Guardando el cambio…';

  @override
  String perfilUxCalificacionSemantica(String valor) {
    return 'Calificación $valor de 5, ver calificaciones';
  }

  @override
  String get perfilUxCalificacionesTitulo => 'Calificaciones';

  @override
  String get perfilUxCalificacionesVacioTitulo =>
      'Todavía no tienes calificaciones';

  @override
  String get perfilUxCalificacionesVacioDetalle =>
      'Cuando termines un servicio, aquí verás lo que opinan de ti.';

  @override
  String get ajustesApariencia => 'Apariencia';

  @override
  String get ajustesAparienciaDetalle => 'Tema claro u oscuro';

  @override
  String get ajustesCerrarSesion => 'Cerrar sesión';

  @override
  String get ajustesCerrarSesionPregunta => '¿Cerrar sesión?';

  @override
  String get ajustesCerrarSesionAviso =>
      'Tendrás que volver a ingresar para usar la app.';

  @override
  String get ajustesCancelar => 'Cancelar';

  @override
  String get aparienciaTitulo => 'Apariencia';

  @override
  String get aparienciaTema => 'Tema';

  @override
  String get aparienciaTemaClaro => 'Claro';

  @override
  String get aparienciaTemaOscuro => 'Oscuro';

  @override
  String get aparienciaProporcionNeutros => 'Neutros 60 %';

  @override
  String get aparienciaProporcionVerde => 'Verde 30 %';

  @override
  String get aparienciaProporcionAmbar => 'Ámbar 10 %';

  @override
  String get aparienciaProporcionAccesible =>
      'Los dos temas usan 60 % de neutros, 30 % de verde y 10 % de ámbar, el color de la acción principal y de lo urgente.';

  @override
  String get perfilCliMetricas => 'Métricas';

  @override
  String perfilCliCalificacionesDetalle(String promedio, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n calificaciones',
      one: '1 calificación',
    );
    return '$promedio · $_temp0';
  }

  @override
  String get perfilCliCalificacionesSinDatos => 'Aún sin calificaciones';

  @override
  String get perfilPilMisDrones => 'Mis drones';

  @override
  String get perfilPilDocumentosDetalle => 'Selfie y cédula de identidad';

  @override
  String get perfilPilCalificaciones => 'Calificaciones';

  @override
  String perfilPilCalificacionesDetalle(String promedio, int total) {
    return '$promedio · $total calificaciones';
  }

  @override
  String get perfilPilActividad => 'Hectáreas';

  @override
  String get perfilPilActividadDetalle => 'Lo que trabajaste cada mes';

  @override
  String get perfilPilAjustesDetalle => 'Apariencia, notificaciones y cuenta';

  @override
  String get permisosCamaraTitulo => 'Usar la cámara';

  @override
  String get permisosCamaraMotivo =>
      'Necesitamos la cámara para tomar la foto que vas a subir. Solo se abre cuando tú lo pides y la foto la ve quien participa del servicio.';

  @override
  String get permisosUbicacionTitulo => 'Usar tu ubicación';

  @override
  String get permisosUbicacionMotivo =>
      'Para centrar el mapa donde estás. Tu ubicación se usa solo en este teléfono mientras miras el mapa: no se envía ni se guarda. Si eliges la ubicación aproximada, el mapa se centra igual, con menos precisión.';

  @override
  String get permisosNotificacionesTitulo => 'Recibir notificaciones';

  @override
  String get permisosNotificacionesMotivo =>
      'Te avisamos cuando hay una solicitud nueva, cuando el cliente responde tu oferta o cuando te escribe.';

  @override
  String get permisosNotificacionesMotivoCliente =>
      'Te avisamos cuando un operador acepta tu solicitud o te hace una oferta, cuando avanza tu trabajo o cuando te escriben.';

  @override
  String get permisosContinuar => 'Continuar';

  @override
  String get permisosAhoraNo => 'Ahora no';

  @override
  String get permisosDenegadoTitulo => 'Permiso desactivado';

  @override
  String get permisosDenegadoCamara =>
      'Sin la cámara no podemos tomar la foto. Puedes elegir una de tu galería o intentarlo de nuevo cuando quieras.';

  @override
  String get permisosDenegadoGaleria =>
      'Sin acceso a tus fotos no podemos abrir la galería. Actívalo en los ajustes del teléfono o toma una foto con la cámara.';

  @override
  String get permisosDenegadoUbicacion =>
      'Sin tu ubicación el mapa sigue funcionando, pero no se centra donde estás. Puedes intentarlo de nuevo cuando quieras.';

  @override
  String get permisosDenegadoNotificaciones =>
      'Sin este permiso no te avisamos de solicitudes nuevas. Puedes activarlo cuando quieras.';

  @override
  String get permisosBloqueadoDetalle =>
      'Lo desactivaste en los ajustes del teléfono. Actívalo ahí para continuar.';

  @override
  String get permisosAbrirAjustes => 'Abrir ajustes';

  @override
  String get permisosEntendido => 'Entendido';

  @override
  String get permisosMiUbicacion => 'Usar mi ubicación';

  @override
  String get permisosUbicacionNoDisponible =>
      'No pudimos leer tu ubicación. Vuelve a intentarlo en un lugar abierto o mueve el mapa con el dedo.';

  @override
  String get mapaNoDisponibleTitulo => 'Mapa no disponible';

  @override
  String get mapaNoDisponibleDetalle =>
      'No pudimos mostrar el mapa en este dispositivo. Lo demás sigue funcionando.';

  @override
  String get mapaCapaMapa => 'Mapa';

  @override
  String get mapaCapaHibrido => 'Híbrido';

  @override
  String mapaCapaCambiarA(String capa) {
    return 'Cambiar a $capa';
  }

  @override
  String mapaCapaActual(String capa) {
    return 'Capa actual: $capa';
  }

  @override
  String get permisosMiUbicacionBuscando => 'Buscando tu ubicación';

  @override
  String get permisosMiUbicacionCentrado => 'Mapa centrado en tu ubicación';

  @override
  String get permisosUbicacionApagadaTitulo =>
      'La ubicación del teléfono está apagada';

  @override
  String get permisosUbicacionApagadaDetalle =>
      'Actívala en los ajustes para centrar el mapa donde estás. Sin ella el mapa sigue funcionando: puedes moverlo con el dedo.';

  @override
  String get permisosUbicacionApagadaActivar => 'Activar ubicación';

  @override
  String get perfilCli2EstadHectareas => 'hectáreas';

  @override
  String get perfilPil2AvisosConfigDetalle =>
      'Nuevas solicitudes según tus filtros';

  @override
  String perfilPil2DronesDetalle(String cantidad) {
    return '$cantidad · Dron';
  }

  @override
  String get bandejaTitulo => 'Notificaciones';

  @override
  String get bandejaFiltroTodas => 'Todas';

  @override
  String get bandejaFiltroMensajes => 'Mensajes';

  @override
  String get bandejaFiltroSistema => 'Sistema';

  @override
  String get bandejaGrupoHoy => 'Hoy';

  @override
  String get bandejaGrupoAyer => 'Ayer';

  @override
  String get bandejaGrupoAntes => 'Antes';

  @override
  String get bandejaMarcarTodas => 'Marcar todas como leídas';

  @override
  String get bandejaNoLeida => 'No leída';

  @override
  String get bandejaOrigenSistema => 'AgroYa';

  @override
  String get bandejaVacioTitulo => 'Aquí te avisamos lo importante';

  @override
  String get bandejaVacioDetalle =>
      'Ofertas nuevas, mensajes de la otra parte y cambios en tus servicios aparecerán en esta lista.';

  @override
  String get bandejaVacioMensajesTitulo => 'Todavía no hay mensajes';

  @override
  String get bandejaVacioMensajesDetalle =>
      'Cuando alguien te escriba por un servicio, lo verás aquí.';

  @override
  String get bandejaVacioSistemaTitulo => 'Sin notificaciones del sistema';

  @override
  String get bandejaVacioSistemaDetalle =>
      'Te avisamos aquí cuando cambie el estado de tus servicios o de tu cuenta.';

  @override
  String get bandejaErrorTitulo => 'No pudimos cargar tus notificaciones';

  @override
  String get bandejaErrorDetalle => 'Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get perfilR3MiCuenta => 'Mi cuenta';

  @override
  String get perfilR3Servicios => 'servicios';

  @override
  String get perfilR3Hectareas => 'hectáreas';

  @override
  String get perfilR3Cancelacion => 'cancelación';

  @override
  String get perfilR3DocumentosDetalle => 'Selfie y cédula de identidad';

  @override
  String get ajustesMenuTooltip => 'Configuración de la app';

  @override
  String get ajustesNotificaciones => 'Notificaciones';

  @override
  String get ajustesAcercaDe => 'Acerca de AgroYa';

  @override
  String get ajustesNombreOperador => 'AgroYa Operador';

  @override
  String get acercaTitulo => 'Acerca de AgroYa';

  @override
  String get acercaDescripcionCliente =>
      'AgroYa te conecta con operadores de drones verificados para fumigar tus campos. Publica lo que necesitas, recibe ofertas con precio por hectárea y elige la que más te convenga, todo desde tu teléfono. Agrocom es el titular.';

  @override
  String get acercaDescripcionOperador =>
      'AgroYa te conecta con productores que necesitan fumigar sus campos con drones. Encuentra solicitudes cerca de ti, ofrece tu precio por hectárea y consigue nuevos clientes sin salir a buscarlos. Agrocom es el titular.';

  @override
  String acercaVersion(String version, String build) {
    return 'Versión $version (build $build)';
  }

  @override
  String acercaVersionSinBuild(String version) {
    return 'Versión $version';
  }

  @override
  String get acercaVersionCargando => 'Leyendo la versión de la app';

  @override
  String get acercaVersionNoDisponible =>
      'No pudimos leer la versión de la app.';

  @override
  String get acercaGrupoLegal => 'Información legal';

  @override
  String get acercaCopyright => '© 2026 Agrocom';

  @override
  String get acercaLegalCargando => 'Cargando…';

  @override
  String get acercaLegalSinConexion =>
      'Sin conexión. Conéctate para leer los documentos y vuelve a intentarlo.';

  @override
  String get acercaLegalError =>
      'No pudimos mostrar los documentos legales. Vuelve a intentarlo en unos minutos.';

  @override
  String get perfilGrupoActividad => 'Actividad';

  @override
  String get perfilGrupoMiTrabajo => 'Mi trabajo';

  @override
  String get perfilTelefono => 'Teléfono';

  @override
  String perfilTelefonoReintentar(String motivo) {
    return '$motivo Toca para reintentar.';
  }

  @override
  String perfilTelefonoContacto(String telefono) {
    return '$telefono · Se cambia en Mis datos';
  }

  @override
  String get perfilVerificacionDocumentos => 'Verificación y documentos';

  @override
  String get perfilActividadDetalle => 'Lo que trabajaste cada mes';

  @override
  String get perfilAvisosSolicitudes => 'Notificaciones de solicitudes';

  @override
  String get perfilEstadoAprobado => 'Aprobado';

  @override
  String get perfilEstadoEnRevision => 'En revisión';

  @override
  String get perfilEstadoRechazado => 'Rechazado';

  @override
  String get perfilEstadoSuspendido => 'Suspendido';

  @override
  String listaOfertasContador(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ofertas',
      one: '1 oferta',
    );
    return '$_temp0';
  }

  @override
  String listaDeHectareas(String total) {
    return 'de $total ha';
  }

  @override
  String listaTotalSemantica(String monto) {
    return 'Total: $monto';
  }

  @override
  String get serviciosFiltroTodos => 'Todos';

  @override
  String get serviciosFiltroEnCurso => 'En curso';

  @override
  String get serviciosFiltroTerminados => 'Terminados';

  @override
  String get serviciosFiltroVacioEnCurso => 'No tienes servicios en curso';

  @override
  String get serviciosFiltroVacioEnCursoDetalle =>
      'Cuando el cliente te elija, el trabajo aparece aquí con sus datos.';

  @override
  String get serviciosFiltroVacioTerminados =>
      'Todavía no terminaste servicios';

  @override
  String get serviciosFiltroVacioTerminadosDetalle =>
      'Cuando un trabajo termina o se rescinde, queda aquí.';

  @override
  String get seguimientoContratoEnEjecucion => 'Trabajo en marcha';

  @override
  String get seguimientoContratoRescindido => 'Trabajo rescindido';

  @override
  String seguimientoPeriodoAcordado(String desde, String hasta) {
    return 'Del $desde al $hasta';
  }

  @override
  String get seguimientoPrecioAcordadoEtiqueta => 'Precio acordado';

  @override
  String seguimientoPrecioAcordadoHa(String precio) {
    return '$precio / ha';
  }

  @override
  String get seguimientoMontoAcordado => 'Monto acordado';

  @override
  String seguimientoMontoAcordadoApoyo(String hectareas, String precio) {
    return '$hectareas × $precio por hectárea. Lo pagas al operador fuera de la app.';
  }

  @override
  String get seguimientoHectareasSolicitadas => 'Hectáreas';

  @override
  String get seguimientoFechas => 'Fechas';

  @override
  String get seguimientoDron => 'Dron';

  @override
  String get seguimientoContacto => 'Contacto';

  @override
  String get seguimientoAccionRescindir => 'Rescindir trabajo';

  @override
  String get seguimientoRescindirTitulo => 'Rescindir trabajo';

  @override
  String get seguimientoRescindirAviso =>
      'Rescindir baja tu calificación. El operador podrá calificarte.';

  @override
  String get seguimientoRescindirMotivo => 'Motivo';

  @override
  String get seguimientoRescindirMotivoCorto =>
      'Escribe al menos 10 caracteres.';

  @override
  String get seguimientoRescindirConfirmar => 'Rescindir';

  @override
  String seguimientoRescindidoPorTi(String motivo) {
    return 'Rescindiste este trabajo: $motivo';
  }

  @override
  String get seguimientoRescindidoPorOperador =>
      'El operador rescindió este trabajo.';

  @override
  String get trabajoRescindidoPorCliente =>
      'El cliente rescindió este trabajo.';

  @override
  String get trabajoTerminarAccion => 'Trabajo terminado';

  @override
  String get trabajoTerminarTitulo => '¿Terminaste el trabajo?';

  @override
  String get trabajoTerminarCuerpo =>
      'Se cierra el chat con el cliente (los dos podrán leerlo, pero no escribir) y se abre la calificación. No se puede deshacer.';

  @override
  String get trabajoTerminarSi => 'Sí, terminé';

  @override
  String get trabajoLoMarcaElOperador =>
      'El operador marcará «Trabajo terminado» cuando acabe. Si ya terminó y no lo marca, usa «Reportar un problema» y el equipo de AgroYa lo cerrará.';

  @override
  String get trabajoMensajes => 'Mensajes';

  @override
  String get trabajoVerMensajes => 'Ver mensajes';

  @override
  String get trabajoLlamar => 'Llamar';

  @override
  String trabajoLlamarFallo(String telefono) {
    return 'No pudimos abrir el teléfono. Marca $telefono.';
  }

  @override
  String get avancesTitulo => 'Fotos del avance';

  @override
  String avancesConteo(int cantidad, int maximo) {
    return '$cantidad de $maximo';
  }

  @override
  String get avancesVacioCliente =>
      'El operador subirá aquí fotos mientras trabaja.';

  @override
  String get avancesVacioOperador =>
      'Sube fotos para que el cliente vea cómo va el trabajo.';

  @override
  String get avancesRecordatorio => 'Evita que se vean personas o viviendas.';

  @override
  String get avancesAgregar => 'Agregar foto';

  @override
  String avancesMaximo(int maximo) {
    return 'Llegaste al máximo de $maximo fotos. Quita una para subir otra.';
  }

  @override
  String get avancesErrorCargar => 'No pudimos cargar las fotos del avance.';

  @override
  String avancesVerTodas(int cantidad) {
    return 'Ver las $cantidad fotos';
  }

  @override
  String get avancesVerMenos => 'Ver menos';

  @override
  String avancesFecha(String dia, String hora) {
    return '$dia, $hora';
  }

  @override
  String avancesFotoSemantica(String fecha) {
    return 'Foto del avance del $fecha';
  }

  @override
  String get avancesQuitar => 'Quitar';

  @override
  String get avancesQuitarTitulo => '¿Quitar esta foto?';

  @override
  String get avancesQuitarDetalle => 'El cliente dejará de verla.';

  @override
  String get avancesQuitando => 'Quitando la foto…';

  @override
  String get avancesErrorQuitar =>
      'No pudimos quitar la foto. Vuelve a intentarlo.';

  @override
  String get avancesNuevaTitulo => 'Nueva foto del avance';

  @override
  String get avancesVistaPrevia => 'Vista previa de la foto';

  @override
  String get avancesComentario => 'Comentario (opcional)';

  @override
  String get avancesSubir => 'Subir foto';

  @override
  String get avancesReintentar => 'Reintentar';

  @override
  String get avancesSubiendo => 'Subiendo la foto…';

  @override
  String get avancesCambiar => 'Cambiar foto';

  @override
  String get avancesErrorSubir =>
      'No pudimos subir la foto. Sigue aquí: vuelve a intentarlo.';

  @override
  String get avancesSinConexion =>
      'Sin conexión. La foto sigue aquí: súbela cuando vuelva la señal.';

  @override
  String get avancesSalirTitulo => '¿Salir sin subir la foto?';

  @override
  String get avancesSalirDetalle =>
      'Si sales, se pierde esta foto y su comentario.';

  @override
  String get avancesSalirSi => 'Salir sin subir';

  @override
  String get avancesSalirNo => 'Seguir aquí';

  @override
  String get seguimientoAccionSinConexion =>
      'Sin conexión. No se registró el cambio; vuelve a intentarlo cuando tengas red.';

  @override
  String get seguimientoAccionNoPermitida =>
      'Este trabajo ya no admite esta acción. Mira su estado actualizado.';

  @override
  String get seguimientoAccionFallo =>
      'No pudimos completar la acción. Vuelve a intentarlo en un momento.';

  @override
  String galeriaContador(int actual, int total) {
    return '$actual de $total';
  }

  @override
  String galeriaVerMas(int cantidad) {
    return 'Ver $cantidad fotos más';
  }

  @override
  String get galeriaCerrar => 'Cerrar las fotos';

  @override
  String galeriaFotoNumero(int numero, int total) {
    return 'Foto $numero de $total';
  }

  @override
  String get galeriaFotosPropiedad => 'Fotos de la propiedad';

  @override
  String get galeriaFotosDron => 'Fotos del dron';

  @override
  String galeriaTiraSemantica(int total) {
    return 'Fotos, $total. Desliza para ver más';
  }

  @override
  String galeriaVerTodas(int total) {
    return 'Ver las $total fotos';
  }

  @override
  String galeriaTotalFotos(int total) {
    return '$total fotos';
  }

  @override
  String get galeriaSinFotos => 'Todavía no hay fotos para mostrar.';

  @override
  String get galeriaCargando => 'Cargando las fotos';

  @override
  String get galeriaError =>
      'No pudimos cargar las fotos. Vuelve a intentarlo.';

  @override
  String get galeriaSinRed => 'Sin conexión. Conéctate para ver las fotos.';

  @override
  String get galeriaReintentar => 'Reintentar';

  @override
  String get propiedadDetalleSinFotos =>
      'Esta propiedad todavía no tiene fotos. Los operadores las ven antes de ofertar.';

  @override
  String get propiedadDetalleEditar => 'Editar';

  @override
  String get propiedadDetallePublicar => 'Publicar solicitud aquí';

  @override
  String get propiedadDetalleDatos => 'Datos de la propiedad';

  @override
  String get propiedadDetalleUbicacion => 'Ubicación';

  @override
  String get propiedadDetalleSinDato => 'Sin dato';

  @override
  String get propiedadDetalleMapa => 'Mapa con la ubicación de la propiedad';

  @override
  String get propiedadDetalleQueNoCargo => 'esta propiedad';

  @override
  String propiedadDetalleActualizada(String nombre) {
    return 'Guardamos los cambios de «$nombre».';
  }

  @override
  String get nuevaPropiedadEditarTitulo => 'Editar propiedad';

  @override
  String get nuevaPropiedadGuardarCambios => 'Guardar cambios';

  @override
  String get nuevaPropiedadSiguiente => 'Siguiente';

  @override
  String get paginaFalloSinConexion =>
      'Sin conexión. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get paginaFalloAvisos =>
      'No pudimos cargar más notificaciones. Vuelve a intentarlo.';

  @override
  String get paginaFalloOfertas =>
      'No pudimos cargar más ofertas. Vuelve a intentarlo.';

  @override
  String get paginaFalloSolicitudes =>
      'No pudimos cargar más solicitudes. Vuelve a intentarlo.';

  @override
  String get chatFalloMensajesAnteriores =>
      'No pudimos cargar los mensajes anteriores.';

  @override
  String get envioIngresando => 'Ingresando…';

  @override
  String get envioCreandoCuenta => 'Creando tu cuenta…';

  @override
  String get envioCalificando => 'Enviando calificación…';

  @override
  String get envioGuardando => 'Guardando…';

  @override
  String get envioReportando => 'Enviando reporte…';

  @override
  String get envioConfirmando => 'Confirmando…';

  @override
  String get envioPublicando => 'Publicando…';

  @override
  String get envioReabriendo => 'Reabriendo…';

  @override
  String get envioSincronizando => 'Sincronizando…';

  @override
  String get envioAceptando => 'Aceptando…';

  @override
  String get envioQuitando => 'Quitando contacto…';

  @override
  String get envioContraofertando => 'Enviando…';

  @override
  String get envioRechazando => 'Rechazando…';

  @override
  String get envioEnviandoMensaje => 'Enviando mensaje…';

  @override
  String get envioReenviando => 'Reenviando…';

  @override
  String get envioEliminando => 'Eliminando tu cuenta…';

  @override
  String get envioPublicandoSolicitud => 'Publicando tu solicitud…';

  @override
  String get envioSubiendoFotos => 'Subiendo fotos…';

  @override
  String get envioSubiendoDocumento => 'Subiendo documento…';

  @override
  String get proveedorDronAgregar => 'Agregar dron';

  @override
  String get proveedorDronEditar => 'Editar dron';

  @override
  String get proveedorDronCorregir => 'Corregir dron';

  @override
  String get proveedorDronDatosTitulo => 'Datos del dron';

  @override
  String get proveedorDronFotosTitulo => 'Fotos del dron';

  @override
  String get proveedorDronFotosAyuda =>
      'Sube las fotos que quieras de tu dron. No son obligatorias para trabajar, pero ayudan a que te elijan.';

  @override
  String get proveedorDronFotosTrasRegistrar =>
      'Primero registra tu dron. Después podrás subir sus fotos.';

  @override
  String get proveedorDronVerFotos => 'Fotos del dron';

  @override
  String get proveedorDronFotoInstrucciones =>
      'Una foto de tu dron con buena luz, donde se vea completo.';

  @override
  String get proveedorDronFotoCambiar => 'Cambiar la foto';

  @override
  String get proveedorDronFotoTomar => 'Agregar la foto';

  @override
  String get proveedorDronFotoQuitar => 'Quitar la foto';

  @override
  String get proveedorDronFotoQuitarTitulo => '¿Quitar esta foto?';

  @override
  String get proveedorDronFotoQuitarDetalle =>
      'Se borra de tu dron. Puedes subir otra cuando quieras.';

  @override
  String get proveedorDronFotoQuitarCancelar => 'Volver';

  @override
  String get proveedorDronFotoQuitando => 'Quitando la foto…';

  @override
  String get proveedorDronFotoAprobadaNota =>
      'Esta foto está aprobada y ya no se cambia. Puedes agregar otras.';

  @override
  String get proveedorDronFotoErrorSubir =>
      'No pudimos subir la foto. Vuelve a intentarlo.';

  @override
  String get proveedorDronFotoErrorQuitar =>
      'No pudimos quitar la foto. Vuelve a intentarlo.';

  @override
  String get proveedorDronFotosErrorCarga =>
      'No pudimos cargar las fotos de tu dron';

  @override
  String get proveedorDronFotosSoloTitular =>
      'Solo el titular de la cuenta puede ver y subir las fotos de este dron. Pídele que las suba desde su app.';

  @override
  String proveedorDronFotoNumero(int numero) {
    return 'Foto $numero';
  }

  @override
  String get proveedorDronAgregarFoto => 'Agregar una foto';

  @override
  String get proveedorDronAgregarOtraFoto => 'Agregar otra foto';

  @override
  String get proveedorDronRegistrar => 'Registrar dron';

  @override
  String get proveedorDronGuardarCambios => 'Guardar cambios';

  @override
  String get proveedorDronCorregirReenviar => 'Corregir y reenviar';

  @override
  String get proveedorDronEnviandoRegistro => 'Enviando tu dron…';

  @override
  String get proveedorDronGuardando => 'Guardando tu dron…';

  @override
  String get proveedorDronNoPudimosGuardar =>
      'No pudimos guardar tu dron. Vuelve a intentarlo.';

  @override
  String get proveedorDronRegistradoTitulo => 'Dron en revisión';

  @override
  String get proveedorDronRegistradoDetalle =>
      'Un administrador lo revisa. Mientras tanto, puedes subir sus fotos.';

  @override
  String get proveedorDronGuardadoTitulo => 'Cambios guardados';

  @override
  String get proveedorDronGuardadoDetalle => 'Tu dron sigue en revisión.';

  @override
  String get proveedorDronReenviadoTitulo => 'Dron reenviado a revisión';

  @override
  String get proveedorDronReenviadoDetalle =>
      'Un administrador volverá a revisar tu dron con lo que corregiste.';

  @override
  String get proveedorDronListo => 'Listo';

  @override
  String proveedorDronMotivoRechazo(String motivo) {
    return 'Motivo del rechazo: $motivo';
  }

  @override
  String proveedorDronMotivo(String motivo) {
    return 'Motivo: $motivo';
  }

  @override
  String proveedorDronFotoRechazada(String motivo) {
    return 'Foto rechazada: $motivo';
  }

  @override
  String get proveedorDronAgregaTuPrimero =>
      'Agrega tu primer dron con el botón «+». Un administrador lo revisa y, al aprobarlo, podrás recibir ofertas.';

  @override
  String get proveedorDronAgregarPrimero => 'Agregar mi dron';

  @override
  String proveedorDronFotoDeServidor(int numero, String estado) {
    return 'Foto $numero del dron, $estado';
  }

  @override
  String get soporteTitulo => 'Ayuda y soporte';

  @override
  String get soporteGrupoAyuda => 'Ayuda';

  @override
  String get soporteFilaDetalle => 'Escríbenos o revisa tus tickets';

  @override
  String get soporteIntro =>
      '¿Necesitas ayuda? Cuéntanos qué pasa y te respondemos desde esta misma app.';

  @override
  String get soporteEscribir => 'Escribir a soporte';

  @override
  String get soporteMisTickets => 'Mis tickets';

  @override
  String get soporteMisTicketsDetalle =>
      'Tus consultas y las respuestas de soporte';

  @override
  String get soporteOtrosCanales => 'Otros canales';

  @override
  String get soporteCanalCorreo => 'Correo';

  @override
  String get soporteCanalTelefono => 'Teléfono';

  @override
  String soporteCopiado(String valor) {
    return 'Copiado: $valor';
  }

  @override
  String get soporteSitioWeb => 'Página de soporte';

  @override
  String get soporteSitioWebDetalle =>
      'Preguntas frecuentes y más ayuda en la web';

  @override
  String get soporteSitioNoAbre =>
      'No pudimos abrir la página. Copiamos la dirección para que la abras tú.';

  @override
  String get soporteSinCanales =>
      'Por ahora, la forma de contactarnos es escribir a soporte desde la app.';

  @override
  String get soporteCanalesSinRed =>
      'Sin conexión: no pudimos leer los canales de contacto.';

  @override
  String get soporteCanalesError => 'No pudimos leer los canales de contacto.';

  @override
  String get soporteReintentar => 'Reintentar';

  @override
  String get soporteNuncaPedimos =>
      'Soporte nunca te pedirá tu contraseña ni códigos de verificación.';

  @override
  String get soporteNuevoTitulo => 'Escribir a soporte';

  @override
  String get soporteCategoria => '¿De qué se trata?';

  @override
  String get soporteCatReclamo => 'Reclamo';

  @override
  String get soporteCatQueja => 'Queja';

  @override
  String get soporteCatSugerencia => 'Sugerencia';

  @override
  String get soporteCatConsulta => 'Consulta';

  @override
  String get soporteCatProblemaTecnico => 'Problema técnico';

  @override
  String get soporteNotaReclamo =>
      '¿Tu problema es sobre un trabajo? Usa «Reportar un problema» en el detalle del trabajo.';

  @override
  String get soporteCategoriaFalta => 'Elige de qué se trata.';

  @override
  String get soporteAsunto => 'Asunto';

  @override
  String get soporteAsuntoAyuda => 'En pocas palabras, hasta 120 caracteres';

  @override
  String get soporteAsuntoVacio => 'Escribe el asunto.';

  @override
  String get soporteAsuntoLargo => 'El asunto admite hasta 120 caracteres.';

  @override
  String get soporteDetalle => 'Cuéntanos qué pasó';

  @override
  String get soporteDetalleAyuda => 'Entre 10 y 2000 caracteres';

  @override
  String get soporteDetalleCorto =>
      'Cuéntanos un poco más: mínimo 10 caracteres.';

  @override
  String get soporteDetalleLargo => 'El detalle admite hasta 2000 caracteres.';

  @override
  String get soporteCapturas => 'Capturas (opcional)';

  @override
  String soporteCapturasAyuda(int maximo) {
    return 'Hasta $maximo imágenes. Sirven para mostrarnos lo que ves.';
  }

  @override
  String get soporteAgregarCaptura => 'Agregar captura';

  @override
  String get soporteCapturaCamara => 'Tomar una foto';

  @override
  String get soporteCapturaGaleria => 'Elegir de la galería';

  @override
  String soporteCapturaNumero(int numero) {
    return 'Captura $numero';
  }

  @override
  String soporteQuitarCaptura(int numero) {
    return 'Quitar la captura $numero';
  }

  @override
  String get soporteFalloMuyPesada =>
      'La imagen es muy pesada, incluso comprimida. Prueba con otra.';

  @override
  String get soporteFalloSinPermiso =>
      'AgroYa no puede usar la cámara. Actívala en los ajustes del teléfono o elige una imagen de la galería.';

  @override
  String get soporteFalloSinCamara =>
      'Este teléfono no tiene cámara. Elige una imagen de la galería.';

  @override
  String soporteFalloLlenas(int maximo) {
    return 'Ya agregaste el máximo de $maximo capturas.';
  }

  @override
  String get soporteFalloOtro =>
      'No pudimos agregar la imagen. Prueba con otra.';

  @override
  String get soporteEnviar => 'Enviar a soporte';

  @override
  String get soporteErrorSinRed =>
      'Sin conexión. Conéctate y vuelve a enviarlo: no guardamos nada hasta entonces.';

  @override
  String get soporteErrorGeneral =>
      'No pudimos completar la acción. Vuelve a intentarlo en un momento.';

  @override
  String get soporteErrorLimite =>
      'Tienes muchos tickets sin cerrar o enviaste varios seguidos. Cierra alguno o espera un rato.';

  @override
  String get soporteEnviadoTitulo => 'Mensaje enviado';

  @override
  String get soporteEnviadoDetalle =>
      'Soporte lo revisará. Cuando responda, te avisaremos en la campana y verás la respuesta en tu ticket.';

  @override
  String get soporteVerTicket => 'Ver mi ticket';

  @override
  String get soporteListo => 'Listo';

  @override
  String get soporteListaTitulo => 'Mis tickets';

  @override
  String get soporteFiltroTodos => 'Todos';

  @override
  String get soporteEstadoAbierto => 'Abierto';

  @override
  String get soporteEstadoEnAtencion => 'En atención';

  @override
  String get soporteEstadoRespondido => 'Respondido';

  @override
  String get soporteEstadoCerrado => 'Cerrado';

  @override
  String get soporteListaVacioTitulo => 'Aún no escribiste a soporte';

  @override
  String get soporteListaVacioDetalle =>
      'Cuando lo hagas, tu ticket y su respuesta aparecerán aquí.';

  @override
  String get soporteListaVacioFiltroTitulo => 'No hay tickets con este estado';

  @override
  String get soporteListaVacioFiltroDetalle =>
      'Prueba con otro estado o mira todos.';

  @override
  String get soporteListaError =>
      'No pudimos cargar tus tickets. Vuelve a intentarlo.';

  @override
  String get soporteListaErrorPagina => 'No pudimos cargar más tickets.';

  @override
  String soporteTicketNumero(int id) {
    return 'Ticket n.º $id';
  }

  @override
  String soporteTicketSemantica(
    String asunto,
    String categoria,
    String estado,
    String cuando,
  ) {
    return '$asunto. $categoria. $estado. $cuando';
  }

  @override
  String get soporteDetalleTitulo => 'Tu ticket';

  @override
  String get soporteDetalleError =>
      'No pudimos abrir el ticket. Vuelve a intentarlo.';

  @override
  String get soporteAutorTu => 'Tú';

  @override
  String get soporteAutorSoporte => 'Soporte de AgroYa';

  @override
  String soporteMensajeSemantica(String autor, String cuando, String texto) {
    return '$autor, $cuando: $texto';
  }

  @override
  String soporteMetaApp(String app, String version) {
    return 'Escrito desde la app $app, versión $version';
  }

  @override
  String soporteMetaAppSinVersion(String app) {
    return 'Escrito desde la app $app';
  }

  @override
  String get soporteAppCliente => 'cliente';

  @override
  String get soporteAppOperador => 'operador';

  @override
  String get soporteAvisoRespondido =>
      'Soporte respondió. Escribe aquí si necesitas algo más.';

  @override
  String get soporteResponderCampo => 'Escribe tu respuesta';

  @override
  String get soporteResponderEnviar => 'Enviar respuesta';

  @override
  String get soporteResponderVacio => 'Escribe algo para responder.';

  @override
  String get soporteCerrarAccion => 'Marcar como resuelto';

  @override
  String get soporteCerrarTitulo => '¿Cerrar el ticket?';

  @override
  String get soporteCerrarAviso =>
      'Lo das por resuelto. Podrás reabrirlo por un tiempo si el problema sigue.';

  @override
  String get soporteCerrarConfirmar => 'Cerrar ticket';

  @override
  String get soporteCancelar => 'Cancelar';

  @override
  String get soporteReabrir => 'Reabrir ticket';

  @override
  String soporteCerradoEl(String fecha) {
    return 'Cerrado el $fecha.';
  }

  @override
  String soporteReabribleHasta(String fecha) {
    return 'Puedes reabrirlo hasta el $fecha.';
  }

  @override
  String get soporteYaNoReabrible =>
      'Pasó el plazo para reabrirlo. Si el problema sigue, escribe un ticket nuevo.';

  @override
  String soporteVerCaptura(int numero) {
    return 'Ver la captura $numero';
  }

  @override
  String get soporteCapturaNoCarga => 'No se pudo cargar la captura';

  @override
  String soporteCapturaDescripcion(int numero) {
    return 'Captura $numero';
  }

  @override
  String get trabajoCausaFuerzaMayor => 'Por fuerza mayor';

  @override
  String get trabajoCausaIncumplimiento => 'Porque la otra parte incumplió';

  @override
  String get trabajoCausaPropia => 'Por una razón propia';

  @override
  String get trabajoConsecuenciaCambio =>
      'La consecuencia cambió mientras mirabas. Revisa la nueva y confirma otra vez.';

  @override
  String trabajoConsecuenciaEvidencia(int horas) {
    String _temp0 = intl.Intl.pluralLogic(
      horas,
      locale: localeName,
      other: 'Tienes $horas horas para subir evidencia.',
      one: 'Tienes 1 hora para subir evidencia.',
    );
    return '$_temp0';
  }

  @override
  String trabajoConsecuenciaNivel(String actual, String resultante) {
    return 'Nivel de tu cuenta: de $actual a $resultante.';
  }

  @override
  String trabajoConsecuenciaPeso(int peso) {
    String _temp0 = intl.Intl.pluralLogic(
      peso,
      locale: localeName,
      other: 'Suma $peso calificaciones de 1 estrella a tu promedio.',
      one: 'Suma 1 calificación de 1 estrella a tu promedio.',
    );
    return '$_temp0';
  }

  @override
  String trabajoConsecuenciaPromedio(String actual, String resultante) {
    return 'Tu promedio pasaría de $actual a $resultante.';
  }

  @override
  String get trabajoConsecuenciaProvisional =>
      'Es provisional: cuenta en tu promedio, pero no suma puntos hasta que un administrador la revise.';

  @override
  String trabajoConsecuenciaPuntos(int puntos, int actual, int resultante) {
    String _temp0 = intl.Intl.pluralLogic(
      puntos,
      locale: localeName,
      other:
          'Suma $puntos puntos de reincidencia: tus puntos en 90 días pasarían de $actual a $resultante.',
      one:
          'Suma 1 punto de reincidencia: tus puntos en 90 días pasarían de $actual a $resultante.',
      zero: 'No suma puntos de reincidencia.',
    );
    return '$_temp0';
  }

  @override
  String get trabajoConsecuenciaSinPenalizacion =>
      'Rescindir ahora no te penaliza: no suma calificaciones ni puntos.';

  @override
  String get trabajoConsecuenciaSuspension =>
      'Con estos puntos el sistema propondría suspender tu cuenta. Lo confirma un administrador; no es automático.';

  @override
  String get trabajoConsecuenciaTitulo => 'Qué pasará, según el servidor';

  @override
  String get trabajoEnviando => 'Confirmando…';

  @override
  String get trabajoFalloGenerico =>
      'No pudimos completar la acción. Vuelve a intentarlo en un momento.';

  @override
  String get trabajoFalloRescisionEstado =>
      'Este trabajo ya no se puede rescindir. Mira su estado actual.';

  @override
  String get trabajoFalloSinRed =>
      'Sin conexión. No se registró nada: conéctate y vuelve a intentarlo.';

  @override
  String get trabajoFalloUsarRescindir =>
      'Este trabajo ya está en marcha: ya no se cancela ni se retira. La única salida es rescindirlo.';

  @override
  String get trabajoListo => 'Listo';

  @override
  String get trabajoMotivoCorto => 'Escribe al menos 10 caracteres.';

  @override
  String get trabajoConsecuenciaHistorial =>
      'Los puntos se suman a tu historial y el equipo de AgroYa puede revisarlo.';

  @override
  String get trabajoNivelAviso => 'advertencia';

  @override
  String get trabajoNivelNinguno => 'sin sanciones';

  @override
  String get trabajoNivelRevision => 'revisión';

  @override
  String get trabajoNivelSuspensionPropuesta => 'suspensión propuesta';

  @override
  String get trabajoReintentar => 'Reintentar';

  @override
  String get trabajoRescindida => 'Trabajo rescindido.';

  @override
  String get trabajoRescindidaApoyo => 'La otra parte podrá calificarte.';

  @override
  String get trabajoRescindirCargando => 'Calculando qué pasaría al rescindir…';

  @override
  String get trabajoRescindirCausa => '¿Por qué rescindes?';

  @override
  String get trabajoRescindirConfirmar => 'Rescindir trabajo';

  @override
  String get trabajoRescindirConfirmarDeNuevo =>
      'Confirmar con la consecuencia nueva';

  @override
  String get trabajoRescindirErrorDetalle =>
      'Sin eso no se puede rescindir. Vuelve a intentarlo.';

  @override
  String get trabajoRescindirErrorTitulo => 'No pudimos ver qué pasaría';

  @override
  String get trabajoRescindirMotivo => 'Motivo';

  @override
  String get trabajoRescindirMotivoAyuda =>
      'Cuéntale al equipo de AgroYa por qué rescindes (10 a 500 caracteres). La otra parte no lo verá.';

  @override
  String get trabajoRescindirSinRedDetalle =>
      'Conéctate a internet y vuelve a intentarlo. No se registró nada.';

  @override
  String get trabajoRescindirTitulo => 'Rescindir trabajo';

  @override
  String get trabajoTramoAnticipada => 'Tramo: anticipada';

  @override
  String get trabajoTramoCercana => 'Tramo: cercana al inicio';

  @override
  String get trabajoTramoGracia => 'Tramo: gracia';

  @override
  String get trabajoTramoIniciada => 'Tramo: con el trabajo iniciado';

  @override
  String get trabajoTramoSinTramo => 'Sin tramo';

  @override
  String get trabajoVolver => 'Volver';

  @override
  String calificarClienteTituloNombre(String nombre) {
    return '¿Cómo fue trabajar con $nombre?';
  }

  @override
  String calificarClientePlazo(String fecha) {
    return 'Tienes hasta el $fecha para calificar.';
  }

  @override
  String get calificarClienteYaCalificaste =>
      'Ya calificaste este trabajo. Tu calificación no se puede cambiar.';

  @override
  String get calificarClienteAunNo =>
      'Podrás calificar cuando el trabajo termine.';

  @override
  String calificarClientePlazoVencido(String fecha) {
    return 'El plazo para calificar terminó el $fecha.';
  }

  @override
  String get calificarClienteSinRed =>
      'Sin conexión. Tu calificación no se envió; vuelve a intentarlo cuando tengas señal.';

  @override
  String get calificarClienteCargaSinRed =>
      'Sin conexión. Conéctate para calificar.';

  @override
  String get calificarClienteCargaError =>
      'No pudimos cargar la calificación. Vuelve a intentarlo.';

  @override
  String get calificarEtiquetaPuntualidad => 'Puntualidad';

  @override
  String get calificarEtiquetaCoberturaPareja => 'Cobertura pareja';

  @override
  String get calificarEtiquetaComunicacion => 'Comunicación';

  @override
  String get calificarEtiquetaCuidadoEntorno => 'Cuidado del entorno';

  @override
  String get calificarEtiquetaOrdenLote => 'Orden en el lote';

  @override
  String get calificarEtiquetaAccesoLote => 'Acceso al lote';

  @override
  String get calificarEtiquetaClaridadPedido => 'Claridad de la solicitud';

  @override
  String get reclamoTitulo => 'Reclamo';

  @override
  String get reclamoEntradaNuevo => 'Hacer un reclamo';

  @override
  String get reclamoEntradaVer => 'Ver mi reclamo';

  @override
  String get reclamoIntro =>
      'Si el trabajo no salió como acordaron, cuéntanos qué pasó. Un administrador de AgroYa lo revisa y la otra parte puede responder.';

  @override
  String get reclamoNoEsSoporte =>
      'Este reclamo es sobre este trabajo. Si tu duda es sobre la app, escribe a soporte desde el Perfil.';

  @override
  String get reclamoPlazo =>
      'Se puede reclamar solo durante un plazo después de que el trabajo termina. Si ya pasó, te lo diremos al enviar.';

  @override
  String get reclamoMotivoPregunta => '¿Qué pasó?';

  @override
  String get reclamoDetalleCampo => 'Cuéntanos qué pasó';

  @override
  String get reclamoDetalleVacio => 'Cuéntanos qué pasó para poder revisarlo.';

  @override
  String get reclamoElegirMotivo => 'Elige qué pasó.';

  @override
  String get reclamoEnviar => 'Enviar reclamo';

  @override
  String get reclamoEnviando => 'Enviando reclamo…';

  @override
  String get reclamoMotivoCoberturaIncompleta => 'Cobertura incompleta';

  @override
  String get reclamoMotivoMalaAplicacion => 'Mala aplicación';

  @override
  String get reclamoMotivoDanoACultivosOTerceros =>
      'Daño a cultivos o a terceros';

  @override
  String get reclamoMotivoProductoDistinto => 'Producto distinto al pactado';

  @override
  String get reclamoMotivoEquipoAusente => 'Equipo ausente';

  @override
  String get reclamoMotivoEvidenciaFaltante => 'Falta evidencia';

  @override
  String get reclamoMotivoCobroIndebido => 'Cobro indebido';

  @override
  String get reclamoMotivoTratoInadecuado => 'Trato inadecuado';

  @override
  String get reclamoMotivoCobroPendiente => 'Cobro pendiente';

  @override
  String get reclamoMotivoAccesoNegado => 'Acceso negado al lote';

  @override
  String get reclamoMotivoCalificacionAbusiva => 'Calificación abusiva';

  @override
  String get reclamoMotivoDesconocido => 'Reclamo';

  @override
  String get reclamoEstadoAbierta => 'Abierto';

  @override
  String get reclamoEstadoEnRevision => 'En revisión';

  @override
  String get reclamoEstadoResuelta => 'Resuelto';

  @override
  String get reclamoEstadoRetirada => 'Retirado';

  @override
  String get reclamoEnviado =>
      'Recibimos tu reclamo. La otra parte puede responder y un administrador lo revisa.';

  @override
  String reclamoRespondeAntes(String fecha) {
    return 'La otra parte responde antes del $fecha.';
  }

  @override
  String reclamoAbiertoHace(String fecha) {
    return 'Abierto el $fecha';
  }

  @override
  String reclamoMontoEnReclamo(String monto) {
    return 'Monto en reclamo: $monto';
  }

  @override
  String get reclamoAutorTu => 'Tú';

  @override
  String get reclamoAutorSoporte => 'Soporte de AgroYa';

  @override
  String get reclamoAutorOtraParte => 'La otra parte';

  @override
  String get reclamoTipoInformacion => 'Soporte pide información';

  @override
  String get reclamoTipoApelacion => 'Apelación';

  @override
  String reclamoMensajeSemantica(String autor, String cuando, String texto) {
    return '$autor, $cuando: $texto';
  }

  @override
  String get reclamoEscribirCampo => 'Escribe tu mensaje';

  @override
  String get reclamoEscribirEnviar => 'Enviar mensaje';

  @override
  String get reclamoEscribirVacio => 'Escribe algo para enviar.';

  @override
  String get reclamoRetirar => 'Retirar reclamo';

  @override
  String get reclamoRetirarTitulo => '¿Retirar el reclamo?';

  @override
  String get reclamoRetirarAviso =>
      'El reclamo se cierra sin que un administrador lo resuelva.';

  @override
  String get reclamoRetirarConfirmar => 'Retirar reclamo';

  @override
  String get reclamoCancelar => 'Cancelar';

  @override
  String get reclamoCerrado => 'Este reclamo ya no admite mensajes.';

  @override
  String get reclamoResolucionTitulo => 'Decisión de soporte';

  @override
  String get reclamoResultadoAFavorCliente => 'A favor del cliente';

  @override
  String get reclamoResultadoAFavorProveedor => 'A favor del operador';

  @override
  String get reclamoResultadoParcial => 'Resuelto en parte';

  @override
  String get reclamoResultadoSinLugar => 'Sin lugar: no cambia nada';

  @override
  String reclamoReembolso(String monto) {
    return 'Reembolso: $monto';
  }

  @override
  String get reclamoLiquidaFuera =>
      'El reembolso se liquida entre las partes, fuera de la app.';

  @override
  String get reclamoSeguro =>
      'El daño se deriva al seguro del operador. AgroYa facilita el expediente.';

  @override
  String get reclamoErrorSinRed =>
      'Sin conexión. No se envió nada; vuelve a intentarlo cuando tengas señal.';

  @override
  String get reclamoErrorGeneral =>
      'No pudimos completar la acción. Vuelve a intentarlo en un momento.';

  @override
  String get reclamoCargaError =>
      'No pudimos cargar el reclamo. Vuelve a intentarlo.';

  @override
  String get reclamoCargaSinRed =>
      'Sin conexión. Conéctate para ver o hacer un reclamo.';

  @override
  String get verificacionTitulo => 'Verificación de identidad';

  @override
  String get verificacionFilaDetalle => 'Selfie y cédula por los dos lados';

  @override
  String get verificacionBoton => 'Verificar mi identidad';

  @override
  String get verificacionIntro =>
      'Necesitamos tu selfie y tu cédula de identidad por los dos lados. Se envían por conexión segura y no se guardan en tu teléfono.';

  @override
  String get verificacionPasoSubirTitulo => 'Falta verificar tu identidad';

  @override
  String get verificacionPasoRevisionTitulo => 'Estamos revisando tus fotos';

  @override
  String get verificacionPasoRevisionDetalle =>
      'Un administrador revisa tu selfie y tu cédula. Te enviamos una notificación cuando termine.';

  @override
  String get verificacionPasoCorregirTitulo => 'Corrige lo que observamos';

  @override
  String get verificacionPasoCorregirDetalle =>
      'Toma de nuevo lo que se rechazó. Cuando lo completes, tu cuenta vuelve a revisión.';

  @override
  String get verificacionPasoListoTitulo => 'Tu identidad está verificada';

  @override
  String get verificacionPasoListoDetalle =>
      'Tu cuenta está aprobada. No tienes nada más que hacer aquí.';

  @override
  String get verificacionPasoSuspendidoTitulo => 'Tu cuenta está suspendida';

  @override
  String get verificacionPasoSuspendidoDetalle =>
      'Por ahora no puedes subir fotos. Escríbenos desde Ayuda y soporte para saber cómo seguir.';

  @override
  String get verificacionPasoBajaTitulo => 'Tu cuenta fue dada de baja';

  @override
  String get verificacionPasoBajaDetalle =>
      'Ya no se pueden subir fotos a esta cuenta.';

  @override
  String get verificacionOficinaAviso =>
      'La oficina comprobó tu identidad en persona. Aun así, completa tu selfie y tu documento para dejar tu cuenta al día.';

  @override
  String get verificacionTipoSelfie => 'Selfie';

  @override
  String get verificacionDescripcionSelfie =>
      'Tómala ahora con la cámara frontal, con buena luz y sin lentes oscuros. No se puede elegir de la galería ni usar tu foto de perfil.';

  @override
  String get verificacionTipoDocumento => 'Documento de identidad';

  @override
  String get verificacionDescripcionDocumento =>
      'Tu documento de identidad, ya enviado y aprobado.';

  @override
  String get verificacionTipoCedulaAnverso => 'Cédula, anverso';

  @override
  String get verificacionDescripcionCedulaAnverso =>
      'El lado de la cédula con tu foto. Tómala con la cámara, legible y sin reflejos. No se puede elegir de la galería.';

  @override
  String get verificacionTipoCedulaReverso => 'Cédula, reverso';

  @override
  String get verificacionDescripcionCedulaReverso =>
      'El otro lado de la cédula. Tómala con la cámara, legible y sin reflejos. No se puede elegir de la galería.';

  @override
  String get verificacionAccionCedulaAnverso => 'Fotografiar el anverso';

  @override
  String get verificacionAccionCedulaReverso => 'Fotografiar el reverso';

  @override
  String get verificacionAccionSelfie => 'Tomar selfie';

  @override
  String get verificacionAccionSelfieRepetir => 'Volver a tomar la selfie';

  @override
  String get verificacionAccionDocumento => 'Fotografiar documento';

  @override
  String get verificacionAccionDocumentoRepetir => 'Volver a fotografiar';

  @override
  String get verificacionErrorCarga => 'No pudimos abrir tu verificación';

  @override
  String get verificacionEnvioSinRed =>
      'Sin conexión: la foto no se envió ni se guardó. Tómala de nuevo cuando tengas señal.';

  @override
  String get verificacionEnvioError =>
      'No pudimos enviar la foto. Tómala de nuevo.';

  @override
  String get verificacionAnularError =>
      'No pudimos anular el archivo. Vuelve a intentarlo.';

  @override
  String get preguntarPrecio => 'Preguntar por este precio';

  @override
  String get preguntarPrecioSemantica =>
      'Abrir el chat para preguntar por este precio';

  @override
  String citaOfertaPrecio(String precio) {
    return 'Sobre el precio de $precio por hectárea:';
  }

  @override
  String citaOfertaMotivo(String motivo) {
    return '«$motivo»';
  }

  @override
  String get clienteAlarmaSemantica =>
      'Alarma: un operador aceptó tu solicitud';

  @override
  String get clienteAlarmaSubtitulo =>
      'Revisa la oferta y decide si la aceptas.';

  @override
  String get clienteAlarmaVerOferta => 'Ver oferta';

  @override
  String get clienteAlarmaAhoraNo => 'Ahora no';

  @override
  String clienteAlarmaTituloAcepta(String proveedor) {
    return '$proveedor aceptó tu precio';
  }

  @override
  String clienteAlarmaTituloOferta(String proveedor) {
    return '$proveedor te ofrece un precio';
  }

  @override
  String get clienteAvisoNuevaOferta => 'Nueva oferta';

  @override
  String get clienteAvisoContraoferta => 'Contraoferta';

  @override
  String clienteAvisoDetalle(String proveedor, String precio) {
    return '$proveedor ofrece $precio/ha';
  }

  @override
  String get misDatosTitulo => 'Mis datos';

  @override
  String get misDatosVolver => 'Volver';

  @override
  String get misDatosErrorTitulo => 'No pudimos cargar tus datos';

  @override
  String get misDatosErrorSinConexion =>
      'Sin conexión. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get misDatosErrorDetalle => 'Vuelve a intentarlo en unos segundos.';

  @override
  String get misDatosEliminacionTitulo =>
      'Tu cuenta está en proceso de eliminación';

  @override
  String get misDatosEliminacionDetalle =>
      'Por eso no mostramos tus datos. Si fue un error, escríbenos desde Ayuda y soporte antes de que se cumplan los 7 días.';

  @override
  String get misDatosEliminacionSalida => 'Volver';

  @override
  String get misDatosEditarPerfil => 'Editar datos';

  @override
  String get misDatosFilaTitulo => 'Mis datos';

  @override
  String get misDatosFilaDetalle => 'Lo que tu cuenta tiene registrado';

  @override
  String get datoSinRegistrar => 'Sin registrar';

  @override
  String get datoNoEditable => 'No editable';

  @override
  String get registroOperadorAgregarDespues => 'Agregar después';

  @override
  String get registroOperadorGuardarDron => 'Guardar dron';

  @override
  String get registroOperadorTerminar => 'Terminar';

  @override
  String get avisosCategoriaNuevasSolicitudes => 'Solicitudes nuevas';

  @override
  String get avisosCategoriaNuevasSolicitudesDetalle =>
      'Alarma cuando llega una solicitud que puedes ofertar';

  @override
  String get avisosCategoriaOfertasRecibidas => 'Ofertas recibidas';

  @override
  String get avisosCategoriaOfertasRecibidasDetalle =>
      'Precios y contraofertas que te llegan';

  @override
  String get avisosCategoriaEstadoDeMisOfertas => 'Estado de tus ofertas';

  @override
  String get avisosCategoriaEstadoDeMisOfertasDetalle =>
      'Cuando una oferta se rechaza, se retira, vence o no se adjudica';

  @override
  String get avisosCategoriaCambiosDeSolicitud => 'Cambios en solicitudes';

  @override
  String get avisosCategoriaCambiosDeSolicitudDetalle =>
      'Precio o datos que cambian en una solicitud';

  @override
  String get avisosCategoriaAdjudicacion => 'Adjudicación';

  @override
  String get avisosCategoriaAdjudicacionDetalle =>
      'Cuando se adjudica o se reasigna un trabajo';

  @override
  String get avisosCategoriaCancelaciones => 'Cancelaciones';

  @override
  String get avisosCategoriaCancelacionesDetalle =>
      'Cuando se cancela una solicitud o se queda sin operador';

  @override
  String get avisosCategoriaRescisiones => 'Rescisiones';

  @override
  String get avisosCategoriaRescisionesDetalle =>
      'Trabajos rescindidos y su penalización';

  @override
  String get avisosCategoriaMensajes => 'Mensajes';

  @override
  String get avisosCategoriaMensajesDetalle =>
      'Chat con la otra parte del servicio';

  @override
  String get avisosCategoriaTrabajo => 'Trabajo';

  @override
  String get avisosCategoriaTrabajoDetalle =>
      'Inicio, reprogramación, cierre y calificaciones del trabajo';

  @override
  String get avisosCategoriaCuenta => 'Cuenta';

  @override
  String get avisosCategoriaCuentaDetalle =>
      'Aprobación, documentos y restricciones de tu cuenta';

  @override
  String get avisosCategoriaSoporte => 'Soporte';

  @override
  String get avisosCategoriaSoporteDetalle =>
      'Respuestas a tus consultas de soporte';

  @override
  String get avisosCanalOmitidasNombre => 'Solicitudes omitidas';

  @override
  String get avisosCanalOmitidasDetalle =>
      'Solicitudes nuevas que omitiste: quedan en la bandeja, sin sonido';

  @override
  String get avisosAlarmaOmitirAccion => 'Omitir';

  @override
  String get prefAvisosTitulo => 'Notificaciones';

  @override
  String get prefAvisosIntro =>
      'Elige qué notificaciones suenan en tu teléfono. Si apagas una, sigue en la campana de la app.';

  @override
  String get prefAvisosGeneral => 'Recibir notificaciones';

  @override
  String get prefAvisosGeneralDetalle =>
      'Apagado, ninguna suena, salvo las de seguridad de tu cuenta.';

  @override
  String get prefAvisosIgnoraGeneral => 'Siempre te llega, aunque las apagues';

  @override
  String get prefAvisosErrorCargar =>
      'No pudimos cargar tus preferencias. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get prefAvisosErrorGuardar =>
      'No pudimos guardar el cambio. Vuelve a intentarlo.';

  @override
  String get prefAvisosAjustesSistema => 'Ajustes del sistema';

  @override
  String get prefAvisosHorarios => 'Canales de este teléfono';

  @override
  String get permisosAlarmaTitulo => 'Activa las alarmas';

  @override
  String get permisosAlarmaActivar => 'Activar';

  @override
  String get permisosAlarmaNotificacionesDetalle =>
      'Permite las notificaciones para no perder solicitudes.';

  @override
  String get permisosAlarmaPantallaCompletaDetalle =>
      'Permite verlas con el teléfono bloqueado.';

  @override
  String get permisosAlarmaSobreOtrasAppsDetalle =>
      'Permite verlas aunque uses otra app.';

  @override
  String get permisosAlarmaBateriaDetalle =>
      'Quita el ahorro de batería para que suenen.';

  @override
  String get permisosAlarmaCanalSilenciadoDetalle =>
      'Activa el sonido de las solicitudes nuevas.';

  @override
  String get republicarBoton => 'Volver a publicar';

  @override
  String get republicarPublicando => 'Publicando…';

  @override
  String get republicarTitulo => '¿Volver a publicar esta solicitud?';

  @override
  String get republicarExplicacion =>
      'Usaremos los mismos datos: el terreno, las hectáreas, el producto y el precio. Se publica como una solicitud nueva y la cancelada queda como está. Después podrás revisarla y, mientras no se adjudique, editarla.';

  @override
  String get republicarConfirmar => 'Publicar de nuevo';

  @override
  String republicadaDesde(String id) {
    return 'Republicada desde la solicitud #$id';
  }

  @override
  String republicadaEn(String id) {
    return 'Ya la volviste a publicar como la solicitud #$id.';
  }

  @override
  String get republicarErrorNoPermitido =>
      'Esta solicitud ya no se puede volver a publicar. Actualiza la pantalla para ver cómo está.';

  @override
  String get republicarErrorNoEncontrada =>
      'No encontramos esta solicitud. Puede haber cambiado.';

  @override
  String get republicarErrorCuentaNoAprobada =>
      'Tu cuenta todavía no está aprobada, así que no puedes publicar. Completa la verificación y vuelve a intentarlo.';

  @override
  String republicarErrorRegla(String motivo) {
    return 'No pudimos publicarla: $motivo. Corrígelo y vuelve a intentarlo; no se creará otra copia.';
  }

  @override
  String get editarBoton => 'Editar solicitud';

  @override
  String get editarTitulo => 'Editar solicitud';

  @override
  String get editarGuardar => 'Guardar cambios';

  @override
  String get editarGuardando => 'Guardando…';

  @override
  String get editarCultivo => 'Cultivo';

  @override
  String get editarProducto => 'Producto a aplicar';

  @override
  String get editarObservaciones => 'Observaciones para los operadores';

  @override
  String get editarPrecio => 'Precio por hectárea';

  @override
  String get editarJustificacion => '¿Por qué este precio?';

  @override
  String get editarHectareasInvalidas =>
      'Escribe las hectáreas a fumigar, mayores que cero.';

  @override
  String get editarPrecioInvalido =>
      'Escribe un precio por hectárea mayor que cero.';

  @override
  String get editarConfirmarTitulo => '¿Guardar los cambios?';

  @override
  String get editarConfirmarOfertas =>
      'Esta solicitud ya tiene ofertas. Si cambias la propiedad, las hectáreas, el tipo de aplicación, el cultivo, el número de aplicaciones o el tipo de insumo, las ofertas se anularán. Cualquier otro cambio las deja vigentes.';

  @override
  String get editarConfirmarFondo =>
      'Las ofertas recibidas se anularán y avisaremos a los operadores para que vuelvan a ofertar.';

  @override
  String get editarConfirmarMenor =>
      'Los operadores que ya ofertaron verán el cambio y sus ofertas siguen vigentes.';

  @override
  String get editarPropiedad => 'Propiedad';

  @override
  String get editarTipoAplicacion => 'Tipo de aplicación';

  @override
  String get editarAplicacionHerbicida => 'Herbicida';

  @override
  String get editarAplicacionInsecticida => 'Insecticida';

  @override
  String get editarAplicacionFungicida => 'Fungicida';

  @override
  String get editarAplicacionFertilizanteFoliar => 'Fertilizante foliar';

  @override
  String get editarAplicacionDesecante => 'Desecante';

  @override
  String get editarAplicacionOtro => 'Otro';

  @override
  String get editarAportaProducto => 'Quién pone el producto';

  @override
  String get editarAportaCliente => 'Lo pongo yo';

  @override
  String get editarAportaProveedor => 'Lo pone el operador';

  @override
  String get editarFechaLimiteElegir => 'Elegir fecha';

  @override
  String get editarNoEditable => 'Ya no se puede cambiar';

  @override
  String get editarOfertasAnuladas =>
      'Las ofertas recibidas se anularán y avisaremos a los operadores.';

  @override
  String get editarErrorNoPermitida =>
      'Esta solicitud ya no se puede editar. Actualiza la pantalla para ver cómo está.';

  @override
  String get editarErrorNoEncontrada =>
      'No encontramos esta solicitud o el terreno elegido. Puede haber cambiado.';

  @override
  String get editarErrorCuentaNoAprobada =>
      'Tu cuenta no puede gestionar solicitudes por ahora. Revisa el estado de la verificación.';

  @override
  String editarErrorRegla(String motivo) {
    return 'No pudimos guardar: $motivo. Corrígelo y vuelve a intentarlo.';
  }

  @override
  String get moderacionMenu => 'Más opciones del chat';

  @override
  String get moderacionReportarConversacion => 'Reportar conversación';

  @override
  String get moderacionBloquear => 'Bloquear';

  @override
  String get moderacionReportarMensaje => 'Reportar mensaje';

  @override
  String get moderacionReportarMensajeFoto => 'Reportar foto';

  @override
  String get moderacionYaReportasteMensaje => 'Ya reportaste este mensaje';

  @override
  String get moderacionMensajeOculto => 'Mensaje oculto por moderación.';

  @override
  String get moderacionTituloReportarMensaje => 'Reportar este mensaje';

  @override
  String get moderacionTituloReportarConversacion =>
      'Reportar esta conversación';

  @override
  String get moderacionIntroReporte =>
      'Elige qué pasó. No le diremos a la otra persona quién reportó.';

  @override
  String get moderacionMotivoAcoso => 'Acoso o insultos';

  @override
  String get moderacionMotivoAmenazas => 'Amenazas';

  @override
  String get moderacionMotivoContenidoSexualOViolento =>
      'Contenido sexual o violento';

  @override
  String get moderacionMotivoDatosDeTerceros => 'Datos de terceros sin permiso';

  @override
  String get moderacionMotivoEstafa =>
      'Estafa o solicitud de pago fuera de la app';

  @override
  String get moderacionMotivoSuplantacion => 'Se hace pasar por otra persona';

  @override
  String get moderacionMotivoOtro => 'Otro motivo';

  @override
  String get moderacionDetalleEtiqueta => 'Detalle (opcional)';

  @override
  String get moderacionDetalleAyuda => 'Cuéntanos qué pasó, si quieres.';

  @override
  String get moderacionConsentimiento =>
      'Soporte podrá leer los mensajes reportados';

  @override
  String get moderacionConsentimientoDetalle =>
      'Al reportar, aceptas que el equipo de soporte lea solo lo que reportas y los mensajes cercanos, para revisarlo.';

  @override
  String get moderacionEnviarReporte => 'Enviar reporte';

  @override
  String get moderacionReporteEnviado =>
      'Reporte enviado. Soporte lo revisará.';

  @override
  String get moderacionBloquearTitulo => '¿Bloquear a esta persona?';

  @override
  String get moderacionBloquearExplicacion =>
      'Se cierra este chat para los dos y dejan de verse sus solicitudes, ofertas y notificaciones. La otra parte no recibe ninguna notificación del bloqueo. Un trabajo en marcha sigue su curso.';

  @override
  String get moderacionBloquearConfirmar => 'Bloquear';

  @override
  String get moderacionBloqueado => 'Listo, bloqueaste a esta persona.';

  @override
  String get moderacionDesbloquear => 'Desbloquear';

  @override
  String get moderacionDesbloqueado => 'Desbloqueaste a esta persona.';

  @override
  String get moderacionChatCerrado => 'Este chat está cerrado.';

  @override
  String get moderacionErrorSinConexion =>
      'Sin conexión. Revisa tu señal y vuelve a intentarlo.';

  @override
  String get moderacionErrorChatCerrado =>
      'El chat ya está cerrado. Lo actualizamos.';

  @override
  String get moderacionErrorMensajeNoReportable =>
      'Este mensaje no se puede reportar.';

  @override
  String get moderacionErrorConsentimiento =>
      'Marca la casilla para que soporte pueda leer lo que reportas.';

  @override
  String get moderacionErrorMotivo => 'Elige un motivo de la lista.';

  @override
  String get moderacionErrorLimite =>
      'Hiciste muchos intentos seguidos. Espera un momento y vuelve a intentarlo.';

  @override
  String get moderacionErrorNoEncontrado =>
      'Ya no encontramos esto. Actualiza el chat.';

  @override
  String get moderacionErrorOtro =>
      'No pudimos completarlo. Vuelve a intentarlo en un momento.';

  @override
  String get bloqueadosTitulo => 'Usuarios bloqueados';

  @override
  String get bloqueadosDetalle => 'Personas que bloqueaste en el chat';

  @override
  String get bloqueadosVacioTitulo => 'No bloqueaste a nadie';

  @override
  String get bloqueadosVacioDetalle =>
      'Para bloquear a alguien, abre el chat de un trabajo, toca el menú ⋮ y elige «Bloquear». Aquí verás a esa persona y podrás desbloquearla cuando quieras.';

  @override
  String bloqueadosDesde(String fecha) {
    return 'Bloqueado el $fecha';
  }

  @override
  String bloqueadosDesbloquearSemantica(String nombre) {
    return 'Desbloquear a $nombre';
  }

  @override
  String get bloqueadosQueNoCargo => 'los usuarios bloqueados';

  @override
  String get versionesVigente => 'Vigente';

  @override
  String get versionesPendiente => 'Pendiente de verificación';

  @override
  String get versionesRechazado => 'Rechazado';

  @override
  String get versionesSinRevisar => 'En revisión';

  @override
  String get versionesVencido => 'Vencido';

  @override
  String get versionesVigenteSigue =>
      'Tu documento vigente sigue siendo válido hasta que la oficina verifique el nuevo.';

  @override
  String versionesTamano(String tamano) {
    return '$tamano MB';
  }

  @override
  String get versionesAnular => 'Anular';

  @override
  String get versionesPdf => 'Archivo PDF';

  @override
  String get versionesImagen => 'Imagen';

  @override
  String versionesMotivo(String motivo) {
    return 'Motivo: $motivo';
  }

  @override
  String get registroCelularNombreTitulo => '¿Cómo te llamas?';

  @override
  String get registroCelularNombreApoyo =>
      'Lo usamos para tu cuenta. Por ahora solo se guarda en este teléfono.';

  @override
  String get registroCelularNombreEtiqueta => 'Nombre';

  @override
  String get registroCelularApellidoEtiqueta => 'Apellido';

  @override
  String get registroCelularNombreVacio => 'Escribe tu nombre.';

  @override
  String get registroCelularApellidoVacio => 'Escribe tu apellido.';

  @override
  String registroCelularDemasiadoLargo(int maximo) {
    return 'Es muy largo. Usa $maximo caracteres o menos.';
  }

  @override
  String get accesoCorreoEtiqueta => 'Correo';

  @override
  String get accesoCorreoAyuda => 'Te llegará un correo con el código.';

  @override
  String get accesoCorreoVacio => 'Escribe tu correo.';

  @override
  String get accesoCorreoNoValido =>
      'Revisa el correo: debe tener la forma nombre@dominio.com.';

  @override
  String get registroCelularTitulo => '¿Cuál es tu correo?';

  @override
  String get registroCelularApoyo =>
      'Te enviaremos un código a tu correo. Tu celular queda como dato de contacto.';

  @override
  String get registroCelularEtiqueta => 'Tu número de celular';

  @override
  String get registroCelularContactoAyuda =>
      'Lo verá la otra parte solo cuando acuerden un trabajo.';

  @override
  String get registroContactoTitulo => '¿Cómo te contactamos?';

  @override
  String get registroDatosTitulo => 'Tus datos';

  @override
  String get registroContactoApoyo => 'Te enviaremos un código a tu correo.';

  @override
  String get registroContactoYaRegistrado =>
      'Este celular, correo o cédula ya tiene una cuenta en esta app. Ingresa con ella o usa otros datos.';

  @override
  String get editarDatosCelularEnUso =>
      'Este celular ya tiene una cuenta en esta app. Ingresa con ella o usa otro número.';

  @override
  String get registroCelularPrefijo => '+591';

  @override
  String get registroCelularAyuda =>
      'Escribe los 8 dígitos. Para otro país, empieza con + y el código del país.';

  @override
  String get registroCelularVacio => 'Escribe tu número de celular.';

  @override
  String get registroCelularNoValido =>
      'Revisa el número: escribe los 8 dígitos o empieza con + y el código del país.';

  @override
  String get registroOtroContactoAyuda =>
      'Es tu número de contacto. No necesitas verificarlo.';

  @override
  String get registroCelularEnviarCodigo => 'Enviar código';

  @override
  String codigoCelularApoyo(String telefono) {
    return 'Te enviamos un código de 6 dígitos a $telefono.';
  }

  @override
  String get codigoCelularCampoSemantica => 'Código de 6 dígitos';

  @override
  String codigoCasillaSemantica(int numero, int total) {
    return 'Dígito $numero de $total';
  }

  @override
  String get codigoCelularEnviarOtro => 'Enviar otro código';

  @override
  String codigoCelularReenvioEn(int segundos) {
    String _temp0 = intl.Intl.pluralLogic(
      segundos,
      locale: localeName,
      other: '$segundos segundos',
      one: '1 segundo',
    );
    return 'Podrás pedir otro código en $_temp0';
  }

  @override
  String get codigoCelularCambiarNumero => 'Cambiar correo';

  @override
  String get codigoCelularEnviando => 'Enviando código…';

  @override
  String get codigoCelularVerificando => 'Verificando tu código…';

  @override
  String codigoCelularDemasiadosMinutos(int minutos) {
    String _temp0 = intl.Intl.pluralLogic(
      minutos,
      locale: localeName,
      other: '$minutos minutos',
      one: '1 minuto',
    );
    return 'Demasiados intentos. Podrás volver a intentarlo en $_temp0.';
  }

  @override
  String codigoCelularDemasiadosSegundos(int segundos) {
    String _temp0 = intl.Intl.pluralLogic(
      segundos,
      locale: localeName,
      other: '$segundos segundos',
      one: '1 segundo',
    );
    return 'Demasiados intentos. Podrás volver a intentarlo en $_temp0.';
  }

  @override
  String get codigoCelularCanalNoDisponible =>
      'No pudimos enviar el código por ahora; no es un problema de tu cuenta.';

  @override
  String get codigoCelularVerificar => 'Verificar código';

  @override
  String get codigoCelularVencido => 'El código venció. Pide uno nuevo.';

  @override
  String codigoCelularVence(String tiempo) {
    return 'El código vence en $tiempo.';
  }

  @override
  String get registroCelularTokenInvalido =>
      'Tu verificación venció. Pide un código nuevo para crear tu cuenta.';

  @override
  String get entradaCelularTitulo => 'Ingresa con tu correo';

  @override
  String get entradaCelularApoyo =>
      'Te enviaremos un código a tu correo para confirmar que es tuyo.';

  @override
  String get entradaCelularCrearCuenta => '¿No tienes cuenta? Crear cuenta';

  @override
  String get entradaCelularTokenInvalido =>
      'Tu verificación venció. Pide un código nuevo para ingresar.';

  @override
  String get entradaCelularCuentaDeshabilitada =>
      'Esta cuenta está deshabilitada. Escribe a soporte para revisarla.';

  @override
  String get entradaCelularTelefonoEnConflicto =>
      'No se puede ingresar con este correo. Escribe a soporte para resolverlo.';

  @override
  String get entradaCelularCuentaAjena =>
      'Este correo no tiene una cuenta en esta app.';

  @override
  String registroRetomarTitulo(String nombre) {
    return '¿Deseas continuar con el registro de $nombre?';
  }

  @override
  String get registroRetomarApoyo =>
      'Guardamos tus datos en este teléfono para que no tengas que escribirlos otra vez.';

  @override
  String get registroRetomarContinuar => 'Continuar';

  @override
  String get registroRetomarEditar => 'Editar';

  @override
  String get registroRetomarNoSoyYo => 'No soy yo';

  @override
  String get recuperarCuentaTitulo => 'Recuperar tu cuenta';

  @override
  String get recuperarCuentaFilaDetalle =>
      'Tu correo para ingresar y tu celular de contacto';

  @override
  String get recuperarCuentaExplicacion =>
      'Entras con un código que llega a tu correo. Tu celular es el dato de contacto: para cambiarlo, comunícate con la oficina.';

  @override
  String get recuperarCuentaCelular => 'Celular';

  @override
  String get recuperarCuentaCorreo => 'Correo';

  @override
  String get recuperarCuentaVerificado => 'Verificado';

  @override
  String get recuperarCuentaSinVerificar => 'Sin verificar';

  @override
  String get recuperarCuentaSinAgregar => 'Sin agregar';

  @override
  String recuperarCuentaContactoEstado(String contacto, String estado) {
    return '$contacto · $estado';
  }

  @override
  String get recuperarCuentaCelularContacto => 'Dato de contacto';

  @override
  String get recuperarCuentaCorreoTitulo => 'Tu correo';

  @override
  String get recuperarCuentaCorreoDetalle =>
      'Escribe tu correo. Te enviamos un código para confirmar que es tuyo.';

  @override
  String get recuperarCuentaConfirmar => 'Confirmar';

  @override
  String get recuperarCuentaCorreoListo => 'Tu correo quedó verificado';

  @override
  String get recuperarCuentaVolverAlPerfil => 'Listo';

  @override
  String recuperarCuentaReintentar(String motivo) {
    return 'No pudimos cargar tus datos. $motivo';
  }

  @override
  String get cuentaFallaCorreoEnUso =>
      'Este correo ya tiene una cuenta en esta app. Ingresa con ella o usa otro correo.';

  @override
  String get cuentaFallaCorreoYaVerificado =>
      'Ese correo ya está verificado en tu cuenta.';

  @override
  String get versionActualizaTitulo => 'Actualiza AgroYa';

  @override
  String get versionActualizaTexto =>
      'Esta versión ya no funciona. Actualiza la app para seguir.';

  @override
  String get versionActualizaAccion => 'Actualizar';

  @override
  String get versionNuevaTitulo => 'Hay una versión nueva de AgroYa';

  @override
  String get versionNuevaAhoraNo => 'Ahora no';

  @override
  String get estadoCuentaTerminaRegistroDetalle =>
      'Completa lo que falta para que la oficina de AgroYa pueda aprobar tu cuenta.';

  @override
  String get estadoCuentaPastillaFaltaAlgo => 'Falta completar';

  @override
  String get estadoCuentaEnRevisionOficinaDetalle =>
      'Ya enviaste todo lo que se pide. La oficina de AgroYa está revisando tu cuenta y no tienes que hacer nada más. Te avisamos cuando termine.';

  @override
  String get estadoCuentaRechazadaDetalle =>
      'Corrige lo que te indicamos y vuelve a subir lo que haga falta.';

  @override
  String get estadoCuentaSuspendidaDetalle =>
      'Mientras dure la suspensión no puedes operar en AgroYa. Escríbenos si necesitas ayuda.';

  @override
  String get estadoCuentaAprobadaTitulo => 'Tu cuenta está aprobada';

  @override
  String get estadoCuentaAprobadaDetalle => 'Ya puedes usar todo en AgroYa.';

  @override
  String get estadoCuentaNadaFalta => 'No te falta nada';

  @override
  String get estadoCuentaNadaPorAhora => 'Nada por ahora';

  @override
  String get estadoCuentaNadaPorAhoraDetalle =>
      'La oficina está revisando tu cuenta. No tienes que hacer nada más.';

  @override
  String get estadoCuentaSinDocumentosPendientes =>
      'No tienes documentos por subir.';

  @override
  String get estadoCuentaEnviadoDetalle =>
      'Enviado. La oficina lo está revisando.';

  @override
  String get estadoCuentaDocumentoIdentidad => 'Documento de identidad';

  @override
  String get cuentaEnRevisionPublicar =>
      'Podrás publicar solicitudes cuando la oficina apruebe tu cuenta. Mientras tanto puedes ver tus propiedades y preparar lo que necesites.';

  @override
  String estadoCuentaRechazadoDetalle(String motivo) {
    return 'Rechazado: $motivo. Tócalo para enviarlo de nuevo.';
  }

  @override
  String get estadoCuentaRechazadoSinMotivo =>
      'Rechazado. Tócalo para enviarlo de nuevo.';

  @override
  String get estadoCuentaTusDrones => 'Tus drones';

  @override
  String get estadoCuentaDronSinFotos => 'Falta subir sus fotos';

  @override
  String get estadoCuentaDronSinFotosNoImpide =>
      'Falta subir sus fotos. No te impide trabajar';

  @override
  String get estadoCuentaDronRechazado => 'Rechazado. Tócalo para corregirlo';

  @override
  String estadoCuentaDronRechazadoMotivo(String motivo) {
    return 'Rechazado: $motivo. Tócalo para corregirlo';
  }

  @override
  String get estadoCuentaDronEnRevision =>
      'En revisión. Tu cuenta sigue aprobada: solo se revisa este dron';

  @override
  String get estadoCuentaNoAptoTitulo => 'Por qué todavía no puedes ofertar';

  @override
  String get estadoCuentaNoAptoDetalle =>
      'Todavía no puedes ofertar. Abajo te decimos por qué.';

  @override
  String get cuentaAvisoNoAptoTitulo => 'Todavía no puedes ofertar';

  @override
  String get cuentaNoAptoCuenta =>
      'Tu cuenta de operador todavía no está aprobada.';

  @override
  String get cuentaNoAptoDron =>
      'Todavía no tienes un dron aprobado para ofertar.';

  @override
  String get cuentaNoAptoDocumentos =>
      'La oficina todavía no aprobó todos tus documentos.';

  @override
  String get cuentaNoAptoSinDron => 'Falta registrar tu dron.';

  @override
  String get cuentaNoAptoSinEquipo =>
      'Tu dron todavía no está asignado a un operador. Escribe a soporte.';

  @override
  String get cuentaNoAptoVigencia =>
      'Tu equipo de operador y dron no está vigente. Escribe a soporte.';

  @override
  String get cuentaNoAptoOtro => 'Falta algo en tu cuenta. Escribe a soporte.';

  @override
  String get proveedorDronPrincipal => 'Principal';

  @override
  String get proveedorDronPrincipalSemantica => 'Dron principal';

  @override
  String get proveedorDronPrincipalExplicacion =>
      'Con tu dron principal ofertas y es el que ve el cliente. Cambiarlo no afecta tus ofertas enviadas ni tus trabajos en marcha.';

  @override
  String get proveedorDronUsarPrincipal => 'Usar como principal';

  @override
  String get proveedorDronCambiandoPrincipal => 'Cambiando…';

  @override
  String proveedorDronPrincipalCambiado(String dron) {
    return 'Ahora ofertas con $dron.';
  }

  @override
  String get proveedorDronSoloEsteEnRevision =>
      'Solo este dron está en revisión. Mientras tanto sigues ofertando con tu dron principal.';

  @override
  String get proveedorDronPrincipalNoAprobado =>
      'Este dron ya no está aprobado. Solo un dron aprobado puede ser el principal.';

  @override
  String get proveedorDronPrincipalEnOtroEquipo =>
      'Este dron lo usa otro operador de tu equipo. Elige otro.';

  @override
  String get proveedorDronPrincipalCuentaNoDisponible =>
      'Tu cuenta no puede cambiar de dron principal en este momento. Revisa el estado de tu cuenta.';

  @override
  String get proveedorDronPrincipalNoEncontrado =>
      'No encontramos este dron entre los tuyos.';

  @override
  String get proveedorDronPrincipalSoloTitular =>
      'Solo el titular de la cuenta puede elegir el dron principal.';

  @override
  String get proveedorDronPrincipalSinRed =>
      'Sin conexión. No pudimos confirmar el cambio. Vuelve a intentarlo cuando tengas señal.';

  @override
  String get proveedorDronPrincipalError =>
      'No pudimos cambiar tu dron principal. Vuelve a intentarlo.';

  @override
  String get estadoCuentaVer => 'Estado de tu cuenta';

  @override
  String get estadoCuentaVerDetalle => 'Tu aprobación y lo que falta';
}
