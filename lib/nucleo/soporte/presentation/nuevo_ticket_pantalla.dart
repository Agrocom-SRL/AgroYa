import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/filtro_chip_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/componentes/entrada_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/soporte.dart';
import 'nuevo_ticket_cubit.dart';
import 'ticket_detalle_pantalla.dart';
import 'widgets_soporte.dart';

Future<String?> _versionInstalada() async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } on Object {
    return null;
  }
}

/// «Escribir a soporte»: categoría, asunto, detalle y capturas opcionales.
/// Se envía en línea; sin red lo dice y no guarda nada. Al terminar muestra el
/// éxito con la salida a «Ver mi ticket». Envía la app según el flavor y la
/// versión instalada.
class NuevoTicketPantalla extends StatelessWidget {
  const NuevoTicketPantalla({this.solicitudId, this.versionApp, super.key});

  /// Un servicio propio del que habla el ticket, si se abre desde uno.
  final int? solicitudId;

  /// Para pruebas; por defecto, la versión instalada.
  final Future<String?> Function()? versionApp;

  @override
  Widget build(BuildContext context) {
    final app = context.temaCampo.flavor == Flavor.operador
        ? 'operador'
        : 'cliente';
    return BlocProvider(
      create: (context) => NuevoTicketCubit(
        context.read<SoporteRepositorio>(),
        context.read<PreparadorFoto>(),
        app: app,
        versionApp: versionApp ?? _versionInstalada,
        solicitudId: solicitudId,
      )..cargarLimites(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista();

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  static const _maxAsunto = 120;
  static const _minDetalle = 10;
  static const _maxDetalle = 2000;

  final _clave = GlobalKey<FormState>();
  final _asunto = TextEditingController();
  final _detalle = TextEditingController();
  bool _intentado = false;

  @override
  void dispose() {
    _asunto.dispose();
    _detalle.dispose();
    super.dispose();
  }

  void _enviar() {
    final cubit = context.read<NuevoTicketCubit>();
    setState(() => _intentado = true);
    final valido = _clave.currentState?.validate() ?? false;
    if (!valido || cubit.state.categoria == null) return;
    cubit.enviar(asunto: _asunto.text, detalle: _detalle.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final estado = context.watch<NuevoTicketCubit>().state;
    final enviado = estado.enviado;
    return PaginaPerfilCampo(
      titulo: t.soporteNuevoTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: enviado != null
          ? _Enviado(ticket: enviado)
          : _formulario(context, t, estado),
    );
  }

  Widget _formulario(
    BuildContext context,
    AppLocalizations t,
    NuevoTicketEstado estado,
  ) {
    final cubit = context.read<NuevoTicketCubit>();
    final paleta = context.paleta;
    final sinCategoria = _intentado && estado.categoria == null;
    return CuerpoConPieCampo(
      cuerpo: Form(
        key: _clave,
        child: ListView(
          padding: PaginaPerfilCampo.relleno,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Semantics(
              header: true,
              child: Text(
                t.soporteCategoria,
                style: EscalaPaginaCampo.tituloSeccion(context),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                for (final c in CategoriaTicket.values)
                  FiltroChipCampo(
                    key: Key('soporte-categoria-${c.valor}'),
                    etiqueta: TextosSoporte.categoria(t, c),
                    seleccionado: estado.categoria == c,
                    onTap: estado.enviando
                        ? () {}
                        : () => cubit.elegirCategoria(c),
                  ),
              ],
            ),
            if (sinCategoria) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                t.soporteCategoriaFalta,
                key: const Key('soporte-categoria-falta'),
                style: TipografiaCampo.ayuda.copyWith(color: paleta.error),
              ),
            ],
            AnimatedSize(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.rapida,
              ),
              alignment: Alignment.topCenter,
              child: estado.categoria == CategoriaTicket.reclamo
                  ? Padding(
                      padding: const EdgeInsets.only(top: EspaciadoCampo.m),
                      child: AvisoMarketplace(
                        key: const Key('soporte-nota-reclamo'),
                        mensaje: t.soporteNotaReclamo,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              estilo: EstiloCampo.limpio,
              icono: Icons.short_text_rounded,
              etiqueta: t.soporteAsunto,
              ayuda: t.soporteAsuntoAyuda,
              controller: _asunto,
              enabled: !estado.enviando,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              validator: (v) {
                final n = (v ?? '').trim().length;
                if (n == 0) return t.soporteAsuntoVacio;
                if (n > _maxAsunto) return t.soporteAsuntoLargo;
                return null;
              },
            ),
            const SizedBox(height: EspaciadoCampo.l),
            CampoFormularioMarketplace(
              estilo: EstiloCampo.limpio,
              icono: Icons.chat_bubble_outline_rounded,
              etiqueta: t.soporteDetalle,
              ayuda: t.soporteDetalleAyuda,
              controller: _detalle,
              enabled: !estado.enviando,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) {
                final n = (v ?? '').trim().length;
                if (n < _minDetalle) return t.soporteDetalleCorto;
                if (n > _maxDetalle) return t.soporteDetalleLargo;
                return null;
              },
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            Semantics(
              header: true,
              child: Text(
                t.soporteCapturas,
                style: EscalaPaginaCampo.tituloSeccion(context),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            Text(
              t.soporteCapturasAyuda(estado.capturas.limites.maximo),
              style: EscalaPaginaCampo.secundario(context),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            SelectorDeCapturas(
              capturas: estado.capturas,
              deshabilitado: estado.enviando,
              alAgregar: cubit.agregarCaptura,
              alQuitar: cubit.quitarCaptura,
            ),
            const SizedBox(height: EspaciadoCampo.l),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: paleta.textoSecundario,
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Text(
                    t.soporteNuncaPedimos,
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                ),
              ],
            ),
            if (estado.falla != null) ...[
              const SizedBox(height: EspaciadoCampo.l),
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  key: const Key('soporte-envio-error'),
                  mensaje: TextosSoporte.falla(t, estado.falla!),
                  tono: estado.falla is SinConexion
                      ? TonoAviso.alerta
                      : TonoAviso.error,
                  icono: estado.falla is SinConexion
                      ? Icons.wifi_off_rounded
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
      pie: BotonPrimarioCampo(
        key: const Key('soporte-enviar'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.soporteEnviar,
        enviando: estado.enviando,
        onPressed: _enviar,
      ),
    );
  }
}

class _Enviado extends StatelessWidget {
  const _Enviado({required this.ticket});

  final TicketSoporte ticket;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CuerpoConPieCampo(
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: [
          const SizedBox(height: EspaciadoCampo.xxl),
          EntradaCampo(
            child: EstadoFinalPaginaCampo(
              icono: Icons.mark_email_read_outlined,
              titulo: t.soporteEnviadoTitulo,
              detalle: t.soporteEnviadoDetalle,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          BotonSecundarioCampo(
            key: const Key('soporte-ver-ticket'),
            texto: t.soporteVerTicket,
            anchoCompleto: true,
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => TicketDetallePantalla(ticketId: ticket.id),
              ),
            ),
          ),
        ],
      ),
      pie: BotonPrimarioCampo(
        key: const Key('soporte-listo'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.soporteListo,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
