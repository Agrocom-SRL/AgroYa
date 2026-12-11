import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../ui/componentes/boton_secundario_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tipografia_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'textos_cuenta_seguridad.dart';
import 'verificacion_whatsapp_cubit.dart';

/// Cómo se abre WhatsApp; las pruebas lo sustituyen.
typedef AbridorDeWhatsapp = Future<bool> Function(Uri url);

Future<bool> abrirEnAplicacionExterna(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// Pantalla «Verifica tu número» (ADR 0071): el código en grande, el botón
/// «Enviar por WhatsApp» que abre `enlace_whatsapp`, el contador de
/// vencimiento y el estado de la verificación. Necesita un
/// [VerificacionWhatsappCubit] arriba. Sondea mientras está visible: pausa al
/// pasar la app a segundo plano y consulta al volver (el regreso de WhatsApp).
class VerificacionWhatsappVista extends StatefulWidget {
  const VerificacionWhatsappVista({
    required this.apoyo,
    this.alCambiarNumero,
    this.alOfrecerSms,
    this.abridor = abrirEnAplicacionExterna,
    this.ahora,
    super.key,
  });

  /// Texto que explica qué se está verificando.
  final String apoyo;

  /// «Cambiar el número» (solo en el registro).
  final VoidCallback? alCambiarNumero;

  /// Alternativa cuando WhatsApp no está disponible en el servidor.
  final VoidCallback? alOfrecerSms;

  final AbridorDeWhatsapp abridor;
  final DateTime Function()? ahora;

  @override
  State<VerificacionWhatsappVista> createState() =>
      _VerificacionWhatsappVistaState();
}

class _VerificacionWhatsappVistaState extends State<VerificacionWhatsappVista>
    with WidgetsBindingObserver {
  Timer? _reloj;
  bool _sinWhatsapp = false;

  DateTime _ahora() => (widget.ahora ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reloj?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    final cubit = context.read<VerificacionWhatsappCubit>();
    if (estado == AppLifecycleState.resumed) {
      cubit.reanudar();
    } else if (estado == AppLifecycleState.paused ||
        estado == AppLifecycleState.hidden) {
      cubit.pausar();
    }
  }

  Future<void> _abrir(VerificacionIniciada v) async {
    final ok = await widget.abridor(Uri.parse(v.enlaceWhatsapp));
    if (mounted) setState(() => _sinWhatsapp = !ok);
  }

  Future<void> _copiar(String texto) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).verifWaCopiado)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<VerificacionWhatsappCubit, VerificacionWhatsappEstado>(
      builder: (context, estado) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...switch (estado.etapa) {
              EtapaVerificacionWhatsapp.iniciando => _iniciando(l10n),
              EtapaVerificacionWhatsapp.fallo => _fallo(context, l10n, estado),
              EtapaVerificacionWhatsapp.esperando => _esperando(
                context,
                l10n,
                estado.verificacion!,
              ),
              EtapaVerificacionWhatsapp.vencida => _vencida(context, l10n),
              EtapaVerificacionWhatsapp.verificada => _verificada(
                context,
                l10n,
              ),
            },
            if (widget.alCambiarNumero != null &&
                estado.etapa != EtapaVerificacionWhatsapp.verificada) ...[
              const SizedBox(height: EspaciadoCampo.s),
              TextButton(
                key: const Key('verificacion-cambiar-numero'),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(
                    ObjetivoTactilCampo.minimo,
                  ),
                ),
                onPressed: widget.alCambiarNumero,
                child: Text(l10n.verifWaCambiarNumero),
              ),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _iniciando(AppLocalizations l10n) => [
    const SizedBox(height: EspaciadoCampo.xl),
    const Center(child: CircularProgressIndicator()),
    const SizedBox(height: EspaciadoCampo.l),
    Semantics(
      liveRegion: true,
      child: Text(
        l10n.verifWaPreparando,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ),
  ];

  String _mensajeFalla(AppLocalizations l10n, CuentaFalla falla, int espera) =>
      switch (falla) {
        CuentaCanalNoDisponible() => l10n.verifWaCanalNoDisponible,
        CuentaLimiteExcedido() when espera > 0 =>
          l10n.cuentaDemasiadosIntentosEn(TextosCuentaSeguridad.espera(espera)),
        _ => TextosCuentaSeguridad.falla(l10n, falla),
      };

  List<Widget> _fallo(
    BuildContext context,
    AppLocalizations l10n,
    VerificacionWhatsappEstado estado,
  ) {
    final falla = estado.falla ?? const CuentaErrorDesconocido();
    final sinRed = falla is CuentaSinConexion;
    return [
      Semantics(
        liveRegion: true,
        child: AvisoMarketplace(
          mensaje: _mensajeFalla(l10n, falla, estado.esperaSegundos),
          tono: sinRed || falla is CuentaCanalNoDisponible
              ? TonoAviso.alerta
              : TonoAviso.error,
          icono: sinRed ? Icons.wifi_off_rounded : null,
        ),
      ),
      const SizedBox(height: EspaciadoCampo.l),
      BotonPrincipalMarketplace(
        key: const Key('verificacion-reintentar'),
        texto: l10n.verifWaReintentar,
        alto: ObjetivoTactilCampo.guantes,
        onPressed: context.read<VerificacionWhatsappCubit>().iniciar,
      ),
      if (falla is CuentaCanalNoDisponible && widget.alOfrecerSms != null) ...[
        const SizedBox(height: EspaciadoCampo.s),
        BotonSecundarioCampo(
          key: const Key('verificacion-por-sms'),
          texto: l10n.verifWaPorSms,
          anchoCompleto: true,
          onPressed: widget.alOfrecerSms,
        ),
      ],
    ];
  }

  List<Widget> _esperando(
    BuildContext context,
    AppLocalizations l10n,
    VerificacionIniciada v,
  ) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final falta = v.expiraEn.difference(_ahora());
    final segundos = falta.isNegative ? 0 : falta.inSeconds;
    return [
      Text(
        widget.apoyo,
        style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
      ),
      const SizedBox(height: EspaciadoCampo.xl),
      Text(
        l10n.verifWaCodigoEtiqueta,
        textAlign: TextAlign.center,
        style: TipografiaCampo.metadato.copyWith(color: paleta.textoSecundario),
      ),
      const SizedBox(height: EspaciadoCampo.s),
      Semantics(
        label: l10n.verifWaCodigoEtiqueta,
        value: v.codigo.split('').join(' '),
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            v.codigo,
            key: const Key('verificacion-codigo'),
            style: TipografiaCampo.cifraHeroe.copyWith(
              color: paleta.texto,
              letterSpacing: 8,
            ),
          ),
        ),
      ),
      const SizedBox(height: EspaciadoCampo.s),
      Text(
        l10n.verifWaVence(TextosCuentaSeguridad.espera(segundos)),
        key: const Key('verificacion-vence'),
        textAlign: TextAlign.center,
        style: TipografiaCampo.metadato.copyWith(color: paleta.textoSecundario),
      ),
      const SizedBox(height: EspaciadoCampo.xl),
      BotonPrincipalMarketplace(
        key: const Key('verificacion-enviar-whatsapp'),
        texto: l10n.verifWaEnviar,
        icono: Icons.open_in_new_rounded,
        alto: ObjetivoTactilCampo.guantes,
        onPressed: () => _abrir(v),
      ),
      const SizedBox(height: EspaciadoCampo.m),
      if (_sinWhatsapp) ...[
        AvisoMarketplace(
          mensaje: l10n.verifWaSinWhatsapp(v.numeroEmpresa),
          tono: TonoAviso.alerta,
        ),
        const SizedBox(height: EspaciadoCampo.m),
        BotonSecundarioCampo(
          key: const Key('verificacion-copiar-numero'),
          texto: l10n.verifWaCopiarNumero,
          icono: Icons.copy_rounded,
          anchoCompleto: true,
          onPressed: () => _copiar(v.numeroEmpresa),
        ),
        const SizedBox(height: EspaciadoCampo.s),
      ],
      BotonSecundarioCampo(
        key: const Key('verificacion-copiar-codigo'),
        texto: l10n.verifWaCopiarCodigo,
        icono: Icons.copy_rounded,
        anchoCompleto: true,
        onPressed: () => _copiar(v.codigo),
      ),
      const SizedBox(height: EspaciadoCampo.l),
      Semantics(
        liveRegion: true,
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Text(
                l10n.verifWaEsperando,
                style: texto.bodyMedium?.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _vencida(BuildContext context, AppLocalizations l10n) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return [
      const SizedBox(height: EspaciadoCampo.l),
      ExcludeSemantics(
        child: Icon(
          Icons.timer_off_outlined,
          size: 48,
          color: paleta.textoSecundario,
        ),
      ),
      const SizedBox(height: EspaciadoCampo.m),
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          l10n.verifWaVencidoTitulo,
          textAlign: TextAlign.center,
          style: texto.titleLarge,
        ),
      ),
      const SizedBox(height: EspaciadoCampo.s),
      Text(
        l10n.verifWaVencidoDetalle,
        textAlign: TextAlign.center,
        style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
      ),
      const SizedBox(height: EspaciadoCampo.xl),
      BotonPrincipalMarketplace(
        key: const Key('verificacion-generar-otro'),
        texto: l10n.verifWaGenerarOtro,
        alto: ObjetivoTactilCampo.guantes,
        onPressed: () {
          setState(() => _sinWhatsapp = false);
          context.read<VerificacionWhatsappCubit>().iniciar();
        },
      ),
    ];
  }

  List<Widget> _verificada(BuildContext context, AppLocalizations l10n) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    return [
      const SizedBox(height: EspaciadoCampo.l),
      ExcludeSemantics(
        child: Icon(Icons.verified_outlined, size: 48, color: paleta.exito),
      ),
      const SizedBox(height: EspaciadoCampo.m),
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          l10n.verifWaVerificado,
          textAlign: TextAlign.center,
          style: texto.titleLarge,
        ),
      ),
    ];
  }
}
