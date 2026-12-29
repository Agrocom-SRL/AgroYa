import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:agroya/nucleo/contactos/presentation/hoja_numero.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Las secciones del trabajo adjudicado («Trabajo en marcha»), iguales en las
/// dos apps: estado, con quién, cuánto y cuándo, y la salida discreta de
/// rescindir. Cada app las monta en ese orden con su tema (cliente claro,
/// operador modo campo) y sus datos; aquí no hay reglas: el servidor decide
/// y la app muestra.

/// El estado del trabajo en un chip, arriba de todo.
class EstadoTrabajo extends StatelessWidget {
  const EstadoTrabajo({
    required this.etiqueta,
    required this.tono,
    required this.icono,
    super.key,
  });

  final String etiqueta;
  final TonoEstado tono;
  final IconData icono;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: ChipEstadoMarketplace(
      key: const ValueKey('trabajo-estado'),
      etiqueta: etiqueta,
      tono: tono,
      icono: icono,
    ),
  );
}

/// Quién rescindió y por qué (o que se rescindió), como aviso anunciado.
class AvisoRescisionTrabajo extends StatelessWidget {
  const AvisoRescisionTrabajo({required this.mensaje, super.key});

  final String mensaje;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: AvisoMarketplace(
      key: const ValueKey('aviso-rescision'),
      tono: TonoAviso.alerta,
      icono: Icons.cancel_outlined,
      mensaje: mensaje,
    ),
  );
}

/// La otra parte del trabajo: su nombre, dron y números (el servidor
/// los entrega solo tras adjudicar) y el acceso al chat mientras siga vivo.
class TarjetaOtraParteTrabajo extends StatelessWidget {
  const TarjetaOtraParteTrabajo({
    required this.rotulo,
    this.nombre,
    this.dron,
    this.telefono,
    this.otrosNumeros = const [],
    this.textoChat,
    this.alChat,
    super.key,
  });

  /// «Tu operador» o «Cliente».
  final String rotulo;
  final String? nombre;

  final String? dron;
  final String? telefono;

  /// Sus contactos de referencia; vacío no muestra nada.
  final List<PersonaContacto> otrosNumeros;
  final String? textoChat;
  final VoidCallback? alChat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(rotulo, style: EscalaPaginaCampo.rotuloGrupo(context)),
          ),
          if (nombre != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(nombre!, style: EscalaPaginaCampo.tituloSeccion(context)),
            if (dron != null)
              Text(
                '${l10n.seguimientoDron}: $dron',
                key: const ValueKey('trabajo-dron'),
                style: EscalaPaginaCampo.secundario(context),
              ),
            if (telefono != null) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              _FilaNumero(
                key: const ValueKey('trabajo-contacto'),
                persona: PersonaContacto(nombre: nombre!, telefono: telefono!),
                conNombre: false,
              ),
            ],
          ],
          if (otrosNumeros.isNotEmpty) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              header: true,
              child: Text(
                l10n.trabajoOtrosNumeros,
                style: EscalaPaginaCampo.rotuloGrupo(context),
              ),
            ),
            for (final (i, c) in otrosNumeros.indexed)
              _FilaNumero(key: ValueKey('trabajo-otro-$i'), persona: c),
          ],
          if (alChat != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            BotonSecundarioCampo(
              key: const ValueKey('trabajo-chat'),
              texto: textoChat ?? l10n.seguimientoChat,
              icono: Icons.chat_bubble_outline_rounded,
              enAcento: true,
              anchoCompleto: true,
              onPressed: alChat,
            ),
          ],
        ],
      ),
    );
  }
}

/// Un número de la otra parte; al tocarlo se abre [HojaNumero].
class _FilaNumero extends StatelessWidget {
  const _FilaNumero({required this.persona, this.conNombre = true, super.key});

  final PersonaContacto persona;

  /// El contacto principal ya tiene el nombre arriba.
  final bool conNombre;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => HojaNumero.abrir(context, persona),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (conNombre)
                      Text(
                        persona.nombre,
                        style: EscalaPaginaCampo.tituloFila(context),
                      ),
                    Text(
                      persona.telefono,
                      style: TipografiaCampo.metadatoFuerte.copyWith(
                        color: paleta.texto,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: paleta.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo acordado: el monto (hectáreas por precio, que calcula el servidor) y,
/// debajo, precio por hectárea, hectáreas y periodo.
class TarjetaAcordadoTrabajo extends StatelessWidget {
  const TarjetaAcordadoTrabajo({
    required this.hectareas,
    required this.periodoDesde,
    required this.periodoHasta,
    this.precioHa,
    this.monto,
    super.key,
  });

  final Decimal hectareas;
  final Decimal? precioHa;
  final Decimal? monto;
  final DateTime? periodoDesde;
  final DateTime? periodoHasta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final filas = <(String, String)>[
      if (precioHa != null)
        (
          l10n.seguimientoPrecioAcordadoEtiqueta,
          l10n.seguimientoPrecioAcordadoHa(FormatoMarketplace.bs(precioHa!)),
        ),
      (
        l10n.seguimientoHectareasSolicitadas,
        FormatoMarketplace.hectareas(hectareas),
      ),
      if (periodoDesde != null && periodoHasta != null)
        (
          l10n.contratoPeriodo,
          l10n.seguimientoPeriodoAcordado(
            FormatoMarketplace.fechaCorta(periodoDesde!),
            FormatoMarketplace.fechaCorta(periodoHasta!),
          ),
        ),
    ];
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (monto != null) ...[
            Semantics(
              header: true,
              child: Text(
                l10n.seguimientoMontoAcordado,
                style: EscalaPaginaCampo.rotuloGrupo(context),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: CifraCampo(
                key: const ValueKey('monto-acordado'),
                valor: FormatoMarketplace.bsNumero(monto!),
                prefijo: 'Bs',
                estilo: TipografiaCampo.cifraGrande,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
          ],
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0 || monto != null)
              Divider(height: EspaciadoCampo.xl, color: paleta.borde),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    filas[i].$1,
                    style: EscalaPaginaCampo.rotuloGrupo(context),
                  ),
                  const SizedBox(height: EspaciadoCampo.xs / 2),
                  Text(
                    filas[i].$2,
                    style: TipografiaCampo.metadatoFuerte.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «Rescindir trabajo»: la salida secundaria y destructiva, en texto y
/// siempre debajo de la acción principal (en la misma posición en las dos
/// apps). [alto] es el objetivo táctil del tema de cada app.
class AccionRescindirTrabajo extends StatelessWidget {
  const AccionRescindirTrabajo({
    required this.alto,
    required this.onPressed,
    super.key,
  });

  final double alto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const ValueKey('rescindir-contrato'),
    onPressed: onPressed,
    icon: const Icon(Icons.gavel_rounded),
    label: Text(AppLocalizations.of(context).contratoRescindir),
    style: TextButton.styleFrom(
      foregroundColor: context.paleta.error,
      minimumSize: Size.fromHeight(alto),
      textStyle: TipografiaCampo.etiquetaCampo,
    ),
  );
}
