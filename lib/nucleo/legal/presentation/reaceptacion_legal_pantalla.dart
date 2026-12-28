import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/boton_principal_marketplace.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/legal.dart';
import 'bloque_legal_registro.dart';
import 'reaceptacion_legal_cubit.dart';

/// «Antes de empezar»: la aceptación única de los términos y la privacidad en
/// el primer ingreso de una cuenta que creó otra persona (ADR 0065). Muestra solo lo
/// que el servidor dice que falta, con el enlace a cada documento, la acción
/// «Aceptar y continuar» y la salida «Cerrar sesión». Sin cerrar con atrás.
class ReaceptacionLegalPantalla extends StatelessWidget {
  const ReaceptacionLegalPantalla({
    required this.estado,
    required this.alAceptar,
    required this.alCerrarSesion,
    super.key,
  });

  final EstadoReaceptacion estado;
  final VoidCallback alAceptar;
  final VoidCallback alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final pendiente = estado.pendiente;
    final aceptando = estado.fase == FaseReaceptacion.aceptando;
    final falla = estado.falla;
    final documentos = <(String, DocumentoLegal, Key, String)>[
      if (pendiente?.terminos != null)
        (
          l10n.registroLegalTerminos,
          pendiente!.terminos!,
          const Key('reaceptacion-terminos'),
          ClavesLegales.terminos,
        ),
      if (pendiente?.privacidad != null)
        (
          l10n.registroLegalPrivacidad,
          pendiente!.privacidad!,
          const Key('reaceptacion-privacidad'),
          ClavesLegales.privacidad,
        ),
    ];
    return PopScope(
      canPop: false,
      child: PaginaPerfilCampo(
        titulo: l10n.reaceptacionTitulo,
        conVolver: false,
        cuerpo: ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.reaceptacionDetalle,
              style: TipografiaCampo.etiquetaCampo.copyWith(
                color: paleta.texto,
              ),
            ),
            if (estado.cambiaron) ...[
              const SizedBox(height: EspaciadoCampo.l),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  key: const Key('reaceptacion-cambiaron'),
                  mensaje: l10n.reaceptacionCambiaron,
                  tono: TonoAviso.alerta,
                ),
              ),
            ],
            const SizedBox(height: EspaciadoCampo.l),
            for (final (titulo, documento, clave, claveLegal)
                in documentos) ...[
              _FilaDocumento(
                key: clave,
                titulo: titulo,
                documento: documento,
                alTocar: () => mostrarDocumentoLegal(
                  context,
                  titulo: titulo,
                  documento: documento,
                  clave: claveLegal,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
            ],
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.reaceptacionAlContinuar,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            if (falla != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  key: const Key('reaceptacion-error'),
                  mensaje: falla == MotivoFalloLegal.sinConexion
                      ? l10n.reaceptacionSinConexion
                      : l10n.reaceptacionError,
                  tono: falla == MotivoFalloLegal.sinConexion
                      ? TonoAviso.alerta
                      : TonoAviso.error,
                  icono: falla == MotivoFalloLegal.sinConexion
                      ? Icons.wifi_off_rounded
                      : null,
                ),
              ),
            ],
          ],
        ),
        pie: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BotonPrincipalMarketplace(
              key: const Key('reaceptacion-aceptar'),
              texto: l10n.reaceptacionAceptar,
              textoEnviando: l10n.reaceptacionAceptando,
              enviando: aceptando,
              onPressed: pendiente == null ? null : alAceptar,
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            TextButton(
              key: const Key('reaceptacion-cerrar-sesion'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(ObjetivoTactilCampo.minimo),
              ),
              onPressed: aceptando ? null : alCerrarSesion,
              child: Text(l10n.cuentaCerrarSesion),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaDocumento extends StatelessWidget {
  const _FilaDocumento({
    required this.titulo,
    required this.documento,
    required this.alTocar,
    super.key,
  });

  final String titulo;
  final DocumentoLegal documento;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      button: true,
      child: Material(
        color: paleta.superficie2,
        borderRadius: BorderRadius.circular(RadioCampo.media),
        child: InkWell(
          onTap: alTocar,
          borderRadius: BorderRadius.circular(RadioCampo.media),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.m,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(RadioCampo.media),
              border: Border.all(color: paleta.bordeTarjeta),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: paleta.acentoTexto,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      Text(
                        l10n.registroLegalVersionSinFecha(documento.version),
                        style: TipografiaCampo.metadato.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 20,
                  color: paleta.textoSecundario,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
