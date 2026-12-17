import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/aviso_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/auth/presentation/tarjeta_paso_acceso.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_vista.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/paso_celular_vista.dart';

/// El paso «celular → código» de la entrada y el registro del operador, en su
/// página (ADR 0047): las mismas vistas y el mismo cubit del núcleo que usa el
/// cliente — [PasoCelularVista] pide el número, [CodigoCelularVista] el código
/// y [CodigoCelularCubit] lleva el estado. La red sale de
/// [VerificacionCodigoRepositorio] (`/api/verificacion-celular/*`), que provee
/// la raíz del operador. Al quedar verificado entrega
/// el teléfono y el token (solo en memoria) con [alVerificado]; qué se hace
/// con él (abrir la sesión o crear la cuenta) lo decide cada app.
class VerificacionCelularPaso extends StatefulWidget {
  const VerificacionCelularPaso({
    required this.rol,
    required this.alVerificado,
    required this.alVolver,
    this.titulo,
    this.apoyo,
    this.aviso,
    this.despuesDelBoton,
    this.ahora,
    super.key,
  });

  final RolApp rol;
  final void Function(String telefono, String token) alVerificado;

  /// «Atrás» desde el número: vuelve a la portada o al nombre.
  final VoidCallback alVolver;

  /// Título y apoyo del paso del número ya traducidos; sin ellos, los del
  /// registro.
  final String? titulo;
  final String? apoyo;

  /// Aviso sobre el título (p. ej. «la verificación venció»).
  final String? aviso;

  /// Contenido bajo «Enviar código» (p. ej. «Crear cuenta» en la entrada).
  final Widget? despuesDelBoton;

  /// Reloj de las cuentas regresivas del código (pruebas y goldens lo fijan).
  final DateTime Function()? ahora;

  @override
  State<VerificacionCelularPaso> createState() =>
      _VerificacionCelularPasoState();
}

class _VerificacionCelularPasoState extends State<VerificacionCelularPaso> {
  late final CodigoCelularCubit _codigo = CodigoCelularCubit(
    repositorio: context.read<VerificacionCodigoRepositorio>(),
    ahora: widget.ahora,
  );

  /// Número al que se pidió el código; nulo mientras se escribe.
  String? _telefono;

  /// Último número pedido, para precargarlo al «Cambiar el número» (el
  /// campo lo muestra sin el +591, ver `celularParaCampo`).
  String _ultimoTelefono = '';

  AppCuenta get _app => switch (widget.rol) {
    RolApp.cliente => AppCuenta.cliente,
    RolApp.operador => AppCuenta.proveedor,
  };

  @override
  void dispose() {
    _codigo.close();
    super.dispose();
  }

  void _enviar(String telefono) {
    setState(() => _telefono = _ultimoTelefono = telefono);
    _codigo.iniciar(telefono, _app);
  }

  void _cambiarNumero() {
    _codigo.cambiarNumero();
    setState(() => _telefono = null);
  }

  @override
  Widget build(BuildContext context) {
    final telefono = _telefono;
    final aviso = widget.aviso;
    return BlocProvider.value(
      value: _codigo,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (salio, _) {
          if (salio) return;
          if (telefono != null) {
            _cambiarNumero();
          } else {
            widget.alVolver();
          }
        },
        child: PaginaAcceso(
          rol: widget.rol,
          conVolver: true,
          desplazable: false,
          foto: ImagenesCampo.portadaOperador,
          child: telefono == null
              ? PasoCelularVista(
                  key: const Key('verificacion-celular'),
                  titulo: widget.titulo,
                  apoyo: widget.apoyo,
                  encabezado: aviso == null
                      ? null
                      : AvisoMarketplace(
                          mensaje: aviso,
                          tono: TonoAviso.alerta,
                        ),
                  despuesDelBoton: widget.despuesDelBoton,
                  telefonoInicial: _ultimoTelefono,
                  alEnviar: _enviar,
                )
              // Igual que en el cliente: el código se desplaza con el texto
              // grande y se esconde el teclado al arrastrar.
              : DesplazableTarjetaAcceso(
                  key: const Key('verificacion-codigo'),
                  child: CodigoCelularVista(
                    telefono: telefono,
                    ahora: widget.ahora,
                    alCambiarNumero: _cambiarNumero,
                    alVerificar: (token) =>
                        widget.alVerificado(telefono, token.valor),
                  ),
                ),
        ),
      ),
    );
  }
}

/// El correo que se verificó en el primer paso (ADR 0053), solo de lectura:
/// es el de la cuenta y no se vuelve a pedir.
class CelularVerificadoFila extends StatelessWidget {
  const CelularVerificadoFila({required this.telefono, super.key});

  final String telefono;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      container: true,
      label: '${t.registroCorreoVerificado}: $telefono',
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
                  t.registroCorreoVerificado,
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
