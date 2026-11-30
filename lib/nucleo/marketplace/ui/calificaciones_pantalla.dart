import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../dominio/dominio.dart';
import 'estado_vacio_marketplace.dart';
import 'formato_marketplace.dart';

/// Pantalla de calificaciones: el promedio en grande con las estrellas
/// doradas, cuántas hay de cada puntaje y cada reseña con su autor,
/// estrellas, fecha y comentario. La usan `cliente` y `piloto` (cada rol ve
/// lo que escribió la contraparte). Sin calificaciones orienta en vez de
/// mostrar una pantalla vacía.
///
/// La estructura es la misma en las dos apps y usa la plantilla de las
/// páginas del perfil ([PaginaPerfilCampo]): en el cliente, cabecera verde,
/// tarjetas blancas sin borde, barras en el acento sobre su contenedor
/// (green-700 sobre green-100), estrellas en el dorado vivo de la paleta
/// (`estrella`; complemento de la cifra, que es la que comunica), cifras con
/// la tipografía del tema, igual que en el piloto, y el comentario en el tono suave de cuerpo.
///
/// Con [comentariosPrivados] (el cliente) no hay reseñas: lo que el piloto
/// escribe del cliente es privado (ADR 0031 de `agrocom-api`), y bajo el
/// resumen una línea lo explica.
class CalificacionesPantalla extends StatelessWidget {
  const CalificacionesPantalla({
    required this.resumen,
    this.reloj = DateTime.now,
    this.comentariosPrivados = false,
    super.key,
  });

  final ResumenCalificaciones resumen;
  final DateTime Function() reloj;
  final bool comentariosPrivados;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ahora = reloj();
    final cuerpo = resumen.total == 0 && resumen.recientes.isEmpty
        ? EstadoVacioMarketplace(
            icono: Icons.star_rounded,
            titulo: t.perfilUxCalificacionesVacioTitulo,
            detalle: t.perfilUxCalificacionesVacioDetalle,
          )
        : ListView(
            padding: PaginaPerfilCampo.relleno,
            children: EntradaCampo.escalonar([
              ResumenCalificacionesCampo(resumen: resumen),
              const SizedBox(height: PaginaPerfilCampo.separacion),
              if (comentariosPrivados)
                Text(
                  t.perfilUxCalificacionesComentariosPrivados,
                  key: const Key('calificaciones-comentarios-privados'),
                  style: EscalaPaginaCampo.secundario(context),
                )
              else
                for (final c in resumen.recientes) ...[
                  ResenaCalificacionCampo(calificacion: c, ahora: ahora),
                  const SizedBox(height: EspaciadoCampo.m),
                ],
            ]),
          );
    return PaginaPerfilCampo(
      titulo: t.perfilUxCalificacionesTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: cuerpo,
    );
  }
}

bool _esCliente(BuildContext context) =>
    context.temaCampo.flavor == Flavor.cliente;

/// Estilo de las cifras: el mismo en las dos apps (la tipografía del tema,
/// como el resumen del piloto), para que el promedio y los conteos se lean
/// igual en el cliente y en el piloto.
TextStyle _cifra(BuildContext context, TextStyle base) => base;

/// Promedio en grande y cuántas calificaciones hay de cada puntaje.
class ResumenCalificacionesCampo extends StatelessWidget {
  const ResumenCalificacionesCampo({required this.resumen, super.key});

  final ResumenCalificaciones resumen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final promedio = resumen.promedio.toStringAsFixed(1).replaceAll('.', ',');
    final mayor = resumen.porPuntaje.values.fold<int>(
      0,
      (a, b) => a > b ? a : b,
    );
    final cliente = _esCliente(context);
    return TarjetaPaginaCampo(
      key: const Key('perfil-calificaciones'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            label: l10n.proveedorPerfilCalificacionPromedioSobreCalificaciones(
              promedio,
              resumen.total,
            ),
            excludeSemantics: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: EspaciadoCampo.m,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EstrellaCampo(
                      tamano: 36,
                      color: cliente ? context.paleta.estrella : null,
                    ),
                    const SizedBox(width: EspaciadoCampo.xs),
                    Text(
                      promedio,
                      style: _cifra(
                        context,
                        TipografiaCampo.tituloHero.copyWith(
                          color: context.paleta.texto,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  resumen.total == 1
                      ? l10n.proveedorPerfilCalificacion
                      : l10n.proveedorPerfilCalificaciones(resumen.total),
                  style: EscalaPaginaCampo.cuerpo(context),
                ),
              ],
            ),
          ),
          if (mayor > 0) ...[
            const SizedBox(height: EspaciadoCampo.m),
            for (var puntaje = 5; puntaje >= 1; puntaje--)
              _BarraPuntaje(
                puntaje: puntaje,
                cantidad: resumen.porPuntaje[puntaje] ?? 0,
                mayor: mayor,
              ),
          ],
        ],
      ),
    );
  }
}

class _BarraPuntaje extends StatelessWidget {
  const _BarraPuntaje({
    required this.puntaje,
    required this.cantidad,
    required this.mayor,
  });

  final int puntaje;
  final int cantidad;
  final int mayor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final cifra = _cifra(context, EscalaPaginaCampo.secundario(context));
    final escala = MediaQuery.textScalerOf(context);
    return Semantics(
      container: true,
      label:
          '$puntaje ${puntaje == 1 ? 'estrella' : 'estrellas'}: '
          '$cantidad',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.xs),
        child: Row(
          children: [
            SizedBox(
              width: escala.scale(14),
              child: Text('$puntaje', style: cifra),
            ),
            EstrellaCampo(tamano: 14, color: paleta.textoSecundario),
            const SizedBox(width: EspaciadoCampo.s),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(RadioCampo.capsula),
                child: LinearProgressIndicator(
                  value: cantidad / mayor,
                  minHeight: 8,
                  backgroundColor: _esCliente(context)
                      ? paleta.acentoContenedor
                      : paleta.borde,
                  color: paleta.acentoTexto,
                ),
              ),
            ),
            const SizedBox(width: EspaciadoCampo.s),
            SizedBox(
              width: escala.scale(32),
              child: Text('$cantidad', style: cifra, textAlign: TextAlign.end),
            ),
          ],
        ),
      ),
    );
  }
}

class ResenaCalificacionCampo extends StatelessWidget {
  const ResenaCalificacionCampo({
    required this.calificacion,
    required this.ahora,
    super.key,
  });

  final CalificacionRecibida calificacion;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final comentario = calificacion.comentario;
    final cliente = _esCliente(context);
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            calificacion.autor,
            style: EscalaPaginaCampo.tituloFila(context),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Wrap(
            spacing: EspaciadoCampo.m,
            runSpacing: EspaciadoCampo.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CalificacionCampo(
                valor: calificacion.puntaje,
                color: cliente ? context.paleta.estrella : null,
              ),
              Text(
                FormatoMarketplace.hace(calificacion.fecha, ahora),
                style: EscalaPaginaCampo.secundario(context),
              ),
            ],
          ),
          if (comentario != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(comentario, style: EscalaPaginaCampo.cuerpo(context)),
          ],
        ],
      ),
    );
  }
}
