import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_cuenta_en_espera.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';

/// El acceso directo «Subir documentos» del operador: abre «Mis documentos» y,
/// al volver, relee el estado de la cuenta.
class AccesoSubirDocumentosOperador extends StatelessWidget {
  const AccesoSubirDocumentosOperador({this.alVolver, super.key});

  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: EspaciadoCampo.s),
    child: BotonSecundarioCampo(
      key: const Key('operador-subir-documentos'),
      enAcento: true,
      texto: AppLocalizations.of(context).cuentaDocumentosSubir,
      onPressed: () => abrirVerificacion(context, alVolver: alVolver),
    ),
  );
}

/// En lugar de la lista de solicitudes nuevas: la cuenta está en espera. Dice
/// el motivo y lo que falta, y lleva a subir documentos. La regla es del
/// servidor (`permisos.recibe_solicitudes` o `403 cuenta_en_espera`).
class MercadoEnEspera extends StatelessWidget {
  const MercadoEnEspera({required this.estado, this.alVolver, super.key});

  final EstadoCuenta estado;
  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.paleta.fondo,
      child: SafeArea(
        child: ListView(
          key: const Key('mercado-en-espera'),
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          children: [
            AvisoCuentaEnEspera(
              estado: estado,
              paraOperador: true,
              accion: AccesoSubirDocumentosOperador(alVolver: alVolver),
            ),
          ],
        ),
      ),
    );
  }
}
