# ADR 0063 — Estado de cuenta que dice qué falta y fotos del dron como aviso

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-28 · **Decide:** el dueño · **Enmienda:** ADR 0054 (punto 3), ADR 0055 (punto 2) y ADR 0058 (punto 1) · **Contraparte:** ADR 0103 de `agroya-web` (la aprobación del administrador es total y las fotos del dron no la condicionan)

## Contexto

En la revisión de la v1.0.2 la persona veía que su cuenta estaba bloqueada, pero no qué le faltaba enviar, qué se rechazó ni qué estaba en revisión. En `operador` no había cómo volver al Estado de cuenta desde el Perfil, ni se veía allí el estado de cada dron. La falta de fotos del dron retenía al operador, y con el dron aprobado ya no se podía subir ninguna.

## Decisión

1. **Un solo aviso de cuenta para las dos apps** (`AvisoEstadoCuenta`, en `lib/nucleo`): inicio del cliente, mapa y ofertas del operador, y la hoja al intentar publicar u ofertar. Dice qué falta enviar (`documentos_por_subir`), qué se rechazó y su motivo, y qué está en revisión. Con algo por hacer, «Verificar identidad» abre el Estado de cuenta y debajo se explica que, al enviar todo, la cuenta entra en revisión. Con todo enviado, dice que está en revisión y no pide nada.
2. **El detalle se lee aparte.** Los motivos (`GET /api/verificacion`) y los drones se piden después del estado y en paralelo: si fallan, el aviso sale igual, sin ese detalle, y nunca retrasan el mapa.
3. **El Estado de cuenta está en el Perfil de las dos apps** y, en `operador`, lista cada dron con su estado y sus fotos. También con la cuenta aprobada se ve lo que falta.
4. **Las fotos del dron son un aviso.** Su falta no bloquea, no retiene en el Estado de cuenta ni impide registrar el dron. El mapa muestra «Falta subir fotos de tu dron» con el acceso para subirlas. No tener ningún dron sí es un pendiente.
5. **Cada foto del dron tiene su página**, con la misma experiencia que los documentos (`PaginaDocumentoCampo`), y se nombra «Foto 1», «Foto 2»… El registro y la ficha muestran solo vistas previas. El dron se crea primero; cada foto se sube y se quita en el momento.
6. **También con el dron aprobado.** Las fotos usan solo `POST`, `GET` y `DELETE /api/proveedores/drones/{id}/fotos`, nunca el `PUT` del dron. Una foto aprobada no se cambia ni se quita. Al cambiar otra, se sube la nueva y después se quita la anterior.
7. **Solo el titular gestiona las fotos.** Ante `403` o `404` la app lo explica y no ofrece subirlas; a esa cuenta no se le avisa que faltan.
8. **El documento de identidad anterior solo se muestra.** El cliente envía selfie, anverso y reverso de la cédula; el servidor rechaza `tipo=documento_identidad`, así que esa fila no ofrece enviarlo.

## Consecuencias

- Al reemplazar una foto hay un momento con las dos: con el tope de fotos alcanzado, el servidor rechaza la nueva y la app muestra su mensaje; la persona quita una antes.
- Quien gestione los permisos o la aprobación sigue siendo el servidor (`permisos` de `mis-datos`); la app no deduce que las fotos bloquean aunque `siguiente_paso` sea `subir_fotos_dron`.
