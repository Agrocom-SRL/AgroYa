import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'aviso.dart';
import 'canal_aviso.dart';
import 'categoria_aviso.dart';

/// Nombre, descripción e ícono de cada canal. El `switch` es exhaustivo: un
/// canal nuevo no compila hasta tener su texto (ADR 0022).
extension TextosCanalAviso on CanalAviso {
  String nombre(AppLocalizations l10n) => switch (this) {
    CanalAviso.nuevasSolicitudes => l10n.avisosCanalNuevasSolicitudes,
    CanalAviso.ofertas => l10n.avisosCanalOfertas,
    CanalAviso.mensajes => l10n.avisosCanalMensajes,
    CanalAviso.cuenta => l10n.avisosCanalCuenta,
  };

  String descripcion(AppLocalizations l10n) => switch (this) {
    CanalAviso.nuevasSolicitudes => l10n.avisosCanalNuevasSolicitudesDetalle,
    CanalAviso.ofertas => l10n.avisosCanalOfertasDetalle,
    CanalAviso.mensajes => l10n.avisosCanalMensajesDetalle,
    CanalAviso.cuenta => l10n.avisosCanalCuentaDetalle,
  };

  IconData get icono => switch (this) {
    CanalAviso.nuevasSolicitudes => Icons.map_outlined,
    CanalAviso.ofertas => Icons.request_quote_outlined,
    CanalAviso.mensajes => Icons.chat_bubble_outline_rounded,
    CanalAviso.cuenta => Icons.verified_user_outlined,
  };
}

/// El ícono de un aviso en la bandeja: el de su canal, salvo los tipos que
/// hablan de otra cosa.
extension IconoDeAviso on Aviso {
  IconData get icono => switch (tipo) {
    'dron_principal_cambiado' => Icons.flight_rounded,
    _ => canal.icono,
  };
}

/// Nombre y descripción de cada categoría de aviso para el canal de Android
/// (el sistema los muestra en sus ajustes). La pantalla de preferencias pinta
/// los textos que entrega el servidor; estos son los del canal, que existen
/// antes de pedir nada a la red. El `switch` es exhaustivo.
extension TextosCategoriaAviso on CategoriaAviso {
  String nombre(AppLocalizations l10n) => switch (this) {
    CategoriaAviso.nuevasSolicitudes => l10n.avisosCategoriaNuevasSolicitudes,
    CategoriaAviso.ofertasRecibidas => l10n.avisosCategoriaOfertasRecibidas,
    CategoriaAviso.estadoDeMisOfertas => l10n.avisosCategoriaEstadoDeMisOfertas,
    CategoriaAviso.cambiosDeSolicitud => l10n.avisosCategoriaCambiosDeSolicitud,
    CategoriaAviso.adjudicacion => l10n.avisosCategoriaAdjudicacion,
    CategoriaAviso.cancelaciones => l10n.avisosCategoriaCancelaciones,
    CategoriaAviso.rescisiones => l10n.avisosCategoriaRescisiones,
    CategoriaAviso.mensajes => l10n.avisosCategoriaMensajes,
    CategoriaAviso.trabajo => l10n.avisosCategoriaTrabajo,
    CategoriaAviso.cuenta => l10n.avisosCategoriaCuenta,
    CategoriaAviso.soporte => l10n.avisosCategoriaSoporte,
  };

  String descripcion(AppLocalizations l10n) => switch (this) {
    CategoriaAviso.nuevasSolicitudes =>
      l10n.avisosCategoriaNuevasSolicitudesDetalle,
    CategoriaAviso.ofertasRecibidas =>
      l10n.avisosCategoriaOfertasRecibidasDetalle,
    CategoriaAviso.estadoDeMisOfertas =>
      l10n.avisosCategoriaEstadoDeMisOfertasDetalle,
    CategoriaAviso.cambiosDeSolicitud =>
      l10n.avisosCategoriaCambiosDeSolicitudDetalle,
    CategoriaAviso.adjudicacion => l10n.avisosCategoriaAdjudicacionDetalle,
    CategoriaAviso.cancelaciones => l10n.avisosCategoriaCancelacionesDetalle,
    CategoriaAviso.rescisiones => l10n.avisosCategoriaRescisionesDetalle,
    CategoriaAviso.mensajes => l10n.avisosCategoriaMensajesDetalle,
    CategoriaAviso.trabajo => l10n.avisosCategoriaTrabajoDetalle,
    CategoriaAviso.cuenta => l10n.avisosCategoriaCuentaDetalle,
    CategoriaAviso.soporte => l10n.avisosCategoriaSoporteDetalle,
  };
}
