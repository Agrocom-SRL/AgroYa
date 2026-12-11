import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/documentos/ui/fila_version.dart';
import '../../../nucleo/documentos/versiones_archivo.dart';
import '../../../nucleo/marketplace/foto_preparador.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/permisos/domain/permiso.dart';
import '../../../nucleo/permisos/presentation/hoja_permiso.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/verificacion.dart';
import '../domain/verificacion_repositorio.dart';
import 'textos_verificacion.dart';
import 'verificacion_cubit.dart';

/// Abre la verificación de identidad. [alVolver] corre al cerrarla (para
/// releer el estado de la cuenta).
Future<void> abrirVerificacion(
  BuildContext context, {
  VoidCallback? alVolver,
}) async {
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const VerificacionPantalla()));
  alVolver?.call();
}

/// Verificación de identidad del cliente: la selfie y el documento que el
/// servidor pide para aprobar la cuenta, como página del perfil
/// ([PaginaPerfilCampo]).
///
/// - Arriba, un resumen con lo que sigue según el servidor (subir fotos, en
///   revisión, corregir, listo, suspendida o dada de baja).
/// - Una tarjeta por foto, siempre selfie y documento, con su estado (ícono y
///   texto), el motivo de un rechazo o de un fallo de envío y su acción.
/// - Toda foto sale de la cámara, nunca de la galería: la selfie, de la
///   frontal, tomada en el momento. Antes de la cámara se explica el permiso;
///   después se ve una vista previa («Repetir» / «Usar foto»).
///
/// Las fotos no se muestran después ni se guardan: solo su estado. La
/// captura y el envío los hace [VerificacionCubit]; la app no decide nada.
class VerificacionPantalla extends StatelessWidget {
  const VerificacionPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => VerificacionCubit(
        context.read<VerificacionRepositorio>(),
        context.read<PreparadorFoto>(),
        selectorArchivos: context.read<SelectorArchivos>(),
      )..cargar(),
      child: const _Pagina(),
    );
  }
}

/// Dónde está cada foto: lo enviado, lo que está en curso y lo que falló.
EtapaFoto etapaDeFoto(VerificacionEstado estado, TipoFotoVerificacion tipo) {
  if (estado.subiendo == tipo) return EtapaFoto.subiendo;
  if (estado.fallo?.tipo == tipo) return EtapaFoto.errorEnvio;
  final foto = estado.verificacion?.ultima(tipo);
  if (foto == null) return EtapaFoto.faltante;
  return switch (foto.estado) {
    EstadoFotoVerificacion.enRevision => EtapaFoto.enRevision,
    EstadoFotoVerificacion.aprobado => EtapaFoto.aprobada,
    EstadoFotoVerificacion.rechazado => EtapaFoto.rechazada,
    EstadoFotoVerificacion.vencido => EtapaFoto.vencida,
  };
}

/// Pide el permiso de cámara explicando el motivo, toma la foto, la muestra
/// para confirmarla y la envía con la capa de progreso. La foto vive solo en
/// memoria y [VerificacionCubit.enviar] la borra al terminar.
Future<void> _capturar(BuildContext context, TipoFotoVerificacion tipo) async {
  final cubit = context.read<VerificacionCubit>();
  final gestor = context.read<GestorPermisos>();
  final esSelfie = tipo == TipoFotoVerificacion.selfie;

  // Primero se explica para qué; solo entonces sale el aviso del sistema.
  final permiso = await pedirPermisoConExplicacion(
    context,
    gestor,
    PermisoApp.camara,
    soloCamara: esSelfie,
  );
  if (permiso != ResultadoPermiso.concedido || !context.mounted) return;

  CapturaVerificacion? captura;
  while (true) {
    var denegada = false;
    captura = await cubit.tomar(
      tipo,
      alDenegar: () {
        gestor.registrarDenegadoParaSiempre(PermisoApp.camara);
        denegada = true;
      },
    );
    if (!context.mounted) {
      captura?.borrar();
      return;
    }
    if (denegada) {
      await pedirPermisoConExplicacion(
        context,
        gestor,
        PermisoApp.camara,
        soloCamara: esSelfie,
      );
      return;
    }
    if (captura == null) return;
    final usar = await mostrarVistaPreviaFoto(
      context,
      bytes: captura.bytes,
      descripcion: tipo.etiqueta(AppLocalizations.of(context)),
    );
    if (usar == true && context.mounted) break;
    // «Repetir» o cerrar la hoja: esta foto no se envía y no queda en memoria.
    captura.borrar();
    if (usar == null || !context.mounted) return;
  }

  await enviarConCarga(
    context,
    () => cubit.enviar(captura!),
    mensaje: AppLocalizations.of(context).documentosSubiendo,
  );
  if (cubit.state.fallo == null && cubit.state.subiendo == null) {
    HapticaCampo.confirmacion();
  }
}

/// Elige un archivo del dispositivo para el documento (imagen o PDF) y lo
/// envía. La selfie nunca pasa por aquí: sale de la cámara.
Future<void> _elegirArchivo(BuildContext context) async {
  final cubit = context.read<VerificacionCubit>();
  final captura = await cubit.elegirArchivoDocumento();
  if (captura == null || !context.mounted) {
    captura?.borrar();
    return;
  }
  await enviarConCarga(
    context,
    () => cubit.enviar(captura),
    mensaje: AppLocalizations.of(context).documentosSubiendo,
  );
  if (cubit.state.fallo == null && cubit.state.subiendo == null) {
    HapticaCampo.confirmacion();
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // `inicio` (terminal, ADR 0066): tras subir la última foto el servidor
    // dice que no queda nada por subir y la app vuelve al Inicio.
    return BlocConsumer<VerificacionCubit, VerificacionEstado>(
      listenWhen: (antes, ahora) =>
          ahora.verificacion?.siguientePaso ==
              SiguientePasoVerificacion.inicio &&
          antes.verificacion != ahora.verificacion,
      listener: (context, _) => Navigator.of(context).maybePop(),
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: l10n.verificacionTitulo,
        cuerpo: _Cuerpo(estado: estado),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.estado});

  final VerificacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final v = estado.verificacion;
    if (estado.cargando && v == null) {
      return ListView(
        padding: PaginaPerfilCampo.relleno,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          EsqueletoColumnaCampo(
            separacion: PaginaPerfilCampo.separacion,
            hijos: [EsqueletoTarjetaDocumento(), EsqueletoTarjetaDocumento()],
          ),
        ],
      );
    }
    if (v == null) {
      return EstadoErrorMarketplace(
        titulo: l10n.verificacionErrorCarga,
        detalle: estado.sinRed ? l10n.cuentaSinRed : l10n.cuentaErrorDetalle,
        sinConexion: estado.sinRed,
        onReintentar: context.read<VerificacionCubit>().cargar,
      );
    }
    final aviso = switch (estado.aviso) {
      AvisoCaptura.camaraNoDisponible => l10n.documentosCamaraNoDisponible,
      AvisoCaptura.fotoMuyPesada => l10n.fotoMuyPesada,
      AvisoCaptura.fotoNoProcesable => l10n.fotoNoProcesable,
      AvisoCaptura.archivoMuyPesado => l10n.versionesArchivoMuyPesado(
        context.read<VerificacionCubit>().pesoMaximoMb,
      ),
      AvisoCaptura.archivoNoAdmitido => l10n.versionesFormatoNoAdmitido,
      AvisoCaptura.archivoVacio => l10n.versionesArchivoVacio,
      null => null,
    };
    // La oficina la verificó en persona: se le pide completar lo que falta.
    final pideCompletar =
        v.verificadaPorOficina && v.documentosFaltantes.isNotEmpty;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        _Resumen(verificacion: v),
        if (pideCompletar) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            key: const Key('verificacion-aviso-oficina'),
            mensaje: l10n.verificacionOficinaAviso,
            icono: Icons.verified_user_outlined,
          ),
        ],
        if (aviso != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(mensaje: aviso, tono: TonoAviso.error),
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        for (final tipo in TipoFotoVerificacion.values) ...[
          _TarjetaFoto(tipo: tipo, estado: estado, verificacion: v),
          const SizedBox(height: EspaciadoCampo.s),
        ],
      ],
    );
  }
}

/// Lo que sigue según el servidor, o que ya está todo.
class _Resumen extends StatelessWidget {
  const _Resumen({required this.verificacion});

  final VerificacionIdentidad verificacion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paso = verificacion.siguientePaso;
    final motivo = verificacion.estado == EstadoVerificacion.rechazado
        ? verificacion.motivoRechazo
        : null;
    // Con el texto muy ampliado la casilla cede su ancho al texto.
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    return TarjetaPaginaCampo(
      key: const Key('verificacion-resumen'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!ampliado) ...[
            IconoBurbujaCampo(paso.icono),
            const SizedBox(width: EspaciadoCampo.m),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: TituloSeccionPaginaCampo(
                    titulo: paso.titulo(l10n),
                    detalle: paso.detalle(l10n),
                  ),
                ),
                if (motivo != null) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    l10n.cuentaMotivo(motivo),
                    key: const Key('verificacion-motivo-cuenta'),
                    style: TipografiaCampo.metadato.copyWith(
                      color: context.paleta.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaFoto extends StatelessWidget {
  const _TarjetaFoto({
    required this.tipo,
    required this.estado,
    required this.verificacion,
  });

  final TipoFotoVerificacion tipo;
  final VerificacionEstado estado;
  final VerificacionIdentidad verificacion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final etapa = etapaDeFoto(estado, tipo);
    final nombre = tipo.etiqueta(l10n);
    final etiquetaEtapa = etapa.etiqueta(l10n);
    final fallo = estado.fallo;
    final motivo = switch (etapa) {
      EtapaFoto.rechazada => _motivoRechazo(l10n),
      EtapaFoto.errorEnvio when fallo != null =>
        fallo.sinRed
            ? l10n.verificacionEnvioSinRed
            : (fallo.mensaje ?? l10n.verificacionEnvioError),
      _ => null,
    };
    // El servidor no admite fotos en una cuenta suspendida o dada de baja;
    // una foto aprobada no se pisa.
    // Si el servidor informa el requisito, `puede_subir` manda: tras la
    // aprobación admite un reemplazo pendiente de verificación (ADR 0043).
    final requisito = verificacion.requisito(tipo);
    final puedeCapturar =
        verificacion.admiteFotos &&
        estado.subiendo == null &&
        etapa != EtapaFoto.subiendo &&
        (requisito?.puedeSubir ?? etapa != EtapaFoto.aprobada);
    final tarjeta = TarjetaDocumentoMarketplace(
      key: Key('verificacion-${tipo.codigo}'),
      icono: tipo.icono,
      nombre: nombre,
      descripcion: tipo.descripcion(l10n),
      etiquetaEstado: etiquetaEtapa,
      iconoEstado: etapa.icono,
      tonoEstado: etapa.tono,
      etiquetaSemantica: l10n.documentosSemantica(nombre, etiquetaEtapa),
      motivo: motivo,
      enCurso: etapa == EtapaFoto.subiendo,
      accion: !puedeCapturar
          ? null
          : BotonSecundarioCampo(
              key: Key('verificacion-${tipo.codigo}-accion'),
              anchoCompleto: true,
              enAcento: true,
              onPressed: () => _capturar(context, tipo),
              icono: tipo.iconoAccion,
              texto: tipo.accion(l10n, repetir: etapa != EtapaFoto.faltante),
            ),
    );
    final versiones = requisito == null
        ? null
        : _VersionesRequisito(
            requisito: requisito,
            falloAnular: estado.falloAnular?.tipo == tipo
                ? estado.falloAnular
                : null,
          );
    // El documento también admite un PDF o una imagen del dispositivo; la
    // selfie, no (se toma en el momento).
    final archivo =
        tipo == TipoFotoVerificacion.documentoIdentidad && puedeCapturar
        ? Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
            child: BotonSecundarioCampo(
              key: Key('verificacion-${tipo.codigo}-archivo'),
              anchoCompleto: true,
              onPressed: () => _elegirArchivo(context),
              icono: Icons.upload_file_rounded,
              texto: l10n.verificacionAccionArchivo,
            ),
          )
        : null;
    if (versiones == null && archivo == null) return tarjeta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [tarjeta, ?archivo, ?versiones],
    );
  }

  String? _motivoRechazo(AppLocalizations l10n) {
    final m = verificacion.ultima(tipo)?.motivoRechazo;
    return m == null ? null : l10n.cuentaMotivo(m);
  }
}

/// Las versiones del requisito (ADR 0043): con un reemplazo en espera, la
/// vigente y la «pendiente de verificación» a la vez; sin reemplazo, solo lo
/// que el servidor deja anular. «Anular» solo donde `puede_anular` es cierto.
class _VersionesRequisito extends StatelessWidget {
  const _VersionesRequisito({required this.requisito, this.falloAnular});

  final RequisitoVerificacion requisito;
  final FalloEnvio? falloAnular;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tipo = requisito.tipo;
    final vigente = requisito.vigente;
    final pendiente = requisito.reemplazoPendiente;
    final actual = requisito.versionActual;
    final filas = <Widget>[];
    if (pendiente != null) {
      if (vigente != null) {
        filas.add(
          FilaVersionDocumento(
            clave: 'vigente-${tipo.codigo}',
            version: vigente,
            etiqueta: EtiquetaVersion(
              texto: l10n.versionesVigente,
              tono: TonoEstado.exito,
              icono: Icons.verified_outlined,
            ),
          ),
        );
      }
      filas.add(
        FilaVersionDocumento(
          clave: 'pendiente-${tipo.codigo}',
          version: pendiente,
          onAnular: _anular(context, pendiente),
          etiqueta: EtiquetaVersion(
            texto: l10n.versionesPendiente,
            tono: TonoEstado.alerta,
            icono: Icons.hourglass_top_rounded,
          ),
        ),
      );
      if (vigente != null) {
        filas.add(AvisoMarketplace(mensaje: l10n.versionesVigenteSigue));
      }
    } else if (actual != null && actual.puedeAnular) {
      filas.add(
        FilaVersionDocumento(
          clave: 'actual-${tipo.codigo}',
          version: actual,
          onAnular: _anular(context, actual),
          etiqueta: etiquetaDeVersion(l10n, actual, vigente: actual.esVigente),
        ),
      );
    }
    if (filas.isEmpty) return const SizedBox.shrink();
    final fallo = falloAnular;
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.s),
      child: TarjetaPaginaCampo(
        key: Key('verificacion-versiones-${tipo.codigo}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < filas.length; i++) ...[
              if (i > 0) const SizedBox(height: EspaciadoCampo.s),
              filas[i],
            ],
            if (fallo != null) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: fallo.sinRed
                      ? l10n.cuentaSinRed
                      : (fallo.mensaje ?? l10n.verificacionAnularError),
                  tono: TonoAviso.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  VoidCallback? _anular(BuildContext context, VersionDocumento v) =>
      v.puedeAnular
      ? () => context.read<VerificacionCubit>().anular(v.id, requisito.tipo)
      : null;
}
