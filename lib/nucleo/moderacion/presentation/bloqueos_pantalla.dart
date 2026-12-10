import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/estado_falla.dart';
import '../../marketplace/ui/estado_vacio_marketplace.dart';
import '../../marketplace/ui/formato_marketplace.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/moderacion.dart';
import 'bloqueos_cubit.dart';
import 'moderacion_cubit.dart';
import 'textos_moderacion.dart';

/// «Usuarios bloqueados» (Perfil, Privacidad y datos): los bloqueos vigentes
/// de la cuenta, cada uno con «Desbloquear». Todo es en línea.
class BloqueosPantalla extends StatelessWidget {
  const BloqueosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          BloqueosCubit(context.read<ModeracionRepositorio>())..cargar(),
      child: PaginaPerfilCampo(
        titulo: t.bloqueadosTitulo,
        cuerpo: const _Cuerpo(),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocConsumer<BloqueosCubit, BloqueosEstado>(
      listenWhen: (a, b) =>
          a.fallaAccion != b.fallaAccion && b.fallaAccion != null,
      listener: (context, estado) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(textoErrorModeracion(t, estado.fallaAccion!))),
        ),
      builder: (context, estado) {
        final cubit = context.read<BloqueosCubit>();
        switch (estado.fase) {
          case FaseBloqueos.cargando:
            return const Center(
              child: CircularProgressIndicator(key: ValueKey('bloqueos-carga')),
            );
          case FaseBloqueos.error:
            return EstadoFalla(
              sinConexion: estado.sinConexion,
              queNoCargo: t.bloqueadosQueNoCargo,
              alReintentar: cubit.cargar,
            );
          case FaseBloqueos.lista:
            if (estado.bloqueos.isEmpty) {
              return EstadoVacioMarketplace(
                key: const ValueKey('bloqueos-vacio'),
                icono: Icons.block_rounded,
                titulo: t.bloqueadosVacioTitulo,
                detalle: t.bloqueadosVacioDetalle,
              );
            }
            return ListView.separated(
              padding: PaginaPerfilCampo.relleno,
              itemCount: estado.bloqueos.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EspaciadoCampo.m),
              itemBuilder: (context, i) {
                final b = estado.bloqueos[i];
                return _FilaBloqueo(
                  bloqueo: b,
                  ocupado: estado.desbloqueando == b.id,
                  alDesbloquear: estado.desbloqueando != null
                      ? null
                      : () async {
                          final r = await cubit.desbloquear(b.id);
                          if (r != ResultadoModeracion.ok || !context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(content: Text(t.moderacionDesbloqueado)),
                            );
                        },
                );
              },
            );
        }
      },
    );
  }
}

class _FilaBloqueo extends StatelessWidget {
  const _FilaBloqueo({
    required this.bloqueo,
    required this.ocupado,
    required this.alDesbloquear,
  });

  final Bloqueo bloqueo;
  final bool ocupado;
  final VoidCallback? alDesbloquear;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Container(
      key: ValueKey('bloqueo-${bloqueo.id}'),
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      decoration: BoxDecoration(
        color: paleta.superficie,
        border: Border.all(color: paleta.bordeTarjeta),
        borderRadius: BorderRadius.circular(RadioCampo.media),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            bloqueo.contraparte,
            style: TipografiaCampo.tituloTarjeta.copyWith(color: paleta.texto),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            t.bloqueadosDesde(
              FormatoMarketplace.fechaCorta(bloqueo.bloqueadoEn),
            ),
            style: TipografiaCampo.cuerpoSecundario.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            label: t.bloqueadosDesbloquearSemantica(bloqueo.contraparte),
            excludeSemantics: true,
            button: true,
            child: BotonSecundarioCampo(
              key: ValueKey('desbloquear-${bloqueo.id}'),
              texto: t.moderacionDesbloquear,
              enviando: ocupado,
              onPressed: alDesbloquear,
            ),
          ),
        ],
      ),
    );
  }
}
