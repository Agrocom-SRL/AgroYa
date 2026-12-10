import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/encabezado_de_marca.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tipografia_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../../presentation/pagina_acceso.dart';
import '../domain/cuenta_seguridad.dart';
import 'verificacion_whatsapp_cubit.dart';
import 'verificacion_whatsapp_vista.dart';

/// Primer paso del registro (ADR 0071): la persona escribe su celular y lo
/// verifica por WhatsApp «a la inversa» ANTES de crear la cuenta. Al quedar
/// verificado entrega el teléfono y el `token_de_verificacion` (solo en
/// memoria) con [alVerificado]; el resto del registro ya no pide el teléfono.
///
/// La regla final del teléfono es del servidor: acá solo se evita un viaje de
/// red con un número evidentemente incompleto.
class VerificacionCelularRegistro extends StatefulWidget {
  const VerificacionCelularRegistro({
    required this.rol,
    required this.alVerificado,
    required this.alCerrar,
    this.aviso,
    this.abridor = abrirEnAplicacionExterna,
    super.key,
  });

  final RolApp rol;
  final void Function(String telefono, String token) alVerificado;
  final VoidCallback alCerrar;

  /// Aviso arriba del formulario (p. ej. «la verificación venció»).
  final String? aviso;
  final AbridorDeWhatsapp abridor;

  /// Prefijo de Bolivia que se agrega a un número de 8 dígitos.
  static const prefijo = '+591';

  /// Lleva lo escrito a la forma que se envía: con `+` se respeta; sin él, se
  /// antepone el prefijo del país.
  static String normalizar(String escrito) {
    final limpio = escrito.trim();
    final digitos = limpio.replaceAll(RegExp(r'\D'), '');
    if (limpio.startsWith('+')) return '+$digitos';
    return '$prefijo$digitos';
  }

  @override
  State<VerificacionCelularRegistro> createState() =>
      _VerificacionCelularRegistroState();
}

class _VerificacionCelularRegistroState
    extends State<VerificacionCelularRegistro> {
  final _clave = GlobalKey<FormState>();
  final _celular = TextEditingController();
  VerificacionWhatsappCubit? _cubit;
  String? _telefono;
  bool _intentado = false;

  @override
  void dispose() {
    _celular.dispose();
    _cubit?.close();
    super.dispose();
  }

  String? _validar(String? valor) {
    final l10n = AppLocalizations.of(context);
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return l10n.verifWaCelularVacio;
    if (digitos.length < 7) return l10n.verifWaCelularCorto;
    return null;
  }

  void _continuar() {
    setState(() => _intentado = true);
    if (!(_clave.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final telefono = VerificacionCelularRegistro.normalizar(_celular.text);
    final repositorio = context.read<CuentaSeguridadRepositorio>();
    _cubit?.close();
    final cubit = VerificacionWhatsappCubit(
      iniciar: () => repositorio.iniciarVerificacionRegistro(telefono),
      consultar: repositorio.consultarVerificacionRegistro,
    );
    setState(() {
      _telefono = telefono;
      _cubit = cubit;
    });
    cubit.iniciar();
  }

  void _cambiarNumero() {
    _cubit?.close();
    setState(() {
      _cubit = null;
      _telefono = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final cubit = _cubit;
    final telefono = _telefono;
    final enVerificacion = cubit != null && telefono != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (salio, _) {
        if (salio) return;
        if (enVerificacion) {
          _cambiarNumero();
        } else {
          widget.alCerrar();
        }
      },
      child: PaginaAcceso(
        rol: widget.rol,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                key: const Key('verificacion-cerrar'),
                tooltip: l10n.proveedorRegistroCerrar,
                constraints: const BoxConstraints.tightFor(
                  width: ObjetivoTactilCampo.guantes,
                  height: ObjetivoTactilCampo.guantes,
                ),
                onPressed: widget.alCerrar,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                enVerificacion ? l10n.verifWaTitulo : l10n.verifWaCelularTitulo,
                style: texto.headlineMedium,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            if (widget.aviso != null && !enVerificacion) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: widget.aviso!,
                  tono: TonoAviso.alerta,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (enVerificacion)
              BlocProvider.value(
                value: cubit,
                child:
                    BlocListener<
                      VerificacionWhatsappCubit,
                      VerificacionWhatsappEstado
                    >(
                      listenWhen: (a, b) =>
                          b.etapa == EtapaVerificacionWhatsapp.verificada &&
                          a.etapa != b.etapa,
                      listener: (context, estado) {
                        final token = estado.token;
                        if (token != null) widget.alVerificado(telefono, token);
                      },
                      child: VerificacionWhatsappVista(
                        apoyo: l10n.verifWaApoyo(telefono),
                        alCambiarNumero: _cambiarNumero,
                        abridor: widget.abridor,
                      ),
                    ),
              )
            else
              Form(
                key: _clave,
                autovalidateMode: _intentado
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.verifWaCelularApoyo, style: texto.bodyLarge),
                    const SizedBox(height: EspaciadoCampo.xl),
                    CampoFormularioMarketplace(
                      key: const Key('verificacion-celular'),
                      etiqueta: l10n.verifWaCelularEtiqueta,
                      icono: Icons.phone_outlined,
                      controller: _celular,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      ],
                      ayuda: l10n.verifWaCelularAyuda,
                      validator: _validar,
                      onFieldSubmitted: (_) => _continuar(),
                    ),
                    const SizedBox(height: EspaciadoCampo.xl),
                    BotonPrincipalMarketplace(
                      key: const Key('verificacion-continuar'),
                      texto: l10n.verifWaContinuar,
                      alto: ObjetivoTactilCampo.guantes,
                      onPressed: _continuar,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// El celular que se verificó en el primer paso, solo de lectura: es el de la
/// cuenta y no se vuelve a pedir.
class CelularVerificadoFila extends StatelessWidget {
  const CelularVerificadoFila({required this.telefono, super.key});

  final String telefono;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      container: true,
      label: '${t.verifWaNumeroVerificado}: $telefono',
      excludeSemantics: true,
      child: Row(
        key: const Key('registro-celular-verificado'),
        children: [
          Icon(Icons.verified_outlined, color: paleta.exito),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.verifWaNumeroVerificado,
                  style: TipografiaCampo.metadato.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
                Text(
                  telefono,
                  style: TipografiaCampo.cifraDato.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
