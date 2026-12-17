import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'ajustes_seguridad_cubit.dart';
import 'flujo_codigo_cubit.dart';
import 'flujo_codigo_vista.dart';
import 'paso_celular_vista.dart';
import 'textos_cuenta_seguridad.dart';

/// Abre «Recuperar tu cuenta» con el repositorio de seguridad del árbol.
Future<void> abrirRecuperarCuenta(BuildContext context) {
  final repositorio = context.read<CuentaSeguridadRepositorio>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: repositorio,
        child: const RecuperarCuentaPantalla(),
      ),
    ),
  );
}

/// «Recuperar tu cuenta» (ADR 0087 de `agroya-web`, paso 4): el correo de
/// acceso con su verificación y el celular de contacto, tal como los entrega
/// el servidor (`GET /api/auth/sesion`). El correo se agrega o cambia con un
/// código por correo; el celular no se verifica ni se cambia desde la app
/// (ADR 0089 de `agroya-web`): lo cambia la oficina.
class RecuperarCuentaPantalla extends StatelessWidget {
  const RecuperarCuentaPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) =>
          AjustesSeguridadCubit(context.read<CuentaSeguridadRepositorio>())
            ..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.recuperarCuentaTitulo,
        etiquetaVolver: l10n.componentesVolver,
        cuerpo: ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.recuperarCuentaExplicacion,
              key: const Key('recuperar-explicacion'),
              style: EscalaPaginaCampo.secundario(context),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            const _Contactos(),
          ],
        ),
      ),
    );
  }
}

class _Contactos extends StatelessWidget {
  const _Contactos();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<AjustesSeguridadCubit>();
    return BlocBuilder<AjustesSeguridadCubit, AjustesSeguridadEstado>(
      builder: (context, estado) => switch (estado) {
        AjustesSeguridadCargando() => const Center(
          child: Padding(
            padding: EdgeInsets.all(EspaciadoCampo.l),
            child: CircularProgressIndicator(),
          ),
        ),
        AjustesSeguridadError(:final falla) => GrupoFilasCampo(
          filas: [
            FilaAjusteCampo(
              clave: const Key('recuperar-reintentar'),
              icono: falla is CuentaSinConexion
                  ? Icons.cloud_off_rounded
                  : Icons.error_outline_rounded,
              titulo: l10n.recuperarCuentaTitulo,
              detalle: l10n.recuperarCuentaReintentar(
                TextosCuentaSeguridad.falla(l10n, falla),
              ),
              trailing: Icon(
                Icons.refresh_rounded,
                color: context.paleta.textoSecundario,
              ),
              alToque: cubit.cargar,
            ),
          ],
        ),
        AjustesSeguridadListo(:final perfil) => GrupoFilasCampo(
          filas: [
            _filaCorreo(
              context,
              contacto: perfil.correo,
              verificado: perfil.correoVerificado,
            ),
            FilaAjusteCampo(
              clave: const Key('recuperar-celular'),
              icono: Icons.phone_android_rounded,
              titulo: l10n.recuperarCuentaCelular,
              detalle: perfil.telefono == null || perfil.telefono!.isEmpty
                  ? l10n.recuperarCuentaSinAgregar
                  : l10n.recuperarCuentaContactoEstado(
                      perfil.telefono!,
                      l10n.recuperarCuentaCelularContacto,
                    ),
            ),
          ],
        ),
      },
    );
  }

  Widget _filaCorreo(
    BuildContext context, {
    required String? contacto,
    required bool verificado,
  }) {
    final l10n = AppLocalizations.of(context);
    final tiene = contacto != null && contacto.isNotEmpty;
    final estado = !tiene
        ? l10n.recuperarCuentaSinAgregar
        : verificado
        ? l10n.recuperarCuentaVerificado
        : l10n.recuperarCuentaSinVerificar;
    return FilaAjusteCampo(
      clave: const Key('recuperar-correo'),
      icono: Icons.mail_outline_rounded,
      titulo: l10n.recuperarCuentaCorreo,
      detalle: tiene
          ? l10n.recuperarCuentaContactoEstado(contacto, estado)
          : estado,
      alToque: () async {
        final cubit = context.read<AjustesSeguridadCubit>();
        final ok = await abrirVerificarContacto(
          context,
          actual: verificado ? null : contacto,
        );
        if (ok) await cubit.cargar();
      },
    );
  }
}

/// Abre el paso para agregar, cambiar o verificar el correo. Devuelve
/// `true` si quedó verificado.
Future<bool> abrirVerificarContacto(
  BuildContext context, {
  String? actual,
}) async {
  final repositorio = context.read<CuentaSeguridadRepositorio>();
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: repositorio,
        child: VerificarContactoPantalla(actual: actual),
      ),
    ),
  );
  return ok ?? false;
}

/// Escribir el correo, recibir el código y confirmarlo con el servidor.
class VerificarContactoPantalla extends StatefulWidget {
  const VerificarContactoPantalla({this.actual, super.key});

  /// El correo sin verificar que ya tiene la cuenta, para no reescribirlo.
  final String? actual;

  @override
  State<VerificarContactoPantalla> createState() =>
      _VerificarContactoPantallaState();
}

class _VerificarContactoPantallaState extends State<VerificarContactoPantalla> {
  late final TextEditingController _campo = TextEditingController(
    text: widget.actual ?? '',
  );
  bool _intentado = false;

  late final CuentaSeguridadRepositorio _repositorio = context
      .read<CuentaSeguridadRepositorio>();

  late final FlujoCodigoCubit _flujo = FlujoCodigoCubit(
    canales: const [CanalCodigo.correo],
    pedir: (_) => _repositorio.pedirCodigoCorreo(_normalizado!),
    confirmar: (codigo) async {
      await _repositorio.confirmarCorreo(correo: _normalizado!, codigo: codigo);
      return null;
    },
  );

  String? get _normalizado => normalizarCorreoAcceso(_campo.text);

  String? _error(AppLocalizations l10n) {
    if (_campo.text.trim().isEmpty) return l10n.accesoCorreoVacio;
    if (_normalizado == null) return l10n.accesoCorreoNoValido;
    return null;
  }

  bool _validar() {
    setState(() => _intentado = true);
    return _error(AppLocalizations.of(context)) == null;
  }

  @override
  void dispose() {
    _flujo.close();
    _campo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider.value(
      value: _flujo,
      child: BlocBuilder<FlujoCodigoCubit, FlujoCodigoEstado>(
        builder: (context, estado) {
          final listo = estado.etapa == EtapaCodigo.listo;
          return PaginaPerfilCampo(
            titulo: l10n.recuperarCuentaCorreoTitulo,
            etiquetaVolver: l10n.componentesVolver,
            pie: listo
                ? BotonPrimarioCampo(
                    key: const Key('contacto-listo'),
                    texto: l10n.recuperarCuentaVolverAlPerfil,
                    anchoCompleto: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  )
                : null,
            cuerpo: ListView(
              padding: PaginaPerfilCampo.relleno,
              children: [
                if (listo)
                  _Verificado(texto: l10n.recuperarCuentaCorreoListo)
                else
                  FlujoCodigoVista(
                    tituloElegir: l10n.recuperarCuentaCorreoTitulo,
                    detalleElegir: l10n.recuperarCuentaCorreoDetalle,
                    textoConfirmar: l10n.recuperarCuentaConfirmar,
                    antesDelSelector: _campoCorreo(l10n, estado),
                    validarAntesDeEnviar: _validar,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _campoCorreo(AppLocalizations l10n, FlujoCodigoEstado estado) {
    return CampoFormularioMarketplace(
      key: const Key('contacto-correo'),
      etiqueta: l10n.accesoCorreoEtiqueta,
      icono: Icons.mail_outline,
      controller: _campo,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.email],
      enabled: !estado.ocupado,
      onChanged: (_) {
        setState(() {});
        _flujo.limpiarFalla();
      },
      errorServidor: _intentado ? _error(l10n) : null,
    );
  }
}

class _Verificado extends StatelessWidget {
  const _Verificado({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Icon(
          Icons.verified_outlined,
          size: 48,
          color: context.paleta.exito,
        ),
      ),
      const SizedBox(height: EspaciadoCampo.m),
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          texto,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
      ),
    ],
  );
}
