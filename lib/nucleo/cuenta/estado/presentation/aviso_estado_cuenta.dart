import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// El aviso de la cuenta que todavía no puede operar, uno solo para las dos
/// apps (ADR 0063): el inicio del cliente, el mapa y las ofertas del operador
/// y la hoja al intentar publicar u ofertar.
///
/// Dice qué falta enviar, qué se rechazó (con su motivo), qué está en
/// revisión y por qué la cuenta aprobada no puede ofertar (ADR 0064); con algo por hacer, un botón lleva al Estado de cuenta
/// ([EstadoCuentaPantalla.abrir]) y debajo se explica qué sigue. Si ya se
/// envió todo, un solo mensaje corto dice que está en revisión y no pide nada,
/// sin repetir los documentos ni explicar aparte. La regla es del servidor; acá solo se muestra. [paraOperador] cambia lo que podrá hacer.
class AvisoEstadoCuenta extends StatelessWidget {
  const AvisoEstadoCuenta({
    required this.estado,
    required this.paraOperador,
    this.alVolver,
    this.alAbrir,
    this.siempreConBoton = false,
    super.key,
  });

  final EstadoCuenta estado;
  final bool paraOperador;

  /// Corre al volver del Estado de cuenta (para releerlo).
  final VoidCallback? alVolver;

  /// Reemplaza la acción del botón (la hoja se cierra antes de abrir).
  final VoidCallback? alAbrir;

  /// Ofrece el Estado de cuenta aunque no haya nada por hacer (la hoja).
  final bool siempreConBoton;

  Future<void> _abrir(BuildContext context) async {
    await EstadoCuentaPantalla.abrir(context);
    alVolver?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final (:fondo, texto: colorTexto) = paleta.contenedorDe(paleta.alerta);
    final porIdentidad =
        estado.porSubir.isNotEmpty ||
        estado.aprobacion == EstadoAprobacion.rechazado ||
        (estado.enEspera && estado.sinDetalle);
    final conBoton =
        (porIdentidad ||
            estado.requisitos.isNotEmpty ||
            estado.dronesRechazados.isNotEmpty ||
            estado.sinEquipoApto ||
            estado.sinDetalle ||
            siempreConBoton) &&
        (alAbrir != null || context.read<EstadoCuentaRepositorio?>() != null);
    final explicacion = _explicacion(l10n);
    return Column(
      key: const ValueKey('aviso-estado-cuenta'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(RadioCampo.media),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                !estado.hayAlgoPorHacer && !estado.sinEquipoApto
                    ? Icons.hourglass_top_rounded
                    : Icons.verified_user_outlined,
                color: colorTexto,
                size: 22,
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _titulo(l10n),
                      style: TipografiaCampo.etiquetaCampo.copyWith(
                        color: colorTexto,
                      ),
                    ),
                    for (final linea in _lineas(l10n))
                      Padding(
                        padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
                        child: Text(
                          linea,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: colorTexto),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (conBoton) ...[
          const SizedBox(height: EspaciadoCampo.s),
          BotonSecundarioCampo(
            key: const Key('aviso-cuenta-abrir'),
            enAcento: true,
            anchoCompleto: true,
            texto: porIdentidad
                ? l10n.cuentaAvisoVerificar
                : l10n.cuentaVerEstado,
            onPressed: alAbrir ?? () => unawaited(_abrir(context)),
          ),
        ],
        if (explicacion != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            explicacion,
            key: const Key('aviso-cuenta-explicacion'),
            style: TipografiaCampo.metadato.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
        ],
      ],
    );
  }

  String _titulo(AppLocalizations l10n) {
    if (estado.enEspera) return l10n.cuentaEsperaTitulo;
    return switch (estado.aprobacion) {
      EstadoAprobacion.rechazado => l10n.cuentaRechazadaTitulo,
      EstadoAprobacion.suspendido => l10n.cuentaSuspendidaTitulo,
      _ when estado.sinEquipoApto => l10n.cuentaAvisoNoAptoTitulo,
      _ when estado.requisitos.isNotEmpty => l10n.cuentaAvisoFaltaTitulo,
      _ when estado.dronesRechazados.isNotEmpty =>
        l10n.cuentaAvisoDronRechazadoTitulo,
      EstadoAprobacion.aprobado => l10n.cuentaAvisoDocumentosEnRevision,
      _ => l10n.cuentaEnRevisionTitulo,
    };
  }

  /// Lo que falta, lo rechazado y lo que está en revisión, una línea cada uno.
  List<String> _lineas(AppLocalizations l10n) {
    final motivo = estado.motivo;
    final motivoEspera = estado.motivoEspera;
    String documentos(List<String> tipos) =>
        tipos.map((d) => _documento(l10n, d)).join(', ');
    return [
      if (estado.enEspera && motivoEspera != null)
        l10n.cuentaEsperaMotivo(motivoEspera),
      if (motivo != null &&
          (estado.aprobacion == EstadoAprobacion.rechazado ||
              estado.aprobacion == EstadoAprobacion.suspendido))
        l10n.cuentaMotivo(motivo),
      if (estado.aprobacion == EstadoAprobacion.suspendido)
        l10n.estadoCuentaSuspendidaDetalle,
      for (final m in estado.motivosNoApto) textoNoApto(l10n, m),
      if (estado.sinEnviar.isNotEmpty)
        l10n.cuentaAvisoFaltaEnviar(documentos(estado.sinEnviar)),
      for (final d in estado.rechazados)
        switch (estado.rechazos[d]) {
          final motivo? => l10n.cuentaAvisoRechazadoMotivo(
            _documento(l10n, d),
            motivo,
          ),
          null => l10n.cuentaAvisoRechazado(_documento(l10n, d)),
        },
      if (estado.siguientePaso == RequisitoCuenta.registrarDron)
        l10n.cuentaAvisoFaltaDron,
      for (final d in estado.dronesRechazados)
        switch (d.motivo) {
          final motivo? => l10n.cuentaAvisoRechazadoMotivo(d.nombre, motivo),
          null => l10n.cuentaAvisoRechazado(d.nombre),
        },
      if (_todoEnviado)
        paraOperador
            ? l10n.cuentaAvisoTodoEnviadoOperador
            : l10n.cuentaAvisoTodoEnviadoCliente
      else if (estado.enviadosEnRevision.isNotEmpty)
        l10n.cuentaAvisoEnRevision(documentos(estado.enviadosEnRevision)),
    ];
  }

  /// La persona ya hizo lo suyo y solo espera la primera aprobación.
  bool get _todoEnviado =>
      !estado.enEspera &&
      !estado.aprobada &&
      !estado.hayAlgoPorHacer &&
      !estado.sinDetalle &&
      estado.aprobacion != EstadoAprobacion.rechazado &&
      estado.aprobacion != EstadoAprobacion.suspendido;

  /// Qué sigue: enviar todo, esperar la revisión y recién ahí operar.
  String? _explicacion(AppLocalizations l10n) {
    if (estado.aprobacion == EstadoAprobacion.suspendido) return null;
    final faltaAlgo = estado.hayAlgoPorHacer;
    if (estado.enEspera) {
      if (!faltaAlgo && !estado.sinDetalle) {
        return l10n.estadoCuentaNadaPorAhoraDetalle;
      }
      return paraOperador
          ? l10n.cuentaEsperaOperador
          : l10n.cuentaEsperaCliente;
    }
    if (estado.aprobada) return null;
    if (faltaAlgo || estado.aprobacion == EstadoAprobacion.rechazado) {
      return paraOperador
          ? l10n.cuentaAvisoQueSigueOperador
          : l10n.cuentaAvisoQueSigueCliente;
    }
    if (estado.sinDetalle) {
      return paraOperador
          ? l10n.cuentaEnRevisionOfertar
          : l10n.cuentaEnRevisionPublicar;
    }
    // Con todo enviado, el recuadro ya lo dice ([_todoEnviado]).
    return null;
  }

  static String _documento(AppLocalizations l10n, String clave) =>
      switch (clave) {
        'selfie' => l10n.cuentaDocumentosSelfie,
        'cedula_anverso' => l10n.cuentaDocumentosCedulaAnverso,
        'cedula_reverso' => l10n.cuentaDocumentosCedulaReverso,
        'documento_identidad' => l10n.cuentaDocumentosIdentidad,
        _ => clave.replaceAll('_', ' '),
      };
}

/// El aviso anclado sobre otro contenido (el mapa, el pie del inicio): con
/// mucho por decir o el texto muy grande se desplaza dentro de su espacio y
/// nunca tapa el resto de la pantalla.
class AvisoAncladoCuenta extends StatelessWidget {
  const AvisoAncladoCuenta({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.42,
    ),
    child: SingleChildScrollView(child: child),
  );
}
