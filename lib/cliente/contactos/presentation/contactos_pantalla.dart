import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tema_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_falla.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';
import 'contactos_cubit.dart';
import 'hoja_contacto.dart';

/// Contactos de referencia del cliente empresa: quién atiende al operador en
/// cada solicitud. Se agrega, se corrige (tocando la fila) y se quita; el
/// principal es el que se usa cuando una solicitud no elige a otra persona.
/// Usa la plantilla de las páginas del perfil ([PaginaPerfilCampo]): cada
/// contacto en una tarjeta blanca con su casilla green-100 y «Agregar
/// contacto» como botón principal verde de marca al pie.
class ContactosPantalla extends StatelessWidget {
  const ContactosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ContactosCubit(context.read<ContactosRepositorio>())..cargar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocBuilder<ContactosCubit, ContactosEstado>(
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: t.contactosTitulo,
        etiquetaVolver: t.componentesVolver,
        pie: estado is ContactosListos
            ? BotonPrimarioCampo(
                key: const ValueKey('contacto-agregar'),
                tono: PaginaPerfilCampo.tonoPrincipal(context),
                texto: t.contactosAgregar,
                icono: Icons.add_rounded,
                onPressed: estado.ocupado ? null : () => _Lista.abrir(context),
              )
            : null,
        cuerpo: switch (estado) {
          ContactosCargando() => const Padding(
            padding: PaginaPerfilCampo.relleno,
            child: EsqueletoGrupoFilasCampo(filas: 3, conTitulo: false),
          ),
          ContactosError(:final sinConexion) => EstadoFalla(
            sinConexion: sinConexion,
            queNoCargo: t.contactosTitulo.toLowerCase(),
            alReintentar: context.read<ContactosCubit>().cargar,
          ),
          ContactosListos() => _Lista(estado: estado),
        },
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.estado});

  final ContactosListos estado;

  /// Abre la hoja para agregar (sin [contacto]) o corregir.
  static Future<void> abrir(BuildContext context, [ContactoCliente? contacto]) {
    final cubit = context.read<ContactosCubit>();
    return HojaContacto.abrir(
      context,
      contacto: contacto,
      guardar: (datos) => cubit.guardar(datos, id: contacto?.id),
    );
  }

  Future<void> _quitar(BuildContext context, ContactoCliente c) async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ContactosCubit>();
    final mensajes = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.contactosQuitarPregunta(c.nombre)),
        content: Text(t.contactosQuitarAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.contactosCancelar),
          ),
          TextButton(
            key: const ValueKey('contacto-confirmar-quitar'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.contactosQuitar),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!context.mounted) return;
    final r = await enviarConCarga(
      context,
      () => cubit.darDeBaja(c.id),
      mensaje: t.envioQuitando,
    );
    if (r is ContactoFallo) {
      mensajes.showSnackBar(
        SnackBar(
          content: Text(
            r.sinConexion
                ? t.contactosSinConexion
                : (r.mensaje ?? t.contactosErrorGuardar),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final unico = estado.contactos.length <= 1;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        Text(t.contactosIntro, style: EscalaPaginaCampo.cuerpo(context)),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        for (final c in estado.contactos) ...[
          Semantics(
            container: true,
            button: !estado.ocupado,
            label: t.contactosFilaSemantica(
              c.nombre,
              c.cargo ?? '',
              c.telefono,
            ),
            onTap: estado.ocupado ? null : () => abrir(context, c),
            child: PresionableCampo(
              key: ValueKey('contacto-${c.id}'),
              onTap: estado.ocupado ? null : () => abrir(context, c),
              forma: BorderRadius.circular(RadioCampo.cuadro),
              borde: context.bordePerfil,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.l,
                  EspaciadoCampo.m,
                  EspaciadoCampo.xs,
                  EspaciadoCampo.m,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const IconoBurbujaCampo(Icons.person_outline_rounded),
                    const SizedBox(width: EspaciadoCampo.m),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.nombre,
                              style: EscalaPaginaCampo.tituloFila(context),
                            ),
                            if (c.cargo != null)
                              Text(
                                c.cargo!,
                                style: EscalaPaginaCampo.secundario(context),
                              ),
                            const SizedBox(height: EspaciadoCampo.xs),
                            Text(
                              c.telefono,
                              style: TipografiaCampo.datoMono.copyWith(
                                color: paleta.texto,
                              ),
                            ),
                            if (c.esPrincipal) ...[
                              const SizedBox(height: EspaciadoCampo.s),
                              ChipEstadoMarketplace(
                                etiqueta: t.contactosPrincipal,
                                tono: TonoEstado.exito,
                                icono: Icons.star_rounded,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('contacto-quitar-${c.id}'),
                      tooltip: unico
                          ? t.contactosUnicoAviso
                          : t.contactosQuitar,
                      onPressed: unico || estado.ocupado
                          ? null
                          : () => _quitar(context, c),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: unico || estado.ocupado
                            ? null
                            : context.paleta.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        if (unico && estado.contactos.isNotEmpty)
          Text(
            t.contactosUnicoAviso,
            style: EscalaPaginaCampo.secundario(context),
          ),
      ],
    );
  }
}
