# Configurar la publicación en las tiendas

Guía paso a paso para el responsable. Lo que aquí se crea no puede vivir en el repositorio: cuentas, claves, environments y ajustes de GitHub. La decisión está en el [ADR 0034](../decisiones/0034-publicacion-en-tiendas.md); el pipeline, en `.github/workflows/release.yml` y `.github/workflows/promover-produccion.yml`.

Reglas para todo lo que sigue:

- Ninguna credencial pasa por un chat, un issue, un PR, un prompt ni el repositorio. Se cargan directo en GitHub (**Settings → Environments → <environment> → Add secret**) o con `gh secret set --env <environment>`, que las pide por la entrada estándar.
- Cada archivo de credencial tiene un respaldo **cifrado** fuera de GitHub (gestor de contraseñas o disco cifrado). GitHub no deja leer un secret después de cargarlo.
- Los archivos binarios se cargan en base64 en una sola línea: `base64 -i archivo | tr -d '\n' | gh secret set NOMBRE --env tiendas`.

## 1. Android: clave de subida y Play App Signing

Las dos apps usan la **misma clave de subida**; Google guarda la clave de firma de cada app (Play App Signing).

1. **La clave ya existe**: es la clave de subida de Agrocom, alias `upload`, la misma que usa Qr-access. Hoy está **solo** en `/Users/miguel/Documents/agrocom-upload.jks`. El alias no cambia.
2. **Respaldo cifrado fuera de la Mac (pendiente y urgente).** Guarda una copia del `.jks` en un gestor de contraseñas (como archivo adjunto) o cifrada en un almacenamiento externo, por ejemplo:

   ```bash
   age -p -o agrocom-upload.jks.age /Users/miguel/Documents/agrocom-upload.jks
   # o bien
   gpg --symmetric --cipher-algo AES256 /Users/miguel/Documents/agrocom-upload.jks
   ```

   La contraseña del almacén y la de la clave van en el gestor de contraseñas, nunca junto al archivo cifrado.
3. **Si se pierde la clave**, no se pierden las apps: con Play App Signing, la clave de firma la guarda Google y la de subida se resetea por el soporte de Play Console (*App integrity → Request upload key reset*). El reset lleva días y mientras tanto no se pueden subir versiones.
4. **Una clave para tres apps.** `cliente`, `operador` y Qr-access comparten esta clave de subida. Con Play App Signing es válido: cada app tiene su propia clave de firma en Google, y la de subida solo autentica al que sube. La consecuencia es que **rotarla (o perderla) afecta a las tres apps**: el reset se pide en cada una, y los secrets se actualizan en los dos repositorios.
5. En **Play Console** crea las dos apps (`AgroYa` y `AgroYa Operador`) con los paquetes `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador`. Play App Signing viene activo en las apps nuevas: al subir el primer AAB (punto 7) Google registra la clave de subida.
6. **Huellas para Google Maps y Firebase.** Huellas públicas para la **clave de Maps Android de producción** (las cuatro entradas: cada paquete con la huella de la clave de subida y con la de la clave de firma de Play, que es la que firma lo que instalan los usuarios):

   | Paquete | Certificado | SHA-1 |
   |---|---|---|
   | `com.agrocom.agroya.cliente` | Clave de subida (`upload`) | `42:DF:1A:1D:D7:6A:F7:C2:3F:39:B1:CE:0D:40:66:E7:79:A1:08:94` |
   | `com.agrocom.agroya.cliente` | Clave de firma de Play | Pendiente: se obtiene en Play Console › Integridad de la app › Firma de apps después del primer AAB |
   | `com.agrocom.agroya.operador` | Clave de subida (`upload`) | `42:DF:1A:1D:D7:6A:F7:C2:3F:39:B1:CE:0D:40:66:E7:79:A1:08:94` |
   | `com.agrocom.agroya.operador` | Clave de firma de Play | Pendiente: se obtiene en Play Console › Integridad de la app › Firma de apps después del primer AAB |

   La clave de subida es `agrocom-upload.jks`, alias `upload`, compartida por `cliente`, `operador` y Qr-access. Su SHA-256 es `56:19:50:3E:7E:21:6F:FF:B4:C1:2F:50:06:B1:43:CF:2B:CD:49:4A:89:6C:2F:4C:76:3F:AD:5E:E3:C3:D5:C6`.

   La clave de **desarrollo** (otra clave de Maps, nunca la de producción) admite la huella del keystore de debug (`~/.android/debug.keystore`): SHA-1 `5D:36:78:75:82:5C:2D:F9:DA:04:2A:B4:0D:62:8A:81:3F:01:8C:CE`. Esa huella nunca va en la clave de producción.

   Para comprobar las huellas de un keystore (pide la contraseña por la terminal; nunca la pongas en la línea de comandos):

   ```bash
   keytool -list -v -keystore /Users/miguel/Documents/agrocom-upload.jks -alias upload
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey
   ```

   Las huellas son públicas; las contraseñas no se documentan en ningún lado.

   Agrega estas huellas a la restricción de la clave de Maps de Android (`claves-google-maps.md`) y, la de firma de Play, a las apps Android de Firebase.

## 2. Play: cuentas de servicio con permisos mínimos

Dos cuentas de servicio, una por environment:

| Cuenta | Environment | Permisos en Play Console (solo en las dos apps de AgroYa) |
|---|---|---|
| `agroya-play-pruebas` | `tiendas` | *View app information (read-only)*, *Release apps to testing tracks* |
| `agroya-play-produccion` | `tiendas-produccion` | *View app information (read-only)*, *Release to production, exclude devices, and use Play App Signing* |

1. En Google Cloud, en un proyecto dedicado a la publicación, habilita **Google Play Android Developer API**.
2. **IAM → Service accounts → Create**: crea las dos cuentas **sin roles de Google Cloud**.
3. En cada cuenta, **Keys → Add key → JSON**. Descarga el archivo y guárdalo cifrado; borra la copia suelta después de cargarlo.
4. En **Play Console → Users and permissions → Invite new users**, invita el correo de cada cuenta con **App permissions** (no *Account permissions*): agrega solo las dos apps y marca solo los permisos de la tabla.
5. Carga cada JSON en su environment con el nombre `PLAY_SERVICE_ACCOUNT_JSON_BASE64` (mismo nombre, valores distintos).
6. Recomendado: una política de organización de Google Cloud que bloquee nuevas claves en otras cuentas (`iam.disableServiceAccountKeyCreation` con excepción para este proyecto).

## 3. Apple: certificado, App IDs y perfiles

1. **Certificado Apple Distribution.** En **Certificates, Identifiers & Profiles → Certificates → +**, elige *Apple Distribution*, sube un CSR generado en Acceso a Llaveros y descarga el `.cer`. Ábrelo, exporta el certificado con su clave privada como `.p12` con una contraseña aleatoria y guárdalo cifrado.
2. **App IDs.** En *Identifiers → +* crea dos *App IDs* explícitos: `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador`, con la capacidad **Push Notifications** marcada.
3. **Clave APNs para Firebase.** *Keys → +*, marca *Apple Push Notifications service*, descarga el `.p8` y súbelo a Firebase (*Project settings → Cloud Messaging → Apple app configuration*) para las dos apps iOS. Esta clave no la usa el pipeline.
4. **Perfiles App Store.** *Profiles → + → App Store Connect*: uno por App ID, con el certificado del punto 1. Nombres: `AgroYa cliente App Store` y `AgroYa operador App Store`. Descarga los `.mobileprovision`. El workflow comprueba que cada perfil sea del equipo, del bundle id correcto, sin dispositivos y con `aps-environment=production`.
5. **Apps en App Store Connect.** *Apps → + → New App* para cada bundle id (nombres `AgroYa` y `AgroYa Operador`).
6. **Team ID**: *Membership details* de la cuenta (10 caracteres).

`ios/Runner/Runner.entitlements` (`aps-environment=production`) se enlaza en `Release-cliente` y `Release-operador` desde `ios/Flutter/Release-*.xcconfig`; por eso el perfil tiene que incluir Push.

## 4. App Store Connect: API key con rol App Manager

1. **Users and Access → Integrations → App Store Connect API → Team Keys → +**.
2. Nombre `agroya-ci`, rol **App Manager**: es el mínimo que permite subir builds y administrar TestFlight. *Developer* no alcanza para TestFlight y *Admin* da de más.
3. Descarga el `.p8` (solo se puede una vez) y anota el *Key ID* y el *Issuer ID*.

## 5. Secrets de los environments

### `tiendas`

| Secret | Contenido |
|---|---|
| `AGROCOM_KEYSTORE_BASE64` | `agrocom-upload.jks` en base64 |
| `AGROCOM_KEYSTORE_PASSWORD` | Contraseña del almacén |
| `AGROCOM_KEY_PASSWORD` | Contraseña de la clave |
| `PLAY_SERVICE_ACCOUNT_JSON_BASE64` | JSON de `agroya-play-pruebas` en base64 |
| `MAPS_API_KEY` | Clave de Google Maps para Android |
| `MAPS_API_KEY_IOS` | Clave de Google Maps para iOS |
| `API_BASE_URL` | `https://drones.agrocom.com.bo` (tiene que empezar con `https://`) |
| `FIREBASE_API_KEY_ANDROID` | `current_key` de la app Android en Firebase |
| `FIREBASE_API_KEY_IOS` | `API_KEY` de la app iOS en Firebase |
| `FIREBASE_APP_ID_CLIENTE_ANDROID` | appId de Firebase de la app Android cliente |
| `FIREBASE_APP_ID_OPERADOR_ANDROID` | appId de Firebase de la app Android operador |
| `FIREBASE_APP_ID_CLIENTE_IOS` | appId de Firebase de la app iOS cliente |
| `FIREBASE_APP_ID_OPERADOR_IOS` | appId de Firebase de la app iOS operador |
| `FIREBASE_MESSAGING_SENDER_ID` | Remitente del proyecto de Firebase |
| `FIREBASE_PROJECT_ID` | Id del proyecto de Firebase |
| `REVERB_APP_KEY` | Clave pública de la app de Reverb de producción |
| `REVERB_HOST` | Host de Reverb de producción |
| `REVERB_PORT` | Puerto, normalmente `443` |
| `REVERB_SCHEME` | `wss` (otro valor hace fallar el build) |
| `APPLE_TEAM_ID` | Team ID de Apple |
| `IOS_DIST_CERT_P12_BASE64` | `.p12` de Apple Distribution en base64 |
| `IOS_DIST_CERT_PASSWORD` | Contraseña del `.p12` |
| `IOS_PROFILE_CLIENTE_BASE64` | Perfil App Store de `com.agrocom.agroya.cliente` en base64 |
| `IOS_PROFILE_OPERADOR_BASE64` | Perfil App Store de `com.agrocom.agroya.operador` en base64 |
| `ASC_KEY_ID` | Key ID de la API key de App Store Connect |
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_KEY_P8_BASE64` | `.p8` de la API key en base64 |

Variable del environment `tiendas` (**Variables**, no *Secrets*; la crea `bin/configurar-entornos-release`):

| Variable | Valor |
|---|---|
| `AGROCOM_KEY_ALIAS` | `upload` |

El alias no es secreto: la protección es el keystore y sus contraseñas. Si fuera un secret, GitHub enmascararía la palabra «upload» en todos los logs (mismo problema que en Qr-access).

### `tiendas-produccion`

| Secret | Contenido |
|---|---|
| `PLAY_SERVICE_ACCOUNT_JSON_BASE64` | JSON de `agroya-play-produccion` en base64 |

Ningún secret se crea a nivel de repositorio. Si alguno existe en **Settings → Secrets and variables → Actions → Repository secrets**, bórralo.

## 6. Environments, política de tags y ruleset

`bin/configurar-entornos-release` lo hace con `gh api`. Primero muestra el plan y solo cambia algo con `--aplicar`:

```bash
bin/configurar-entornos-release <tu-usuario-de-github>            # revisar
bin/configurar-entornos-release <tu-usuario-de-github> --aplicar  # aplicar
```

Crea o actualiza:

1. **Environments `tiendas` y `tiendas-produccion`**: revisor obligatorio (tu usuario), **Prevent self-review** desmarcado y **Deployment branches and tags** en *Selected* con solo el patrón de tag `v*`.
   - La autoaprobación está permitida a propósito: el equipo es de una persona. La aprobación es la segunda mirada humana sobre el código que escriben los agentes, antes de que una credencial se use.
2. **Ruleset `tags-de-version`** sobre `refs/tags/v*`: *Restrict updates*, *Restrict deletions*, *Block force pushes*; bypass *Repository admin*. No restringe la creación, para que `etiquetar.yml` pueda crear el tag.
3. **Actions**: solo acciones de GitHub más `subosito/flutter-action` y `ruby/setup-ruby`, con **Require actions to be pinned to a full-length commit SHA** (`sha_pinning_required`).
4. **Secret scanning** y **Push protection**.

Lo que el script no hace (pasos en la web):

- **Ruleset de `develop`/`master`** (`docs/seguridad/rulesets.md` § 1): marca **Require review from Code Owners**. Con el bypass de *Repository admin* («For pull requests only»), fusionas tú los PR de rutas críticas; el auto-merge, que no es admin, no puede.
- **`.github/CODEOWNERS`**: reemplaza `@REEMPLAZAR-handle-responsable` por tu usuario.
- **Settings → General → Releases**: marca **Enable release immutability**.

## 7. Primer upload manual a Play (apps nuevas)

La API de Play no acepta el primer AAB de una app nueva. Para cada app, una sola vez:

1. En GitHub, **Actions → Release → Run workflow**, sobre el tag, con plataforma `android`, el flavor y destino `compilar`. Compila, firma y atesta sin subir.
2. Ese AAB no sale del runner (el repositorio es público). Compila el mismo tag en tu equipo, firmado con la clave de subida (`docs/seguridad/firma-release.md`, «Firma local»), con la configuración de producción en un archivo fuera de git.
3. En Play Console → la app → *Test and release → Testing → Internal testing → Create new release*, sube el AAB, completa la ficha mínima que pide la consola y publica el release interno.
4. Desde ahí, el workflow sube los siguientes con destino `prueba`. Si Play responde *Only releases with status draft may be created on draft app*, termina primero en la consola la configuración de la app.

En App Store Connect no hace falta: la API key acepta el primer build.

## 8. Uso del pipeline

1. Sube la versión (`Version`), integra `develop` en `master` y crea el tag con `Etiquetar` (ADR 0007).
2. **Actions → Release → Run workflow**, eligiendo el **tag** `vX.Y.Z` en *Use workflow from* (desde una rama, el primer paso falla). Aprueba el environment `tiendas`.
3. Prueba los builds en la pista interna y en TestFlight.
4. **Play → producción:** **Actions → Promover a producción**, sobre el mismo tag, con `promover` y la fracción (por defecto `0.1`). Aprueba `tiendas-produccion`. Para subir el porcentaje, el mismo workflow con `ampliar` (por ejemplo `0.5` y después `1`). Para detener un rollout: Play Console → *Production → Halt rollout*.
5. **App Store → producción (manual):** en App Store Connect, en la versión nueva, elige el build de TestFlight, marca **Phased Release for Automatic Updates** (7 días), completa la información de revisión y envía a revisión. Para pausar: *Pause Phased Release*.

## 9. Verificar la procedencia

Cada AAB e IPA lleva una attestation de procedencia (SLSA nivel 2) firmada con Sigstore por la identidad del workflow. El GitHub Release del tag lleva los `SHA256SUMS-*.txt` y el SBOM, nunca los binarios.

```bash
# Un archivo: el AAB que descargas de Play Console (App bundle explorer →
# Downloads → «Original» del versionCode) o el IPA que compilaste.
gh attestation verify app-cliente-release.aab --repo Agrocom-SRL/AgroYa \
  --signer-workflow Agrocom-SRL/AgroYa/.github/workflows/release.yml

# Solo con el hash (de SHA256SUMS-*.txt):
gh api repos/Agrocom-SRL/AgroYa/attestations/sha256:<hash> --jq '.attestations | length'
```

La verificación pasa solo si el archivo salió de `release.yml` de este repositorio. El SBOM (`agroya-vX.Y.Z.cdx.json`) se revisa con cualquier herramienta CycloneDX (por ejemplo `osv-scanner scan --sbom`).

## 10. Rotación de credenciales

Cada **6 meses** o ante cualquier sospecha (un secret impreso en un log, un equipo perdido, una persona que deja el proyecto). Anota la fecha de cada rotación en el gestor de contraseñas.

| Credencial | Cómo se rota |
|---|---|
| Cuentas de servicio de Play | En Google Cloud, *Keys → Add key* en la cuenta, carga el JSON nuevo en su environment, corre un release de prueba y **borra la clave vieja** |
| API key de App Store Connect | Crea otra con rol App Manager, carga `ASC_KEY_ID`, `ASC_ISSUER_ID` y `ASC_KEY_P8_BASE64`, prueba y **revoca** la vieja |
| Certificado Apple Distribution | Crea uno nuevo, regenera los dos perfiles con él, carga `IOS_DIST_CERT_*` e `IOS_PROFILE_*` y revoca el anterior. Los perfiles vencen al año: renuévalos antes |
| Clave de subida de Android | Solo ante sospecha o pérdida: Play Console → *App integrity → Request upload key reset*, con la clave nueva, **en las tres apps que la comparten** (`cliente`, `operador` y Qr-access); cuando Google la acepte (lleva días), actualiza `AGROCOM_KEYSTORE_*` y `AGROCOM_KEY_PASSWORD` aquí y los secrets equivalentes en Qr-access, y la variable del alias si cambia |
| Claves de Maps y de Firebase | Crea la nueva con las mismas restricciones, cárgala, publica y borra la vieja cuando la versión anterior deje de usarse |
| Contraseña del llavero de iOS | No hace falta: el workflow la genera al azar en cada corrida |

Ante una filtración confirmada: revoca primero (la clave en Google Cloud o en App Store Connect) y rota después; revisa en Play Console y en App Store Connect qué se publicó en ese tiempo.

## 11. Mejora: Workload Identity Federation para Play

Hoy Play usa el JSON de una cuenta de servicio, una credencial de larga vida. La mejora es que el workflow obtenga un token de corta vida con su identidad OIDC de GitHub:

1. En Google Cloud, crea un *Workload Identity Pool* con un proveedor OIDC `https://token.actions.githubusercontent.com`, con la condición `assertion.repository == 'Agrocom-SRL/AgroYa' && assertion.environment == 'tiendas'` (y otro para `tiendas-produccion`).
2. Da a ese principal el rol `roles/iam.workloadIdentityUser` sobre cada cuenta de servicio.
3. En el job, `id-token: write` (ya permitido en `release.yml`) y un archivo de credenciales externas (`external_account`) en lugar del JSON; `supply` autentica con `googleauth`, que admite ese formato, pero no está comprobado con fastlane 2.242.0: verificarlo con una subida a `internal` antes de borrar las claves JSON.
4. Borra las claves JSON y el secret `PLAY_SERVICE_ACCOUNT_JSON_BASE64`.
