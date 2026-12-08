import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';

/// Los documentos del proveedor (la cédula de identidad) con su estado y
/// vigencia. Sale del perfil: allí solo queda el enlace. Página del
/// perfil ([PaginaPerfilCampo]) con una [TarjetaDocumentoMarketplace] por
/// documento; es de solo lectura (la demo), así que no lleva pie.
class DocumentosPantalla extends StatelessWidget {
  const DocumentosPantalla({required this.proveedor, super.key});

  final Proveedor proveedor;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PaginaPerfilCampo(
      titulo: t.perfilProveedorDocumentos,
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: EntradaCampo.escalonar([
          if (proveedor.documentos.isEmpty)
            EstadoVacioMarketplace(
              icono: Icons.description_outlined,
              ilustracion: IlustracionCampo.vacioDocumentos,
              titulo: t.perfilProveedorDocumentosVacio,
            ),
          for (final doc in proveedor.documentos) ...[
            FilaDocumentoProveedor(documento: doc),
            const SizedBox(height: EspaciadoCampo.m),
          ],
        ]),
      ),
    );
  }
}

/// Un documento de la demo como [TarjetaDocumentoMarketplace]: la casilla
/// del documento, la pastilla de su estado y la vigencia o el motivo. «Por
/// vencer» es el único ámbar de la página (el acento puntual de un
/// vencimiento); vencido y rechazado van en el tono de error.
class FilaDocumentoProveedor extends StatelessWidget {
  const FilaDocumentoProveedor({required this.documento, super.key});

  final DocumentoProveedor documento;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (tono, icono) = switch (documento.estado) {
      EstadoDocumento.vigente => (TonoEstado.exito, Icons.verified_rounded),
      EstadoDocumento.porVencer => (TonoEstado.alerta, Icons.schedule_rounded),
      EstadoDocumento.enRevision => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
      ),
      EstadoDocumento.rechazado => (TonoEstado.error, Icons.cancel_outlined),
      EstadoDocumento.vencido => (TonoEstado.error, Icons.event_busy_outlined),
    };
    final vence = documento.vence;
    final motivo = documento.motivoRechazo;
    return TarjetaDocumentoMarketplace(
      icono: Icons.description_outlined,
      nombre: documento.nombre,
      descripcion: documento.descripcion,
      etiquetaEstado: documento.estado.etiqueta,
      iconoEstado: icono,
      tonoEstado: tono,
      etiquetaSemantica: l10n.documentosSemantica(
        documento.nombre,
        documento.estado.etiqueta,
      ),
      vigencia: vence == null
          ? null
          : documento.estado == EstadoDocumento.vencido
          ? l10n.proveedorPerfilVencio(FormatoMarketplace.fechaLarga(vence))
          : l10n.proveedorPerfilVence(FormatoMarketplace.fechaLarga(vence)),
      motivo: motivo == null ? null : l10n.proveedorPerfilMotivo(motivo),
    );
  }
}
