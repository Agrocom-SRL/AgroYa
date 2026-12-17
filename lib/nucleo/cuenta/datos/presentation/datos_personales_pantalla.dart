import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../auth/cuenta/presentation/recuperar_cuenta_pantalla.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';
import 'campos_datos_editables.dart';
import 'datos_personales_cubit.dart';
import 'solicitar_cambio_pantalla.dart';

/// Datos personales de la cuenta (cliente y operador). Lo que se muestra lo
/// decide el servidor (ADR 0051): con `puede_editar` un formulario para la
/// única edición; después, los datos de solo lectura, la última solicitud de
/// cambio (pendiente, aprobada o rechazada con su motivo) y, con
/// `puede_solicitar`, el botón para pedir un cambio. El correo y el celular
/// solo se leen: se cambian en «Recuperar tu cuenta».
class DatosPersonalesPantalla extends StatelessWidget {
  const DatosPersonalesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          DatosPersonalesCubit(context.read<DatosPersonalesRepositorio>())
            ..cargar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocConsumer<DatosPersonalesCubit, DatosPersonalesEstado>(
      listenWhen: (a, b) => a.resultado != b.resultado && b.resultado != null,
      listener: (context, estado) {
        final mensaje = switch (estado.resultado!) {
          ResultadoDatosPersonales.guardado => t.datosPersonalesGuardado,
          ResultadoDatosPersonales.edicionAgotada =>
            t.datosPersonalesEdicionAgotada,
          ResultadoDatosPersonales.datosRechazados =>
            estado.mensajeServidor ?? t.datosPersonalesErrorGuardar,
          ResultadoDatosPersonales.falloGuardar =>
            estado.sinConexion
                ? t.datosPersonalesErrorSinConexion
                : t.datosPersonalesErrorGuardar,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(mensaje)));
      },
      builder: (context, estado) {
        final datos = estado.datos;
        return PaginaPerfilCampo(
          titulo: t.datosPersonalesTitulo,
          etiquetaVolver: t.componentesVolver,
          cuerpo: switch (estado.fase) {
            FaseDatosPersonales.cargando => const Padding(
              padding: PaginaPerfilCampo.relleno,
              child: EsqueletoGrupoFilasCampo(filas: 4, conTitulo: false),
            ),
            FaseDatosPersonales.error => EstadoErrorMarketplace(
              titulo: t.datosPersonalesErrorTitulo,
              detalle: t.datosPersonalesErrorDetalle,
              sinConexion: estado.sinConexion,
              onReintentar: context.read<DatosPersonalesCubit>().cargar,
            ),
            _ when datos == null => const SizedBox.shrink(),
            _ when datos.puedeEditar => _Formulario(
              key: const Key('datos-formulario'),
              datos: datos.datos,
              guardando: estado.fase == FaseDatosPersonales.guardando,
            ),
            _ => _SoloLectura(estado: datos),
          },
        );
      },
    );
  }
}

/// Formulario de la única edición: aviso arriba, nombres, apellidos y
/// documento, el correo y el celular de solo lectura, y el botón al pie.
class _Formulario extends StatefulWidget {
  const _Formulario({required this.datos, required this.guardando, super.key});

  final DatosPersonales datos;
  final bool guardando;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _clave = GlobalKey<FormState>();
  late final _control = ControlDatosEditables(widget.datos.editables);

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_clave.currentState?.validate() ?? false)) return;
    final t = AppLocalizations.of(context);
    final cubit = context.read<DatosPersonalesCubit>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.datosPersonalesConfirmarTitulo),
        content: Text(t.datosPersonalesConfirmarAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.datosPersonalesRevisar),
          ),
          TextButton(
            key: const Key('datos-confirmar'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.datosPersonalesConfirmarSi),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    await cubit.guardar(
      DatosEditables(
        nombres: _control.nombres.text.trim(),
        apellidos: _control.apellidos.text.trim(),
        documento: _control.documento,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CuerpoConPieCampo(
      cuerpo: Form(
        key: _clave,
        child: AutofillGroup(
          child: ListView(
            padding: PaginaPerfilCampo.relleno,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              AvisoMarketplace(
                key: const Key('datos-nota-una-vez'),
                mensaje: t.datosPersonalesAvisoUnaVez,
                tono: TonoAviso.alerta,
              ),
              const SizedBox(height: PaginaPerfilCampo.separacion),
              ...camposDatosEditables(
                context: context,
                control: _control,
                habilitado: !widget.guardando,
                alCambiarTipo: (tipo) => setState(() => _control.tipo = tipo),
              ),
              _Contacto(datos: widget.datos),
            ],
          ),
        ),
      ),
      pie: BotonPrimarioCampo(
        key: const Key('datos-guardar'),
        texto: t.datosPersonalesGuardar,
        enviando: widget.guardando,
        textoEnviando: t.envioGuardando,
        onPressed: _guardar,
      ),
    );
  }
}

/// Después de la única edición: la última solicitud (si hay), los datos de
/// solo lectura y, si el servidor lo permite, «Solicitar un cambio».
class _SoloLectura extends StatelessWidget {
  const _SoloLectura({required this.estado});

  final EstadoDatosPersonales estado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final d = estado.datos;
    final solicitud = estado.solicitud;
    final lista = ListView(
      padding: PaginaPerfilCampo.relleno,
      children: EntradaCampo.escalonar([
        _AvisoSolicitud(solicitud: solicitud),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        TarjetaPaginaCampo(
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.l,
            vertical: EspaciadoCampo.s,
          ),
          child: Column(
            children: [
              _FilaDato(
                t.datosPersonalesNombres,
                d.nombres ?? t.datosPersonalesSinDato,
              ),
              _FilaDato(
                t.datosPersonalesApellidos,
                d.apellidos ?? t.datosPersonalesSinDato,
              ),
              _FilaDato(
                t.datosPersonalesDocumento,
                textoDocumento(t, d.documento),
              ),
            ],
          ),
        ),
        if (solicitud?.estado == EstadoSolicitudCambio.pendiente) ...[
          const SizedBox(height: PaginaPerfilCampo.separacion),
          _Propuesta(solicitud: solicitud!),
        ],
        _Contacto(datos: d),
      ]),
    );
    if (!estado.puedeSolicitar) return lista;
    return CuerpoConPieCampo(
      cuerpo: lista,
      pie: BotonPrimarioCampo(
        key: const Key('datos-solicitar-cambio'),
        texto: t.datosPersonalesSolicitar,
        onPressed: () async {
          final cubit = context.read<DatosPersonalesCubit>();
          final enviada = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => SolicitarCambioPantalla(
                repositorio: context.read<DatosPersonalesRepositorio>(),
                actuales: d,
              ),
            ),
          );
          if (enviada ?? false) await cubit.recargar();
        },
      ),
    );
  }
}

/// El estado de la última solicitud, o el aviso de que ya se usó la edición.
class _AvisoSolicitud extends StatelessWidget {
  const _AvisoSolicitud({required this.solicitud});

  final SolicitudCambio? solicitud;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final s = solicitud;
    final motivo = s?.motivoRechazo?.trim() ?? '';
    return switch (s?.estado) {
      EstadoSolicitudCambio.pendiente => AvisoMarketplace(
        key: const Key('datos-solicitud-pendiente'),
        mensaje: t.datosPersonalesSolicitudEnRevision,
        icono: Icons.hourglass_top_rounded,
      ),
      EstadoSolicitudCambio.rechazada => AvisoMarketplace(
        key: const Key('datos-solicitud-rechazada'),
        mensaje: motivo.isEmpty
            ? t.datosPersonalesSolicitudRechazadaSinMotivo
            : t.datosPersonalesSolicitudRechazada(motivo),
        tono: TonoAviso.error,
      ),
      EstadoSolicitudCambio.aprobada => AvisoMarketplace(
        key: const Key('datos-solicitud-aprobada'),
        mensaje: t.datosPersonalesSolicitudAprobada,
        icono: Icons.check_circle_outline_rounded,
      ),
      null => AvisoMarketplace(
        key: const Key('datos-aviso-ya-editado'),
        mensaje: t.datosPersonalesYaEditado,
      ),
    };
  }
}

/// Lo que la solicitud pendiente propone cambiar.
class _Propuesta extends StatelessWidget {
  const _Propuesta({required this.solicitud});

  final SolicitudCambio solicitud;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = solicitud.datosPropuestos;
    return Column(
      key: const Key('datos-solicitud-propuesta'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.datosPersonalesSolicitudPropuesta,
            style: EscalaPaginaCampo.tituloSeccion(context),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        TarjetaPaginaCampo(
          padding: const EdgeInsets.symmetric(
            horizontal: EspaciadoCampo.l,
            vertical: EspaciadoCampo.s,
          ),
          child: Column(
            children: [
              if (p.nombres != null)
                _FilaDato(t.datosPersonalesNombres, p.nombres!),
              if (p.apellidos != null)
                _FilaDato(t.datosPersonalesApellidos, p.apellidos!),
              if (p.documento != null)
                _FilaDato(
                  t.datosPersonalesDocumento,
                  textoDocumento(t, p.documento),
                ),
              _FilaDato(t.datosPersonalesMotivo, solicitud.motivo),
            ],
          ),
        ),
      ],
    );
  }
}

/// Correo y celular, solo de lectura, con el acceso a «Recuperar tu cuenta».
class _Contacto extends StatelessWidget {
  const _Contacto({required this.datos});

  final DatosPersonales datos;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    String valor(String? v, bool verificado) => v == null || v.isEmpty
        ? t.datosPersonalesSinDato
        : '$v · ${verificado ? t.datosPersonalesVerificado : t.datosPersonalesSinVerificar}';
    return Padding(
      padding: const EdgeInsets.only(top: PaginaPerfilCampo.separacion),
      child: Column(
        key: const Key('datos-contacto'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              t.datosPersonalesContactoTitulo,
              style: EscalaPaginaCampo.tituloSeccion(context),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            t.datosPersonalesContactoDetalle,
            style: EscalaPaginaCampo.secundario(context),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          TarjetaPaginaCampo(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.s,
            ),
            child: Column(
              children: [
                _FilaDato(
                  t.datosPersonalesCorreo,
                  valor(datos.correo, datos.correoVerificado),
                ),
                _FilaDato(
                  t.datosPersonalesCelular,
                  datos.telefono == null || datos.telefono!.isEmpty
                      ? t.datosPersonalesSinDato
                      : datos.telefono!,
                ),
              ],
            ),
          ),
          if (context.read<CuentaSeguridadRepositorio?>() != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            BotonSecundarioCampo(
              key: const Key('datos-ir-recuperar-cuenta'),
              texto: t.datosPersonalesContactoAccion,
              icono: Icons.key_rounded,
              anchoCompleto: true,
              onPressed: () => abrirRecuperarCuenta(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilaDato extends StatelessWidget {
  const _FilaDato(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                etiqueta,
                style: EscalaPaginaCampo.secundario(context),
              ),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              flex: 3,
              child: Text(
                valor,
                textAlign: TextAlign.end,
                style: EscalaPaginaCampo.tituloFila(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
