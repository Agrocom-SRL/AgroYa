import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../marketplace/dominio/falla.dart';
import '../../../notificaciones/presentation/refresco_por_cuenta.dart';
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
/// aprobar. Con [DatosPersonalesRepositorio], cada fila lleva a su bloque
/// (nombre; cédula y número celular); el correo lleva a su cambio con código. Al pie, «Eliminar cuenta».
///
/// La empresa de referencia opcional (ADR 0096) se ve en el grupo de la
/// cuenta con la etiqueta de la app según [rol] («Razón social (opcional)»
/// en el cliente, «Empresa (opcional)» en el operador, como en el registro)
/// y, si el servidor la deja editar y hay [guardarEmpresa], se edita en una
/// hoja.
class MisDatosPagina extends StatelessWidget {
  const MisDatosPagina({
    required this.leer,
    required this.rol,
    this.guardarEmpresa,
    this.alCerrarSesion,
    super.key,
  });

  /// La lectura de la app (red o demo).
  final Future<MisDatos> Function() leer;

  /// La app que muestra la página: decide la etiqueta de la empresa.
  final RolApp rol;

  /// Guarda la empresa de referencia; `null` la borra. Sin él no se edita.
  final Future<void> Function(String? empresa)? guardarEmpresa;

  /// Limpia la sesión local cuando la eliminación de la cuenta queda pedida.
  /// Sin él no se ofrece «Eliminar cuenta».
  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MisDatosCubit(leer)..cargar(),
    child: Builder(
      builder: (context) => RefrescoPorCuenta(
        alRefrescar: context.read<MisDatosCubit>().refrescar,
        child: _Vista(
          alCerrarSesion: alCerrarSesion,
          rol: rol,
          guardarEmpresa: guardarEmpresa,
        ),
      ),
    ),
  );
}

/// La etiqueta del campo de la empresa, la misma del registro.
String etiquetaEmpresaMisDatos(AppLocalizations l10n, RolApp rol) =>
    switch (rol) {
      RolApp.cliente => l10n.registroEmpresaCliente,
      RolApp.operador => l10n.registroEmpresaOperador,
    };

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
  const _Vista({
    required this.alCerrarSesion,
    required this.rol,
    required this.guardarEmpresa,
  });

  final VoidCallback? alCerrarSesion;
  final RolApp rol;
  final Future<void> Function(String? empresa)? guardarEmpresa;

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

    final etiquetaEmpresa = etiquetaEmpresaMisDatos(l10n, rol);

    /// La fila de la empresa de referencia, en el grupo de la cuenta.
    Widget? filaEmpresa(EmpresaMisDatos? empresa) {
      if (empresa == null) return null;
      final guardar = guardarEmpresa;
      return FilaDatoCampo(
        key: const Key('mis-datos-empresa-referencia'),
        etiqueta: etiquetaEmpresa,
        icono: Icons.storefront_outlined,
        valor: empresa.valor,
        alToque: empresa.editable && guardar != null
            ? () async {
                final guardado = await mostrarHojaInferiorCampo<bool>(
                  context: context,
                  builder: (_) => _HojaEmpresa(
                    etiqueta: etiquetaEmpresa,
                    inicial: empresa.valor,
                    guardar: guardar,
                  ),
                );
                if (guardado == true && context.mounted) await cubit.cargar();
              }
            : null,
      );
    }

    return BlocBuilder<MisDatosCubit, EstadoMisDatos>(
      builder: (context, estado) {
        final datos = estado.datos;
        final empresa = filaEmpresa(datos?.empresa);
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
                        if (empresa != null &&
                            (g.titulo == TextosMisDatos.grupoCliente ||
                                g.titulo == TextosMisDatos.grupoOperador))
                          empresa,
                      ],
                    ),
                  ),
                  const SizedBox(height: PaginaPerfilCampo.separacion),
                ],
                if (seguridad && alCerrarSesion != null) ...[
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

/// Edita la empresa de referencia: vacía la borra. Cierra con `true` al
/// guardar; un rechazo del servidor se muestra bajo el campo.
class _HojaEmpresa extends StatefulWidget {
  const _HojaEmpresa({
    required this.etiqueta,
    required this.inicial,
    required this.guardar,
  });

  final String etiqueta;
  final String? inicial;
  final Future<void> Function(String? empresa) guardar;

  @override
  State<_HojaEmpresa> createState() => _HojaEmpresaState();
}

class _HojaEmpresaState extends State<_HojaEmpresa> {
  late final _empresa = TextEditingController(text: widget.inicial ?? '');
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _empresa.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final l10n = AppLocalizations.of(context);
    final texto = _empresa.text.trim();
    if (texto.length > largoMaximoEmpresaMisDatos) {
      setState(
        () => _error = l10n.registroCelularDemasiadoLargo(
          largoMaximoEmpresaMisDatos,
        ),
      );
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.guardar(texto.isEmpty ? null : texto);
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = e is OperacionRechazada && e.mensaje.trim().isNotEmpty
            ? e.mensaje
            : l10n.misDatosEmpresaErrorGuardar;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CampoFormularioMarketplace(
            key: const Key('mis-datos-empresa-campo'),
            etiqueta: widget.etiqueta,
            controller: _empresa,
            ayuda: l10n.misDatosEmpresaAyuda,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.organizationName],
            errorServidor: _error,
            enabled: !_enviando,
            onFieldSubmitted: (_) => _guardar(),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          BotonPrincipalMarketplace(
            key: const Key('mis-datos-empresa-guardar'),
            texto: l10n.misDatosEmpresaGuardar,
            enviando: _enviando,
            onPressed: _enviando ? null : _guardar,
          ),
        ],
      ),
    );
  }
}
