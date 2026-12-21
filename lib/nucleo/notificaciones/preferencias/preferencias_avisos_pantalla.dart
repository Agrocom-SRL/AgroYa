import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/estado_error_marketplace.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/tokens_campo.dart';
import '../data/ajustes_de_avisos_nativos.dart';
import '../data/preferencias_de_avisos_red.dart';
import '../domain/ajustes_de_avisos.dart';
import '../domain/categoria_aviso.dart';
import '../domain/preferencias_de_avisos.dart';
import '../presentation/canales_pantalla.dart';
import 'cuadro_hora_campo.dart';
import 'preferencias_avisos_cubit.dart';

/// Lo propio de un rol en Notificaciones, que la pantalla pone como bloque
/// propio debajo de las categorías (ADR 0060, fase 5). El operador lleva ahí «Solicitudes
/// que quieres recibir»; el cliente no lleva nada. La app lo provee en su
/// árbol para que lo reciba cualquier entrada a la pantalla (el perfil o el
/// menú ⋮).
class SeccionPreferenciasDelRol {
  const SeccionPreferenciasDelRol(this.construir);

  final WidgetBuilder construir;
}

/// Ajustes → Notificaciones, la misma pantalla en las dos apps (ADR 0060
/// fase 5): el interruptor general y uno por categoría de notificación, tal
/// como los entrega `GET /api/preferencias/avisos` (la app pinta lo que el
/// servidor manda). Cada cambio se guarda al momento con `PUT`: el
/// interruptor se mueve enseguida y vuelve a su valor si falla. Apagar una
/// categoría solo calla el push; sigue en la campana de la app.
///
/// En Android cada categoría enlaza a los ajustes de su canal en el sistema
/// (sonido e importancia). Entre el general y las categorías va el horario de
/// silencio, que guarda y aplica el servidor. Debajo, lo propio del rol
/// ([seccionDelRol]) y, al final, el enlace a los canales de este teléfono.
class PreferenciasAvisosPantalla extends StatelessWidget {
  const PreferenciasAvisosPantalla({
    this.repositorio,
    this.ajustes,
    this.seccionDelRol,
    super.key,
  });

  /// Por defecto, el que provee la app; sin él (demo), uno en memoria.
  final PreferenciasDeAvisosRepositorio? repositorio;

  /// Los ajustes del sistema; por defecto, los del teléfono.
  final AjustesDeAvisos? ajustes;

  /// Lo propio del rol; por defecto, la [SeccionPreferenciasDelRol] que
  /// provee la app, si hay una.
  final SeccionPreferenciasDelRol? seccionDelRol;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo =
        repositorio ??
        context.read<PreferenciasDeAvisosRepositorio?>() ??
        PreferenciasDeAvisosDemo();
    final seccion = seccionDelRol ?? context.read<SeccionPreferenciasDelRol?>();
    return BlocProvider(
      create: (_) => PreferenciasAvisosCubit(repo)..cargar(),
      child: BlocListener<PreferenciasAvisosCubit, PreferenciasAvisosEstado>(
        listenWhen: (a, b) => b.fallosAlGuardar > a.fallosAlGuardar,
        listener: (context, estado) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(estado.mensajeError ?? l10n.prefAvisosErrorGuardar),
            ),
          ),
        child: PaginaPerfilCampo(
          titulo: l10n.prefAvisosTitulo,
          etiquetaVolver: l10n.componentesVolver,
          cuerpo: _Cuerpo(
            ajustes: ajustes ?? const AjustesDeAvisosNativos(),
            seccion: seccion,
          ),
        ),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.ajustes, this.seccion});

  final AjustesDeAvisos ajustes;
  final SeccionPreferenciasDelRol? seccion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<PreferenciasAvisosCubit, PreferenciasAvisosEstado>(
      builder: (context, estado) {
        switch (estado.carga) {
          case CargaPreferencias.cargando:
            return const Padding(
              padding: PaginaPerfilCampo.relleno,
              child: EsqueletoGrupoFilasCampo(filas: 5, conTitulo: false),
            );
          case CargaPreferencias.error:
            return EstadoErrorMarketplace(
              titulo: l10n.prefAvisosErrorCargar,
              compacto: true,
              onReintentar: () =>
                  context.read<PreferenciasAvisosCubit>().cargar(),
            );
          case CargaPreferencias.lista:
            break;
        }
        final p = estado.preferencias!;
        final cubit = context.read<PreferenciasAvisosCubit>();
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.prefAvisosIntro,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            TarjetaPaginaCampo(
              child: _FilaInterruptor(
                clave: const Key('pref-general'),
                titulo: l10n.prefAvisosGeneral,
                detalle: l10n.prefAvisosGeneralDetalle,
                valor: p.general,
                alCambiar: cubit.cambiarGeneral,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            TarjetaPaginaCampo(child: _TarjetaSilencio(silencio: p.silencio)),
            const SizedBox(height: EspaciadoCampo.m),
            for (final c in p.categorias) ...[
              TarjetaPaginaCampo(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FilaInterruptor(
                      clave: Key('pref-${c.id}'),
                      titulo: c.titulo,
                      detalle: c.descripcion,
                      valor: c.activo,
                      alCambiar: (v) => cubit.cambiarCategoria(c.id, activo: v),
                      // Apagado el general, una categoría común no suena
                      // aunque esté encendida; una que lo ignora, sí.
                      atenuado: !p.general && !c.ignoraGeneral,
                    ),
                    if (c.ignoraGeneral)
                      Padding(
                        padding: const EdgeInsets.only(top: EspaciadoCampo.s),
                        child: Text(
                          l10n.prefAvisosIgnoraGeneral,
                          style: EscalaPaginaCampo.secundario(context),
                        ),
                      ),
                    if (ajustes.esAndroid && CategoriaAviso.deId(c.id) != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          key: Key('ajustes-sistema-${c.id}'),
                          onPressed: () => ajustes.abrirCanal(
                            CategoriaAviso.deId(c.id)!.canalAndroid,
                          ),
                          child: Semantics(
                            label:
                                '${l10n.prefAvisosAjustesSistema}: ${c.titulo}',
                            excludeSemantics: true,
                            child: Text(l10n.prefAvisosAjustesSistema),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (seccion != null) ...[
              const SizedBox(height: EspaciadoCampo.m),
              seccion!.construir(context),
              const SizedBox(height: PaginaPerfilCampo.separacion),
            ],
            TextButton(
              key: const Key('pref-horarios'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CanalesPantalla(),
                ),
              ),
              child: Text(l10n.prefAvisosHorarios),
            ),
          ],
        );
      },
    );
  }
}

/// El horario de silencio de la cuenta: interruptor y las dos horas. Lo
/// guarda y lo aplica el servidor; si lo rechaza, vuelve al anterior.
class _TarjetaSilencio extends StatelessWidget {
  const _TarjetaSilencio({required this.silencio});

  final SilencioDeAvisos silencio;

  Future<void> _elegirHora(BuildContext context, {required bool desde}) async {
    final cubit = context.read<PreferenciasAvisosCubit>();
    final actual = _aHora(desde ? silencio.desde : silencio.hasta);
    final hora = await showTimePicker(context: context, initialTime: actual);
    if (hora == null) return;
    final texto =
        '${hora.hour.toString().padLeft(2, '0')}:'
        '${hora.minute.toString().padLeft(2, '0')}';
    await cubit.cambiarSilencio(
      desde
          ? silencio.copiarCon(desde: texto)
          : silencio.copiarCon(hasta: texto),
    );
  }

  static TimeOfDay _aHora(String texto) {
    final partes = texto.split(':');
    return TimeOfDay(
      hour: int.tryParse(partes.first) ?? 0,
      minute: partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PreferenciasAvisosCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilaInterruptor(
          clave: const Key('pref-silencio'),
          titulo: l10n.avisosHorarioSilencio,
          detalle: silencio.activo
              ? l10n.avisosHorarioSilencioDetalle(
                  silencio.desde,
                  silencio.hasta,
                )
              : l10n.avisosHorarioSilencioApagado,
          valor: silencio.activo,
          alCambiar: (v) =>
              cubit.cambiarSilencio(silencio.copiarCon(activo: v)),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Wrap(
          spacing: EspaciadoCampo.s,
          runSpacing: EspaciadoCampo.s,
          children: [
            CuadroHoraCampo(
              key: const Key('silencio-desde'),
              onPressed: () => _elegirHora(context, desde: true),
              atenuado: !silencio.activo,
              etiqueta: l10n.avisosHorarioDesde,
              hora: silencio.desde,
            ),
            CuadroHoraCampo(
              key: const Key('silencio-hasta'),
              onPressed: () => _elegirHora(context, desde: false),
              atenuado: !silencio.activo,
              etiqueta: l10n.avisosHorarioHasta,
              hora: silencio.hasta,
            ),
          ],
        ),
      ],
    );
  }
}

class _FilaInterruptor extends StatelessWidget {
  const _FilaInterruptor({
    required this.clave,
    required this.titulo,
    required this.detalle,
    required this.valor,
    required this.alCambiar,
    this.atenuado = false,
  });

  final Key clave;
  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;
  final bool atenuado;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: atenuado ? 0.6 : 1,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: EscalaPaginaCampo.tituloFila(context)),
                if (detalle.isNotEmpty)
                  Text(detalle, style: EscalaPaginaCampo.secundario(context)),
              ],
            ),
          ),
          Semantics(
            label: titulo,
            toggled: valor,
            child: Switch(key: clave, value: valor, onChanged: alCambiar),
          ),
        ],
      ),
    );
  }
}
