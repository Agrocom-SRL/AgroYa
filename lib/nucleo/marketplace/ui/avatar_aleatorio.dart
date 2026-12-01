import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'avatar_foto.dart';

/// Los parámetros de un avatar de avataaars (getavataaars.com), elegidos con
/// un hash del id de la cuenta: la misma cuenta siempre da el mismo avatar y
/// la URL lleva solo estos rasgos, nunca un nombre, teléfono ni foto. Solo hay
/// combinaciones sobrias (sin accesorios raros, ojos y boca amables).
class AvataaarsCuenta {
  const AvataaarsCuenta._(this.parametros);

  /// Rasgos del avatar de la cuenta [cuentaId].
  factory AvataaarsCuenta.de(String cuentaId) {
    var hash = _hash(cuentaId);
    String elegir(List<String> opciones) {
      final valor = opciones[hash % opciones.length];
      hash = (hash ~/ opciones.length) ^ (hash * 31 & 0xFFFFFF);
      return valor;
    }

    return AvataaarsCuenta._({
      'avatarStyle': 'Circle',
      'topType': elegir(_cabello),
      'accessoriesType': elegir(_accesorios),
      'hairColor': elegir(_colorCabello),
      'facialHairType': elegir(_barba),
      'clotheType': elegir(_ropa),
      'clotheColor': elegir(_colorRopa),
      'eyeType': elegir(const ['Default', 'Happy']),
      'eyebrowType': elegir(const ['Default', 'DefaultNatural', 'FlatNatural']),
      'mouthType': elegir(const ['Smile', 'Default']),
      'skinColor': elegir(_piel),
    });
  }

  final Map<String, String> parametros;

  /// La dirección del SVG: solo los rasgos del avatar.
  Uri get url => Uri.https('avataaars.io', '/', parametros);

  /// FNV-1a de 32 bits: estable entre ejecuciones y plataformas (a diferencia
  /// de `String.hashCode`).
  static int _hash(String texto) {
    var h = 0x811C9DC5;
    for (final unidad in texto.codeUnits) {
      h = ((h ^ unidad) * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  static const _cabello = [
    'ShortHairShortFlat',
    'ShortHairShortWaved',
    'ShortHairShortCurly',
    'ShortHairShortRound',
    'ShortHairTheCaesar',
    'ShortHairSides',
    'LongHairStraight',
    'LongHairBob',
    'LongHairBun',
    'LongHairCurvy',
  ];
  static const _accesorios = [
    'Blank',
    'Blank',
    'Blank',
    'Prescription01',
    'Prescription02',
  ];
  static const _colorCabello = [
    'Black',
    'BrownDark',
    'Brown',
    'Auburn',
    'Blonde',
    'SilverGray',
  ];
  static const _barba = [
    'Blank',
    'Blank',
    'Blank',
    'BeardLight',
    'BeardMedium',
  ];
  static const _ropa = [
    'BlazerShirt',
    'BlazerSweater',
    'CollarSweater',
    'Hoodie',
    'ShirtCrewNeck',
    'ShirtVNeck',
  ];
  static const _colorRopa = [
    'Blue02',
    'Blue03',
    'Gray02',
    'Heather',
    'PastelGreen',
    'Black',
  ];
  static const _piel = [
    'Light',
    'Pale',
    'Tanned',
    'Yellow',
    'Brown',
    'DarkBrown',
  ];
}

/// De dónde sale el dibujo del avatar. En pruebas se inyecta una fuente que
/// no toca la red.
abstract interface class FuenteAvatar {
  /// El avatar de [url] a [tamano]; mientras carga o si falla muestra
  /// [respaldo].
  Widget construir(Uri url, double tamano, Widget respaldo);
}

/// Descarga el SVG (flutter_svg lo guarda en su caché en memoria).
class FuenteAvatarRed implements FuenteAvatar {
  const FuenteAvatarRed();

  @override
  Widget construir(Uri url, double tamano, Widget respaldo) =>
      SvgPicture.network(
        url.toString(),
        width: tamano,
        height: tamano,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => respaldo,
        errorBuilder: (_, _, _) => respaldo,
      );
}

/// Sin red: queda el respaldo de iniciales.
class FuenteAvatarSinRed implements FuenteAvatar {
  const FuenteAvatarSinRed();

  @override
  Widget construir(Uri url, double tamano, Widget respaldo) => respaldo;
}

/// Cambia la [FuenteAvatar] de todo lo que cuelga de él.
class FuenteAvatarAmbito extends InheritedWidget {
  const FuenteAvatarAmbito({
    required this.fuente,
    required super.child,
    super.key,
  });

  final FuenteAvatar fuente;

  static FuenteAvatar de(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<FuenteAvatarAmbito>()
          ?.fuente ??
      const FuenteAvatarRed();

  @override
  bool updateShouldNotify(FuenteAvatarAmbito old) => fuente != old.fuente;
}

/// El avatar de una cuenta: su foto de perfil si la subió y, si no, un
/// avatar de avataaars fijo por cuenta. Debajo (mientras carga o sin red)
/// quedan las iniciales. Nunca usa la selfie ni el documento de la
/// verificación. Con [alTocar] es un botón de al menos [ladoTocable].
class AvatarCuenta extends StatelessWidget {
  const AvatarCuenta({
    required this.cuentaId,
    required this.iniciales,
    required this.etiqueta,
    this.fotoUrl,
    this.tamano = 48,
    this.alTocar,
    this.ladoTocable = 48,
    super.key,
  });

  /// Id de la cuenta: de él (y de nada más) sale el avatar.
  final String? cuentaId;
  final String iniciales;
  final String etiqueta;
  final String? fotoUrl;
  final double tamano;
  final VoidCallback? alTocar;
  final double ladoTocable;

  @override
  Widget build(BuildContext context) {
    final conFoto = fotoUrl != null && fotoUrl!.isNotEmpty;
    final respaldo = AvatarFoto(
      iniciales: iniciales,
      etiqueta: etiqueta,
      url: conFoto ? fotoUrl : null,
      tamano: tamano,
    );
    Widget avatar = respaldo;
    final id = cuentaId;
    if (!conFoto && id != null && id.isNotEmpty) {
      final url = AvataaarsCuenta.de(id).url;
      avatar = ClipOval(
        child: SizedBox.square(
          dimension: tamano,
          child: Stack(
            fit: StackFit.expand,
            children: [
              respaldo,
              FuenteAvatarAmbito.de(
                context,
              ).construir(url, tamano, const SizedBox.shrink()),
            ],
          ),
        ),
      );
    }
    if (alTocar == null) return ExcludeSemantics(child: avatar);
    return Semantics(
      button: true,
      label: etiqueta,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: SizedBox.square(
          dimension: ladoTocable < tamano ? tamano : ladoTocable,
          child: Center(child: avatar),
        ),
      ),
    );
  }
}
