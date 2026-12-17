import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../../../auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../auth/cuenta/presentation/eliminar_cuenta_pantalla.dart';
import '../../../auth/cuenta/presentation/recuperar_cuenta_pantalla.dart';
import '../../datos/domain/datos_personales_repositorio.dart';
import '../../datos/presentation/editar_datos_pantalla.dart';
import '../domain/mis_datos.dart';
import 'mis_datos_cubit.dart';

/// «Mis datos»: lo que la cuenta tiene registrado, cada dato con su ícono y
/// sin notas ni candados (ADR 0056). Siempre abre, también con la cuenta sin
/// aprobar. Con [DatosPersonalesRepositorio], «Editar perfil» recorre los
/// dos bloques (nombre; cédula y celular) y cada fila lleva a su bloque; el
/// correo lleva a su cambio con código. Al pie, «Eliminar cuenta».
class MisDatosPagina extends StatelessWidget {
  const MisDatosPagina({required this.leer, this.alCerrarSesion, super.key});

  /// La lectura de la app (red o demo).
  final Future<MisDatos> Function() leer;

  /// Limpia la sesión local cuando la eliminación de la cuenta queda pedida.
  /// Sin él no se ofrece «Eliminar cuenta».
  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MisDatosCubit(leer)..cargar(),
    child: _Vista(alCerrarSesion: alCerrarSesion),
  );
}

IconData _icono(ClaseDato clase) => switch (clase) {
  ClaseDato.nombre => Icons.person_outline_rounded,
  ClaseDato.documento => Icons.badge_outlined,
  ClaseDato.celular => Icons.phone_android_rounded,
  ClaseDato.correo => Icons.mail_outline_rounded,
  ClaseDato.tipo => Icons.category_outlined,
  ClaseDato.empresa => Icons.business_outlined,
  ClaseDato.documentoFiscal => Icons.receipt_long_outlined,
};

class _Vista extends StatelessWidget {
  const _Vista({required this.alCerrarSesion});

  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final edicion = context.read<DatosPersonalesRepositorio?>()?.disponible;
    final seguridad = context.read<CuentaSeguridadRepositorio?>() != null;
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<MisDatosCubit>();

    /// Lo que abre cada fila; `null` si no se toca.
    VoidCallback? alTocar(ClaseDato clase) {
      Future<void> bloque(BloqueDatos b) async {
        await abrirEditarDatos(context, bloque: b);
        if (context.mounted) await cubit.cargar();
      }

      return switch (clase) {
        ClaseDato.nombre when edicion == true => () => bloque(
          BloqueDatos.nombre,
        ),
        ClaseDato.documento || ClaseDato.celular when edicion == true =>
          () => bloque(BloqueDatos.documento),
        ClaseDato.correo when seguridad => () async {
          await abrirRecuperarCuenta(context);
          if (context.mounted) await cubit.cargar();
        },
        _ => null,
      };
    }

    return BlocBuilder<MisDatosCubit, EstadoMisDatos>(
      builder: (context, estado) {
        final datos = estado.datos;
        return PaginaPerfilCampo(
          titulo: l10n.misDatosTitulo,
          etiquetaVolver: l10n.misDatosVolver,
          cuerpo: switch (estado.fase) {
            FaseMisDatos.cargando => const Padding(
              padding: PaginaPerfilCampo.relleno,
              child: EsqueletoGrupoFilasCampo(filas: 4),
            ),
            FaseMisDatos.error => EstadoErrorMarketplace(
              titulo: l10n.misDatosErrorTitulo,
              detalle: estado.sinConexion
                  ? l10n.misDatosErrorSinConexion
                  : l10n.misDatosErrorDetalle,
              sinConexion: estado.sinConexion,
              onReintentar: context.read<MisDatosCubit>().cargar,
            ),
            FaseMisDatos.enEliminacion => _EnEliminacion(
              titulo: l10n.misDatosEliminacionTitulo,
              detalle: l10n.misDatosEliminacionDetalle,
              salida: l10n.misDatosEliminacionSalida,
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
                          FilaDatoCampo(
                            key: Key('mis-datos-${d.clase.name}'),
                            etiqueta: d.etiqueta,
                            icono: _icono(d.clase),
                            valor: d.valor,
                            alToque: alTocar(d.clase),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PaginaPerfilCampo.separacion),
                ],
                if (edicion == true)
                  BotonPrimarioCampo(
                    key: const Key('mis-datos-editar'),
                    texto: l10n.misDatosEditarPerfil,
                    onPressed: () async {
                      await abrirEditarDatos(context, continuar: true);
                      if (context.mounted) await cubit.cargar();
                    },
                  ),
                if (seguridad && alCerrarSesion != null) ...[
                  const SizedBox(height: PaginaPerfilCampo.separacion),
                  GrupoFilasCampo(
                    filas: [
                      FilaAjusteCampo(
                        clave: const Key('mis-datos-eliminar-cuenta'),
                        icono: Icons.delete_outline_rounded,
                        destructiva: true,
                        titulo: l10n.cuentaEliminarMiCuenta,
                        detalle: l10n.cuentaAjustesEliminarDetalle,
                        alToque: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EliminarCuentaPantalla(
                              alCerrarSesion: alCerrarSesion!,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          },
        );
      },
    );
  }
}

/// La cuenta pidió su eliminación: no se muestran datos y hay una salida.
class _EnEliminacion extends StatelessWidget {
  const _EnEliminacion({
    required this.titulo,
    required this.detalle,
    required this.salida,
  });

  final String titulo;
  final String detalle;
  final String salida;

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('mis-datos-en-eliminacion'),
    padding: PaginaPerfilCampo.relleno,
    children: [
      Semantics(
        header: true,
        child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
      ),
      const SizedBox(height: EspaciadoCampo.s),
      Text(
        detalle,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: context.paleta.textoSecundario),
      ),
      const SizedBox(height: PaginaPerfilCampo.separacion),
      BotonPrimarioCampo(
        key: const Key('mis-datos-eliminacion-salir'),
        texto: salida,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    ],
  );
}
