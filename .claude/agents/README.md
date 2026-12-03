# Agentes especializados de `agrocom-field`

Quince subagentes de la app del marketplace de fumigación con drones: dos flavors (`cliente` y `operador`, los dos en línea; ADR 0030) sobre una sola base de código. Mismo criterio que `agrocom-api` (ver `.claude/agents/README.md` de ese repo).

La decisión de modelo vive en el frontmatter de cada agente. Ninguno fija un modelo superior a `claude-sonnet-5` salvo decisión explícita del dueño; `ui-movil-premium` es el candidato natural si se quiere un modelo de mayor capacidad para el diseño.

Los skills que los agentes cargan: `marketplace-politicas`, `diseno-movil-flutter`, `contrato-api`, `ciclo-segundo-plano`, `verificacion` y `flujo-git-pr`.

## Producto y confianza (modelo mediano: `claude-sonnet-5`)

| Agente | Cuándo usarlo |
|---|---|
| `producto-marketplace` | Reglas de negocio, roles, precio, calificaciones, aprobaciones y backlog |
| `negociacion-ofertas` | Negociación: precio por hectárea, ofertas, contraofertas, adjudicación y vigencias |
| `confianza-seguridad` | Verificación de proveedores, abuso, privacidad, seguridad de apps y API |

## Juicio técnico (modelo mediano: `claude-sonnet-5`)

| Agente | Cuándo usarlo |
|---|---|
| `arquitectura-flutter` | Encaje de código entre `nucleo/` y `features/`, ADR propio de este repo |
| `logica-offline` | Lógica de dominio y repositorios en línea (nombre histórico; propuesto renombrar a `logica-dominio`) |
| `modelo-datos-flutter` | Modelos y DTOs del contrato y fixtures |
| `migracion-esquema` | Sin propósito vigente; propuesto eliminar |
| `ui-movil-premium` | Sistema de diseño y excelencia visual en Android, iOS e iPad |
| `orquestador-flutter` | Decide qué agentes delegar y en qué orden |
| `validador-flutter` | Revisa el trabajo contra `CLAUDE.md` y ADR 0005 antes de cerrar |

## Ejecución (modelo económico: `claude-haiku-4-5-20251001`)

| Agente | Cuándo usarlo |
|---|---|
| `flutter-ui` | Ensambla pantallas con el sistema de diseño ya definido |
| `qa-visual` | Goldens, capturas en simulador y emulador, contraste |
| `estandares-flutter` | Estilo, naming, tests y commits |
| `distribucion-flutter` | CI/CD, flavors, versionado y publicación |
| `memoria-contexto-flutter` | Estado de continuidad entre sesiones |

## Cómo delegar entre ellos

- Tarea de una sola capa: agente directo (por ejemplo, una tabla nueva va a `modelo-datos-flutter`).
- Tarea que cruza capas o flavors: pasá primero por `orquestador-flutter`, que arma la cadena. Una pantalla nueva recorre `producto-marketplace` → `modelo-datos-flutter` → `logica-offline` → `ui-movil-premium` → `flutter-ui` → `qa-visual` → `validador-flutter`, con `confianza-seguridad` cuando hay datos personales, ubicación, fotos o tokens.
- Todo cambio no trivial termina en `validador-flutter`; todo cambio visual, además, en `qa-visual`.
- Un cambio de contrato con el servidor se coordina con `agrocom-api` según el skill `contrato-api`.

## Lo que estos agentes nunca deciden solos

Una regla de negocio nueva (cómo se negocia un servicio, qué calificación ve quién, qué se muestra antes de adjudicar) la propone `producto-marketplace` como decisión revisable y se documenta; ningún agente de implementación la inventa. Lo mismo vale para la negociación de ofertas (`negociacion-ofertas`). La especificación funcional vive en `agrocom-api`.
