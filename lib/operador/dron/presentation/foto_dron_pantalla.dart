import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/presentation/documentos_campo.dart';
import 'package:agroya/nucleo/documentos/versiones_archivo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/permisos/presentation/hoja_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_cubit.dart';

/// Abre la página de una foto del dron: la de [foto] o, sin ella, una nueva.
/// Usa el [FotosDronCubit] de quien la abre.
Future<void> abrirFotoDron(BuildContext context, {FotoDelDron? foto}) {
  final cubit = context.read<FotosDronCubit>()..descartarAviso();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: FotoDronPantalla(fotoId: foto?.id),
      ),
    ),
  );
}

/// La página de una sola foto del dron («Foto 1», «Foto 2»…), con la misma
/// experiencia que los documentos ([PaginaDocumentoCampo], ADR 0063): verla
/// en grande, agregarla, cambiarla o quitarla. Una aprobada solo se ve.
class FotoDronPantalla extends StatefulWidget {
  const FotoDronPantalla({this.fotoId, super.key});

  /// `null` para agregar una nueva.
  final int? fotoId;

  @override
  State<FotoDronPantalla> createState() => _FotoDronPantallaState();
}

class _FotoDronPantallaState extends State<FotoDronPantalla> {
  late int? _fotoId = widget.fotoId;

  Future<void> _tomar(FotoDelDron? actual) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<FotosDronCubit>();
    final gestor = context.read<GestorPermisos>();
    final eleccion = await mostrarHojaOrigenFotoCampo(
      context,
      prefijoClave: 'dron-foto',
    );
    if (!mounted) return;
    final origen = switch (eleccion) {
      EleccionHojaFoto.camara => OrigenFoto.camara,
      EleccionHojaFoto.galeria => OrigenFoto.galeria,
      _ => null,
    };
    if (origen == null) return;
    if (origen == OrigenFoto.camara) {
      final permiso = await pedirPermisoConExplicacion(
        context,
        gestor,
        PermisoApp.camara,
      );
      if (permiso != ResultadoPermiso.concedido || !mounted) return;
    }
    var denegada = false;
    final lista = await cubit.elegir(
      origen,
      alDenegar: () {
        gestor.registrarDenegadoParaSiempre(PermisoApp.camara);
        denegada = true;
      },
    );
    if (!mounted) return;
    if (denegada) {
      await pedirPermisoConExplicacion(context, gestor, PermisoApp.camara);
      return;
    }
    if (lista == null) return;
    FotoDelDron? subida;
    await enviarConCarga(context, () async {
      subida = await cubit.subir(lista, reemplazaA: actual?.id);
    }, mensaje: l10n.documentosSubiendo);
    final id = subida?.id;
    if (id == null || !mounted) return;
    HapticaCampo.confirmacion();
    setState(() => _fotoId = id);
  }

  Future<void> _quitar(FotoDelDron foto) async {
    final l10n = AppLocalizations.of(context);
    final confirma = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(l10n.proveedorDronFotoQuitarTitulo),
        content: Text(l10n.proveedorDronFotoQuitarDetalle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: Text(l10n.proveedorDronFotoQuitarCancelar),
          ),
          FilledButton(
            key: const Key('dron-foto-quitar-confirmar'),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(l10n.proveedorAccesoQuitar),
          ),
        ],
      ),
    );
    if (confirma != true || !mounted) return;
    var quitada = false;
    await enviarConCarga(context, () async {
      quitada = await context.read<FotosDronCubit>().quitar(foto.id);
    }, mensaje: l10n.proveedorDronFotoQuitando);
    if (quitada && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<FotosDronCubit, FotosDronEstado>(
      builder: (context, estado) {
        final i = estado.fotos.indexWhere((f) => f.id == _fotoId);
        final foto = i < 0 ? null : estado.fotos[i];
        final numero = i < 0 ? estado.fotos.length + 1 : i + 1;
        final nombre = l10n.proveedorDronFotoNumero(numero);
        final aprobada = foto?.estado == EstadoFotoDron.aprobada;
        final motivo = foto?.estado == EstadoFotoDron.rechazada
            ? foto?.motivo
            : null;
        final aspecto = aspectoFotoDron(l10n, foto?.estado);
        return PaginaDocumentoCampo(
          titulo: nombre,
          codigo: 'foto-dron',
          icono: Icons.flight_rounded,
          etiquetaEstado: aspecto.etiqueta,
          iconoEstado: aspecto.icono,
          tonoEstado: aspecto.tono,
          instrucciones: l10n.proveedorDronFotoInstrucciones,
          enCurso: estado.enCurso,
          vistaPrevia: foto == null
              ? null
              : VistaPreviaDocumentoCampo(
                  codigo: 'foto-dron',
                  nombre: nombre,
                  version: _version(foto),
                  descargar: (ruta) => _descargar(context, foto, ruta),
                ),
          motivo: motivo == null
              ? null
              : l10n.proveedorDronFotoRechazada(motivo),
          nota: aprobada ? l10n.proveedorDronFotoAprobadaNota : null,
          aviso: estado.aviso,
          extra: [
            if (foto != null && !aprobada)
              BotonSecundarioCampo(
                key: const Key('dron-foto-quitar'),
                icono: Icons.delete_outline_rounded,
                anchoCompleto: true,
                texto: l10n.proveedorDronFotoQuitar,
                onPressed: estado.enCurso ? null : () => _quitar(foto),
              ),
          ],
          accion: aprobada
              ? null
              : BotonPrimarioCampo(
                  key: const Key('dron-foto-accion'),
                  anchoCompleto: true,
                  icono: Icons.add_a_photo_outlined,
                  texto: foto == null
                      ? l10n.proveedorDronFotoTomar
                      : l10n.proveedorDronFotoCambiar,
                  onPressed: estado.enCurso ? null : () => _tomar(foto),
                ),
        );
      },
    );
  }

  /// La foto como la versión que muestra la vista previa compartida.
  static VersionDocumento _version(FotoDelDron foto) => VersionDocumento(
    id: foto.id,
    estado: switch (foto.estado) {
      EstadoFotoDron.aprobada => EstadoVersion.aprobado,
      EstadoFotoDron.rechazada => EstadoVersion.rechazado,
      EstadoFotoDron.enRevision => EstadoVersion.pendienteVerificacion,
    },
    esVigente: foto.estado == EstadoFotoDron.aprobada,
    esReemplazo: false,
    bytes: 0,
    tipoArchivo: TipoArchivo.imagen,
    puedeReemplazar: false,
    puedeAnular: false,
    motivoRechazo: foto.motivo,
    urlMiniatura: foto.urlMiniatura,
    urlMedia: foto.urlMedia,
  );

  static Future<Uint8List?> _descargar(
    BuildContext context,
    FotoDelDron foto,
    String ruta,
  ) async {
    final bytes = await context.read<DronesRepositorio>().descargarFoto(
      FotoDelDron(id: foto.id, estado: foto.estado, urlMiniatura: ruta),
    );
    return bytes.isEmpty ? null : bytes;
  }
}

/// Cómo se dice el estado de una foto; `null` si todavía no se subió.
({String etiqueta, IconData icono, TonoEstado tono}) aspectoFotoDron(
  AppLocalizations l10n,
  EstadoFotoDron? estado,
) => switch (estado) {
  null => (
    etiqueta: l10n.documentosEtapaFaltante,
    icono: Icons.add_a_photo_outlined,
    tono: TonoEstado.neutro,
  ),
  EstadoFotoDron.enRevision => (
    etiqueta: estado.etiqueta,
    icono: Icons.hourglass_top_rounded,
    tono: TonoEstado.info,
  ),
  EstadoFotoDron.aprobada => (
    etiqueta: estado.etiqueta,
    icono: Icons.check_circle_rounded,
    tono: TonoEstado.exito,
  ),
  EstadoFotoDron.rechazada => (
    etiqueta: estado.etiqueta,
    icono: Icons.cancel_outlined,
    tono: TonoEstado.error,
  ),
};
