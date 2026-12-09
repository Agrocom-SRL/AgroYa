import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/ui/aviso_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/estado_error_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/calificacion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_campo.dart';
import 'package:agroya/nucleo/ui/componentes/esqueleto_formas_campo.dart';
import 'package:agroya/nucleo/ui/componentes/etiqueta_elegible_campo.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_perfil_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/calificar/domain/calificacion.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_cubit.dart';
import 'package:agroya/nucleo/calificar/presentation/textos_calificar.dart';

/// Calificar a la otra parte de un trabajo terminado o rescindido (el cliente al
/// proveedor, el proveedor al cliente; la misma pantalla en las dos apps): estrellas con su
/// palabra («Malo» a «Excelente»), las etiquetas que entrega el servidor y un
/// comentario opcional, dentro del plazo que dice el servidor. Si ya
/// calificaste, muestra tu calificación y nada más. Es una llamada en línea:
/// sin red lo dice y no guarda nada.
///
/// [alCalificar] avisa una vez que el trabajo quedó calificado (por esta
/// pantalla o antes), para que el trabajo deje de ofrecer «Calificar».
///
/// [alVerTrabajo], si existe, ofrece «Ver el trabajo» mientras falta calificar:
/// cuando la calificación reemplazó al trabajo terminado, es la salida hacia
/// el monto y el reclamo sin calificar todavía.
class CalificarPagina extends StatelessWidget {
  const CalificarPagina({
    required this.fuente,
    required this.titulo,
    this.alCalificar,
    this.alVerTrabajo,
    super.key,
  });

  /// El trabajo que se califica, ya ligado al repositorio de la app.
  final FuenteCalificar fuente;

  /// Título de la cabecera («Calificar al cliente», «Calificar al operador»).
  final String titulo;
  final VoidCallback? alCalificar;
  final VoidCallback? alVerTrabajo;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => CalificarCubit(fuente)..cargar(),
    child: BlocListener<CalificarCubit, EstadoCalificarVista>(
      listenWhen: (a, b) =>
          !(a.estado?.yaCalificada ?? false) &&
          (b.estado?.yaCalificada ?? false),
      listener: (context, _) {
        HapticaCampo.confirmacion();
        alCalificar?.call();
      },
      child: _Vista(titulo: titulo, alVerTrabajo: alVerTrabajo),
    ),
  );
}

class _Vista extends StatefulWidget {
  const _Vista({required this.titulo, this.alVerTrabajo});

  final String titulo;
  final VoidCallback? alVerTrabajo;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<CalificarCubit>();
    final estado = context.watch<CalificarCubit>().state;
    final servidor = estado.estado;

    Widget cuerpo;
    Widget? pie;
    if (estado.falla != null) {
      cuerpo = _ErrorCarga(
        titulo: widget.titulo,
        falla: estado.falla!,
        alReintentar: cubit.cargar,
      );
    } else if (estado.cargando && servidor == null) {
      cuerpo = const _Esqueleto();
    } else if (servidor == null) {
      cuerpo = const SizedBox.shrink();
    } else if (servidor.yaCalificada) {
      cuerpo = _YaCalificaste(estado: servidor, recien: estado.enviada);
    } else if (!servidor.puedeCalificar) {
      cuerpo = _NoSePuede(estado: servidor);
    } else {
      cuerpo = _Formulario(estado: estado, comentario: _comentario);
      final enviar = BotonPrimarioCampo(
        key: const Key('enviar-calificacion'),
        tono: PaginaPerfilCampo.tonoPrincipal(context),
        texto: estado.fallaEnvio == null
            ? t.contratoCalificarEnviar
            : t.contratoCalificarReintentar,
        textoEnviando: t.envioCalificando,
        enviando: estado.enviando,
        onPressed: estado.puedeEnviar ? cubit.enviar : null,
      );
      final verTrabajo = widget.alVerTrabajo;
      pie = verTrabajo == null
          ? enviar
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                enviar,
                const SizedBox(height: EspaciadoCampo.s),
                BotonSecundarioCampo(
                  key: const Key('calificar-ver-trabajo'),
                  texto: t.contratoCalificarVerTrabajo,
                  anchoCompleto: true,
                  onPressed: estado.enviando ? null : verTrabajo,
                ),
              ],
            );
    }
    return PaginaPerfilCampo(
      titulo: widget.titulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: cuerpo,
      pie: pie,
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({required this.estado, required this.comentario});

  final EstadoCalificarVista estado;
  final TextEditingController comentario;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<CalificarCubit>();
    final servidor = estado.estado!;
    final vence = servidor.venceEn;
    final bloqueado = estado.enviando;
    final nombre = servidor.nombre;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Semantics(
          header: true,
          child: Text(
            nombre == null
                ? t.contratoCalificarTitulo
                : t.calificarClienteTituloNombre(nombre),
            style: EscalaPaginaCampo.tituloEstado(context),
            textAlign: TextAlign.center,
          ),
        ),
        if (vence != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            t.calificarClientePlazo(FormatoMarketplace.fechaLarga(vence)),
            key: const Key('calificar-plazo'),
            style: EscalaPaginaCampo.secundario(context),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CalificacionCampo(
              valor: estado.estrellas,
              tamano: 44,
              onCambio: bloqueado ? null : cubit.elegirEstrellas,
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          TextosCalificar.palabra(t, estado.estrellas),
          key: const Key('calificar-palabra'),
          style: TipografiaCampo.tituloSeccion.copyWith(
            color: estado.estrellas == 0
                ? paleta.textoSecundario
                : paleta.texto,
          ),
          textAlign: TextAlign.center,
        ),
        if (servidor.etiquetas.isNotEmpty) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          Semantics(
            header: true,
            child: Text(
              t.contratoCalificarEtiquetas,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Wrap(
            spacing: EspaciadoCampo.s,
            children: [
              for (final codigo in servidor.etiquetas)
                EtiquetaElegibleCampo(
                  key: Key('etiqueta-$codigo'),
                  texto: TextosCalificar.etiqueta(t, codigo),
                  elegida: estado.etiquetas.contains(codigo),
                  alElegir: bloqueado
                      ? null
                      : () {
                          HapticaCampo.seleccion();
                          cubit.alternarEtiqueta(codigo);
                        },
                ),
            ],
          ),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        CampoFormularioMarketplace(
          key: const Key('comentario-calificacion'),
          controller: comentario,
          etiqueta: t.contratoCalificarComentario,
          enabled: !bloqueado,
          minLines: 3,
          maxLines: 5,
          maxLength: CalificarCubit.largoMaximoComentario,
          textCapitalization: TextCapitalization.sentences,
          onChanged: cubit.cambiarComentario,
        ),
        if (estado.fallaEnvio != null) ...[
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(
              key: const Key('error-calificacion'),
              mensaje: TextosCalificar.falla(t, estado.fallaEnvio!),
              tono: estado.fallaEnvio is SinConexion
                  ? TonoAviso.alerta
                  : TonoAviso.error,
              icono: estado.fallaEnvio is SinConexion
                  ? Icons.wifi_off_rounded
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// «Ya calificaste»: tu calificación, de solo lectura. Si acabas de enviarla,
/// el agradecimiento va arriba.
class _YaCalificaste extends StatelessWidget {
  const _YaCalificaste({required this.estado, required this.recien});

  final EstadoCalificacion estado;
  final bool recien;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final dada = estado.calificacion!;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        Semantics(
          liveRegion: true,
          child: AvisoMarketplace(
            key: const Key('calificar-ya'),
            mensaje: recien
                ? t.contratoCalificarGracias
                : t.calificarClienteYaCalificaste,
            icono: Icons.check_circle_rounded,
          ),
        ),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        TarjetaPaginaCampo(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (estado.nombre != null) ...[
                Text(
                  estado.nombre!,
                  style: TipografiaCampo.tituloTarjeta.copyWith(
                    color: paleta.texto,
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.s),
              ],
              CalificacionCampo(valor: dada.estrellas, tamano: 28),
              Text(
                TextosCalificar.palabra(t, dada.estrellas),
                style: EscalaPaginaCampo.secundario(context),
              ),
              if (dada.etiquetas.isNotEmpty) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Wrap(
                  spacing: EspaciadoCampo.s,
                  runSpacing: EspaciadoCampo.s,
                  children: [
                    for (final e in dada.etiquetas)
                      Chip(label: Text(TextosCalificar.etiqueta(t, e))),
                  ],
                ),
              ],
              if (dada.comentario != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Text(
                  dada.comentario!,
                  key: const Key('calificar-comentario'),
                  style: EscalaPaginaCampo.cuerpo(context),
                ),
              ],
              if (dada.creadaEn != null) ...[
                const SizedBox(height: EspaciadoCampo.m),
                Text(
                  FormatoMarketplace.fechaLarga(dada.creadaEn!),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// El servidor no deja calificar: el plazo venció o el trabajo todavía no
/// terminó.
class _NoSePuede extends StatelessWidget {
  const _NoSePuede({required this.estado});

  final EstadoCalificacion estado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final vence = estado.venceEn;
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        AvisoMarketplace(
          key: const Key('calificar-no-puede'),
          mensaje: vence == null
              ? t.calificarClienteAunNo
              : t.calificarClientePlazoVencido(
                  FormatoMarketplace.fechaLarga(vence),
                ),
          icono: Icons.schedule_rounded,
        ),
      ],
    );
  }
}

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga({
    required this.titulo,
    required this.falla,
    required this.alReintentar,
  });

  final String titulo;
  final FallaMarketplace falla;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sinRed = falla is SinConexion;
    return EstadoErrorMarketplace(
      titulo: titulo,
      detalle: sinRed
          ? t.calificarClienteCargaSinRed
          : t.calificarClienteCargaError,
      sinConexion: sinRed,
      onReintentar: alReintentar,
    );
  }
}

class _Esqueleto extends StatelessWidget {
  const _Esqueleto();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: PaginaPerfilCampo.relleno,
    child: EsqueletoPantallaCampo(
      child: Column(
        children: [
          EsqueletoLineaCampo(TipografiaCampo.tituloTarjeta, ancho: 220),
          const SizedBox(height: EspaciadoCampo.xl),
          const EsqueletoCampo(ancho: 240, alto: 44, radio: RadioCampo.cuadro),
          const SizedBox(height: EspaciadoCampo.xl),
          SuperficieEsqueletoCampo(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EsqueletoLineaCampo(TipografiaCampo.cuerpoSecundario),
                const SizedBox(height: EspaciadoCampo.s),
                EsqueletoLineaCampo(
                  TipografiaCampo.cuerpoSecundario,
                  ancho: 140,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
