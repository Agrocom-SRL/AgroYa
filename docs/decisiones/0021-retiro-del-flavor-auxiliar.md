# ADR 0021 — Retiro del flavor `auxiliar`

**Estado:** Aceptada; el punto 2 se concreta en el ADR 0024 (cada app admite un solo tipo de cuenta y el login lo declara) · **Reemplaza:** ADR 0005 (selector de rol del flavor `auxiliar`) y la parte de ADR 0009 que define tres superficies.

## Contexto

El flavor `auxiliar` nació para el ayudante del operador en el lote: registraba mezclas y evidencias. El sistema actual es más simple: el cliente publica con un precio por hectárea, los operadores aceptan o contraofertan, y el operador ve su contrato (ADR 0018 y 0030). Ya no hay un trabajo propio del auxiliar que justifique una app, un selector de rol ni un modo de uso distinto del operador.

## Decisión

1. **Quedan dos flavors:** `cliente` y `operador`. Se retiran `lib/auxiliar/`, `lib/main_auxiliar.dart`, el flavor de Gradle, el esquema y los `xcconfig` de iOS, el job de CI y las referencias en scripts y documentación.
2. **Se retira el selector de rol** (ADR 0005). El flavor fija la superficie y no se pregunta nada. (Cómo valida el login el tipo de cuenta: ADR 0024.)
3. **El auxiliar deja de ser un usuario de la app.** El operador no registra auxiliares en la app ni los ve en su equipo; las pantallas de «Elige tu rol» y «Tu equipo» del diseño quedan en Cliente y Operador, y en dron.
4. **Lo que solo el auxiliar escribía no se guarda localmente.** La app es en línea (ADR 0030).
5. **El contrato de `agrocom-api` no cambia aquí.** El rol `auxiliar` puede seguir existiendo en el servidor; retirarlo allá es una decisión del repo de la API. La app deja de ofrecerlo y debe tolerar que el servidor lo devuelva.

## Alternativas descartadas

- **Conservar el flavor oculto:** deja código sin uso, un job de CI y una superficie que probar.
- **Mantener al auxiliar como dato del equipo del operador:** sumaría pantallas y aprobaciones sin que nadie las use en el lote.

## Consecuencias

- Las invariantes del lote en `CLAUDE.md` pasan a hablar solo del operador (un solo rol escritor por tipo de registro sigue valiendo).
- `CLAUDE.md`, `docs/vision.md`, README y el plan de sprints pasan a dos flavors.
- Los goldens y capturas del auxiliar se eliminan.
