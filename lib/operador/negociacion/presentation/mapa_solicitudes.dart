import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/ambito_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/capa_mapa_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_google_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_lote.dart';
import 'package:agroya/nucleo/marketplace/ui/mapa_no_disponible_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';

part 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_google.dart';

/// Centro de Santa Cruz de la Sierra, para cuando todavía no hay solicitudes.
const _centroSantaCruz = GeoPunto(-17.7833, -63.1821);

/// ¿La solicitud deja de recibir ofertas hoy? Compara el día calendario de
/// `vence_en` con el de [ahora] (el reloj lo inyecta quien llama).
bool venceHoy(SolicitudAbierta s, DateTime ahora) {
  final v = s.venceEn?.toLocal();
  if (v == null) return false;
  final hoy = ahora.toLocal();
  return v.year == hoy.year && v.month == hoy.month && v.day == hoy.day;
}

/// ¿La solicitud pide atención? Urgente (lo declara el cliente y lo manda el
/// servidor) o que vence hoy. Es lo único del inicio del operador que va en
/// ámbar, junto al contador de la campana y la acción principal de la hoja.
bool pideAtencion(SolicitudAbierta s, DateTime ahora) =>
    s.urgente || venceHoy(s, ahora);

/// Mapa a sangre con un pin de precio por solicitud abierta, en el punto que
/// marcó el cliente; nunca se dibuja el contorno del lote.
///
/// Verde = abierta, ámbar = urgente o vence hoy (DESIGN.md §3, el 10 % de
/// ámbar del inicio). Un pin no se comunica solo con color: lleva el precio
/// escrito en mono y, si vence hoy, la palabra «hoy»; si es urgente, el
/// signo de admiración. El pin elegido crece y lleva un anillo grueso en el
/// color del texto.
///
/// Se dibuja sobre Google Maps ([_MapaSolicitudesGoogle]); sin Google Maps
/// (sin clave, fuera de Android e iOS, bajo `flutter test`) muestra la
/// tarjeta «Mapa no disponible».
class MapaSolicitudes extends StatelessWidget {
  const MapaSolicitudes({
    required this.solicitudes,
    required this.alSeleccionar,
    this.seleccionada,
    this.ahora,
    this.relleno = const EdgeInsets.all(EspaciadoCampo.xxxl),
    this.miUbicacion,
    this.tapadoAbajo = 0,
    this.alSeleccionarGrupo,
    super.key,
  });

  final List<SolicitudAbierta> solicitudes;
  final int? seleccionada;
  final ValueChanged<SolicitudAbierta> alSeleccionar;

  /// Al tocar un pin que agrupa varias solicitudes del mismo lugar. Sin él,
  /// se elige la primera.
  final ValueChanged<List<SolicitudAbierta>>? alSeleccionarGrupo;

  /// Reloj para decidir qué vence hoy; por defecto, la hora del dispositivo.
  final DateTime? ahora;

  /// Margen que se reserva al encuadrar (la búsqueda y la hoja inferior
  /// tapan parte del mapa).
  final EdgeInsets relleno;

  /// Dónde está el operador, solo si lo pidió con «Usar mi ubicación». Vive en
  /// memoria de la pantalla: no se guarda ni se envía.
  final GeoPunto? miUbicacion;

  /// Cuánto del borde inferior tapa lo que va encima (la esquina de la hoja):
  /// el logo de Google y el encuadre quedan por encima.
  final double tapadoAbajo;

  @override
  Widget build(BuildContext context) {
    if (!ConfiguracionMapa.usaGoogle()) return const MapaNoDisponibleCampo();
    final l10n = AppLocalizations.of(context);
    final ubicadas = [
      for (final s in solicitudes)
        if (s.ubicacion != null) s,
    ];
    return Semantics(
      label: l10n.proveedorNegociacionMapaSemantica(ubicadas.length),
      child: ClipRect(
        child: _MapaSolicitudesGoogle(
          solicitudes: ubicadas,
          seleccionada: seleccionada,
          ahora: ahora ?? DateTime.now(),
          relleno: relleno,
          tapadoAbajo: tapadoAbajo,
          miUbicacion: miUbicacion,
          alSeleccionar: alSeleccionar,
          alSeleccionarGrupo:
              alSeleccionarGrupo ?? (g) => alSeleccionar(g.first),
        ),
      ),
    );
  }
}

/// Distancia bajo la cual dos solicitudes comparten pin en el mapa. Las de un
/// mismo terreno traen el mismo centro; unos metros de diferencia (otro
/// terreno pegado) tampoco justifican dos pastillas encimadas.
const double metrosAgrupaPines = 30;

/// Agrupa las solicitudes ubicadas que están a menos de [metros] de la
/// primera de su grupo; conserva el orden de entrada y no descarta ninguna.
/// Las que no tienen ubicación no entran.
List<List<SolicitudAbierta>> agruparPorUbicacion(
  Iterable<SolicitudAbierta> solicitudes, {
  double metros = metrosAgrupaPines,
}) {
  final grupos = <List<SolicitudAbierta>>[];
  for (final s in solicitudes) {
    final u = s.ubicacion;
    if (u == null) continue;
    final grupo = grupos.where((g) {
      final b = g.first.ubicacion!;
      final dLat = (u.latitud - b.latitud) * 111320;
      final dLon =
          (u.longitud - b.longitud) *
          111320 *
          math.cos(b.latitud * math.pi / 180);
      return math.sqrt(dLat * dLat + dLon * dLon) <= metros;
    }).firstOrNull;
    if (grupo == null) {
      grupos.add([s]);
    } else {
      grupo.add(s);
    }
  }
  return grupos;
}

/// Medidas de la pastilla dibujada (con holgura).
const double _anchoPastilla = 92;
const double _altoPastilla = 30;
const int _maxIntentos = 12;

/// Cuánto crece el pin elegido.
const double _escalaActivoPin = 1.15;
