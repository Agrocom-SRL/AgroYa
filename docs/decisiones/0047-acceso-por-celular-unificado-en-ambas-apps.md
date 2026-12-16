# ADR 0047 — Acceso por celular unificado en las dos apps

**Estado:** Aceptada; el canal del código y el autocompletado de WhatsApp los reemplaza el ADR 0048 · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-16 · **Decide:** el dueño · **Precisa:** ADR 0045 (registro sin contraseña con el celular verificado por WhatsApp) y ADR 0021 (sin selector de rol).

## Contexto

Las apps `cliente` y `operador` llegaron al acceso por celular por caminos distintos. El operador abría con una portada («Ingresar» y «Soy operador y quiero registrarme»); el cliente arrancaba directo en «Ingresa con tu celular». El registro del operador pedía el celular antes que el nombre, y cada app tenía su propio paso del celular. Al dueño le llegaron dos experiencias para un mismo trámite, y cada arreglo había que hacerlo dos veces.

Además, en el cliente el teclado se cerraba apenas se tocaba el campo del celular.

## Decisión

1. **Una sola implementación, parametrizada por flavor.** Cliente y operador solo difieren en el contenido. Las pantallas y los pasos del acceso viven una vez en `lib/nucleo/auth/` y cada app pasa solo lo suyo:
   - **Portada:** `PortadaAccesoPantalla` recibe un `ContenidoPortadaAcceso`, que trae el rol (distintivo y lista de capacidades), la foto vertical y la apaisada, el lema y el texto del alta. Cada app declara su contenido (`contenidoPortadaOperador`, `contenidoPortadaCliente`) y la cablea en su puerta de acceso.
   - **Nombre y apellido:** `PasoNombreVista`, con `PrerregistroStore` para guardarlos en el teléfono hasta que el servidor crea la cuenta.
   - **Celular y código:** una sola vista y un solo flujo de estado del núcleo: `PasoCelularVista` (el número), `CodigoCelularVista` (el código de WhatsApp, con el autocompletado de `AutocompletadoCodigo` en Android, el reenvío, el vencimiento y los errores que da el servidor) y `CodigoCelularCubit`. La red es la interfaz mínima `VerificacionCodigoRepositorio` del dominio del núcleo («iniciar» y «confirmar → token»), con `VerificacionCodigoRed` (`/api/verificacion-celular/iniciar` y `/confirmar`) y `VerificacionCodigoDemo`; cada app la provee en su raíz con su `app` (`cliente` o `proveedor`). Lo que se hace con el token es de cada app: el cliente lo orquesta en `RegistroCelularCubit` (entrada, registro con las casillas legales, retomar el registro y «Ya tienes una cuenta»); el operador, en `VerificacionCelularPaso` (`lib/operador/acceso/`), que arma esas mismas vistas en su página y entrega el token a la entrada (`/api/sesion/por-celular`) o al registro (`/api/proveedores/registro-por-celular`). La verificación «a la inversa» que usaba el operador para registrarse (`/api/registro/telefono`, fuera del contrato) se retiró.
   - **Marco de la página:** `PaginaAcceso`, con la marca compacta y la acción fija abajo.
   Los colores salen del tema de cada flavor (`TemaCampo`, `PaletaCampo`); las pantallas compartidas no declaran colores ni medidas propias. Lo que use una sola app vive en su carpeta, y `test/arquitectura/` vigila que `nucleo/` contenga solo lo que usan las dos.
2. **Flujo de registro, igual en las dos apps:** portada → «Registrarse» → nombre y apellido (guardados con `PrerregistroStore`) → celular → código de WhatsApp → completar el registro con los datos ya prellenados. Si quedó un registro a medias, el cliente pregunta antes si se continúa (`RetomarRegistroPantalla`).
3. **Flujo de ingreso, igual en las dos apps:** portada → «Ingresar» → celular → código. Si el número no tiene cuenta, sigue el registro con el mismo celular ya verificado. Con la sesión vencida, la app va directo a la entrada con el aviso, sin pasar por la portada. En las dos apps la flecha «atrás» de la entrada por celular vuelve a la portada, y debajo de «Enviar código» está «¿No tienes cuenta? Crear cuenta».
4. **La estructura del árbol no cambia con el teclado.** Las páginas de acceso pliegan la cabecera con el teclado abierto, pero la cabecera y el cuerpo ocupan siempre la misma posición en el árbol: se pliega el contenido de la cabecera, no se quita el contenedor.

## Causa raíz del foco

`PaginaAcceso` armaba un árbol distinto según `MediaQuery.viewInsets.bottom`: sin teclado, la marca y el cuerpo iban en una `Column`; con el teclado abierto, el cuerpo quedaba solo. Al abrirse el teclado, el cuerpo cambiaba de lugar en el árbol, Flutter lo creaba de nuevo, el `TextField` enfocado perdía su `FocusNode` y el teclado se cerraba al instante. La corrección mantiene un solo `ArmazonCabeceraPlanaCampo` con la cabecera y el cuerpo en posiciones fijas y solo cambia el contenido de la cabecera. Lo prueba `test/cliente/acceso/entrada_celular_pantalla_test.dart`: el campo sigue enfocado después de abrir el teclado.

## Diseño de los pasos por celular

- **Cabecera con foto y tarjeta.** Los pasos de nombre, celular y código usan `PaginaAcceso` con `foto` (la de cada flavor): la foto lleva un degradado del verde de la cabecera del tema (≥ 85 % de opacidad bajo la marca) para que el texto se lea, y la marca va sobre ella en su variante para fondo oscuro. El paso va en `TarjetaPasoAcceso` (superficie, borde y sombra sutil del tema), montada `solapeTarjetaPasoAcceso` sobre el borde inferior de la foto. Con el teclado abierto o el texto al 200 % solo se anima el alto de la cabecera y queda la flecha; el árbol no cambia (punto 4).
- **Celular.** El `+591` va en un chip fijo antes del número, que se agrupa como `7xx xx xxx` al escribir (`FormatoCelularBolivia`); con `+` se escribe libre un número de otro país. Lo que se envía pasa por `normalizarCelularRegistro`, sin espacios. «Enviar código» se habilita solo con un número válido; confirmar desde el teclado con un número incompleto explica qué falta.
- **Nombre y apellido.** Capitalización por palabra, «siguiente» del teclado pasa al apellido y «Continuar» se habilita solo con los dos campos escritos.
- **Toques durante el desplazamiento.** Al enfocar un campo, la tarjeta se desplaza para mostrarlo con una animación corta, y mientras dura el desplazable no recibe toques. Las pruebas esperan a que termine antes de tocar un botón, como haría una persona.

## Consecuencias

- Un cambio en el acceso se hace una vez y vale para las dos apps; los goldens de las dos apps lo muestran.
- La portada del cliente pasa a ser la primera pantalla sin sesión, después de la presentación inicial.
- Las variantes duplicadas se borraron: `VerificacionCelularRegistro` (el paso propio del operador) y la verificación por WhatsApp del registro en `CuentaSeguridadRepositorio`.
- Pendiente: la verificación del teléfono de una cuenta existente (`VerificarCelularCuentaPantalla`, `VerificacionWhatsappCubit`) sigue con la verificación «a la inversa» contra `/api/cuenta/telefono/verificacion/whatsapp`, que no está en el contrato; debe pasar a `POST /api/cuenta/telefono/verificacion` y `/confirmar` en otro cambio.
