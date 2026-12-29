# ADR 0068 — Las cuentas de cliente y de operador son solo de personas

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-29 · **Decide:** el dueño · **Contraparte:** rama `feature/cuentas-solo-personas` de `agroya-web`

**Enmienda:** ADR 0024 (punto 8, «Empresas»), ADR 0045 (datos opcionales de empresa al completar la cuenta) y ADR 0060 (la etiqueta del campo del registro y de «Mis datos» que aportaba cada app).

## Contexto

Las apps guardaban datos de empresa de referencia (razón social, NIT, tipo de cliente) que no se verificaban ni cambiaban nada de lo que la persona puede hacer.

## Decisión

1. **Clientes y operadores son personas.** No hay tipo persona o empresa, razón social, NIT ni documento fiscal de usuarios en pantallas, modelos, peticiones, modo demo, textos ni fichas de tienda. Los datos de la titular (Agrocom) no cambian.
2. **Contrato.** `razon_social` pasa a `nombre` (obligatorio) y `disponibilidad_empresa` a `disponibilidad_proveedor`. Desaparecen `tipo` del cliente, `empresa` y `documento_fiscal`. `tipo` del proveedor se mantiene (`propio`, `independiente`, `tercero`).
3. **«Mis datos»** muestra identidad, contacto y, en el operador, el tipo de proveedor. No edita datos de empresa.
4. **El vínculo de un operador con un encargado se mantiene.** Los avisos tienen una frase por estado y nombran al encargado («Te marcaron en trabajo», «Tu encargado está ocupado»).
5. **Sin compatibilidad:** app y servidor salen juntos con una versión mínima nueva; la app no lee los nombres anteriores.

`test/arquitectura/solo_personas_test.dart` falla si «empresa», «razón social» o «NIT» vuelven a los textos visibles o al código de las apps.
