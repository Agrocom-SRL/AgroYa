import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/boton_primario_campo.dart';
import '../../../ui/componentes/icono_burbuja_campo.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../../../ui/componentes/presionable_campo.dart';
import '../../../ui/colores_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'eliminar_cuenta_pantalla.dart' show BotonDestructivoCuenta;
import 'flujo_codigo_cubit.dart';
import 'metodos_recuperacion_cubit.dart';
import 'metodos_recuperacion_vista.dart';
import 'textos_cuenta_seguridad.dart';

IconData iconoDeCanal(CanalCodigo c) => switch (c) {
  CanalCodigo.whatsapp => Icons.chat_outlined,
  CanalCodigo.sms => Icons.sms_outlined,
  CanalCodigo.correo => Icons.mail_outline_rounded,
};

/// Aviso de una falla de cuenta, con región viva para el lector de pantalla.
/// Una falla de red o de canal es una alerta; el resto, un error.
class AvisoFallaCuenta extends StatelessWidget {
  const AvisoFallaCuenta({
    required this.falla,
    this.alternativas = const [],
    super.key,
  });

  final CuentaFalla falla;
  final List<CanalCodigo> alternativas;

  @override
  Widget build(BuildContext context) {
    final alerta =
        falla is CuentaSinConexion ||
        falla is CuentaCanalNoDisponible ||
        falla is CuentaLimiteExcedido;
    return Semantics(
      liveRegion: true,
      child: AvisoMarketplace(
        mensaje: TextosCuentaSeguridad.falla(
          AppLocalizations.of(context),
          falla,
          alternativas: alternativas,
        ),
        tono: alerta ? TonoAviso.alerta : TonoAviso.error,
        icono: falla is CuentaSinConexion ? Icons.wifi_off_rounded : null,
      ),
    );
  }
}

/// Las opciones de canal: un toque en una envía el código (una sola acción).
/// Un canal que el servidor no tiene configurado queda apagado y explicado.
class SelectorCanalCodigo extends StatelessWidget {
  const SelectorCanalCodigo({
    required this.canales,
    required this.alElegir,
    this.caidos = const {},
    this.enviandoCanal,
    this.bloqueado = false,
    this.destacarUnico = false,
    super.key,
  });

  final List<CanalCodigo> canales;

  /// Con una sola opción, se dibuja destacada: un toque para continuar.
  final bool destacarUnico;
  final Set<CanalCodigo> caidos;
  final CanalCodigo? enviandoCanal;

  /// Sin interacción (enviando, o esperando tras un límite).
  final bool bloqueado;
  final ValueChanged<CanalCodigo> alElegir;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final canal in canales)
          Padding(
            padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
            child: _OpcionCanal(
              key: Key('canal-${canal.codigo}'),
              canal: canal,
              caido: caidos.contains(canal),
              enviando: enviandoCanal == canal,
              deshabilitado: bloqueado,
              destacado: destacarUnico && canales.length == 1,
              alToque: () => alElegir(canal),
            ),
          ),
      ],
    );
  }
}

class _OpcionCanal extends StatelessWidget {
  const _OpcionCanal({
    required this.canal,
    required this.caido,
    required this.enviando,
    required this.deshabilitado,
    required this.alToque,
    this.destacado = false,
    super.key,
  });

  final bool destacado;

  final CanalCodigo canal;
  final bool caido;
  final bool enviando;
  final bool deshabilitado;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final apagado = caido || deshabilitado;
    final l10n = AppLocalizations.of(context);
    final nombre = TextosCuentaSeguridad.canal(l10n, canal);
    final detalle = caido
        ? l10n.cuentaCanalNoDisponible
        : TextosCuentaSeguridad.detalleCanal(l10n, canal);
    return Semantics(
      button: true,
      enabled: !apagado,
      label: '$nombre. $detalle',
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: apagado
            ? null
            : () {
                HapticaCampo.seleccion();
                alToque();
              },
        // Con borde también en el cliente: la opción vive tanto en una
        // página (sobre el fondo) como en una hoja (sobre blanco).
        borde: destacado
            ? BorderSide(color: paleta.acento, width: 2)
            : BorderSide(color: paleta.bordeTarjeta),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.l,
            vertical: EspaciadoCampo.m,
          ),
          child: Row(
            children: [
              Opacity(
                opacity: apagado ? OpacidadesCampo.atenuada : 1,
                child: IconoBurbujaCampo(iconoDeCanal(canal)),
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: EscalaPaginaCampo.tituloFila(context).copyWith(
                        color: apagado ? paleta.textoSecundario : null,
                      ),
                    ),
                    Text(detalle, style: EscalaPaginaCampo.secundario(context)),
                  ],
                ),
              ),
              if (enviando)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else if (!apagado)
                Icon(
                  Icons.chevron_right_rounded,
                  color: paleta.textoSecundario,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El recorrido completo de un flujo de código: elegir canal y escribir el
/// código (más la contraseña nueva si [pideContrasenaNueva]). Lo que ocurre
/// al confirmar lo decide quien lo aloja, escuchando la etapa `listo`.
class FlujoCodigoVista extends StatefulWidget {
  const FlujoCodigoVista({
    required this.tituloElegir,
    required this.detalleElegir,
    required this.textoConfirmar,
    this.pideContrasenaNueva = false,
    this.antesDelSelector,
    this.validarAntesDeEnviar,
    this.envioCondicional = false,
    this.tonoConfirmar = TonoBotonCampo.accion,
    this.confirmarDestructivo = false,
    this.estiloCampo = EstiloCampo.limpio,
    this.conMetodosDelServidor = false,
    super.key,
  });

  /// Los canales los dice el servidor ([MetodosRecuperacionCubit] en el
  /// árbol): solo se dibujan los que llegan.
  final bool conMetodosDelServidor;

  /// Confirmar es irreversible (eliminar la cuenta): el botón va en el tono
  /// de error ([BotonDestructivoCuenta]) en vez de [tonoConfirmar].
  final bool confirmarDestructivo;

  /// Estilo de los campos (hoy solo existe el limpio).
  final EstiloCampo estiloCampo;

  /// Tono del botón de confirmar: verde de marca en una página del perfil
  /// del cliente (`PaginaPerfilCampo.tonoPrincipal`), ámbar en el resto.
  final TonoBotonCampo tonoConfirmar;

  final String tituloElegir;
  final String detalleElegir;
  final String textoConfirmar;
  final bool pideContrasenaNueva;

  /// Contenido propio sobre el selector de canal (el identificador de la
  /// recuperación, por ejemplo).
  final Widget? antesDelSelector;

  /// Se consulta antes de pedir el código; con `false` no se envía nada.
  final bool Function()? validarAntesDeEnviar;

  /// El servidor no confirma si la cuenta existe (recuperación del acceso):
  /// el texto dice «si existe una cuenta».
  final bool envioCondicional;

  @override
  State<FlujoCodigoVista> createState() => _FlujoCodigoVistaState();
}

class _FlujoCodigoVistaState extends State<FlujoCodigoVista> {
  final _formulario = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  void _confirmar(FlujoCodigoCubit cubit) {
    if (!(_formulario.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    cubit.confirmarCodigo(
      _codigo.text,
      contrasenaNueva: widget.pideContrasenaNueva ? _contrasena.text : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FlujoCodigoCubit>();
    return BlocBuilder<FlujoCodigoCubit, FlujoCodigoEstado>(
      builder: (context, estado) {
        return AnimatedSwitcher(
          duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
          switchInCurve: MovimientoCampo.entrada,
          switchOutCurve: MovimientoCampo.salida,
          child: KeyedSubtree(
            key: ValueKey(estado.etapa == EtapaCodigo.elegirCanal),
            child: estado.etapa == EtapaCodigo.elegirCanal
                ? _elegir(context, cubit, estado)
                : _escribir(context, cubit, estado),
          ),
        );
      },
    );
  }

  Widget _elegir(
    BuildContext context,
    FlujoCodigoCubit cubit,
    FlujoCodigoEstado estado,
  ) {
    final enEspera = estado.limitado && estado.reenvioEn > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccionPaginaCampo(
          titulo: widget.tituloElegir,
          detalle: widget.detalleElegir,
        ),
        if (widget.antesDelSelector != null) ...[
          const SizedBox(height: EspaciadoCampo.l),
          widget.antesDelSelector!,
        ],
        const SizedBox(height: EspaciadoCampo.l),
        if (estado.falla != null) ...[
          AvisoFallaCuenta(
            falla: estado.falla!,
            // El canal caído ya no está entre los disponibles.
            alternativas: widget.conMetodosDelServidor
                ? _disponiblesDelServidor(context, estado)
                : cubit.disponibles,
          ),
          const SizedBox(height: EspaciadoCampo.l),
        ],
        if (widget.conMetodosDelServidor)
          MetodosRecuperacionVista(
            selector: (canales) => _selector(cubit, estado, canales, enEspera),
          )
        else
          _selector(cubit, estado, cubit.canales, enEspera),
        if (enEspera)
          Padding(
            padding: const EdgeInsets.only(top: EspaciadoCampo.s),
            child: Text(
              AppLocalizations.of(context).cuentaCodigoPodrasPedirEn(
                TextosCuentaSeguridad.espera(estado.reenvioEn),
              ),
              key: const Key('espera-limite'),
              textAlign: TextAlign.center,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ),
      ],
    );
  }

  List<CanalCodigo> _disponiblesDelServidor(
    BuildContext context,
    FlujoCodigoEstado estado,
  ) => [
    for (final c in context.read<MetodosRecuperacionCubit>().state.metodos)
      if (!estado.canalesCaidos.contains(c)) c,
  ];

  Widget _selector(
    FlujoCodigoCubit cubit,
    FlujoCodigoEstado estado,
    List<CanalCodigo> canales,
    bool enEspera,
  ) => SelectorCanalCodigo(
    canales: canales,
    caidos: estado.canalesCaidos,
    enviandoCanal: estado.enviando ? estado.canal : null,
    bloqueado: estado.enviando || enEspera,
    destacarUnico: widget.conMetodosDelServidor,
    alElegir: (canal) {
      if (widget.validarAntesDeEnviar?.call() ?? true) {
        cubit.enviar(canal);
      }
    },
  );

  Widget _escribir(
    BuildContext context,
    FlujoCodigoCubit cubit,
    FlujoCodigoEstado estado,
  ) {
    final canal = estado.canal;
    final l10n = AppLocalizations.of(context);
    final destino = estado.destino;
    final condicional = widget.envioCondicional;
    final envio = destino != null
        ? (condicional
              ? l10n.cuentaCodigoEnvioCondicionalA(destino)
              : l10n.cuentaCodigoEnvioA(destino))
        : canal != null
        ? (condicional
              ? l10n.cuentaCodigoEnvioCondicionalPor(
                  TextosCuentaSeguridad.canal(l10n, canal),
                )
              : l10n.cuentaCodigoEnvioPor(
                  TextosCuentaSeguridad.canal(l10n, canal),
                ))
        : (condicional
              ? l10n.cuentaCodigoEnvioCondicional
              : l10n.cuentaCodigoEnvio);
    return Form(
      key: _formulario,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TituloSeccionPaginaCampo(
            titulo: l10n.cuentaCodigoEscribe,
            detalle: l10n.cuentaCodigoVence(envio),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          if (estado.falla != null) ...[
            AvisoFallaCuenta(falla: estado.falla!),
            const SizedBox(height: EspaciadoCampo.l),
          ],
          CampoFormularioMarketplace(
            key: const Key('campo-codigo'),
            estilo: widget.estiloCampo,
            icono: Icons.pin_outlined,
            etiqueta: l10n.cuentaCodigoEtiqueta,
            controller: _codigo,
            enabled: !estado.ocupado,
            keyboardType: TextInputType.number,
            textInputAction: widget.pideContrasenaNueva
                ? TextInputAction.next
                : TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(ReglasCodigo.largo),
            ],
            validator: (valor) => switch (ReglasCodigo.validar(valor)) {
              null => null,
              MotivoCodigoInvalido.vacio => l10n.cuentaCodigoEscribeSeisDigitos,
              MotivoCodigoInvalido.formato => l10n.cuentaCodigoTieneSeisDigitos,
            },
            onChanged: (_) => cubit.limpiarFalla(),
            onFieldSubmitted: widget.pideContrasenaNueva
                ? null
                : (_) => _confirmar(cubit),
          ),
          if (widget.pideContrasenaNueva) ...[
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              key: const Key('campo-contrasena-nueva'),
              estilo: widget.estiloCampo,
              icono: Icons.lock_outline_rounded,
              etiqueta: l10n.cuentaContrasenaNuevaEtiqueta,
              controller: _contrasena,
              enabled: !estado.ocupado,
              obscureText: true,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              ayuda: l10n.cuentaContrasenaMinimo(ReglasContrasena.largoMinimo),
              validator: ReglasContrasena.validarNueva,
              errorServidor: estado.falla is CuentaDatosInvalidos
                  ? (estado.falla! as CuentaDatosInvalidos)
                        .porCampo['password_nueva']
                  : null,
              onChanged: (_) => cubit.limpiarFalla(),
              onFieldSubmitted: (_) => _confirmar(cubit),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.xl),
          if (widget.confirmarDestructivo)
            BotonDestructivoCuenta(
              key: const Key('confirmar-codigo'),
              texto: widget.textoConfirmar,
              enviando: estado.confirmando,
              onPressed: () => _confirmar(cubit),
            )
          else
            BotonPrincipalMarketplace(
              key: const Key('confirmar-codigo'),
              texto: widget.textoConfirmar,
              alto: ObjetivoTactilCampo.guantes,
              tono: widget.tonoConfirmar,
              enviando: estado.confirmando,
              onPressed: () => _confirmar(cubit),
            ),
          const SizedBox(height: EspaciadoCampo.s),
          _Reenvio(cubit: cubit, estado: estado),
        ],
      ),
    );
  }
}

class _Reenvio extends StatelessWidget {
  const _Reenvio({required this.cubit, required this.estado});

  final FlujoCodigoCubit cubit;
  final FlujoCodigoEstado estado;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final espera = estado.reenvioEn > 0;
    return Column(
      children: [
        TextButton(
          key: const Key('reenviar-codigo'),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          ),
          onPressed: estado.puedeReenviar ? cubit.reenviar : null,
          child: Text(
            espera
                ? l10n.cuentaCodigoReenviarEn(
                    TextosCuentaSeguridad.espera(estado.reenvioEn),
                  )
                : l10n.cuentaCodigoReenviar,
          ),
        ),
        TextButton(
          key: const Key('cambiar-canal'),
          style: TextButton.styleFrom(
            foregroundColor: paleta.acentoTexto,
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.minimo),
          ),
          onPressed: estado.ocupado ? null : cubit.cambiarCanal,
          child: Text(l10n.cuentaCodigoOtroMedio),
        ),
      ],
    );
  }
}
