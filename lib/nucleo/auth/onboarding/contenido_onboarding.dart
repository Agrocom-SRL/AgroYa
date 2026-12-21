import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';

/// Una página de la presentación inicial: título, texto y foto.
class PaginaOnboarding {
  const PaginaOnboarding({
    required this.titulo,
    required this.detalle,
    required this.foto,
    required this.fotoAncha,
  });

  /// Textos ya traducidos.
  final String Function(AppLocalizations l10n) titulo;
  final String Function(AppLocalizations l10n) detalle;

  /// Foto en teléfono vertical y foto en pantalla ancha (iPad, horizontal).
  final String foto;
  final String fotoAncha;
}

/// Lo que cambia la presentación inicial de una app a otra (ADR 0060,
/// fase 1b): el distintivo de la app y sus páginas. El carrusel, los velos y
/// las acciones son los mismos; cada app declara el suyo en su `di/` y lo
/// pasa por `ConfiguracionDeApp`.
class ContenidoOnboarding {
  const ContenidoOnboarding({required this.rol, required this.paginas});

  final RolApp rol;

  /// Al menos una.
  final List<PaginaOnboarding> paginas;
}
