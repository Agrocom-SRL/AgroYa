import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../../datos/domain/datos_personales_repositorio.dart';
import '../../datos/presentation/datos_personales_pantalla.dart';
import '../domain/mis_datos.dart';
import 'mis_datos_cubit.dart';

/// «Mis datos»: la persona ve en solo lectura lo que la cuenta tiene
/// registrado. Siempre abre, también con la cuenta sin aprobar. Lo que no
/// se edita lleva candado y la forma de cambiarlo. «Editar perfil» solo se
/// ofrece si el servidor lo permite ([DatosPersonalesRepositorio.disponible]).
class MisDatosPagina extends StatelessWidget {
  const MisDatosPagina({required this.leer, super.key});

  /// La lectura de la app (red o demo).
  final Future<MisDatos> Function() leer;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MisDatosCubit(leer)..cargar(),
    child: const _Vista(),
  );
}

class _Vista extends StatelessWidget {
  const _Vista();

  @override
  Widget build(BuildContext context) {
    final edicion = context.read<DatosPersonalesRepositorio?>();
    return BlocBuilder<MisDatosCubit, EstadoMisDatos>(
      builder: (context, estado) {
        final datos = estado.datos;
        return PaginaPerfilCampo(
          titulo: 'Mis datos',
          etiquetaVolver: 'Volver',
          cuerpo: switch (estado.fase) {
            FaseMisDatos.cargando => const Padding(
              padding: PaginaPerfilCampo.relleno,
              child: EsqueletoGrupoFilasCampo(filas: 4),
            ),
            FaseMisDatos.error => EstadoErrorMarketplace(
              titulo: 'No pudimos cargar tus datos',
              detalle: estado.sinConexion
                  ? 'Sin conexión. Revisa tu señal e inténtalo de nuevo.'
                  : 'Inténtalo de nuevo en unos segundos.',
              sinConexion: estado.sinConexion,
              onReintentar: context.read<MisDatosCubit>().cargar,
            ),
            FaseMisDatos.listo => ListView(
              key: const Key('mis-datos-lista'),
              padding: PaginaPerfilCampo.relleno,
              children: [
                for (final g in datos!.grupos) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      left: EspaciadoCampo.xs,
                      bottom: EspaciadoCampo.s,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        g.titulo,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  TarjetaPaginaCampo(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.l,
                    ),
                    child: Column(
                      children: [
                        for (final d in g.datos)
                          FilaDatoBloqueadoCampo(
                            etiqueta: d.etiqueta,
                            valor: d.valor,
                            bloqueado: d.bloqueado,
                            nota: d.nota,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PaginaPerfilCampo.separacion),
                ],
                _Edicion(permitida: edicion?.disponible ?? false),
              ],
            ),
          },
        );
      },
    );
  }
}

class _Edicion extends StatelessWidget {
  const _Edicion({required this.permitida});

  final bool permitida;

  @override
  Widget build(BuildContext context) {
    if (permitida) {
      return BotonPrimarioCampo(
        key: const Key('mis-datos-editar'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: 'Editar perfil',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const DatosPersonalesPantalla(),
          ),
        ),
      );
    }
    return Row(
      key: const Key('mis-datos-sin-edicion'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 18,
          color: context.paleta.textoSecundario,
        ),
        const SizedBox(width: EspaciadoCampo.s),
        Expanded(
          child: Text(
            'Editar el perfil todavía no está disponible para tu cuenta. '
            'Si un dato está mal, escríbenos desde Ayuda y soporte.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.paleta.textoSecundario,
            ),
          ),
        ),
      ],
    );
  }
}
