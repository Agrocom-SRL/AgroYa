import '../domain/legal.dart';

/// Versiones legales del modo demo (ADR 0010) y de las pruebas: sin red,
/// con la versión `2026-3` y direcciones de ejemplo.
class LegalDemo
    implements
        LegalRepositorio,
        ReaceptacionLegalRepositorio,
        DocumentosLegalesRepositorio {
  LegalDemo({this.latencia = Duration.zero, VersionesLegales? vigentes})
    : _vigentes = vigentes ?? vigentesDemo;

  /// Las vigentes de la demo.
  static const vigentesDemo = VersionesLegales(
    terminos: DocumentoLegal(
      version: '2026-3',
      vigenteDesde: '2026-11-30',
      url: 'https://app.agroya.com.bo/terminos',
    ),
    privacidad: DocumentoLegal(
      version: '2026-3',
      vigenteDesde: '2026-11-30',
      url: 'https://app.agroya.com.bo/privacidad',
    ),
    edadMinima: 18,
    contacto: ContactoSoporte(
      correo: 'soporte@agrocom.com.bo',
      telefono: '+591 2 2400000',
    ),
  );

  /// Las que la demo devuelve con un `422 version_legal_desactualizada`
  /// simulado: los términos subieron a `2026-4`.
  static const vigentesNuevasDemo = VersionesLegales(
    terminos: DocumentoLegal(
      version: '2026-4',
      vigenteDesde: '2026-12-01',
      url: 'https://app.agroya.com.bo/terminos',
    ),
    privacidad: DocumentoLegal(
      version: '2026-3',
      vigenteDesde: '2026-11-30',
      url: 'https://app.agroya.com.bo/privacidad',
    ),
    edadMinima: 18,
  );

  final Duration latencia;
  final VersionesLegales _vigentes;

  @override
  Future<VersionesLegales> vigentes() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    return _vigentes;
  }

  /// La demo siempre está al día.
  @override
  Future<LegalPendiente?> pendiente() async => null;

  @override
  Future<void> aceptar(LegalPendiente pendiente) async {}

  /// Un texto de ejemplo con la versión de la demo, para cualquier clave.
  @override
  Future<TextoLegal> documento(String clave) async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    return TextoLegal(
      clave: clave,
      version: _vigentes.terminos.version,
      vigenteDesde: _vigentes.terminos.vigenteDesde,
      titulo: 'Documento de demostración',
      introduccion: const [
        'Este texto es de la demo. En la app conectada ves la versión vigente.',
      ],
      secciones: const [
        SeccionLegal(
          titulo: 'Sección de ejemplo',
          parrafos: ['Un párrafo de ejemplo.'],
          items: ['Un punto de ejemplo.'],
        ),
      ],
    );
  }
}
