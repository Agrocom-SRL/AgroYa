# Firma de release

Los builds de tienda se firman solo en `.github/workflows/release.yml`, con secrets del environment `tiendas` (ADR 0034). Ninguna clave, contraseña ni perfil está en el repositorio. Cómo crear cada credencial y cargarla: [`configurar-tiendas.md`](configurar-tiendas.md).

## Android

`android/app/build.gradle.kts` lee cuatro valores de variables de entorno o de propiedades de Gradle:

| Nombre | Contenido |
| --- | --- |
| `AGROCOM_KEYSTORE_FILE` | Ruta al keystore de subida |
| `AGROCOM_KEYSTORE_PASSWORD` | Contraseña del almacén |
| `AGROCOM_KEY_ALIAS` | Alias de la clave (`upload`) |
| `AGROCOM_KEY_PASSWORD` | Contraseña de la clave |

Si falta alguno, el build release queda sin firmar; nunca se firma con la clave debug.

Las dos apps usan la **misma clave de subida** (alias `upload`), que comparten también con Qr-access; Google guarda la clave de firma de cada app (Play App Signing). Rotarla o perderla afecta a las tres apps ([`configurar-tiendas.md`](configurar-tiendas.md#1-android-clave-de-subida-y-play-app-signing)).

En el workflow (job `android`):

1. La primera comprobación del job rechaza cualquier ref que no sea un tag `v*`, y `validar-version-tag` exige que el tag coincida con `pubspec.yaml`. Recién después se lee un secret.
2. `AGROCOM_KEYSTORE_BASE64` se decodifica a `$RUNNER_TEMP/subida.jks` con permisos 600; su ruta va a `AGROCOM_KEYSTORE_FILE`.
3. Las contraseñas (secrets) y el alias (variable del environment `vars.AGROCOM_KEY_ALIAS`, no secret: como secret, GitHub enmascararía «upload» en todos los logs) entran a Gradle solo como variables de entorno del paso de build. No se escribe `key.properties`.
4. `flutter build appbundle --release --obfuscate --split-debug-info=...`; el workflow exige que el AAB tenga certificado.
5. Un paso `if: always()` borra el keystore, la cuenta de servicio y la configuración.

## iOS

En el workflow (job `ios`, runner `macos-26`, Xcode 26.5):

1. Llavero temporal con contraseña aleatoria. El `.p12` de Apple Distribution se importa con `security import ... -T /usr/bin/codesign` (nunca `-A`) y `set-key-partition-list`, y se borra en cuanto entra al llavero.
2. El perfil App Store del flavor (`IOS_PROFILE_CLIENTE_BASE64` o `IOS_PROFILE_OPERADOR_BASE64`) se valida (equipo, bundle id, sin dispositivos, sin `get-task-allow`, con `aps-environment=production`) y se instala por UUID.
3. La firma manual se configura en `ios/Flutter/Secretos.xcconfig`, generado en el runner: `DEVELOPMENT_TEAM` (de `APPLE_TEAM_ID`), `CODE_SIGN_STYLE=Manual`, `CODE_SIGN_IDENTITY=Apple Distribution` y `PROVISIONING_PROFILE_SPECIFIER`. Ese archivo lo incluyen solo las configuraciones del target Runner, así que los Pods no reciben perfil; el `project.pbxproj` no cambia.
4. `ExportOptions.plist` se genera en `$RUNNER_TEMP` (método `app-store-connect`, firma manual).
5. `flutter build ipa --release --obfuscate --split-debug-info=... --export-options-plist=...`; el workflow verifica la firma y que el binario lleve `aps-environment=production`.
6. Un paso `if: always()` borra el llavero, los perfiles instalados, la clave `.p8`, `Secretos.xcconfig` y la configuración.

`ios/Runner/Runner.entitlements` (push de producción) se enlaza en `Release-cliente` y `Release-operador` desde `ios/Flutter/Release-*.xcconfig`.

## Firma local

Solo para el primer AAB de cada app en Play (la API no acepta apps nuevas) o para probar en un equipo propio. Define los cuatro valores en `~/.gradle/gradle.properties` (fuera del repo) o como variables de la sesión, y compila con la configuración de producción guardada fuera de git:

```bash
flutter build appbundle --release --flavor cliente -t lib/main_cliente.dart \
  --obfuscate --split-debug-info=build/simbolos/cliente \
  --dart-define-from-file=config/env.produccion.json
```

`*.jks`, `*.keystore`, `*.p8`, `*.p12`, `*.mobileprovision`, `*.cer`, `key.properties`, `config/env.produccion.json` y `ExportOptions*.plist` están en `.gitignore`. Si una clave se filtra, se sigue la rotación de [`configurar-tiendas.md`](configurar-tiendas.md#8-rotación-de-credenciales).

## Autocompletado del código de WhatsApp (Android)

La plantilla de autenticación de Meta (ADR 0045) lista cada app con `package_name` y `signature_hash` (`supported_apps`): `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador`. El hash de 11 caracteres se calcula con el certificado de la **clave de firma de Play (Play App Signing)** de cada app, no con la clave de subida:

1. En Play Console, de cada app: Configuración > Integridad de la aplicación > Firma de apps, y se descarga el certificado de firma de la app (`.der` o `.pem`).
2. Se calcula el hash con el script `sms_retriever_hash_v9.sh` que enlaza la documentación de Meta (o el procedimiento de Google, «computing your app's hash string»), con el certificado descargado.
3. El resultado se carga en `supported_apps` de la plantilla, un par por app.

El lado nativo vive en `WhatsappCodigoCanal.kt` (apretón de manos `com.whatsapp.otp.OTP_REQUESTED` con `request_id`; recepción por `com.whatsapp.otp.OTP_RETRIEVED`). Las compilaciones de depuración y las instaladas fuera de Play se firman con otra clave: WhatsApp no les entrega el código y la persona usa el campo manual.
