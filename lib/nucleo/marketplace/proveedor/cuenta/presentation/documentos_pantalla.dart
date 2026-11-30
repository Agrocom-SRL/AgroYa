import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../permisos/domain/permiso.dart';
import '../../../../permisos/presentation/hoja_permiso.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../foto_preparador.dart';
import '../../../ui/marketplace_ui.dart';
import '../domain/cuenta_proveedor.dart';
import 'documentos_cubit.dart';
import 'textos_cuenta.dart';

/// Abre «Mis documentos». [alVolver] corre al cerrarla (para releer el estado
/// de la cuenta).
Future<void> abrirDocumentos(
  BuildContext context, {
  VoidCallback? alVolver,
}) async {
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const DocumentosPantalla()));
  alVolver?.call();
}

/// Lista de documentos que lanza la cámara por ítem. Cada uno tiene su estado
/// (falta, subiendo, en revisión, aprobado, rechazado, vencido, no se envió)
/// y su acción. Página del perfil ([PaginaPerfilCampo]): una tarjeta por
/// documento, con la casilla del estado (ícono y texto, no solo color). Las
/// fotos no se muestran ni se guardan: solo su estado.
class DocumentosPantalla extends StatelessWidget {
  const DocumentosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => DocumentosCubit(
        context.read<CuentaProveedorRepositorio>(),
        context.read<PreparadorFoto>(),
        l10n,
      )..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.documentosTitulo,
        cuerpo: const _Lista(),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DocumentosCubit, DocumentosEstado>(
      builder: (context, estado) {
        if (estado.cargando) {
          return ListView(
            padding: PaginaPerfilCampo.relleno,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              EsqueletoCampo(alto: 40),
              SizedBox(height: PaginaPerfilCampo.separacion),
              EsqueletoCampo(alto: 136, radio: RadioCampo.tarjetaCompacta),
              SizedBox(height: EspaciadoCampo.m),
              EsqueletoCampo(alto: 136, radio: RadioCampo.tarjetaCompacta),
            ],
          );
        }
        if (estado.error) {
          return EstadoErrorMarketplace(
            titulo: l10n.documentosErrorCarga,
            detalle: estado.sinRed
                ? l10n.cuentaSinRed
                : l10n.cuentaErrorDetalle,
            sinConexion: estado.sinRed,
            onReintentar: context.read<DocumentosCubit>().cargar,
          );
        }
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.documentosIntro,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            if (estado.aviso != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: estado.aviso!,
                  tono: TonoAviso.alerta,
                ),
              ),
            ],
            const SizedBox(height: PaginaPerfilCampo.separacion),
            if (estado.items.isEmpty)
              EstadoVacioMarketplace(
                icono: Icons.task_alt_rounded,
                titulo: l10n.documentosVacio,
                detalle: l10n.documentosVacioDetalle,
              )
            else
              for (final item in estado.items) ...[
                _FilaDocumento(item: item),
                const SizedBox(height: EspaciadoCampo.m),
              ],
          ],
        );
      },
    );
  }
}

/// `dd/mm/aaaa`.
String _fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/'
    '${f.month.toString().padLeft(2, '0')}/${f.year}';

class _FilaDocumento extends StatelessWidget {
  const _FilaDocumento({required this.item});

  final ItemDocumento item;

  Future<void> _capturar(BuildContext context) async {
    final cubit = context.read<DocumentosCubit>();
    final gestor = context.read<GestorPermisos>();
    final l10n = AppLocalizations.of(context);

    // Primero se explica para qué; solo entonces sale el aviso del sistema.
    final permiso = await pedirPermisoConExplicacion(
      context,
      gestor,
      PermisoApp.camara,
    );
    if (permiso != ResultadoPermiso.concedido || !context.mounted) return;

    var denegada = false;
    final foto = await cubit.tomar(
      item.tipo,
      alDenegar: () {
        gestor.registrarDenegadoParaSiempre(PermisoApp.camara);
        denegada = true;
      },
    );
    if (!context.mounted) return;
    if (denegada) {
      await pedirPermisoConExplicacion(context, gestor, PermisoApp.camara);
      return;
    }
    if (foto == null) return;

    DateTime? vence;
    if (item.tipo.exigeVencimiento) {
      final hoy = DateTime.now();
      vence = await showDatePicker(
        context: context,
        helpText: l10n.documentosPreguntaVence,
        firstDate: DateTime(hoy.year, hoy.month, hoy.day),
        lastDate: DateTime(hoy.year + 20, hoy.month, hoy.day),
      );
      // Sin fecha no se envía: el servidor la exige y suspendería al vencer.
      if (vence == null) return;
    }
    await cubit.enviar(
      DocumentoPorSubir(tipo: foto.tipo, bytes: foto.bytes, venceEn: vence),
    );
    final subido = cubit.state.items.where((i) => i.tipo == item.tipo);
    if (subido.isNotEmpty && subido.first.etapa == EtapaDocumento.enRevision) {
      HapticaCampo.confirmacion();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = item.tipo.etiqueta(l10n);
    final etapa = item.etapa.etiqueta(l10n);
    final conError = switch (item.etapa) {
      EtapaDocumento.rechazado ||
      EtapaDocumento.vencido ||
      EtapaDocumento.errorEnvio => true,
      _ => false,
    };
    final color = item.etapa == EtapaDocumento.aprobado
        ? paleta.exito
        : conError
        ? paleta.error
        : paleta.textoSecundario;
    final detalle = switch (item.etapa) {
      EtapaDocumento.rechazado || EtapaDocumento.errorEnvio => item.mensaje,
      _ when item.venceEn != null => l10n.documentosVence(
        _fecha(item.venceEn!),
      ),
      _ => null,
    };
    final etiquetaBoton = switch (item.etapa) {
      EtapaDocumento.faltante => l10n.documentosTomarFoto,
      EtapaDocumento.errorEnvio => l10n.documentosReintentar,
      _ => l10n.documentosVolverATomar,
    };
    return TarjetaPaginaCampo(
      key: Key('documento-${item.tipo.codigo}'),
      child: Semantics(
        container: true,
        label: l10n.documentosSemantica(nombre, etapa),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  // Casilla del estado: green-100 (o el contenedor de error);
                  // el cambio se anima corto y con «reducir movimiento» es
                  // instantáneo.
                  child: Container(
                    width: FilaAjusteCampo.ladoIcono,
                    height: FilaAjusteCampo.ladoIcono,
                    decoration: BoxDecoration(
                      color: conError
                          ? paleta.errorContenedor
                          : paleta.acentoContenedor,
                      borderRadius: BorderRadius.circular(RadioCampo.chip),
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: MovimientoCampo.duracion(
                        context,
                        MovimientoCampo.rapida,
                      ),
                      switchInCurve: MovimientoCampo.entrada,
                      child: item.etapa == EtapaDocumento.subiendo
                          ? SizedBox.square(
                              key: const ValueKey('subiendo'),
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: paleta.sobreAcentoContenedor,
                              ),
                            )
                          : Icon(
                              item.etapa.icono,
                              key: ValueKey(item.etapa),
                              size: 20,
                              color: conError
                                  ? paleta.sobreErrorContenedor
                                  : paleta.sobreAcentoContenedor,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombre,
                          style: EscalaPaginaCampo.tituloFila(context),
                        ),
                        Text(
                          etapa,
                          style: EscalaPaginaCampo.secundario(
                            context,
                          ).copyWith(color: color),
                        ),
                        if (detalle != null)
                          Text(
                            detalle,
                            style: EscalaPaginaCampo.secundario(context),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (item.puedeCapturar) ...[
              const SizedBox(height: EspaciadoCampo.m),
              BotonSecundarioCampo(
                key: Key('documento-${item.tipo.codigo}-accion'),
                anchoCompleto: true,
                onPressed: () => item.etapa == EtapaDocumento.errorEnvio
                    ? context.read<DocumentosCubit>().reintentar(item.tipo)
                    : _capturar(context),
                icono: item.etapa == EtapaDocumento.errorEnvio
                    ? Icons.refresh_rounded
                    : Icons.photo_camera_outlined,
                texto: etiquetaBoton,
              ),
              if (item.etapa == EtapaDocumento.errorEnvio)
                TextButton(
                  key: Key('documento-${item.tipo.codigo}-retomar'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      ObjetivoTactilCampo.guantes,
                    ),
                  ),
                  onPressed: () {
                    context.read<DocumentosCubit>().descartar(item.tipo);
                    _capturar(context);
                  },
                  child: Text(l10n.documentosVolverATomar),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
