import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/legal.dart';

/// Un documento legal o de ayuda leído de la API (`GET
/// /api/legal/documentos/{clave}`), común a los dos flavors: título,
/// versión, introducción y secciones. Sin conexión muestra lo último
/// guardado con un aviso, o un error que dice qué hacer y «Reintentar».
class DocumentoLegalPantalla extends StatefulWidget {
  const DocumentoLegalPantalla({
    required this.clave,
    required this.titulo,
    required this.repositorio,
    super.key,
  });

  final String clave;

  /// Título mientras carga o si falla; con el documento, el suyo.
  final String titulo;
  final DocumentosLegalesRepositorio repositorio;

  @override
  State<DocumentoLegalPantalla> createState() => _DocumentoLegalPantallaState();
}

class _DocumentoLegalPantallaState extends State<DocumentoLegalPantalla> {
  late Future<TextoLegal> _carga = widget.repositorio.documento(widget.clave);

  void _reintentar() {
    final carga = widget.repositorio.documento(widget.clave);
    setState(() {
      _carga = carga;
    });
  }

  /// `AAAA-MM-DD` a `DD/MM/AAAA`; si no tiene esa forma, tal cual.
  static String _fecha(String iso) {
    final partes = iso.split('-');
    if (partes.length != 3) return iso;
    return '${partes[2]}/${partes[1]}/${partes[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return FutureBuilder<TextoLegal>(
      future: _carga,
      builder: (context, foto) {
        final doc = foto.data;
        final Widget cuerpo;
        if (foto.connectionState != ConnectionState.done) {
          cuerpo = Center(
            child: Semantics(
              label: l10n.documentoLegalCargando,
              child: const CircularProgressIndicator(
                key: Key('documento-legal-cargando'),
              ),
            ),
          );
        } else if (doc == null) {
          final error = foto.error;
          final sinRed =
              error is LegalExcepcion &&
              error.motivo == MotivoFalloLegal.sinConexion;
          cuerpo = ListView(
            padding: PaginaPerfilCampo.relleno,
            children: [
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  key: const Key('documento-legal-error'),
                  mensaje: sinRed
                      ? l10n.documentoLegalSinConexion
                      : l10n.documentoLegalError,
                  tono: TonoAviso.error,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.l),
              BotonSecundarioCampo(
                key: const Key('documento-legal-reintentar'),
                texto: l10n.registroLegalReintentar,
                icono: Icons.refresh_rounded,
                anchoCompleto: true,
                onPressed: _reintentar,
              ),
            ],
          );
        } else {
          final desde = doc.vigenteDesde;
          final texto = TipografiaCampo.ayuda.copyWith(color: paleta.texto);
          cuerpo = ListView(
            key: const Key('documento-legal-texto'),
            padding: PaginaPerfilCampo.relleno,
            children: [
              Text(
                desde == null
                    ? l10n.registroLegalVersionSinFecha(doc.version)
                    : l10n.registroLegalVersion(doc.version, _fecha(desde)),
                style: TipografiaCampo.metadato.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              if (doc.desdeCache) ...[
                const SizedBox(height: EspaciadoCampo.m),
                AvisoMarketplace(
                  key: const Key('documento-legal-cache'),
                  mensaje: l10n.documentoLegalDesdeCache,
                  tono: TonoAviso.alerta,
                ),
              ],
              for (final p in doc.introduccion) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Text(p, style: texto),
              ],
              for (final s in doc.secciones) ...[
                const SizedBox(height: EspaciadoCampo.xl),
                if (s.titulo != null)
                  Semantics(
                    header: true,
                    child: Text(
                      s.titulo!,
                      style: TipografiaCampo.tituloSeccion.copyWith(
                        color: paleta.texto,
                      ),
                    ),
                  ),
                for (final p in s.parrafos) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(p, style: texto),
                ],
                for (final item in s.items) ...[
                  const SizedBox(height: EspaciadoCampo.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: texto),
                      Expanded(child: Text(item, style: texto)),
                    ],
                  ),
                ],
              ],
            ],
          );
        }
        return PaginaPerfilCampo(
          titulo: doc?.titulo ?? widget.titulo,
          cuerpo: cuerpo,
        );
      },
    );
  }
}
