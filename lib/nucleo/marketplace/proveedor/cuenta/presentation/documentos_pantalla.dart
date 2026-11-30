import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../permisos/domain/permiso.dart';
import '../../../../permisos/presentation/hoja_permiso.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tipografia_campo.dart';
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

/// «Mis documentos»: lo que el servidor pide para aprobar la cuenta y lo ya
/// enviado, como página del perfil ([PaginaPerfilCampo]).
///
/// - Arriba, una tarjeta de resumen: cuántos faltan y por qué se piden (o,
///   si no falta nada, que un administrador los revisa).
/// - Dos grupos, «Por enviar» y «Enviados», con una
///   [TarjetaDocumentoMarketplace] por documento: casilla del tipo, pastilla
///   del estado (ícono y texto) y la vigencia o el motivo del rechazo.
/// - Al pie, la acción principal verde de marca para el siguiente documento
///   por enviar; los demás llevan su acción secundaria verde en la tarjeta.
///
/// Las fotos no se muestran ni se guardan: solo su estado. La captura, la
/// compresión y el envío los hace [DocumentosCubit]; esta página solo los
/// presenta.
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
      child: const _Pagina(),
    );
  }
}

/// El primer documento que se puede fotografiar (falta, rechazado o
/// vencido): el de la acción principal del pie.
ItemDocumento? _siguiente(DocumentosEstado estado) {
  if (estado.cargando || estado.error) return null;
  for (final item in estado.items) {
    if (item.puedeCapturar && item.etapa != EtapaDocumento.errorEnvio) {
      return item;
    }
  }
  return null;
}

bool _enviado(ItemDocumento item) =>
    item.etapa == EtapaDocumento.enRevision ||
    item.etapa == EtapaDocumento.aprobado;

/// Pide el permiso de cámara explicando el motivo, toma la foto, pide la
/// fecha de vencimiento si el tipo la exige y la envía. La foto vive solo en
/// memoria (la maneja [DocumentosCubit]).
Future<void> _capturar(BuildContext context, ItemDocumento item) async {
  final cubit = context.read<DocumentosCubit>();
  final gestor = context.read<GestorPermisos>();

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
    vence = await mostrarHojaInferiorCampo<DateTime>(
      context: context,
      desplazable: false,
      builder: (_) => const _HojaVencimiento(),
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

class _Pagina extends StatelessWidget {
  const _Pagina();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DocumentosCubit, DocumentosEstado>(
      builder: (context, estado) {
        final siguiente = _siguiente(estado);
        return PaginaPerfilCampo(
          titulo: l10n.documentosTitulo,
          pie: siguiente == null
              ? null
              : ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: ladoTactilDocumentos(context),
                  ),
                  child: BotonPrimarioCampo(
                    key: const Key('documentos-siguiente'),
                    // Con el texto muy ampliado, sin el nombre: es el
                    // primero de «Por enviar».
                    texto: switch ((
                      siguiente.etapa == EtapaDocumento.faltante,
                      MediaQuery.textScalerOf(context).scale(10) > 13,
                    )) {
                      (true, false) => l10n.documentosTomarFotoDe(
                        siguiente.tipo.etiqueta(l10n),
                      ),
                      (false, false) => l10n.documentosVolverATomarDe(
                        siguiente.tipo.etiqueta(l10n),
                      ),
                      (true, true) => l10n.documentosTomarFoto,
                      (false, true) => l10n.documentosVolverATomar,
                    },
                    tono: PaginaPerfilCampo.tonoPrincipal(context),
                    icono: Icons.photo_camera_outlined,
                    anchoCompleto: true,
                    onPressed: () => _capturar(context, siguiente),
                  ),
                ),
          cuerpo: _Cuerpo(estado: estado, siguiente: siguiente),
        );
      },
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado, required this.siguiente});

  final DocumentosEstado estado;
  final ItemDocumento? siguiente;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (estado.cargando) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          EsqueletoCampo(alto: 120, radio: RadioCampo.tarjetaCompacta),
          SizedBox(height: PaginaPerfilCampo.separacion),
          EsqueletoCampo(alto: 12, ancho: 96),
          SizedBox(height: EspaciadoCampo.s),
          EsqueletoCampo(alto: 136, radio: RadioCampo.tarjetaCompacta),
          SizedBox(height: EspaciadoCampo.m),
          EsqueletoCampo(alto: 136, radio: RadioCampo.tarjetaCompacta),
        ],
      );
    }
    if (estado.error) {
      return EstadoErrorMarketplace(
        titulo: l10n.documentosErrorCarga,
        detalle: estado.sinRed ? l10n.cuentaSinRed : l10n.cuentaErrorDetalle,
        sinConexion: estado.sinRed,
        onReintentar: context.read<DocumentosCubit>().cargar,
      );
    }
    if (estado.items.isEmpty) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        children: [
          EstadoVacioMarketplace(
            icono: Icons.task_alt_rounded,
            titulo: l10n.documentosVacio,
            detalle: l10n.documentosVacioDetalle,
          ),
        ],
      );
    }
    final porEnviar = [
      for (final i in estado.items)
        if (!_enviado(i)) i,
    ];
    final enviados = [
      for (final i in estado.items)
        if (_enviado(i)) i,
    ];
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        _Resumen(
          pendientes: porEnviar.length,
          enviados: enviados.length,
          total: estado.items.length,
        ),
        if (estado.aviso != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              mensaje: estado.aviso!,
              tono: TonoAviso.error,
            ),
          ),
        ],
        if (porEnviar.isNotEmpty) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          _Rotulo(l10n.documentosPorEnviar),
          for (final item in porEnviar) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _TarjetaDocumento(
              item: item,
              conAccion: item.tipo != siguiente?.tipo,
            ),
          ],
        ],
        if (enviados.isNotEmpty) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          _Rotulo(l10n.documentosEnviados),
          for (final item in enviados) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _TarjetaDocumento(item: item, conAccion: false),
          ],
        ],
      ],
    );
  }
}

/// Qué falta y por qué se pide, o que ya se envió todo.
class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.pendientes,
    required this.enviados,
    required this.total,
  });

  final int pendientes;
  final int enviados;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final listo = pendientes == 0;
    // Con el texto muy ampliado la casilla cede su ancho al texto.
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    return TarjetaPaginaCampo(
      key: const Key('documentos-resumen'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!ampliado) ...[
            IconoBurbujaCampo(
              listo ? Icons.task_alt_rounded : Icons.upload_file_rounded,
            ),
            const SizedBox(width: EspaciadoCampo.m),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: TituloSeccionPaginaCampo(
                    titulo: listo
                        ? l10n.documentosResumenListo
                        : l10n.documentosResumenPendientes(pendientes),
                    detalle: listo
                        ? l10n.documentosResumenListoDetalle
                        : l10n.documentosIntro,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  l10n.documentosResumenAvance(enviados, total),
                  key: const Key('documentos-avance'),
                  style: TipografiaCampo.cifraSecundaria.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rótulo de un grupo de tarjetas, como el de [GrupoFilasCampo].
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.xs),
      child: Semantics(
        header: true,
        child: Text(texto, style: EscalaPaginaCampo.rotuloGrupo(context)),
      ),
    );
  }
}

class _TarjetaDocumento extends StatelessWidget {
  const _TarjetaDocumento({required this.item, required this.conAccion});

  final ItemDocumento item;

  /// Lleva su propia acción (el siguiente la tiene en el pie).
  final bool conAccion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nombre = item.tipo.etiqueta(l10n);
    final etapa = item.etapa.etiqueta(l10n);
    final vence = item.venceEn;
    final vigencia = vence == null
        ? null
        : item.etapa == EtapaDocumento.vencido
        ? l10n.documentosVencio(FormatoMarketplace.fechaLarga(vence))
        : l10n.documentosVence(FormatoMarketplace.fechaLarga(vence));
    final mensaje = item.mensaje;
    final motivo = switch (item.etapa) {
      EtapaDocumento.rechazado when mensaje != null => l10n.cuentaMotivo(
        mensaje,
      ),
      EtapaDocumento.errorEnvio => mensaje,
      _ => null,
    };
    final lado = ladoTactilDocumentos(context);
    final cubit = context.read<DocumentosCubit>();
    final Widget? accion = !conAccion || !item.puedeCapturar
        ? null
        : item.etapa == EtapaDocumento.errorEnvio
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BotonSecundarioCampo(
                key: Key('documento-${item.tipo.codigo}-accion'),
                anchoCompleto: true,
                enAcento: true,
                onPressed: () => cubit.reintentar(item.tipo),
                icono: Icons.refresh_rounded,
                texto: l10n.documentosReintentar,
              ),
              TextButton(
                key: Key('documento-${item.tipo.codigo}-retomar'),
                style: TextButton.styleFrom(
                  foregroundColor: context.paleta.acentoTexto,
                  minimumSize: Size.fromHeight(lado),
                ),
                onPressed: () {
                  cubit.descartar(item.tipo);
                  _capturar(context, item);
                },
                child: Text(l10n.documentosVolverATomar),
              ),
            ],
          )
        : BotonSecundarioCampo(
            key: Key('documento-${item.tipo.codigo}-accion'),
            anchoCompleto: true,
            enAcento: true,
            onPressed: () => _capturar(context, item),
            icono: Icons.photo_camera_outlined,
            texto: item.etapa == EtapaDocumento.faltante
                ? l10n.documentosTomarFoto
                : l10n.documentosVolverATomar,
          );
    return TarjetaDocumentoMarketplace(
      key: Key('documento-${item.tipo.codigo}'),
      icono: item.tipo.icono,
      nombre: nombre,
      etiquetaEstado: etapa,
      iconoEstado: item.etapa.icono,
      tonoEstado: item.etapa.tono,
      etiquetaSemantica: l10n.documentosSemantica(nombre, etapa),
      vigencia: vigencia,
      motivo: motivo,
      enCurso: item.etapa == EtapaDocumento.subiendo,
      accion: accion,
    );
  }
}

/// Hoja «¿Cuándo vence este documento?»: la fecha en tres cuadros y, al
/// pie, «Enviar documento». Devuelve la fecha elegida; cerrarla sin elegir
/// cancela el envío.
class _HojaVencimiento extends StatefulWidget {
  const _HojaVencimiento();

  @override
  State<_HojaVencimiento> createState() => _HojaVencimientoState();
}

class _HojaVencimientoState extends State<_HojaVencimiento> {
  FechaEnCuadros _valor = FechaEnCuadros.vacia;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final fecha = _valor.fecha;
    return Padding(
      padding: PaginaPerfilCampo.relleno,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TituloSeccionPaginaCampo(
            titulo: l10n.documentosPreguntaVence,
            detalle: l10n.documentosVenceDetalle,
          ),
          const SizedBox(height: PaginaPerfilCampo.separacion),
          SelectorFechaTresCuadrosCampo(
            primerDia: hoy,
            ultimoDia: DateTime(hoy.year + 20, hoy.month, hoy.day),
            valor: _valor,
            alCambiar: (v) => setState(() => _valor = v),
            etiqueta: l10n.documentosVenceEtiqueta,
            hoy: hoy,
            prefijoClave: 'vence',
          ),
          const SizedBox(height: PaginaPerfilCampo.separacion),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: ladoTactilDocumentos(context),
            ),
            child: BotonPrimarioCampo(
              key: const Key('documentos-vence-enviar'),
              texto: l10n.documentosEnviar,
              tono: PaginaPerfilCampo.tonoPrincipal(context),
              anchoCompleto: true,
              onPressed: fecha == null
                  ? null
                  : () => Navigator.of(context).pop(fecha),
            ),
          ),
        ],
      ),
    );
  }
}
