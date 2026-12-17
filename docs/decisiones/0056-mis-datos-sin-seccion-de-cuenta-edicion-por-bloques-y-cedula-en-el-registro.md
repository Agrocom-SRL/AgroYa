# ADR 0056 — Mis datos sin sección de cuenta, edición por bloques y cédula en el registro

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · **Enmienda:** ADR 0025 (dónde está «Eliminar cuenta») y ADR 0051 (datos personales con una sola edición) · **Referencia:** ADR 0093 de `agroya-web` (edición libre hasta la aprobación, `documento_identidad` obligatorio en el registro).

## Contexto

El dueño revisó «Mis datos» en la app `operador`. Sobraban los subtextos y candados bajo cada dato, toda la sección «Cuenta» (usuario, estado, lo que falta, fechas), el rol y la empresa de un operador independiente, y el documento fiscal que nunca se le pide. «Editar perfil» abría «Datos personales», que decía «Ya usaste tu única edición» aunque la persona nunca había editado nada (error de la API, corregido en el ADR 0093). El botón «Ir a Recuperar tu cuenta» no tenía sentido con la sesión abierta. Y el registro nunca pedía la cédula de identidad, que después aparecía vacía.

## Decisión

1. **«Mis datos» es una sola página compartida (`lib/nucleo/cuenta/mis_datos/`)** para las dos apps. Cada fila lleva un ícono del sistema, una etiqueta y el valor, sin notas ni candados: «Nombre completo», «Cédula de identidad», «Celular» y «Correo electrónico». No hay sección «Cuenta»: el estado se ve en el perfil.
2. **Bloque propio de cada flavor, sin rol.** El cliente muestra su tipo y, si es empresa, la empresa y el documento fiscal. El operador muestra «Tipo de proveedor»; solo un proveedor `tercero` (empresa con operadores) muestra además «Empresa» y «Documento fiscal».
3. **Edición por bloques.** «Editar perfil» recorre dos pantallas, como el paso «¿Cómo te llamas?» del registro: «Tu nombre» (nombres y apellidos) y «Cédula y celular». Cada fila de «Mis datos» abre su bloque. Mientras la cuenta no está aprobada, todo se guarda directo y sin límite (`PUT /api/cuenta/datos`, un bloque por vez). Aprobada, el cambio de nombre o cédula se envía con un motivo como solicitud a la oficina (`POST /api/cuenta/datos/solicitudes`) y la misma pantalla dice que quedó pendiente; el celular se cambia siempre directo. Sin persona enlazada (`datos_incompletos`), nombre y cédula viajan juntos en el segundo bloque. Desaparece la página «Datos personales».
4. **El correo no se edita en los bloques.** La fila «Correo electrónico» abre su cambio con código («Recuperar tu cuenta»), que ya no tiene fila propia en el perfil.
5. **«Eliminar cuenta» al pie de «Mis datos»**, con estilo destructivo y el mismo flujo del ADR 0025, a un toque de la fila «Mis datos» del perfil. El grupo «Privacidad y datos» del perfil queda con los usuarios bloqueados. Sigue siendo fácil de encontrar, como piden las tiendas.
6. **Cédula en el registro.** El paso del registro que pide el celular de contacto pide también la «Cédula de identidad» (4 a 20 caracteres, con complemento y extensión opcionales, `1234567-1A LP`), con un solo campo compartido (`CampoCedulaRegistro`). Viaja como `documento_identidad: {tipo: ci, numero}` en `POST /api/clientes/registro-por-celular` y `POST /api/proveedores/registro-por-celular`.

## Consecuencias

- La lectura antigua de «Mis datos» (sesión más ficha, para servidores sin `GET /api/cuenta/mis-datos`) se retira.
- La app no decide si la cuenta está aprobada: lee `puede_editar`, `datos_incompletos` y `solicitud` del servidor.
- Un `422` del registro sobre `documento_identidad` hoy se muestra como error genérico; la validación local de largo evita la mayoría.
