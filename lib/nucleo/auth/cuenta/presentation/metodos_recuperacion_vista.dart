import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../soporte/presentation/ayuda_soporte_pantalla.dart';
import '../../../ui/componentes/esqueleto_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'flujo_codigo_vista.dart';
import 'metodos_recuperacion_cubit.dart';

/// Los métodos de recuperación que ofrece el servidor: esqueleto mientras se
/// leen, las opciones que llegan (una sola queda destacada), un aviso con
/// reintento si no se pudieron leer y, si el servidor no ofrece ninguno, una
/// salida a «Ayuda y soporte».
class MetodosRecuperacionVista extends StatelessWidget {
  const MetodosRecuperacionVista({required this.selector, super.key});

  /// Dibuja las opciones con los [canales] que llegaron.
  final Widget Function(List<CanalCodigo> canales) selector;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MetodosRecuperacionCubit>();
    return BlocBuilder<MetodosRecuperacionCubit, MetodosRecuperacionEstado>(
      builder: (context, estado) => switch (estado.etapa) {
        EtapaMetodos.cargando => const _EsqueletoMetodos(),
        EtapaMetodos.falla => _FallaMetodos(
          falla: estado.falla!,
          alReintentar: cubit.cargar,
        ),
        EtapaMetodos.listo =>
          estado.metodos.isEmpty
              ? const _SinMetodos()
              : selector(estado.metodos),
      },
    );
  }
}

class _EsqueletoMetodos extends StatelessWidget {
  const _EsqueletoMetodos();

  @override
  Widget build(BuildContext context) {
    return const EsqueletoPantallaCampo(
      key: Key('metodos-cargando'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EsqueletoCampo(alto: ObjetivoTactilCampo.guantes, radio: 16),
          SizedBox(height: EspaciadoCampo.s),
          EsqueletoCampo(alto: ObjetivoTactilCampo.guantes, radio: 16),
        ],
      ),
    );
  }
}

class _FallaMetodos extends StatelessWidget {
  const _FallaMetodos({required this.falla, required this.alReintentar});

  final CuentaFalla falla;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('metodos-falla'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AvisoFallaCuenta(falla: falla),
        const SizedBox(height: EspaciadoCampo.s),
        TextButton(
          key: const Key('metodos-reintentar'),
          style: TextButton.styleFrom(
            foregroundColor: context.paleta.acentoTexto,
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          ),
          onPressed: alReintentar,
          child: Text(l10n.cuentaMetodosReintentar),
        ),
      ],
    );
  }
}

class _SinMetodos extends StatelessWidget {
  const _SinMetodos();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('metodos-vacio'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: AvisoMarketplace(
            mensaje: l10n.cuentaMetodosVacio,
            tono: TonoAviso.info,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        TextButton(
          key: const Key('metodos-soporte'),
          style: TextButton.styleFrom(
            foregroundColor: context.paleta.acentoTexto,
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AyudaSoportePantalla(),
            ),
          ),
          child: Text(l10n.soporteTitulo),
        ),
      ],
    );
  }
}
