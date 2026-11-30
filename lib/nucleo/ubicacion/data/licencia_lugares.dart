import 'package:flutter/foundation.dart';

/// Suma la atribución del índice de lugares (GeoNames, CC BY 4.0) a la
/// lista de licencias de «Acerca de la app». Se llama una vez al arrancar la
/// app que tiene el buscador de lugares.
void registrarLicenciaLugares() {
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['GeoNames'],
        'Datos de lugares de Bolivia (provincias, municipios y localidades) '
        'del buscador del mapa: GeoNames (https://www.geonames.org/), con '
        'licencia Creative Commons Atribución 4.0 Internacional (CC BY 4.0, '
        'https://creativecommons.org/licenses/by/4.0/). Filtrados y '
        'recortados para la app.',
      ),
    ),
  );
}
