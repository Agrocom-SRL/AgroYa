import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/documentos/presentation/documentos_campo.dart'
    show colorTextoEstado;
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/foto_dron_pantalla.dart';
import 'package:agroya/operador/dron/presentation/foto_dron_remota.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_cubit.dart';

/// Provee las fotos del dron [dronId] a [child].
class ProveedorFotosDron extends StatelessWidget {
  const ProveedorFotosDron({
    required this.dronId,
    required this.child,
    super.key,
  });

  final String dronId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => FotosDronCubit(
        context.read<DronesRepositorio>(),
        context.read<PreparadorFoto>(),
        l10n,
        dronId,
      )..cargar(),
      child: child,
    );
  }
}

/// Las fotos de un dron, también del ya aprobado (ADR 0063): solo vistas
/// previas; cada una abre su página. Con [recienRegistrado] es el paso que
/// sigue a registrar el dron: se pueden subir ahora o después.
class FotosDronPantalla extends StatelessWidget {
  const FotosDronPantalla({
    required this.dron,
    this.recienRegistrado = false,
    super.key,
  });

  final Dron dron;
  final bool recienRegistrado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ProveedorFotosDron(
      dronId: dron.id,
      child: PaginaPerfilCampo(
        titulo: l10n.proveedorDronVerFotos,
        conVolver: !recienRegistrado,
        pie: recienRegistrado
            ? BotonPrimarioCampo(
                key: const Key('dron-listo'),
                texto: l10n.proveedorDronListo,
                anchoCompleto: true,
                onPressed: () => Navigator.of(context).pop(true),
              )
            : null,
        cuerpo: ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            if (recienRegistrado) ...[
              TarjetaPaginaCampo(
                child: TituloSeccionPaginaCampo(
                  titulo: l10n.proveedorDronRegistradoTitulo,
                  detalle: l10n.proveedorDronRegistradoDetalle,
                ),
              ),
              const SizedBox(height: PaginaPerfilCampo.separacion),
            ],
            TituloSeccionPaginaCampo(
              titulo: dron.modelo,
              detalle: l10n.proveedorDronFotosAyuda,
            ),
            const SizedBox(height: EspaciadoCampo.m),
            const SeccionFotosDron(),
          ],
        ),
      ),
    );
  }
}

/// Las vistas previas de las fotos del dron, numeradas, y la casilla para
/// agregar otra. No sube nada acá: tocar una abre [FotoDronPantalla]. Lee el
/// [FotosDronCubit] del contexto.
class SeccionFotosDron extends StatelessWidget {
  const SeccionFotosDron({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<FotosDronCubit, FotosDronEstado>(
      builder: (context, estado) {
        if (estado.soloTitular) {
          return AvisoMarketplace(
            key: const Key('dron-fotos-solo-titular'),
            mensaje: l10n.proveedorDronFotosSoloTitular,
          );
        }
        if (estado.cargando) {
          return const EsqueletoCampo(alto: 120, radio: RadioCampo.cuadro);
        }
        final falla = estado.fallaCarga;
        if (falla != null) {
          return EstadoErrorMarketplace(
            compacto: true,
            titulo: l10n.proveedorDronFotosErrorCarga,
            detalle: falla.mensaje,
            sinConexion: falla.sinRed,
            onReintentar: context.read<FotosDronCubit>().cargar,
          );
        }
        // Con el texto muy ampliado, dos por fila: el estado se lee entero.
        final columnas = MediaQuery.textScalerOf(context).scale(10) > 13
            ? 2
            : 3;
        return LayoutBuilder(
          builder: (context, c) {
            final ancho =
                (c.maxWidth - EspaciadoCampo.m * (columnas - 1)) / columnas;
            return Wrap(
              spacing: EspaciadoCampo.m,
              runSpacing: EspaciadoCampo.m,
              children: [
                for (final (i, f) in estado.fotos.indexed)
                  SizedBox(
                    width: ancho,
                    child: _VistaPrevia(numero: i + 1, foto: f),
                  ),
                SizedBox(
                  width: ancho,
                  child: _Agregar(hayFotos: estado.fotos.isNotEmpty),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({required this.numero, required this.foto});

  final int numero;
  final FotoDelDron foto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aspecto = aspectoFotoDron(l10n, foto.estado);
    return _Casilla(
      clave: Key('dron-foto-${foto.id}'),
      semantica: l10n.proveedorDronFotoDeServidor(
        numero,
        aspecto.etiqueta.toLowerCase(),
      ),
      titulo: l10n.proveedorDronFotoNumero(numero),
      detalle: aspecto.etiqueta,
      colorDetalle: colorTextoEstado(context, aspecto.tono),
      alToque: () => abrirFotoDron(context, foto: foto),
      child: FotoDronRemota(foto: foto),
    );
  }
}

class _Agregar extends StatelessWidget {
  const _Agregar({required this.hayFotos});

  final bool hayFotos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = hayFotos
        ? l10n.proveedorDronAgregarOtraFoto
        : l10n.proveedorDronAgregarFoto;
    return _Casilla(
      clave: const Key('dron-foto-agregar'),
      semantica: texto,
      titulo: texto,
      alToque: () => abrirFotoDron(context),
      child: ColoredBox(
        color: paleta.acentoContenedor,
        child: Icon(
          Icons.add_a_photo_outlined,
          size: 32,
          color: paleta.sobreAcentoContenedor,
        ),
      ),
    );
  }
}

/// Una casilla cuadrada tocable con su nombre y, si lo hay, su estado.
class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.clave,
    required this.semantica,
    required this.titulo,
    required this.alToque,
    required this.child,
    this.detalle,
    this.colorDetalle,
  });

  final Key clave;
  final String semantica;
  final String titulo;
  final String? detalle;
  final Color? colorDetalle;
  final VoidCallback alToque;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final detalle = this.detalle;
    return Semantics(
      button: true,
      label: semantica,
      onTap: alToque,
      excludeSemantics: true,
      child: InkWell(
        key: clave,
        onTap: alToque,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Material(
                color: context.paleta.superficie,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                  side: context.bordePerfil,
                ),
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              titulo,
              style: TipografiaCampo.metadatoFuerte.copyWith(
                color: context.paleta.texto,
              ),
            ),
            if (detalle != null)
              Text(
                detalle,
                style: TipografiaCampo.metadato.copyWith(color: colorDetalle),
              ),
          ],
        ),
      ),
    );
  }
}
