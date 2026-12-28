# ADR 0046 — Dominio oficial `agroya.com.bo` para las apps

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-15 · **Decide:** el dueño · **Contraparte:** ADR 0084 de `agroya-web` (`docs/decisiones/`, dominio oficial de producción) · **Sustituye:** el dominio `drones.agrocom.com.bo` que figuraba en `config/env.produccion.json.example`, en los metadatos de las tiendas y en `docs/seguridad/` · **Precisa:** ADR 0004 (el valor de producción de `API_BASE_URL`) y ADR 0034 (los secrets de los environments de release).

> **Enmienda (2026-12-22, el dueño):** el servidor de producción es **`app.agroya.com.bo`**. Donde este ADR dice `agroya.com.bo` como dirección de la API, del canal en vivo o de las páginas legales y de soporte, se lee `app.agroya.com.bo`: `API_BASE_URL=https://app.agroya.com.bo`, `REVERB_HOST=app.agroya.com.bo`, `https://app.agroya.com.bo/privacidad`. El dominio raíz es otro sitio y responde 404 en esas rutas.

## Contexto

Las apps apuntaban en producción a `drones.agrocom.com.bo`, un subdominio del sitio de la empresa. El 2026-12-15 el dueño decidió que el producto tiene dominio propio: **`agroya.com.bo`**. La API, el panel, el canal en vivo y las páginas legales se sirven desde ese mismo dominio (ADR 0084 de `agroya-web`). El contrato de API no cambia de forma: `docs/api/openapi.yaml` declara `servers.url: /` y solo cambian sus `example` de URL.

## Decisión

1. **Un solo dominio, sin subdominio ni sufijo.** En producción las dos apps usan:
   - `API_BASE_URL=https://agroya.com.bo` (sin `api.` y sin ruta);
   - `REVERB_HOST=agroya.com.bo`, `REVERB_PORT=443`, `REVERB_SCHEME=wss`.
2. **La configuración sigue entrando por build** (`--dart-define-from-file`, ADR 0004). El dominio no se escribe en el código de las apps: vive en `config/env.produccion.json` (fuera de git; el ejemplo versionado es `config/env.produccion.json.example`) y, en el release, en los secrets `API_BASE_URL`, `REVERB_HOST` y `REVERB_PORT` de los environments `tiendas` y `tiendas-produccion` (ADR 0034, `docs/seguridad/configurar-tiendas.md` § 5).
3. **Las páginas legales y de soporte son del mismo dominio:** `https://agroya.com.bo/terminos`, `https://agroya.com.bo/privacidad` y `https://agroya.com.bo/soporte`. La app no las arma: abre las direcciones que entrega el servidor en las versiones legales vigentes (ADR 0042) y deriva `/soporte` del sitio que publica los términos. Los datos de demostración (`lib/nucleo/legal/data/legal_demo.dart`) y los metadatos de las tiendas (`fastlane/metadata/`) usan esas mismas direcciones.
4. **Sin lista de hosts en el código nativo.** Ni Android (`network_security_config.xml`, manifiesto) ni iOS (`Info.plist`, *associated domains*) nombran el dominio: no hay *deep links* ni dominios asociados, y el transporte solo exige HTTPS. El cambio de dominio no toca código nativo.
5. **El correo de soporte no cambia con este ADR.** La dirección de contacto la entrega el servidor; el dato de demostración sigue siendo `soporte@agrocom.com.bo` hasta que el dueño decida otra.

## Alternativas descartadas

- **`api.agroya.com.bo` para la API y el dominio raíz para la web.** Obliga a dos certificados o un comodín y a dos configuraciones, sin beneficio: API, panel y páginas legales son el mismo despliegue.
- **Mantener `drones.agrocom.com.bo` como alias dentro de las apps.** Las apps todavía no están publicadas en las tiendas con ese dominio, así que no hay instalaciones que sostener; un alias en la app sería una segunda fuente de verdad.

## Consecuencias

- Antes del primer release a las tiendas hay que cargar los secrets `API_BASE_URL`, `REVERB_HOST` y `REVERB_PORT` con los valores nuevos en los dos environments, y usar `https://agroya.com.bo/privacidad` como URL de privacidad en Play Console y App Store Connect. Lo hace el dueño; no lo hace este repo.
- Un build de producción armado con un `config/env.produccion.json` viejo seguiría apuntando al dominio anterior: quien compile a mano actualiza su archivo local.
- Si el servidor mantiene una redirección desde el dominio anterior es decisión de `agroya-web` (ADR 0084); las apps no dependen de ella.
- Las bitácoras y los documentos que relatan hechos anteriores a esta fecha conservan el dominio que estaba vigente entonces.
