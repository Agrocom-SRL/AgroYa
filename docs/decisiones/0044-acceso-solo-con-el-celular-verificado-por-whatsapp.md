# ADR 0044 — Acceso solo con el celular verificado por WhatsApp

**Estado:** Reemplazada por el ADR 0045 y, en lo que toca a WhatsApp, por el ADR 0048, que absorbe la entrada por celular (etapa 2), el retiro de usuario y contraseña (etapa 3), la edición única del perfil y los pendientes, con el código enviado por el servidor en lugar de la verificación «a la inversa»; lo que sigue describe la propuesta original · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-10 · **Decide:** el dueño · **Contraparte:** ADR 0081 de `agroya-web` (`docs/decisiones/0081-acceso-solo-con-el-celular-verificado-por-whatsapp.md`) · **Amplía:** ADR 0039 (verificación del celular por WhatsApp al registrarse) · **Cambia:** ADR 0024 (registro y acceso) en lo que toca a usuario, contraseña y recuperación.

## Contexto

Hoy las dos apps entran con «Usuario o celular» y contraseña, recuperan el acceso con un código al correo de respaldo y, desde el ADR 0039, verifican el celular por WhatsApp «a la inversa» antes de crear la cuenta. La verificación inversa ya prueba que quien usa la app tiene en la mano el celular de la cuenta. El dueño decidió que sea el único método de acceso de las apps de cliente y de operador: sin usuario ni contraseña. Las reglas las define el ADR 0081 de `agroya-web`; este ADR fija qué cambia en la app.

## Decisión (propuesta)

1. **Pantalla única de entrada por celular.** En los dos flavors, la portada lleva a «¿Cuál es tu celular?» y de ahí a «Verifica tu número», reusando el flujo del ADR 0039 (`verificacion_whatsapp_vista.dart` y `VerificacionWhatsappCubit`: código de 6 dígitos, «Enviar por WhatsApp», sondeo, vencimiento). Con la verificación hecha, **el servidor responde y la app solo sigue la respuesta**:
   1. **La cuenta existe:** entra (guarda el token de dispositivo como hoy) y va al inicio.
   2. **El número no tiene cuenta en esta app:** ofrece «Crear mi cuenta» y sigue el registro con el `token_de_verificacion`, sin volver a pedir el celular.
   3. **La cuenta existe con el registro incompleto** (sin documentos): entra y la app la lleva a completar lo que indica `falta` de la sesión, en lugar de registrarla de nuevo.
2. **Pantallas que desaparecen** (en la etapa 4, cuando el dueño lo indique): el login con usuario y contraseña (`lib/cliente/acceso/presentation/login_cliente_pantalla.dart` y el ingreso de `lib/operador/acceso/presentation/acceso_pantallas.dart`), «Olvidé mi contraseña» y la recuperación del acceso (`recuperar_acceso_pantalla.dart`), el cambio de contraseña (`cambiar_contrasena_pantalla.dart`) y la comprobación del correo como paso del registro. Mientras el interruptor del servidor esté apagado, la app publicada sigue entrando como hoy.
3. **Pantalla «Cambiar de número».** Para quien perdió el chip: desde la entrada, «Ya no tengo ese número». La persona identifica su cuenta, recibe un código en su **correo verificado**, lo ingresa en la app y eso habilita verificar por WhatsApp el **número nuevo** con el mismo flujo del ADR 0039. La app no decide si el cambio procede: muestra lo que responde el servidor y, si la cuenta no tiene correo verificado, el camino que el servidor indique (p. ej. un ticket).
4. **Edición única del perfil.** Tras el registro, Mi cuenta permite editar los datos **una sola vez**, esté la cuenta aprobada o no; la app avisa antes de guardar que es la única edición. Usada, el perfil se muestra en estado **«Edición bloqueada»** con la acción «Solicitar habilitación», que abre un ticket de soporte; cuando el administrador la habilita desde el panel, la edición vuelve a estar disponible una vez. El estado lo entrega el servidor; la app no lleva la cuenta de ediciones.
5. **El servidor decide.** El resultado de la entrada, lo que falta del registro, si el cambio de número está habilitado y si el perfil se puede editar vienen de la API. La app no replica reglas de estado.

## Pendiente de decidir

Las preguntas abiertas y sus recomendaciones están en el ADR 0081 de `agroya-web` («Pendiente de decidir»). Las que cambian pantallas de la app:

- **Correo en el registro:** pasa de comprobación para entrar a respaldo de recuperación. (Recomendado: obligatorio y verificado con código en el registro, aunque no se use para entrar; alternativa: opcional y recuperación por ticket con el documento de identidad.)
- **Reciclaje de números por las operadoras** (Entel, Tigo, Viva). (Recomendado: pedir también el código del correo si la cuenta lleva mucho tiempo sin uso o entra desde un dispositivo nuevo; el servidor lo indica y la app muestra el paso.)
- **WhatsApp no disponible.** (Recomendado: respaldo con código al correo verificado; SMS como alternativa de pago. La app muestra la opción solo si el servidor la ofrece.)
- **Revisión de Apple y Google.** (Recomendado: un número de revisión con código fijo, configurado en el panel; la app no tiene nada especial para él.)
- **Operadores creados por la oficina.** (Recomendado: entran con su celular como cualquier cuenta.)
- **Duración de la sesión.** (Recomendado: token de larga vida con renovación; al caducar o en un dispositivo nuevo, la app vuelve a la entrada por celular. La biometría (ADR 0026) deja de caer a la contraseña y cae a la entrada por celular.)

## Plan por etapas

Sigue el del ADR 0081 de `agroya-web`: 0) diseño; 1) entrada única por celular detrás del interruptor del servidor; 2) cambio de número con el correo; 3) edición única del perfil y «Solicitar habilitación»; 4) retiro de las pantallas de usuario, contraseña y recuperación, solo cuando el dueño lo indique. Cada etapa de la app entra a `develop` después de la etapa de la API de la que depende. El APK y el entorno local con el que prueba el dueño no se actualizan hasta que él lo autorice; el flujo nuevo se prueba en un stack aparte.

## Consecuencias

- La app tendrá una sola puerta de entrada en los dos flavors; desaparece el «Usuario o celular» del ADR 0039, punto 5.
- `docs/vision.md` y `CLAUDE.md` (acceso, recuperación y operadores de empresa) se actualizan cuando el cambio pase de propuesta a aceptado.
- La demo (`CuentaSeguridadDemo`) deberá simular los tres resultados de la entrada y el cambio de número.
