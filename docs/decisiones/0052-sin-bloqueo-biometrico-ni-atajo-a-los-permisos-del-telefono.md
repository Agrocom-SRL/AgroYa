# ADR 0052 — Sin bloqueo con huella o rostro ni atajo a los permisos del teléfono

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-17 · **Decide:** el dueño · Reemplaza en parte el ADR 0026 (puntos 6 en lo que toca a Face ID, 7 y 8, y el límite declarado del bloqueo biométrico) y cambia en parte el ADR 0027 (punto 8, renovar la sesión).

## Contexto

El menú ⋮ del perfil, en las dos apps, ofrecía dos opciones que el dueño decidió quitar:

- **«Permisos del teléfono»** abría los ajustes de la app en el sistema. La persona no entiende qué tiene que hacer ahí, y los permisos ya se piden en contexto, con su motivo, al usar la cámara, la ubicación o las notificaciones (ADR 0026, punto 1).
- **«Huella o rostro»** activaba un bloqueo local de la sesión al abrir la app (ADR 0026, punto 7). AgroYa no es una app de banca: después del registro la sesión queda abierta y la app no vuelve a pedir que la persona se identifique (ADR 0049).

## Decisión

1. **El menú ⋮ queda con Apariencia, Notificaciones y Acerca de AgroYa.** Se quita «Permisos del teléfono». La explicación previa y «Abrir ajustes» cuando un permiso está denegado para siempre siguen dentro de cada flujo (`asegurar_permiso`, `hoja_permiso`, `GestorPermisos`), que no cambian.
2. **Sin bloqueo biométrico.** Se quitan la opción del menú, su hoja de ajuste, la pantalla «Sesión bloqueada», el estado bloqueado del arranque (`EtapaArranque.bloqueada` en el cliente, `AccesoBloqueado` en el operador), `Biometria`, `BloqueoBiometrico` y su preferencia guardada, y los textos `biometria*` y `ajustesBiometria`. Con sesión guardada, la app entra directo.
3. **Sin `local_auth`.** Sale la dependencia y lo nativo que solo ella pedía: `NSFaceIDUsageDescription` del `Info.plist`, los permisos `USE_BIOMETRIC` y `USE_FINGERPRINT` que el plugin sumaba al manifiesto fusionado, `FlutterFragmentActivity` (vuelve a `FlutterActivity`; ningún otro plugin de la app la exige) y el tema `AppCompat` con la dependencia `androidx.appcompat` (los temas vuelven a los de Android que trae la plantilla de Flutter).
4. **La sesión se renueva al abrir.** Antes, `POST /api/auth/renovar` solo se pedía después de desbloquear con la biometría, así que quien no la usaba nunca renovaba. Ahora, cuando la app abre con una sesión guardada válida, ya dentro, pide `GET /api/auth/sesion` y, si al token le quedan 7 días o menos, lo renueva (`renovarSiCorresponde`). Una falla de red no saca a nadie. Esto reemplaza la alternativa descartada «renovar el token en cada apertura» del ADR 0027, que dependía de que existiera la biometría.

## Consecuencias

- La clave `bloqueo_biometrico` que quedó en el almacenamiento seguro de quien lo había activado ya no se lee; no guarda nada sensible y se borra con la desinstalación.
- La prueba de permisos de Android e iOS (`test/android/permisos_por_flavor_test.dart`) exige que el `Info.plist` no declare `NSFaceIDUsageDescription`.
- Si la política de privacidad publicada por la API menciona huella o rostro, se corrige en `agroya-web`; la app no la redacta.
- Volver a ofrecer un bloqueo local exige un ADR nuevo.
