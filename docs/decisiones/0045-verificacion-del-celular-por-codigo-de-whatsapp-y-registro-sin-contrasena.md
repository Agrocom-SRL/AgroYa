# ADR 0045 — Verificación del celular por código de WhatsApp y registro sin contraseña

**Estado:** Reemplazada por el ADR 0048 en lo que toca a WhatsApp (el código ya no llega por WhatsApp ni hay autocompletado ni plantilla de Meta); sigue vigente el registro sin contraseña con el celular verificado; lo que sigue describe la decisión original · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-14 · **Decide:** el dueño · **Contraparte:** ADR 0082 de `agroya-web` (`docs/decisiones/0082-verificacion-del-celular-por-codigo-de-whatsapp-y-registro-sin-contrasena.md`; el contrato llega en `docs/api/openapi.yaml`) · **Reemplaza:** ADR 0039 (verificación «a la inversa») y ADR 0044 (acceso solo con el celular, propuesta) · **Cambia:** ADR 0024, 0025, 0026 y 0027 en lo que toca a usuario, contraseña y recuperación.

## Contexto

Desde el ADR 0039 la persona verificaba su celular enviando un código por WhatsApp al número de la empresa, y la app sondeaba hasta que el servidor lo recibía. Funciona, pero obliga a salir a WhatsApp, escribir a un número desconocido y volver; además el ADR 0044 proponía quitar el usuario y la contraseña sobre esa base. El 2026-12-14 el dueño decidió volver al método habitual: **el servidor envía el código a la persona por WhatsApp** con una **plantilla de autenticación** de la WhatsApp Cloud API (Meta), cuyo costo por mensaje ya está aprobado. Con eso cambia también el registro: deja de pedir usuario y contraseña, y el celular identifica la cuenta. Las reglas las define el ADR 0082 de `agroya-web`; este ADR fija qué hace la app.

## Decisión

### 1. Registro nuevo, igual en las dos apps

1. **«¿Cómo te llamas?»** Nombre y apellido. La app los guarda **solo en las preferencias del teléfono** (`shared_preferences`) para no volver a pedirlos si la persona sale y vuelve; todavía no viajan al servidor.
2. **«¿Cuál es tu celular?»** (8 dígitos; se antepone `+591`, o se respeta un número con `+`; la regla final es del servidor). Al continuar, la app pide al servidor que envíe el código y pasa a «Escribe el código».
3. **«Escribe el código».** La app recupera el código como se describe en el punto 2 y lo envía junto con el nombre, el apellido y el tipo de cuenta, que fija la app (`cliente` u `operador`, según el flavor). **Recién con el código verificado el servidor crea la cuenta** con el nombre, el apellido y el teléfono verificado, y entrega la sesión; la app guarda el token en almacenamiento seguro como hoy y borra de las preferencias el nombre y el apellido. Antes de la verificación no existe cuenta: en el teléfono solo están esos datos previos.
4. **Completar la información.** Con la sesión abierta, la app lleva a completar lo que indica `falta`: **documento de identidad (CI) y correo**; en el cliente, además, **los datos de la empresa si corresponde**. En el operador siguen igual la selfie, el documento, el dron y los documentos de aprobación. Los términos y la privacidad vigentes se aceptan en el registro (ADR 0042) y la mayoría de edad se declara con la casilla (ADR 0040).

- **Sin usuario ni contraseña.** El registro no los pide en ninguna de las dos apps.
- **Un número por plataforma.** El mismo número puede tener una cuenta de cliente y una de operador, pero no dos de cliente ni dos de operador. Si el número ya tiene cuenta en esta app, el servidor lo dice y la app muestra «Ya tienes una cuenta» y lleva a iniciar sesión (en la etapa 2, entra directo).

### 2. Recuperar el código en la app

- **Android: autocompletado de Meta** (*zero-tap* y *one-tap*). La plantilla de autenticación declara el paquete de cada app (`com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador`) y el hash de su firma. Antes de pedir el envío, la app hace el *handshake* con WhatsApp; cuando llega el mensaje, WhatsApp entrega el código a la app, que lo coloca en el campo y lo envía sola al servidor, sin que la persona escriba. Con *one-tap*, la persona toca «Autocompletar» en WhatsApp y vuelve a la app con el código puesto.
- **iOS: «Copiar código».** La plantilla trae ese botón; la persona lo toca en WhatsApp y vuelve. La app ofrece pegarlo (y el teclado sugiere el código con `oneTimeCode`), y lo envía al completar los 6 dígitos.
- **Respaldo manual, siempre.** En las dos plataformas el campo de 6 dígitos queda visible para escribirlo a mano. El autocompletado es una comodidad, nunca el único camino.
- **Paquetes.** Cómo se hace el *handshake* en Android (código nativo propio o un paquete de Flutter que implemente el autocompletado de WhatsApp) es una opción a evaluar en el PR que lo implemente, no una decisión de este ADR. Toda dependencia nueva lleva su motivo escrito en el PR (política de seguridad de `CLAUDE.md`), y el hash de firma debe corresponder a la clave con la que Play firma cada app (ADR 0034).

### 3. Estados de «Escribe el código»

- **Carga:** al pedir el envío y al verificar; el botón principal muestra su estado de envío.
- **Código incorrecto:** el error va bajo el campo, se conserva lo escrito y se puede corregir.
- **Código vencido:** el vencimiento lo entrega el servidor; la app muestra la cuenta regresiva y, al vencer, ofrece «Enviar otro código».
- **Reenvío:** «Enviar otro código» se habilita cuando lo indica el servidor (la app muestra la espera que llega en la respuesta, no la calcula).
- **Demasiados intentos (`429`):** la app espera lo que diga `Retry-After`, lo explica con texto claro y deshabilita el envío mientras tanto.
- **WhatsApp no disponible (`503 canal_no_disponible`):** «WhatsApp no está disponible por ahora; no es un problema de tu cuenta», con «Reintentar» y, si el servidor ofrece otro canal, esa opción.
- **Sin red:** el estado «sin conexión» con «Reintentar»; no se encola nada y lo escrito se conserva.
- **Cambiar el número:** siempre visible; vuelve al paso 2 sin perder el nombre.

### 4. El servidor decide

Formato del número, envío, vencimiento, espera del reenvío, intentos, si el número ya tiene cuenta de este tipo, creación de la cuenta y lo que `falta` vienen de la API. La app no replica reglas: muestra lo que entrega el servidor y envía la respuesta. Solo llama «verificado» al teléfono que el servidor marca `telefono_verificado`.

### 5. Privacidad

- El código nunca se guarda en el dispositivo ni en `shared_preferences`, ni se escribe en logs, reportes de error ni capturas: vive solo en el estado de la pantalla hasta enviarse (la misma regla que los códigos por correo).
- El nombre y el apellido previos viven en las preferencias solo hasta que se crea la cuenta; se descartan al crearla, al cerrar sesión y al eliminar la cuenta.
- La app no lee los mensajes de WhatsApp ni pide permisos de SMS: el código llega por el mecanismo de autocompletado de WhatsApp o por el portapapeles a pedido de la persona.

### 6. Edición única del perfil (se conserva del ADR 0044)

Tras el registro, Mi cuenta permite editar los datos **una sola vez**, esté la cuenta aprobada o no; la app avisa antes de guardar que es la única edición. Usada, el perfil se muestra en **«Edición bloqueada»** con «Solicitar habilitación», que abre un ticket de soporte; cuando el administrador la habilita desde el panel, la edición vuelve a estar disponible una vez. El estado lo entrega el servidor; la app no lleva la cuenta de ediciones.

## Etapas

1. **Etapa 1 (lo primero).** Habilitar Meta y WhatsApp a nombre de la empresa: cuenta de Meta y WhatsApp Business definitiva, plantilla de autenticación aprobada con el autocompletado de Android (paquetes y hashes de firma de las dos apps) y método de pago. Con eso, el registro nuevo sin usuario ni contraseña en las dos apps. Mientras tanto, **las cuentas existentes siguen entrando con usuario y contraseña**, y siguen vigentes la recuperación del acceso y el cambio de contraseña.
2. **Etapa 2.** Entrada solo con celular y código: la persona escribe su celular, recibe el código por WhatsApp y el servidor responde: **la cuenta existe** → entra con todos sus datos; **el número no tiene cuenta en esta app** → sigue el registro sin volver a pedir el celular; **el registro está incompleto** → entra y completa lo que indique `falta`.
3. **Etapa 3, cuando el dueño lo indique.** Se retiran de las apps el usuario y la contraseña: el ingreso con usuario (`lib/cliente/acceso/presentation/login_cliente_pantalla.dart` y el ingreso de `lib/operador/acceso/presentation/acceso_pantallas.dart`), «Olvidé mi contraseña» y la recuperación del acceso (`recuperar_acceso_pantalla.dart`), el cambio de contraseña (`cambiar_contrasena_pantalla.dart`) y la biometría que caía a la contraseña (ADR 0026), que pasa a caer a la entrada por celular. No habrá «Olvidé mi contraseña», restablecimiento ni ingreso con usuario.

Cada etapa de la app entra a `develop` después de la etapa de la API de la que depende. El APK y el entorno local con el que prueba el dueño no se actualizan hasta que él lo autorice.

## Pendiente de decidir

Las recomendaciones están en el ADR 0082 de `agroya-web`. Las que cambian pantallas de la app:

- **Cambio de número si se perdió el chip.** (Recomendado: «Ya no tengo ese número» desde la entrada; un código al **correo verificado** habilita verificar por WhatsApp el número nuevo. Sin correo verificado, el camino que indique el servidor, p. ej. un ticket.)
- **Reciclaje de números por las operadoras** (Entel, Tigo, Viva). (Recomendado: pedir también el código del correo si la cuenta lleva mucho tiempo sin uso o entra desde un dispositivo nuevo; el servidor lo indica y la app muestra el paso.)
- **WhatsApp no disponible.** (Recomendado: respaldo con código al correo verificado; SMS como alternativa de pago. La app muestra la opción solo si el servidor la ofrece.)
- **Cuenta de revisión de Apple y Google.** (Recomendado: un número de revisión con código fijo, configurado en el panel; la app no tiene nada especial para él.)
- **Operadores creados por la oficina.** (Recomendado: entran con su celular como cualquier cuenta.)
- **Duración de la sesión.** (Recomendado: token de larga vida con renovación; al caducar o en un dispositivo nuevo, la app vuelve a la entrada por celular.)

## Alternativas descartadas

- **Verificación «a la inversa» (ADR 0039).** Gratis para la empresa, pero obliga a la persona a escribir a un número desconocido y volver, y no permite autocompletar. El dueño aprobó el costo de las plantillas de autenticación.
- **Código por SMS.** Más caro y menos usado que WhatsApp en Bolivia; queda solo como posible respaldo si el servidor lo ofrece.
- **Leer el SMS o las notificaciones para autocompletar.** Pide permisos sensibles; el autocompletado de WhatsApp no los necesita.
- **Crear la cuenta antes de verificar el celular.** Deja cuentas con teléfonos ajenos.

## Consecuencias

- Se reemplazan `VerificacionWhatsappCubit` (sondeo) y `lib/nucleo/auth/cuenta/presentation/verificacion_whatsapp_vista.dart` («Enviar por WhatsApp», `enlace_whatsapp`, `numero_empresa`) por la pantalla «Escribe el código» con autocompletado y respaldo manual. Desaparecen el sondeo y el botón que abría WhatsApp hacia el número de la empresa.
- Los formularios de registro de las dos apps (`RegistroClientePantalla` y el del operador) dejan de pedir usuario y contraseña, y el celular pasa a pedirse antes de crear la cuenta; el documento, el correo y la empresa se completan con la sesión abierta.
- Las pantallas de usuario y contraseña se retiran en la etapa 3; hasta entonces conviven con el registro nuevo.
- La demo (`CuentaSeguridadDemo`) simula el envío, el código correcto e incorrecto, el vencimiento y el `429`, sin red.
- Las pantallas nuevas tienen sus goldens en claro y oscuro y se miran en el emulador de Android (con el autocompletado real) y en el simulador de iOS antes de abrir su PR.

## Nota del 2026-12-15: el dueño adelanta la etapa 3 en la beta

Como la app está en beta y los datos del servidor se pueden rehacer con los seeders, el dueño adelanta la etapa 3: **el cliente entra solo con el celular**. Al abrir la app se pide primero el celular y el código de WhatsApp; con el token se llama a `POST /api/sesion/por-celular` (etapa 2). Si el número tiene cuenta, entra; si no la tiene (`404 sin_cuenta`), se piden nombre y apellido y se crea la cuenta con el mismo token, sin volver a pedir el celular. «Crear cuenta» abre el registro que empieza por el nombre.

Se retiran del cliente `LoginClientePantalla`, `LoginClienteCubit`, `RegistroClientePantalla`, `RegistroClienteCubit` y `FormularioAccesoEstado`. Los métodos `iniciarSesion` y `registrar` del repositorio del cliente, sin pantalla que los use ni endpoint que los atienda, también se retiraron, junto con `ReglasAcceso`, `AccesoExcepcion` y `DatosRegistroCliente`. El operador conserva el ingreso con contraseña hasta su propio paso.

## Nota 2026-12-15: registro a medias guardado en el teléfono (app cliente)

Decisión del dueño, solo en la app cliente:

- Al empezar «Crear cuenta», el nombre y el apellido se guardan en el teléfono (`PrerregistroStore`, `shared_preferences`); al confirmar el celular, también el celular. Nunca el código ni el token.
- Si la persona cerró la app sin terminar el registro, al abrirla se muestra «¿Deseas continuar con el registro de {Nombre Apellido}?» (`RetomarRegistroPantalla`) en lugar de la entrada, con tres opciones: «Continuar» (verificación del celular guardado, que se puede corregir antes de pedir el código), «Editar» (nombre y apellido con lo guardado y luego el flujo normal) y «No soy yo» (borra lo guardado y muestra la entrada por celular).
- Si alguien con un registro a medias ingresa por la entrada y el servidor responde `EntradaConCelularSinCuenta`, el paso del nombre aparece con lo guardado para confirmarlo o editarlo, y la cuenta se crea con el mismo token.
- Lo guardado se borra al crear la cuenta, al ingresar a una cuenta existente, con «No soy yo», al cerrar sesión y al eliminar la cuenta.
- El servidor sigue decidiendo: la app no valida el número ni replica reglas.
