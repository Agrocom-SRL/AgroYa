import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../legal/domain/legal.dart';
import '../../legal/presentation/bloque_legal_registro.dart';
import '../../legal/presentation/legal_cubit.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../componentes/boton_secundario_campo.dart';
import '../componentes/encabezado_de_marca.dart';
import '../componentes/esqueleto_campo.dart';
import '../componentes/fila_accion_campo.dart';
import '../componentes/pagina_perfil_campo.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Ajustes → Acerca de AgroYa: la marca de la app (con el distintivo del
/// flavor), su versión instalada, qué es y el acceso a los Términos y
/// condiciones y la Política de privacidad.
///
/// Los documentos legales salen de la misma fuente y se abren igual que en el
/// registro: las versiones y direcciones vigentes llegan de
/// `GET /api/legal/vigentes` ([LegalRepositorio]) y [mostrarDocumentoLegal]
/// los abre en el navegador (si no se puede, enseña su dirección con
/// «Copiar la dirección»). Si no se pudieron cargar, un aviso dice qué hacer y
/// ofrece «Reintentar».
class AcercaDePantalla extends StatefulWidget {
  const AcercaDePantalla({this.legal, super.key});

  /// Para pruebas; por defecto, el [LegalRepositorio] de la app.
  final LegalRepositorio? legal;

  @override
  State<AcercaDePantalla> createState() => _AcercaDePantallaState();
}

class _AcercaDePantallaState extends State<AcercaDePantalla> {
  late final LegalCubit _legal;
  late final Future<PackageInfo> _paquete;

  @override
  void initState() {
    super.initState();
    _legal = LegalCubit(widget.legal ?? context.read<LegalRepositorio>())
      ..cargar();
    _paquete = PackageInfo.fromPlatform();
  }

  @override
  void dispose() {
    _legal.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final rol = context.temaCampo.flavor == Flavor.cliente
        ? RolApp.cliente
        : RolApp.operador;
    return PaginaPerfilCampo(
      titulo: t.acercaTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: BlocBuilder<LegalCubit, EstadoLegal>(
        bloc: _legal,
        builder: (context, legal) {
          final sinRed = legal.fase == FaseLegal.sinConexion;
          final fallo = sinRed || legal.fase == FaseLegal.error;
          return ListView(
            padding: PaginaPerfilCampo.relleno,
            children: [
              TarjetaPaginaCampo(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EncabezadoDeMarca(rol: rol, conLogo: true),
                    const SizedBox(height: EspaciadoCampo.l),
                    _Version(paquete: _paquete),
                    const SizedBox(height: EspaciadoCampo.m),
                    Text(
                      rol == RolApp.cliente
                          ? t.acercaDescripcionCliente
                          : t.acercaDescripcionOperador,
                      style: EscalaPaginaCampo.cuerpo(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EspaciadoCampo.l),
              if (fallo) ...[
                Semantics(
                  liveRegion: true,
                  child: AvisoMarketplace(
                    key: const Key('acerca-legal-fallo'),
                    mensaje: sinRed
                        ? t.acercaLegalSinConexion
                        : t.acercaLegalError,
                    tono: sinRed ? TonoAviso.alerta : TonoAviso.error,
                    icono: sinRed ? Icons.wifi_off_rounded : null,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                BotonSecundarioCampo(
                  key: const Key('acerca-legal-reintentar'),
                  texto: t.registroLegalReintentar,
                  icono: Icons.refresh_rounded,
                  anchoCompleto: true,
                  onPressed: _legal.cargar,
                ),
                const SizedBox(height: EspaciadoCampo.l),
              ],
              GrupoFilasCampo(
                titulo: t.acercaGrupoLegal,
                filas: [
                  _filaDocumento(
                    context,
                    clave: const Key('acerca-terminos'),
                    icono: Icons.description_outlined,
                    titulo: t.registroLegalTerminos,
                    legal: legal,
                    documento: legal.vigentes?.terminos,
                    claveLegal: ClavesLegales.terminos,
                  ),
                  _filaDocumento(
                    context,
                    clave: const Key('acerca-privacidad'),
                    icono: Icons.shield_outlined,
                    titulo: t.registroLegalPrivacidad,
                    legal: legal,
                    documento: legal.vigentes?.privacidad,
                    claveLegal: ClavesLegales.privacidad,
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.xl),
              Center(
                child: Text(
                  t.acercaCopyright,
                  key: const Key('acerca-copyright'),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filaDocumento(
    BuildContext context, {
    required Key clave,
    required IconData icono,
    required String titulo,
    required EstadoLegal legal,
    required DocumentoLegal? documento,
    required String claveLegal,
  }) {
    final t = AppLocalizations.of(context);
    return FilaAjusteCampo(
      clave: clave,
      icono: icono,
      titulo: titulo,
      detalle: legal.fase == FaseLegal.cargando ? t.acercaLegalCargando : null,
      alToque: documento == null
          ? null
          : () => mostrarDocumentoLegal(
              context,
              titulo: titulo,
              documento: documento,
              clave: claveLegal,
            ),
    );
  }
}

/// «Versión X.Y.Z (build N)» en la tipografía de las cifras; mientras se lee,
/// un esqueleto con su etiqueta; si el teléfono no la da, un texto que lo
/// dice.
class _Version extends StatelessWidget {
  const _Version({required this.paquete});

  final Future<PackageInfo> paquete;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FutureBuilder<PackageInfo>(
      future: paquete,
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            t.acercaVersionNoDisponible,
            key: const Key('acerca-version'),
            style: EscalaPaginaCampo.secundario(context),
          );
        }
        final info = snap.data;
        if (info == null) {
          return Semantics(
            key: const Key('acerca-version-cargando'),
            label: t.acercaVersionCargando,
            child: const ExcludeSemantics(
              child: EsqueletoCampo(ancho: 160, alto: 20),
            ),
          );
        }
        return Text(
          info.buildNumber.isEmpty
              ? t.acercaVersionSinBuild(info.version)
              : t.acercaVersion(info.version, info.buildNumber),
          key: const Key('acerca-version'),
          style: TipografiaCampo.metadato.copyWith(color: context.paleta.texto),
        );
      },
    );
  }
}
