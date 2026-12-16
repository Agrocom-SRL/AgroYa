import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// «Recuperar tu cuenta» (ADR 0087 de `agroya-web`, paso 4): el celular y el
/// correo de la cuenta con su estado, tal como los entrega el servidor
/// (`GET /api/auth/sesion`). Desde aquí se agrega o cambia cada uno: el correo
/// con un código por correo y el celular con el SMS de Firebase.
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
            _fila(
              context,
              clave: const Key('recuperar-celular'),
              icono: Icons.phone_android_rounded,
              titulo: l10n.recuperarCuentaCelular,
              contacto: perfil.telefono,
              verificado: perfil.telefonoVerificado,
              canal: CanalCodigo.sms,
            ),
            _fila(
              context,
              clave: const Key('recuperar-correo'),
              icono: Icons.mail_outline_rounded,
              titulo: l10n.recuperarCuentaCorreo,
              contacto: perfil.correo,
              verificado: perfil.correoVerificado,
              canal: CanalCodigo.correo,
            ),
          ],
        ),
      },
    );
  }

  Widget _fila(
    BuildContext context, {
    required Key clave,
    required IconData icono,
    required String titulo,
    required String? contacto,
    required bool verificado,
    required CanalCodigo canal,
  }) {
    final l10n = AppLocalizations.of(context);
    final tiene = contacto != null && contacto.isNotEmpty;
    final estado = !tiene
        ? l10n.recuperarCuentaSinAgregar
        : verificado
        ? l10n.recuperarCuentaVerificado
        : l10n.recuperarCuentaSinVerificar;
    return FilaAjusteCampo(
      clave: clave,
      icono: icono,
      titulo: titulo,
      detalle: tiene
          ? l10n.recuperarCuentaContactoEstado(contacto, estado)
          : estado,
      alToque: () async {
        final cubit = context.read<AjustesSeguridadCubit>();
        final ok = await abrirVerificarContacto(
          context,
          canal: canal,
          actual: verificado ? null : contacto,
        );
        if (ok) await cubit.cargar();
      },
    );
  }
}

/// Abre el paso para agregar, cambiar o verificar un contacto. Devuelve
/// `true` si quedó verificado.
Future<bool> abrirVerificarContacto(
  BuildContext context, {
  required CanalCodigo canal,
  String? actual,
}) async {
  final repositorio = context.read<CuentaSeguridadRepositorio>();
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => RepositoryProvider<CuentaSeguridadRepositorio>.value(
        value: repositorio,
        child: VerificarContactoPantalla(canal: canal, actual: actual),
      ),
    ),
  );
  return ok ?? false;
}

/// Escribir el correo o el celular, recibir el código y confirmarlo. El
/// correo lo confirma el servidor; el celular, Firebase y luego el servidor.
class VerificarContactoPantalla extends StatefulWidget {
  const VerificarContactoPantalla({
    required this.canal,
    this.actual,
    super.key,
  });

  final CanalCodigo canal;

  /// El contacto sin verificar que ya tiene la cuenta, para no reescribirlo.
  final String? actual;

  @override
  State<VerificarContactoPantalla> createState() =>
      _VerificarContactoPantallaState();
}

class _VerificarContactoPantallaState extends State<VerificarContactoPantalla> {
  late final TextEditingController _campo = TextEditingController(
    text: _valorInicial(),
  );
  bool _intentado = false;

  late final CuentaSeguridadRepositorio _repositorio = context
      .read<CuentaSeguridadRepositorio>();

  late final FlujoCodigoCubit _flujo = FlujoCodigoCubit(
    canales: [widget.canal],
    pedir: (_) => _esCorreo
        ? _repositorio.pedirCodigoCorreo(_normalizado!)
        : _repositorio.enviarSmsCelular(_normalizado!),
    confirmar: (codigo) async {
      if (_esCorreo) {
        await _repositorio.confirmarCorreo(
          correo: _normalizado!,
          codigo: codigo,
        );
      } else {
        await _repositorio.confirmarCelular(codigo);
      }
      return null;
    },
  );

  bool get _esCorreo => widget.canal == CanalCodigo.correo;

  String _valorInicial() {
    final actual = widget.actual;
    if (actual == null || actual.isEmpty) return '';
    if (widget.canal == CanalCodigo.correo) return actual;
    // Un celular de Bolivia se muestra sin el prefijo, que el campo ya pone.
    return actual.startsWith(prefijoCelularBolivia)
        ? FormatoCelularBolivia.formatear(
            actual.substring(prefijoCelularBolivia.length),
          )
        : actual;
  }

  String? get _normalizado => _esCorreo
      ? normalizarCorreoAcceso(_campo.text)
      : normalizarCelularRegistro(_campo.text);

  String? _error(AppLocalizations l10n) {
    if (_campo.text.trim().isEmpty) {
      return _esCorreo ? l10n.accesoCorreoVacio : l10n.registroCelularVacio;
    }
    if (_normalizado == null) {
      return _esCorreo
          ? l10n.accesoCorreoNoValido
          : l10n.registroCelularNoValido;
    }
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
            titulo: _esCorreo
                ? l10n.recuperarCuentaCorreoTitulo
                : l10n.recuperarCuentaCelularTitulo,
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
                  _Verificado(
                    texto: _esCorreo
                        ? l10n.recuperarCuentaCorreoListo
                        : l10n.recuperarCuentaCelularListo,
                  )
                else
                  FlujoCodigoVista(
                    tituloElegir: _esCorreo
                        ? l10n.recuperarCuentaCorreoTitulo
                        : l10n.recuperarCuentaCelularTitulo,
                    detalleElegir: _esCorreo
                        ? l10n.recuperarCuentaCorreoDetalle
                        : l10n.recuperarCuentaCelularDetalle,
                    textoConfirmar: l10n.recuperarCuentaConfirmar,
                    antesDelSelector: _campoContacto(l10n, estado),
                    validarAntesDeEnviar: _validar,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _campoContacto(AppLocalizations l10n, FlujoCodigoEstado estado) {
    final error = _intentado ? _error(l10n) : null;
    void cambio(String _) {
      setState(() {});
      _flujo.limpiarFalla();
    }

    if (_esCorreo) {
      return CampoFormularioMarketplace(
        key: const Key('contacto-correo'),
        etiqueta: l10n.accesoCorreoEtiqueta,
        icono: Icons.mail_outline,
        controller: _campo,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.email],
        enabled: !estado.ocupado,
        onChanged: cambio,
        errorServidor: error,
      );
    }
    return CampoFormularioMarketplace(
      key: const Key('contacto-celular'),
      etiqueta: l10n.registroCelularEtiqueta,
      prefijo: l10n.registroCelularPrefijo,
      prefijoChip: true,
      controller: _campo,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: const <TextInputFormatter>[FormatoCelularBolivia()],
      enabled: !estado.ocupado,
      onChanged: cambio,
      errorServidor: error,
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
