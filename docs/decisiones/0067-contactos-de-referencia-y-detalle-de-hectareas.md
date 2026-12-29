# ADR 0067 — Contactos de referencia en las dos apps y detalle de las hectáreas

**Estado:** Aceptada, revisable · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-29 · **Decide:** el dueño · **Contraparte:** ADR 0109 de `agroya-web`

## Contexto

Es gente de campo. Muchos tienen dos números (uno con WhatsApp cuyo chip se perdió y otro solo para llamadas) o un ayudante que contesta. Los contactos anteriores existían solo para el cliente empresa, con cargo y principal, y la publicación pedía elegir uno.

## Decisión

1. **Una pantalla en `nucleo/contactos`** (ADR 0060), en el Perfil de las dos apps, «Mi cuenta». Solo nombre y celular; el máximo lo da el servidor. Publicar ya no pide elegir contacto.
2. **La otra parte los ve tras adjudicar**, bajo el contacto principal, en «Otros números». Ausente o vacío no se muestra.
3. **Una hoja por número** (`HojaNumero`): copiar, llamar o escribir por WhatsApp (`wa.me`). La persona decide; la app no afirma que el número tenga WhatsApp. Si no se abre, lo dice y el número queda para copiar. Usa `url_launcher`, sin consultas nuevas en Android ni iOS.
4. **Detalle de las hectáreas.** Campo opcional de hasta 500 caracteres al publicar y editar la solicitud; el operador lo lee antes de ofertar y en su trabajo.
5. Los números no se guardan en el teléfono ni se escriben en logs.
