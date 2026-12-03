import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/boton_principal_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../domain/oferta_recibida.dart';

/// Perfil público del operador (pantalla 19): lo que el cliente ve antes de
/// elegir. Solo muestra lo que el contrato entrega con la oferta: nombre,
/// foto, calificación, cancelaciones y el dron. Lo demás (licencia verificada,
/// servicios, hectáreas, reseñas) está en `docs/gestion/brechas-api.md`.
///
/// Devuelve `true` al cerrarse si la persona tocó «Elegir».
class PerfilProveedorPantalla extends StatelessWidget {
  const PerfilProveedorPantalla({
    required this.oferta,
    required this.nombreLote,
    this.puedeElegir = true,
    super.key,
  });

  final OfertaRecibida oferta;
  final String nombreLote;

  /// La oferta sigue vigente y espera la respuesta del cliente.
  final bool puedeElegir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final p = oferta.proveedor;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraPaginaCliente(
            titulo: t.perfilPublicoTitulo,
            pastillas: [
              PastillaCabecera(
                t.perfilPublicoOfertaPara(nombreLote),
                icono: Icons.landscape_outlined,
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(margen),
              children: [
                Row(
                  children: [
                    AvatarFoto(
                      iniciales: p.iniciales,
                      etiqueta: t.perfilPublicoFotoDe(p.nombre),
                      url: p.fotoUrl,
                      tamano: 72,
                    ),
                    const SizedBox(width: EspaciadoCampo.l),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          p.nombre,
                          style: TipografiaCampo.tituloPagina.copyWith(
                            color: paleta.texto,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: EspaciadoCampo.l),
                SuperficieMarketplace(
                  child: Row(
                    children: [
                      Expanded(
                        child: _Cifra(
                          p.calificaciones == 0
                              ? '—'
                              : p.calificacion
                                    .toStringAsFixed(1)
                                    .replaceAll('.', ','),
                          t.perfilPublicoEstadCalificacion,
                        ),
                      ),
                      Expanded(
                        child: _Cifra(
                          '${p.calificaciones}',
                          t.perfilPublicoEstadResenas,
                        ),
                      ),
                      Expanded(
                        child: _Cifra(
                          '${(p.tasaCancelacion * 100).round()} %',
                          t.perfilPublicoEstadCumplimiento,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.xl),
                Semantics(
                  header: true,
                  child: Text(
                    t.perfilPublicoEquipo,
                    style: TipografiaCampo.etiqueta.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                SuperficieMarketplace(child: _Dron(proveedor: p)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: paleta.superficie,
            border: Border(top: BorderSide(color: paleta.borde)),
          ),
          child: Padding(
            padding: EdgeInsets.all(margen),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.perfilPublicoSuOferta,
                        style: TipografiaCampo.etiqueta.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: CifraCampo(
                          key: const ValueKey('perfil-publico-precio'),
                          valor: FormatoMarketplace.bsNumero(oferta.precioHa),
                          prefijo: 'Bs',
                          unidad: '/ha',
                          estilo: TipografiaCampo.cifraMedia,
                        ),
                      ),
                      Text(
                        t.perfilPublicoTotal(
                          FormatoMarketplace.bs(oferta.montoEstimado),
                        ),
                        style: TipografiaCampo.cifraSecundaria.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                if (puedeElegir) ...[
                  const SizedBox(width: EspaciadoCampo.l),
                  SizedBox(
                    width: 160,
                    child: BotonPrincipalMarketplace(
                      key: const ValueKey('perfil-publico-elegir'),
                      texto: t.perfilPublicoElegir,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dron extends StatelessWidget {
  const _Dron({required this.proveedor});

  final ProveedorOfertante proveedor;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final p = proveedor;
    if (p.dron.isEmpty) {
      return Text(
        t.perfilPublicoSinDron,
        style: TipografiaCampo.cuerpoSecundario.copyWith(
          color: paleta.textoSecundario,
        ),
      );
    }
    final litros = p.capacidadLitros;
    return Row(
      children: [
        const IconoBurbujaCampo(Icons.flight_rounded),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                litros == null
                    ? p.dron
                    : t.perfilPublicoDron(
                        p.dron,
                        FormatoMarketplace.numero(litros, decimales: 0),
                      ),
                style: TipografiaCampo.tituloTarjeta.copyWith(
                  color: paleta.texto,
                ),
              ),
              if (p.anioDron != null)
                Text(
                  t.perfilPublicoDronAnio(p.anioDron!),
                  style: TipografiaCampo.cuerpoSecundario.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Una cifra del resumen: el valor en mono protagonista y el rótulo chico.
class _Cifra extends StatelessWidget {
  const _Cifra(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          valor,
          style: TipografiaCampo.cifraMedia.copyWith(
            color: context.paleta.texto,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.xs),
        Text(
          etiqueta,
          textAlign: TextAlign.center,
          style: TipografiaCampo.etiqueta.copyWith(
            color: context.paleta.textoSecundario,
          ),
        ),
      ],
    );
  }
}
