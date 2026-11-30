# Procedencia de los datos de `assets/datos/`

## `lugares_bolivia.json` — índice del buscador de lugares del mapa

| Dato | Valor |
|---|---|
| Fuente | [GeoNames](https://www.geonames.org/), volcado de Bolivia `https://download.geonames.org/export/dump/BO.zip` y `admin2Codes.txt` (descargados el 30/11/2026) |
| Licencia | [Creative Commons Atribución 4.0 (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/) |
| Atribución | «Datos de lugares: GeoNames (geonames.org), CC BY 4.0». Se muestra en Perfil › ⋮ › Acerca de la app › Licencias (`registrarLicenciaLugares`, `lib/nucleo/ubicacion/data/licencia_lugares.dart`). |
| Cambios | Filtrado y recortado (ver abajo); nombres con tildes recuperados de los nombres alternos de la misma fuente; el punto de la provincia Germán Busch, mal ubicado en el volcado, reemplazado por la mediana de sus municipios. |
| Peso | 32,6 KB, 680 lugares |

Qué entra: provincias (`ADM2`, 112), municipios (`ADM3`, 369, juntando las dos fichas que el volcado trae de muchos municipios) y localidades pobladas (`PPL*` con población declarada mayor que 0, o capitales `PPLA*`/`PPLC`; 199). Cada lugar lleva su nombre, tipo, latitud y longitud con 4 decimales, la provincia (la del volcado o, si falta, la del lugar con provincia más cercano del mismo departamento a menos de 15 km; si no hay, queda sin provincia) y el departamento, y la población declarada (para ordenar).

Formato (JSON compacto, lo lee `BuscadorLugaresAsset.leerLugares`):

```json
{
  "fuente": "GeoNames (geonames.org), CC BY 4.0",
  "departamentos": ["Chuquisaca", "..."],
  "provincias": [["Ángel Sandoval", 7], "..."],
  "lugares": [["San Matías", 2, -16.3597, -58.4004, 92, 7, 6352], "..."]
}
```

Un lugar es `[nombre, tipo (0 provincia, 1 municipio, 2 localidad), latitud, longitud, índice de provincia o -1, índice de departamento, población]`.

Para regenerarlo: descargar `BO.zip` y `admin2Codes.txt` de GeoNames en una carpeta temporal (fuera del repo) y filtrarlos con el mismo criterio. El índice no se edita a mano.
