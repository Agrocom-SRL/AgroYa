import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../legal/domain/legal.dart';
import '../../legal/presentation/legal_cubit.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/esqueleto_campo.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/fila_accion_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import 'lista_tickets_pantalla.dart';
import 'nuevo_ticket_pantalla.dart';

/// Cómo se abre la página web de soporte; las pruebas lo sustituyen.
typedef AbridorDePagina = Future<bool> Function(Uri url);

Future<bool> _abrirEnNavegador(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// «Ayuda y soporte»: el botón principal «Escribir a soporte», «Mis tickets»,
/// y los otros canales (correo, teléfono y WhatsApp que publica
/// `GET /api/legal/vigentes`, copiables, y la página web `/soporte`). Los
/// canales llegan del servidor: si no se pueden leer, un aviso dice qué hacer
/// y los tickets siguen disponibles.
class AyudaSoportePantalla extends StatefulWidget {
  const AyudaSoportePantalla({this.abridor = _abrirEnNavegador, super.key});

  final AbridorDePagina abridor;

  @override
  State<AyudaSoportePantalla> createState() => _AyudaSoportePantallaState();
}

class _AyudaSoportePantallaState extends State<AyudaSoportePantalla> {
  late final LegalCubit _legal;

  @override
  void initState() {
    super.initState();
    _legal = LegalCubit(context.read<LegalRepositorio>())..cargar();
  }

  @override
  void dispose() {
    _legal.close();
    super.dispose();
  }

  void _abrir(Widget pantalla) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => pantalla));

  /// La página `/soporte` del mismo sitio que publica los términos.
  static Uri? _paginaDeSoporte(VersionesLegales? vigentes) {
    final base = Uri.tryParse(vigentes?.terminos.url ?? '');
    if (base == null || !base.hasScheme || base.host.isEmpty) return null;
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '/soporte',
    );
  }

  Future<void> _copiar(String valor) async {
    final t = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: valor));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.soporteCopiado(valor))));
  }

  Future<void> _abrirPagina(Uri url) async {
    final t = AppLocalizations.of(context);
    if (await widget.abridor(url)) return;
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: url.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.soporteSitioNoAbre)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PaginaPerfilCampo(
      titulo: t.soporteTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: BlocBuilder<LegalCubit, EstadoLegal>(
        bloc: _legal,
        builder: (context, legal) => ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(t.soporteIntro, style: EscalaPaginaCampo.cuerpo(context)),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            GrupoFilasCampo(
              filas: [
                FilaAjusteCampo(
                  clave: const Key('soporte-mis-tickets'),
                  icono: Icons.confirmation_number_outlined,
                  titulo: t.soporteMisTickets,
                  detalle: t.soporteMisTicketsDetalle,
                  alToque: () => _abrir(const ListaTicketsPantalla()),
                ),
              ],
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            ..._canales(context, t, legal),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: context.paleta.textoSecundario,
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Text(
                    t.soporteNuncaPedimos,
                    key: const Key('soporte-nunca-pedimos'),
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      pie: BotonPrimarioCampo(
        key: const Key('soporte-escribir'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: t.soporteEscribir,
        icono: Icons.edit_outlined,
        onPressed: () => _abrir(const NuevoTicketPantalla()),
      ),
    );
  }

  List<Widget> _canales(
    BuildContext context,
    AppLocalizations t,
    EstadoLegal legal,
  ) {
    switch (legal.fase) {
      case FaseLegal.cargando:
        return const [_EsqueletoCanales()];
      case FaseLegal.sinConexion || FaseLegal.error:
        final sinRed = legal.fase == FaseLegal.sinConexion;
        return [
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const Key('soporte-canales-fallo'),
              mensaje: sinRed ? t.soporteCanalesSinRed : t.soporteCanalesError,
              tono: sinRed ? TonoAviso.alerta : TonoAviso.error,
              icono: sinRed ? Icons.wifi_off_rounded : null,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          BotonSecundarioCampo(
            key: const Key('soporte-canales-reintentar'),
            texto: t.soporteReintentar,
            icono: Icons.refresh_rounded,
            anchoCompleto: true,
            onPressed: _legal.cargar,
          ),
        ];
      case FaseLegal.lista:
        final contacto = legal.vigentes?.contacto ?? const ContactoSoporte();
        final pagina = _paginaDeSoporte(legal.vigentes);
        final filas = <Widget>[
          if (contacto.correo != null)
            _filaCanal(
              t,
              const Key('soporte-canal-correo'),
              Icons.mail_outline_rounded,
              t.soporteCanalCorreo,
              contacto.correo!,
            ),
          if (contacto.telefono != null)
            _filaCanal(
              t,
              const Key('soporte-canal-telefono'),
              Icons.phone_outlined,
              t.soporteCanalTelefono,
              contacto.telefono!,
            ),
          if (contacto.whatsapp != null)
            _filaCanal(
              t,
              const Key('soporte-canal-whatsapp'),
              Icons.chat_outlined,
              t.soporteCanalWhatsapp,
              contacto.whatsapp!,
            ),
          if (pagina != null)
            FilaAjusteCampo(
              clave: const Key('soporte-sitio-web'),
              icono: Icons.language_rounded,
              titulo: t.soporteSitioWeb,
              detalle: t.soporteSitioWebDetalle,
              alToque: () => _abrirPagina(pagina),
            ),
        ];
        if (filas.isEmpty) {
          return [
            Text(
              t.soporteSinCanales,
              key: const Key('soporte-sin-canales'),
              style: EscalaPaginaCampo.cuerpo(context),
            ),
          ];
        }
        return [GrupoFilasCampo(titulo: t.soporteOtrosCanales, filas: filas)];
    }
  }

  Widget _filaCanal(
    AppLocalizations t,
    Key clave,
    IconData icono,
    String canal,
    String valor,
  ) => FilaAjusteCampo(
    clave: clave,
    icono: icono,
    titulo: canal,
    detalle: valor,
    trailing: Icon(
      Icons.copy_rounded,
      size: 20,
      color: context.paleta.textoSecundario,
    ),
    alToque: () => _copiar(valor),
  );
}

class _EsqueletoCanales extends StatelessWidget {
  const _EsqueletoCanales();

  @override
  Widget build(BuildContext context) => EsqueletoPantallaCampo(
    child: SuperficieEsqueletoCampo(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 140),
          const SizedBox(height: EspaciadoCampo.m),
          EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
          const SizedBox(height: EspaciadoCampo.m),
          EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario, ancho: 200),
        ],
      ),
    ),
  );
}
