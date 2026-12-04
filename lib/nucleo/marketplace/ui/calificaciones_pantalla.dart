import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../paginacion/pagina_de.dart';
import '../../paginacion/paginacion_cubit.dart';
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
/// estrellas, fecha y comentario. La usan `cliente` y `operador` (cada rol ve
/// lo que escribió la contraparte: el cliente, las reseñas de los operadores,
/// ADR 0051 de `agrocom-api`). Sin calificaciones orienta en vez de mostrar
/// una pantalla vacía.
///
/// La estructura es la misma en las dos apps y usa la plantilla de las
/// páginas del perfil ([PaginaPerfilCampo]): en el cliente, cabecera verde,
/// tarjetas blancas sin borde, barras en el acento sobre su contenedor
/// (green-700 sobre green-100), estrellas en el dorado vivo de la paleta
/// (`estrella`; complemento de la cifra, que es la que comunica), cifras con
/// la tipografía del tema, igual que en el operador, y el comentario en el tono suave de cuerpo.
/// Las reseñas usan el mismo componente ([ResenaCalificacionCampo]) en las
/// dos apps.
class CalificacionesPantalla extends StatelessWidget {
  const CalificacionesPantalla({
    required this.resumen,
    this.cargarPagina,
    this.reloj = DateTime.now,
    super.key,
  });

  /// El resumen con la primera página de reseñas.
  final ResumenCalificaciones resumen;

  /// Pide las reseñas de una página (desde 1) al servidor. Sin él la lista
  /// es solo la primera página; con él se piden las demás al desplazarse y
  /// al deslizar hacia abajo se vuelve a la primera.
  final Future<ResumenCalificaciones> Function(int pagina)? cargarPagina;

  final DateTime Function() reloj;

  /// La página de reseñas que sigue a [pagina] según las [paginas] totales.
  static PaginaDe<CalificacionRecibida> _pagina(
    ResumenCalificaciones r,
    int pagina,
  ) => PaginaDe(
    items: r.recientes,
    siguiente: pagina < r.paginas ? pagina + 1 : null,
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cuerpo = resumen.total == 0 && resumen.recientes.isEmpty
        ? EstadoVacioMarketplace(
            icono: Icons.star_rounded,
            ilustracion: IlustracionCampo.vacioCalificaciones,
            titulo: t.perfilUxCalificacionesVacioTitulo,
            detalle: t.perfilUxCalificacionesVacioDetalle,
          )
        : BlocProvider(
            create: (_) => PaginacionCubit<CalificacionRecibida>((desde) async {
              final pagina = (desde as int?) ?? 1;
              final cargar = cargarPagina;
              if (cargar == null) return _pagina(resumen, 1);
              return _pagina(await cargar(pagina), pagina);
            }, inicial: _pagina(resumen, 1)),
            child: _ListaResenas(resumen: resumen, reloj: reloj),
          );
    return PaginaPerfilCampo(
      titulo: t.perfilUxCalificacionesTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: cuerpo,
    );
  }
}

/// Resumen y reseñas con carga perezosa: solo se construyen las visibles y
/// la página siguiente se pide al acercarse al final.
class _ListaResenas extends StatelessWidget {
  const _ListaResenas({required this.resumen, required this.reloj});

  final ResumenCalificaciones resumen;
  final DateTime Function() reloj;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PaginacionCubit<CalificacionRecibida>>();
    final ahora = reloj();
    return BlocBuilder<
      PaginacionCubit<CalificacionRecibida>,
      EstadoPaginacion<CalificacionRecibida>
    >(
      builder: (context, estado) => ListaPaginadaCampo<CalificacionRecibida>(
        key: const Key('calificaciones-lista'),
        estado: estado.paraLista(),
        margen: PaginaPerfilCampo.relleno,
        separacion: EspaciadoCampo.m,
        separacionTrasEncabezado: PaginaPerfilCampo.separacion,
        mostrarFin: false,
        esqueletoFila: const EsqueletoTarjetaCalificacion(),
        encabezado: ResumenCalificacionesCampo(resumen: resumen),
        onRefrescar: cubit.refrescar,
        onCargarMas: cubit.cargarMas,
        constructorItem: (context, c, _) =>
            ResenaCalificacionCampo(calificacion: c, ahora: ahora),
      ),
    );
  }
}

bool _esCliente(BuildContext context) =>
    context.temaCampo.flavor == Flavor.cliente;

/// Estilo de las cifras: el mismo en las dos apps (la tipografía del tema,
/// como el resumen del operador), para que el promedio y los conteos se lean
/// igual en el cliente y en el operador.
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
