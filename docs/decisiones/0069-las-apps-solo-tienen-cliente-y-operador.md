# ADR 0069 — Las apps solo tienen cuenta de cliente y de operador

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-29 · **Decide:** el dueño · **Contraparte:** `agroya-web`, que retira el vínculo en el servidor en una entrega aparte

**Sustituye:** el punto 4 del ADR 0068 (el vínculo de un operador con un encargado). **Enmienda:** ADR 0020 («proveedor titular»), ADR 0023 («en una empresa ofrece el encargado» y la disponibilidad que marca otra cuenta), ADR 0024 (cuentas de operador vinculadas a una empresa) y ADR 0063 (punto 7).

## Contexto

La app distinguía al operador vinculado a un encargado del titular de la cuenta: avisos de disponibilidad ajena, drones en solo lectura y un tipo de proveedor visible. El producto no tiene esos papeles.

## Decisión

1. **Dos papeles visibles: cliente y operador.** No hay encargado del operador, proveedor como texto visible, titular con integrantes, delegación ni disponibilidad de otros. Quien acepta el trabajo lo hace.
2. **Cada operador gestiona lo suyo.** Puede tener muchos drones; los registra, corrige y elige el principal desde su cuenta.
3. **La disponibilidad es solo la propia.** La app no lee `disponibilidad_proveedor` ni `cambiada_por_propia`, y la alarma de solicitudes nuevas depende solo de la propia.
4. **Sin tipo de proveedor a la vista.** El perfil dice «Operador» y «Mis datos» muestra identidad y contacto. `tipo` sigue en el contrato y solo ordena el comparador.
5. **Siguen vigentes:** el encargado del **campo** del cliente, «proveedor de correo» y de servicios técnicos, el titular de la plataforma en lo legal y el personal de la oficina. Los nombres internos (`Proveedores`, `/api/proveedores/*`, `prv_*`, códigos de error) no cambian.
6. **Hasta que el servidor cambie**, la app sigue entendiendo, con textos neutros, los pendientes de baja `operadores_vinculados` y `pedir_cambio_de_encargado`, el rechazo `dron_en_otro_equipo` y el `403` al gestionar un dron, y acepta los roles de sesión `proveedor` y `operador`.

`test/nucleo/l10n/sin_vinculos_en_textos_test.dart` falla si esas palabras vuelven a los textos visibles o a las fichas de tienda.
