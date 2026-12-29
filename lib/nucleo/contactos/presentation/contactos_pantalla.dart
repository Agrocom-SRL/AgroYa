import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../../marketplace/ui/estado_falla.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';
import 'contactos_cubit.dart';
import 'hoja_contacto.dart';

/// Contactos de referencia de la cuenta (ADR 0067): a qué otros números
/// pueden llamar cuando hay un trabajo acordado. La misma pantalla en las dos
/// apps. Se agrega, se corrige tocando la fila y se elimina.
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
        tituloCompacto: true,
        etiquetaVolver: t.componentesVolver,
        pie: estado is ContactosListos && !estado.lista.lleno
            ? BotonPrimarioCampo(
                key: const ValueKey('contacto-agregar'),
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
  static Future<void> abrir(
    BuildContext context, [
    ContactoReferencia? contacto,
  ]) {
    final cubit = context.read<ContactosCubit>();
    return HojaContacto.abrir(
      context,
      contacto: contacto,
      guardar: (datos) => cubit.guardar(datos, id: contacto?.id),
    );
  }

  Future<void> _quitar(BuildContext context, ContactoReferencia c) async {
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
      () => cubit.eliminar(c.id),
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
    final contactos = estado.lista.contactos;
    // Con el texto muy ampliado, la introducción va después de la lista para
    // que la primera tarjeta se vea sin desplazar.
    final grande = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final intro = Text(
      t.contactosIntro,
      style: EscalaPaginaCampo.cuerpo(context),
    );
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        if (!grande) ...[
          intro,
          const SizedBox(height: PaginaPerfilCampo.separacion),
        ],
        if (contactos.isEmpty)
          Text(
            t.contactosVacio,
            key: const ValueKey('contactos-vacio'),
            style: EscalaPaginaCampo.secundario(context),
          )
        else ...[
          Text(
            t.contactosContador(contactos.length, estado.lista.maximo),
            key: const ValueKey('contactos-contador'),
            style: EscalaPaginaCampo.rotuloGrupo(context),
          ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        for (final c in contactos) ...[
          Semantics(
            container: true,
            button: !estado.ocupado,
            label: t.contactosFilaSemantica(c.nombre, c.telefono),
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
                            const SizedBox(height: EspaciadoCampo.xs),
                            Text(
                              c.telefono,
                              style: TipografiaCampo.dato.copyWith(
                                color: paleta.texto,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('contacto-quitar-${c.id}'),
                      tooltip: t.contactosQuitar,
                      onPressed: estado.ocupado
                          ? null
                          : () => _quitar(context, c),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: estado.ocupado ? null : paleta.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        if (estado.lista.lleno)
          Text(
            t.contactosLleno(estado.lista.maximo),
            key: const ValueKey('contactos-lleno'),
            style: EscalaPaginaCampo.secundario(context),
          ),
        if (grande) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          intro,
        ],
      ],
    );
  }
}
