---
name: contrato-api
description: Cómo se publica el contrato de API (openapi.yaml, generado en agroya-web) y cómo lo consume agrocom-field — cliente manual sobre dio, DTOs, manejo de errores y qué hacer cuando el contrato cambia. Usar antes de agregar, cambiar o depender de un endpoint.
---

# Contrato de API — del servidor a la app

## Quién escribe qué

- **El contrato lo genera `agroya-web`**, code-first: los atributos `OA\...` en los controllers, form requests y resources producen `docs/api/openapi.yaml` (ADR 0014 de ese repo, ruta local `/Applications/MAMP/htdocs/agroya-web`). Se regenera con `composer openapi` y se versiona. **Acá nunca se edita a mano.**
- **La app lo consume a mano** (ADR 0001 de este repo): `lib/nucleo/api/ApiClient` sobre `dio`, DTOs mapeados a mano en `mapeo_*.dart` (sin `freezed` ni `json_serializable`; dinero y hectáreas con `Decimal.tryParse`), errores mapeados a `ApiExcepcion` (`ApiExcepcionRed`, `ApiExcepcionServidor`, `ApiExcepcionDesconocida`). No se genera el cliente desde el YAML.

## Regla de dependencia

Solo los repositorios de `nucleo/` y de cada feature usan `ApiClient`. Un bloc o un widget que llama a `dio` es un error de arquitectura. En las dos apps el repositorio resuelve red con caché de lectura.

## Agregar o usar un endpoint

1. Leé la operación en `openapi.yaml` (payload, códigos de respuesta, esquemas). Si no está, el endpoint no existe: pedilo a `agroya-web` con una solicitud escrita en este repo (`docs/gestion/solicitud-api-<tema>.md`, con `Destino: agroya-web`) y anotá la falta en `docs/gestion/brechas-api.md`; allá el avance se sigue en `docs/gestion/estado-api.md`. No lo supongas.
2. Creá el DTO con los nombres del dominio tal como viajan (`hectareas_declaradas`, `uuid_cliente`). Dinero y hectáreas se parsean a decimal exacto, nunca a `double`.
3. Agregá el método al repositorio de la feature; no al bloc.
4. Escribí el test con un `dio` falso, incluyendo 401, 403, 404, 422 y corte de red.
5. Toda escritura es una llamada en línea con confirmación del servidor (ofertar, contraofertar, aceptar, rechazar, retirar, rescindir, finalizar, calificar); no hay outbox ni cola local (ADR 0030).

## Cuando el contrato cambia

1. Compará el `openapi.yaml` nuevo con el anterior (diff de git en `agroya-web`).
2. Cambio compatible (campo opcional nuevo): se adopta cuando haga falta.
3. Cambio incompatible (campo renombrado, tipo distinto, endpoint retirado): no hay endpoint de versión mínima (`GET /api/version` no existe en el contrato) ni base local que migrar (ADR 0030): se coordina con `agroya-web` para que el servidor acepte las dos formas mientras la versión anterior de la app siga en uso, y la app pasa a la nueva en el mismo cambio.
4. Un test de contrato mínimo por endpoint consumido (el DTO parsea un ejemplo del propio YAML) detecta el desvío antes de que llegue al campo.

## Qué nunca

- Editar `openapi.yaml` desde este repo.
- Inventar campos "porque seguro vienen".
- Dejar un cliente consumiendo un endpoint sin test de parseo.
- Guardar el token en preferencias planas: va en almacenamiento seguro (ver `confianza-seguridad`).
