# CI por impacto

Un cambio corre solo las pruebas de lo que toca. La suite completa corre únicamente al lanzar un release a `master`, a demanda y de noche como red de seguridad. El selector falla siempre hacia más pruebas, nunca hacia menos.

## Qué corre en cada caso

| Situación | Qué corre | Meta de tiempo |
|---|---|---|
| `bin/verify` (local) | `dart format` y `flutter analyze` sobre los `.dart` tocados contra `origin/develop`, pruebas afectadas y humo mínimo | menos de 3 min |
| `bin/verify --todo` (local) | formato y análisis completos, suite completa | el que tarde la suite |
| PR a `develop` | `flutter-estatico` sobre lo tocado, `flutter-tests-afectados` (pruebas afectadas y humo mínimo) | menos de 10 min |
| PR a `master` (release), `workflow_dispatch`, etiqueta `full-ci` | `flutter-estatico` completo y `flutter-tests-completo` en 3 shards paralelos, sin filtros | menos de 15 min |
| Nocturno (`schedule`, 07:00 UTC) | igual que el release, sobre `develop`; si falla abre un issue `ci-nocturno` | menos de 15 min |

El check requerido por `auto-merge.yml` sigue siendo `flutter-tests`. Es un job agregador: depende de `detectar`, `flutter-estatico`, `flutter-tests-afectados` y `flutter-tests-completo`, y pasa solo si todo lo que debía correr en el modo elegido terminó en `success`. Si una parte esperada queda `skipped` o falla, el agregador falla.

**Cuándo se dispara el auto-merge.** `auto-merge.yml` tiene dos disparadores: `pull_request` (sondea `flutter-tests` hasta 45 min y, si se agota, termina en éxito sin fusionar, con un aviso) y `workflow_run` al completarse el workflow `CI` (resuelve el PR, comprueba que `flutter-tests` del head SHA vigente concluyó en `success` y fusiona con `--match-head-commit`). Con varios PR abiertos `goldens-macos` (macos-26) queda en cola más de 10 min; antes el sondeo se agotaba en rojo y había que relanzarlo a mano (enmienda del ADR 0031, 2026-12-10).

## El selector

`tool/tests_afectados.dart` (con la lógica pura en `tool/selector/`) hace lo siguiente:

1. Calcula los archivos cambiados contra el merge-base con la base (`origin/develop` por defecto): commits de la rama, árbol de trabajo y archivos sin seguimiento.
2. Construye el grafo de imports de `lib/` y `test/` (`package:agroya/...`, relativos, `export`, imports condicionales y `part`/`part of` en ambos sentidos).
3. Calcula el cierre de imports inverso de los archivos cambiados y se queda con los `*_test.dart` alcanzados, con un corte en las raíces de app (ver abajo).
4. Suma siempre el humo mínimo.

Un cambio en un archivo de prueba corre esa prueba. Un cambio solo en documentación (`docs/`, `prompts/`, `.claude/`, `*.md`) deja únicamente el humo. Un cambio en `android/` suma `test/android/`.

### Raíces de app: el cierre se corta ahí

`app_cliente.dart`, `app_operador.dart`, `app_proveedor.dart` y los `lib/main_*.dart` (`esRaizDeApp` en `tool/selector/selector.dart`) montan toda la aplicación, así que casi cualquier widget llega a ellos. Sin corte, un cambio en el mapa corría también el shell, el flujo de acceso, los goldens de ingreso y las guías de accesibilidad, que solo montan la app.

La regla: el cierre inverso alcanza la raíz pero solo sigue hacia las pruebas que la importan si el archivo cambiado es la propia raíz o ella lo importa directamente (cambió su cableado: una pantalla que monta, el router, el DI). Un widget a dos o más saltos corre las pruebas de su función (las que lo importan directa o transitivamente sin pasar por la raíz) y no las de app completa. Las pruebas de app completa corren en el PR a `master`, con `full-ci` y de noche.

Medición (pruebas seleccionadas, incluido el humo de 2 de entonces; hoy el humo es de 8): `mapa_con_hoja_campo.dart` 19 -> 12; `secciones_cuenta_perfil.dart` 18 -> 11.

### Goldens, imágenes y textos de l10n

Estos archivos no son `.dart`, pero tienen dueño conocido, así que no caen a la suite completa:

- **Golden** (`.png` bajo `test/**/goldens/`). Corren las pruebas que lo referencian: las que nombran el archivo literalmente y las que llaman a `matchesGoldenFile('<carpeta>/...')` sobre su carpeta (la ruta se resuelve contra la carpeta del `.dart`, como hace `flutter test`, incluido `../goldens/`). Si la llamada está en un helper (`ayudas.dart`), entran las pruebas que importan ese helper. Los nombres de golden suelen armarse con interpolación, por eso la unidad es la carpeta y no el archivo. Un golden que ninguna prueba referencia se ignora y el selector lo anota por stderr (`selector: nota: ...`). Un `.png` bajo `test/` fuera de `goldens/` sigue sin clasificar y corre todo.
- **Imágenes de `docs/`**: ignoradas por el prefijo `docs/`; ninguna prueba las lee como entrada.
- **Fotos e íconos de `assets/imagenes/`, `assets/marca/` y `assets/splash/`** (`.png`, `.jpg`, `.jpeg`, `.webp`): corren las pruebas del código `.dart` que nombra el archivo (y de todo lo que lo importa). Si nada lo nombra, se ignora con nota. Las fuentes (`assets/fonts/`) y cualquier otro tipo bajo `assets/` corren todo, porque cambian el render de todos los goldens.
- **Textos de l10n** (`lib/l10n/*.arb`): el impacto lo llevan `app_localizations*.dart`, que se versionan. Si el diff trae el `.arb` junto con `lib/l10n/app_localizations.dart`, el `.arb` se ignora y la selección sale de los `.dart` generados. Un `.arb` sin su código regenerado corre todo (el diff está incompleto: falta `flutter gen-l10n`). Todo cambio en un `.arb` suma además las pruebas de `test/nucleo/l10n/`, que leen el `.arb` del disco.

Un cambio de UI trae así solo su prueba y sus goldens. Quien actualiza goldens ejecuta únicamente las pruebas listadas, nunca una carpeta entera ni la suite.

### Dónde se validan los goldens

Los goldens se generan y comparan **solo en macOS** (ADR 0019): las pruebas los saltan fuera de macOS (`skip: !Platform.isMacOS`), así que los jobs de Linux no los ven. **Desde el 2026-12-10 GitHub no los corre**: el runner macOS dejaba los PR en espera más de una hora por falta de máquina, así que se retiró el job `goldens-macos` y el check requerido `flutter-tests` ya no depende de ellos. **La referencia es la Mac local de quien cambia la UI.**

`bin/verify` corre en la Mac las pruebas afectadas, y con ellas los goldens afectados, con la tolerancia de `test/flutter_test_config.dart`: cuenta como distinto solo el píxel que cambia más de 8 niveles en algún canal (`umbralCanalGoldenLocal`) y se tolera hasta el 0,3 % de esos píxeles (`toleranciaGoldenLocal`). Otra Mac difiere en los desenfoques sobre fotos y algunas sombras, nunca en texto ni layout; con `CI=true` se compara exacto.

`bin/tests-goldens [rutas]` filtra, de las pruebas dadas, las que comparan goldens (con `matchesGoldenFile` o con los helpers `golden(tester, ...)` y `esperarGolden(tester, ...)`); sin argumentos lista todas.

**Cómo se regeneran.** Antes de abrir el PR de un cambio de UI, en la Mac:

1. `bin/verify` y, si un golden falla, se mira `_isolatedDiff.png` (en `test/**/failures/`): una diferencia es un cambio real de la interfaz, nunca de plataforma.
2. Si el cambio es el esperado, `bin/tests-goldens --actualizar` regenera los goldens de las pruebas afectadas (o `bin/tests-goldens --actualizar <rutas>` solo las dadas).
3. Se revisan los PNG y se commitean en el mismo PR.

Como GitHub no valida los goldens, la revisión del PNG nuevo es responsabilidad de quien lo commitea.

### Humo mínimo (corre siempre)

- `test/arquitectura/importaciones_test.dart`: reglas de importación (`nucleo/` no depende de `features/` y `cliente/` no se mezcla con `operador/`).
- `test/arquitectura/estructura_flavors_test.dart`: carpetas de función declaradas en `lib/cliente/` y `lib/operador/`.
- `test/arquitectura/flujos_compartidos_test.dart`: los flujos compartidos viven una sola vez en `nucleo/`, con su lista de deudas (ADR 0060).
- `test/arquitectura/nucleo_compartido_test.dart`: `lib/nucleo/` contiene solo lo que usan las dos apps.
- `test/arquitectura/reglas_flavors_test.dart`: reglas de importación entre flavors.
- `test/tool/selector_test.dart`: el propio selector.
- `test/nucleo/l10n/redaccion_neutra_test.dart`: la redacción de `lib/l10n/app_es.arb`. Lee el `.arb` del disco sin importarlo, así que el grafo de imports no la alcanza; corre siempre para que un texto prohibido no entre en verde (menos de 1 s de prueba, unos 25 s con la compilación).
- `test/nucleo/ui/tokens_sin_sueltos_test.dart`: ningún color ni radio suelto fuera de `lib/nucleo/ui/` (`Color(0x…)`, `Colors.*`, `ColoresCampo.*`, ADR 0060). Recorre `lib/` en disco sin importarlo.

Todo `*_test.dart` de `test/arquitectura/` va en el humo (lo vigila `test/tool/selector_test.dart`): esas pruebas recorren `lib/` en disco sin importarlo y el grafo de imports no las alcanza.

La lista está en `pruebasHumo` de `tool/selector/selector.dart`. Si falta alguna de esas pruebas en disco, el selector devuelve la suite completa.

### Cuándo corre todo

El selector devuelve la suite completa si el diff toca:

- `pubspec.lock`, `pubspec.yaml` o `analysis_options.yaml`.
- `config/`.
- `.github/`, `bin/` o `tool/`.
- `test/fixtures/`, `assets/fonts/` o cualquier `.dart` de `test/` que no sea una prueba (helpers compartidos).
- Cualquier archivo que no sepa clasificar (por ejemplo un asset que no es imagen ni fuente, o un `.png` de `test/` fuera de `goldens/`).

También corre todo si no puede calcular el diff (por ejemplo, un clon sin `origin/develop`).

## Uso local

```
bin/verify                   # lo afectado
bin/verify --todo            # todo
bin/verify --base develop    # otra base para el diff
bin/verify --listar          # imprime qué correría (modo, motivo y pruebas), sin ejecutar
bin/tests-afectados          # solo imprime las pruebas (o TODO)
bin/tests-afectados --listar # lo mismo, con encabezado de modo y motivo
bin/tests-afectados --solo-dart
```

Antes de correr pruebas se lista la selección con `bin/verify --listar`. Si cae a TODO o pasa de unos 30 archivos, se acota por ruta en vez de correr la carpeta entera. `bin/tests-afectados` explica su decisión por stderr (`selector: ...`, más una línea `nota` por cada archivo ignorado).

## Turnos de prueba

`bin/probar` da un turno a la vez en toda la máquina. `PROBAR_TURNOS=N` (por defecto 1, sin cambios) permite N comandos a la vez con candados `turno-1` a `turno-N`. Solo es seguro si los probadores corren listas disjuntas (rutas de archivo distintas, sin goldens ni `build_runner` en común) y la máquina aguanta la carga. Una prueba espera turno hasta `PROBAR_ESPERA_MAX` segundos (1800 por defecto).

## Ramas

El CI y el auto-merge no filtran por nombre de rama: aceptan `feature/*`, `fix/*` y `bugfix/*` por igual (lo único que cuenta es la base, `develop` o `master`). `bin/ciclo` abre PR desde cualquier rama que no sea `develop` ni `master`.

## Medición y presupuesto

Cada job de pruebas publica en el resumen del job, con `tool/resumen_pruebas.dart` a partir del reporter JSON de `flutter test`:

- tiempo total (reloj),
- tiempo acumulado por carpeta (`test/features/<feature>`, `test/nucleo/<módulo>`),
- las 10 pruebas más lentas.

Si el total supera el presupuesto, el resumen lo marca y emite un `::warning::`. Los presupuestos se configuran con las variables del repositorio `PRESUPUESTO_AFECTADOS_SEG` (600 por defecto) y `PRESUPUESTO_COMPLETO_SEG` (900 por defecto). Superarlos no hace fallar el CI: es una alerta para recortar o repartir.

El job `detectar` escribe en su resumen el modo elegido, el motivo y la lista de pruebas.

## Nocturno

El `schedule` corre sobre `develop` (el job hace checkout de esa rama, porque GitHub lee el workflow de la rama por defecto). Si el agregador `flutter-tests` no queda en `success`, `issue-nocturno` abre un issue con la etiqueta `ci-nocturno`, o comenta en el que ya esté abierto.

## Cómo forzar la suite completa en un PR

Poner la etiqueta `full-ci` al PR dispara de nuevo el CI en modo completo y cancela la corrida anterior.

### Las demás etiquetas no corren nada

`ci.yml` escucha `labeled` solo por `full-ci`. Dependabot pone varias etiquetas al abrir el PR; antes cada una lanzaba una corrida del mismo SHA, se cancelaban entre sí y dejaban un `flutter-tests` en rojo aunque la corrida válida pasara (PR #503, #504 y #505). Ahora:

| Evento | Corrida de `CI` |
|---|---|
| Abrir el PR con N etiquetas | una corrida real; N corridas con todos los jobs en `skipped`, cada una en su grupo de concurrencia |
| Push nuevo (`synchronize`) | corre sobre el SHA nuevo y cancela la del anterior |
| Etiqueta `full-ci` | corre la suite completa y cancela la corrida en curso del PR |
| Cualquier otra etiqueta | todos los jobs en `skipped`; no cancela nada |

`auto-merge.yml` acompaña esa regla: al elegir el `flutter-tests` del SHA descarta los `skipped` y los de corridas canceladas, espera a que la corrida elegida termine y solo fusiona con `success`. Si no queda ninguno válido, sigue esperando. El aviso de un `CI` omitido o cancelado va a un grupo de concurrencia propio, para no cortar el sondeo del head vigente.

El ruleset exige `flutter-tests` y GitHub acepta un check requerido en `skipped`. Por eso, en las corridas de etiquetas ajenas el agregador omitido no se llama `flutter-tests`: así no tapa un fallo real del mismo SHA.

Un job nuevo de `ci.yml` que no dependa de `detectar` tiene que repetir su condición `if:`; sin ella correría con cada etiqueta.

## Otros jobs

`build-android` y `build-ios` (un job por flavor, informativos, no requeridos) **no corren** en PR, push ni en el nocturno: el proyecto está en desarrollo y el dueño decidió no gastar minutos de CI en compilar la app (decisión del 2026-12-08). Los jobs siguen definidos en `ci.yml` con una condición `if:` y solo se habilitan a mano: *Actions > CI > Run workflow* con `builds` en `true` (por defecto `false`); aun así respetan el modo del selector (completo o diff que toca `android/`, `assets/`, `pubspec*`, `lib/main_*.dart` o `flavor.dart`). Para volver a activarlos en PR y nocturno, se quita del `if:` la condición `github.event_name == 'workflow_dispatch' && inputs.builds == true`. El agregador `flutter-tests` no depende de ellos, así que saltarlos no afecta la integración ni el auto-merge.

`seguridad` (llama a `.github/workflows/seguridad.yml`: gitleaks, OSV-Scanner sobre `pubspec.lock`, cadena del pipeline y coherencia de los ADR) corre en todo PR, sin depender del selector, y entra al agregador `flutter-tests`: si falla, el PR no se integra (ADR 0031).

## Mantenimiento

- Una zona nueva cuyo cambio deba correr todo se agrega a `prefijosCorreTodo` o `archivosCorreTodo` en `tool/selector/selector.dart`, con su caso en `test/tool/selector_test.dart`.
- Un cambio en el selector o en `bin/` corre la suite completa, por estar en la lista de arriba.
