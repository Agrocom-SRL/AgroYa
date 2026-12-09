import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../colores_campo.dart';
import '../paleta_campo.dart';
import '../sobre_foto_campo.dart';
import '../tokens_campo.dart';
import 'icono_agrocom.dart';
import 'logo_agroya.dart';

/// Para quién es la app que se está viendo. El flavor lo fija y no hay
/// selector de rol (ADR 0021): este valor solo decide cómo se rotula.
enum RolApp {
  operador,
  cliente;

  /// Ícono de Material del distintivo: el despegue para el operador, el
  /// tractor para el cliente (el productor).
  IconData get icono => switch (this) {
    operador => Icons.flight_takeoff_rounded,
    cliente => Icons.agriculture_rounded,
  };

  /// «Operador» o «Cliente».
  String distintivo(AppLocalizations l10n) => switch (this) {
    operador => l10n.marcaDistintivoOperador,
    cliente => l10n.marcaDistintivoCliente,
  };

  /// «AgroYa, app para operadores» o «AgroYa, app para clientes».
  String etiquetaSemantica(AppLocalizations l10n) => switch (this) {
    operador => l10n.marcaEtiquetaOperador,
    cliente => l10n.marcaEtiquetaCliente,
  };
}

/// Píldora con el ícono y el nombre del rol («Operador» / «Cliente»): lo que
/// dice a primera vista para quién es esta app. No depende solo del color: lleva
/// ícono y texto.
///
/// Con [sobreFoto] usa texto blanco sobre un fondo oscuro translúcido, para
/// ir encima de las portadas con foto.
class DistintivoRol extends StatelessWidget {
  const DistintivoRol({
    required this.rol,
    this.sobreFoto = false,
    this.sobreNaranja = false,
    super.key,
  });

  final RolApp rol;
  final bool sobreFoto;

  /// Va sobre el naranja de marca: relleno de tinta oscura y texto blanco.
  final bool sobreNaranja;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final fondo = sobreNaranja
        ? ColoresCampo.grafitoCliente
        : sobreFoto
        ? SobreFotoCampo.fondoDistintivo
        : paleta.acento;
    final contenido = sobreNaranja || sobreFoto
        ? SobreFotoCampo.texto
        : paleta.sobreAcento;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(RadioCampo.capsula),
        border: sobreFoto ? Border.all(color: SobreFotoCampo.texto) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.m,
          vertical: EspaciadoCampo.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                rol.icono,
                size: TamanoIconoCampo.chico,
                color: contenido,
              ),
            ),
            const SizedBox(width: EspaciadoCampo.xs),
            Flexible(
              child: Text(
                rol.distintivo(l10n),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: contenido,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Marca de la app: el nombre «AgroYa» con el distintivo del rol debajo
/// («Operador» o «Cliente») y, a la izquierda, el ícono del rol. Es lo que
/// encabeza la portada, el ingreso y el registro, para que las dos apps se
/// distingan sin mostrar un selector de rol.
///
/// Con [compacto] reduce el tamaño para el encabezado de un formulario largo.
/// Muestra el símbolo de AgroYa, el mismo en las dos apps. Con [conLogo] lo
/// muestra más grande; lo usa «Acerca de».
/// Un lector de pantalla lo anuncia como una sola frase.
class EncabezadoDeMarca extends StatelessWidget {
  const EncabezadoDeMarca({
    required this.rol,
    this.compacto = false,
    this.sobreFoto = false,
    this.conLogo = false,
    this.reducido = false,
    this.sobreNaranja = false,
    super.key,
  });

  /// Va sobre el naranja de marca (las ondas del acceso): nombre en tinta
  /// oscura (5,4:1 sobre el naranja), símbolo sobre una pastilla clara y
  /// distintivo oscuro.
  final bool sobreNaranja;

  /// Solo el símbolo y el distintivo, sin el nombre: para cuando falta alto
  /// (texto ampliado al 200 %).
  final bool reducido;

  final RolApp rol;
  final bool compacto;
  final bool sobreFoto;
  final bool conLogo;

  /// Alto del símbolo cuando [conLogo] está activo.
  static const double ladoLogo = 88;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final colorTexto = sobreNaranja
        ? ColoresCampo.grafitoCliente
        : sobreFoto
        ? SobreFotoCampo.texto
        : paleta.texto;
    Widget simbolo(double alto) {
      final logo = SimboloAgroYa(
        key: const Key('marca-logo'),
        alto: alto,
        sobreOscuro: sobreFoto,
      );
      if (!sobreNaranja) return logo;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: SobreFotoCampo.texto,
          borderRadius: BorderRadius.circular(RadioCampo.chip),
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.xs),
          child: logo,
        ),
      );
    }

    if (reducido) {
      return Semantics(
        container: true,
        header: true,
        label: rol.etiquetaSemantica(l10n),
        excludeSemantics: true,
        child: Row(
          children: [
            simbolo(ObjetivoTactilCampo.minimo / 1.5),
            const SizedBox(width: EspaciadoCampo.s),
            Flexible(
              child: DistintivoRol(
                rol: rol,
                sobreFoto: sobreFoto,
                sobreNaranja: sobreNaranja,
              ),
            ),
          ],
        ),
      );
    }
    final medida = compacto
        ? ObjetivoTactilCampo.minimo
        : ObjetivoTactilCampo.campo;
    return Semantics(
      container: true,
      header: true,
      label: rol.etiquetaSemantica(l10n),
      excludeSemantics: true,
      child: Row(
        children: [
          // El mismo símbolo en las dos apps; el rol lo dice el distintivo.
          simbolo(conLogo ? ladoLogo : medida),
          const SizedBox(width: EspaciadoCampo.m),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // El nombre es una sola palabra: con el texto muy ampliado en
                // un teléfono angosto se achica para caber, nunca se parte.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.marcaNombre,
                    maxLines: 1,
                    softWrap: false,
                    style: (compacto ? texto.titleLarge : texto.headlineMedium)
                        ?.copyWith(
                          color: colorTexto,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xs),
                DistintivoRol(
                  rol: rol,
                  sobreFoto: sobreFoto,
                  sobreNaranja: sobreNaranja,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
