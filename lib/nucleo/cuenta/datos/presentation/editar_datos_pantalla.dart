import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/cuenta/presentation/campo_otro_contacto.dart';
import '../../../auth/cuenta/presentation/paso_celular_vista.dart'
    show
        DestinoAcceso,
        FormatoCelularBolivia,
        celularParaCampo,
        normalizarCelularRegistro;
import '../../../flavor.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../marketplace/ui/marketplace_ui.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tema_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';
import 'editar_datos_cubit.dart';

/// Los dos bloques de «Editar perfil» (ADR 0056): cada uno en su pantalla,
/// como el paso «¿Cómo te llamas?» del registro. El correo no se edita aquí.
enum BloqueDatos { nombre, documento }

/// Largo máximo de nombres y apellidos, igual que en el registro.
const _largoNombre = 80;

/// Abre un bloque. Con [continuar], al guardar el nombre sigue a la cédula y
/// el celular (el recorrido de «Editar perfil»). Devuelve cuando la persona
/// termina, para que «Mis datos» vuelva a leer.
Future<void> abrirEditarDatos(
  BuildContext context, {
  BloqueDatos bloque = BloqueDatos.nombre,
  bool continuar = false,
}) async {
  final repositorio = context.read<DatosPersonalesRepositorio?>();
  if (repositorio == null || !repositorio.disponible) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RepositoryProvider<DatosPersonalesRepositorio>.value(
        value: repositorio,
        child: EditarDatosPantalla(bloque: bloque, continuar: continuar),
      ),
    ),
  );
}

class EditarDatosPantalla extends StatelessWidget {
  const EditarDatosPantalla({
    required this.bloque,
    this.continuar = false,
    this.nombrePendiente = const DatosEditables(),
    super.key,
  });

  final BloqueDatos bloque;
  final bool continuar;

  /// Nombres y apellidos del bloque anterior que viajan con la cédula
  /// (cuenta sin persona, `datos_incompletos`).
  final DatosEditables nombrePendiente;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        EditarDatosCubit(context.read<DatosPersonalesRepositorio>())..cargar(),
    child: _Vista(
      bloque: bloque,
      continuar: continuar,
      nombrePendiente: nombrePendiente,
    ),
  );
}

class _Vista extends StatelessWidget {
  const _Vista({
    required this.bloque,
    required this.continuar,
    required this.nombrePendiente,
  });

  final BloqueDatos bloque;
  final bool continuar;
  final DatosEditables nombrePendiente;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocBuilder<EditarDatosCubit, EditarDatosEstado>(
      buildWhen: (a, b) => a.fase != b.fase || a.datos != b.datos,
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: t.misDatosEditarPerfil,
        etiquetaVolver: t.misDatosVolver,
        cuerpo: switch (estado.fase) {
          FaseEditarDatos.cargando => const Padding(
            padding: PaginaPerfilCampo.relleno,
            child: EsqueletoGrupoFilasCampo(filas: 3),
          ),
          FaseEditarDatos.error => EstadoErrorMarketplace(
            titulo: t.misDatosErrorTitulo,
            detalle: estado.sinConexion
                ? t.misDatosErrorSinConexion
                : t.misDatosErrorDetalle,
            sinConexion: estado.sinConexion,
            onReintentar: context.read<EditarDatosCubit>().cargar,
          ),
          FaseEditarDatos.solicitudEnviada => const _SolicitudEnviada(),
          FaseEditarDatos.lista || FaseEditarDatos.guardando => _Formulario(
            key: ValueKey(bloque),
            bloque: bloque,
            continuar: continuar,
            nombrePendiente: nombrePendiente,
            estado: estado.datos!,
          ),
        },
      ),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({
    required this.bloque,
    required this.continuar,
    required this.nombrePendiente,
    required this.estado,
    super.key,
  });

  final BloqueDatos bloque;
  final bool continuar;
  final DatosEditables nombrePendiente;
  final EstadoDatosPersonales estado;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  late final DatosPersonales _d = widget.estado.datos;
  late final _nombres = TextEditingController(text: _d.nombres);
  late final _apellidos = TextEditingController(text: _d.apellidos);
  late final _cedula = TextEditingController(text: _d.documento?.numero);
  late final _celular = TextEditingController(
    text: _d.telefono == null ? '' : celularParaCampo(_d.telefono!),
  );
  final _motivo = TextEditingController();
  bool _intentado = false;

  bool get _nombre => widget.bloque == BloqueDatos.nombre;

  @override
  void dispose() {
    _nombres.dispose();
    _apellidos.dispose();
    _cedula.dispose();
    _celular.dispose();
    _motivo.dispose();
    super.dispose();
  }

  String? _limpio(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  /// Lo que cambió en nombre o documento (lo que cubre la solicitud).
  DatosEditables _identidad() {
    if (_nombre) {
      final n = _limpio(_nombres);
      final a = _limpio(_apellidos);
      return DatosEditables(
        nombres: n == _d.nombres ? null : n,
        apellidos: a == _d.apellidos ? null : a,
      );
    }
    final numero = _limpio(_cedula);
    final documento = numero == null
        ? null
        : DocumentoIdentidad(
            tipo: _d.documento?.tipo ?? TipoDocumentoIdentidad.ci,
            numero: numero,
          );
    return DatosEditables(
      documento: documento == _d.documento ? null : documento,
    );
  }

  String? _telefonoCambiado() {
    if (_nombre) return null;
    final tel = normalizarCelularRegistro(_celular.text);
    return tel == _d.telefono ? null : tel;
  }

  /// Aprobada la cuenta, nombre y documento van por solicitud con motivo.
  bool get _porSolicitud => !widget.estado.puedeEditar && !_identidad().vacio;

  String? _errorLocal(AppLocalizations t, String campo) {
    switch (campo) {
      case 'nombres':
        return _nombres.text.trim().isEmpty
            ? t.registroCelularNombreVacio
            : null;
      case 'apellidos':
        return _apellidos.text.trim().isEmpty
            ? t.registroCelularApellidoVacio
            : null;
      case 'documento_identidad':
        return errorCedulaRegistro(t, _cedula.text);
      case 'telefono':
        return errorOtroContacto(t, DestinoAcceso.celular, _celular.text);
      case 'motivo':
        return _porSolicitud && _motivo.text.trim().length < 10
            ? t.editarDatosMotivoCorto
            : null;
    }
    return null;
  }

  List<String> get _campos => [
    if (_nombre) ...['nombres', 'apellidos'],
    if (!_nombre) ...['documento_identidad', 'telefono'],
    'motivo',
  ];

  Future<void> _guardar() async {
    final t = AppLocalizations.of(context);
    setState(() => _intentado = true);
    if (_campos.any((c) => _errorLocal(t, c) != null)) return;
    final navegador = Navigator.of(context);
    final cubit = context.read<EditarDatosCubit>();
    final identidad = _identidad();
    final incompletos = widget.estado.datosIncompletos;

    // Sin persona: el nombre viaja junto con la cédula en el bloque siguiente.
    if (_nombre && (widget.continuar || incompletos)) {
      if (incompletos) {
        await navegador.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => RepositoryProvider.value(
              value: context.read<DatosPersonalesRepositorio>(),
              child: EditarDatosPantalla(
                bloque: BloqueDatos.documento,
                nombrePendiente: DatosEditables(
                  nombres: _limpio(_nombres),
                  apellidos: _limpio(_apellidos),
                ),
              ),
            ),
          ),
        );
        return;
      }
    }

    final telefono = _telefonoCambiado();
    final DatosEditables directo;
    final DatosEditables solicitud;
    if (incompletos) {
      final numero = _limpio(_cedula)!;
      directo = DatosEditables(
        nombres: widget.nombrePendiente.nombres ?? _d.nombres,
        apellidos: widget.nombrePendiente.apellidos ?? _d.apellidos,
        documento: DocumentoIdentidad(
          tipo: _d.documento?.tipo ?? TipoDocumentoIdentidad.ci,
          numero: numero,
        ),
        telefono: telefono,
      );
      solicitud = const DatosEditables();
    } else if (widget.estado.puedeEditar) {
      directo = DatosEditables(
        nombres: identidad.nombres,
        apellidos: identidad.apellidos,
        documento: identidad.documento,
        telefono: telefono,
      );
      solicitud = const DatosEditables();
    } else {
      directo = DatosEditables(telefono: telefono);
      solicitud = identidad;
    }
    final ok = await cubit.guardar(
      directo: directo,
      solicitud: solicitud,
      motivo: _motivo.text.trim(),
    );
    if (!ok || !mounted || !solicitud.vacio) return;
    if (_nombre && widget.continuar) {
      await navegador.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RepositoryProvider.value(
            value: context.read<DatosPersonalesRepositorio>(),
            child: const EditarDatosPantalla(bloque: BloqueDatos.documento),
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(t.editarDatosGuardado)));
    navegador.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final operador = context.temaCampo.flavor == Flavor.operador;
    return BlocBuilder<EditarDatosCubit, EditarDatosEstado>(
      builder: (context, estado) {
        final enviando = estado.fase == FaseEditarDatos.guardando;
        final pendiente = widget.estado.solicitudPendiente;
        // Con un cambio pendiente no se pide otro: nombre y cédula quedan
        // fijos hasta que la oficina responda. El celular se cambia igual.
        final identidadFija = pendiente && !widget.estado.puedeEditar;
        String? error(String campo) =>
            estado.errores[campo] ??
            (_intentado ? _errorLocal(t, campo) : null);
        final siguiente =
            _nombre && (widget.continuar || widget.estado.datosIncompletos);
        final rechazo = widget.estado.solicitud;
        return ListView(
          key: Key('editar-datos-${widget.bloque.name}'),
          padding: PaginaPerfilCampo.relleno,
          children: [
            Semantics(
              header: true,
              child: Text(
                _nombre ? t.editarDatosNombreTitulo : t.editarDatosCedulaTitulo,
                style: texto.headlineSmall,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              _nombre ? t.editarDatosNombreApoyo : t.editarDatosCedulaApoyo,
              style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            if (widget.estado.datosIncompletos) ...[
              AvisoMarketplace(
                key: const Key('editar-datos-incompletos'),
                mensaje: t.editarDatosCompletar,
                tono: TonoAviso.info,
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (identidadFija) ...[
              AvisoMarketplace(
                key: const Key('editar-datos-pendiente'),
                mensaje: t.editarDatosSolicitudAbierta,
                tono: TonoAviso.info,
                icono: Icons.hourglass_top_rounded,
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ] else if (rechazo?.estado == EstadoSolicitudCambio.rechazada &&
                rechazo?.motivoRechazo != null) ...[
              AvisoMarketplace(
                key: const Key('editar-datos-rechazada'),
                mensaje: t.editarDatosRechazada(rechazo!.motivoRechazo!),
                tono: TonoAviso.alerta,
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (estado.mensaje != null) ...[
              AvisoMarketplace(
                key: const Key('editar-datos-error'),
                mensaje: estado.mensaje!.isEmpty
                    ? (estado.sinConexion
                          ? t.misDatosErrorSinConexion
                          : t.editarDatosErrorGuardar)
                    : estado.mensaje!,
                tono: TonoAviso.error,
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (_nombre) ...[
              CampoFormularioMarketplace(
                key: const Key('editar-datos-nombres'),
                etiqueta: t.registroCelularNombreEtiqueta,
                icono: Icons.person_outline_rounded,
                controller: _nombres,
                enabled: !enviando && !identidadFija,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                keyboardType: TextInputType.name,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(_largoNombre),
                ],
                onChanged: (_) => setState(() {}),
                errorServidor: error('nombres'),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              CampoFormularioMarketplace(
                key: const Key('editar-datos-apellidos'),
                etiqueta: t.registroCelularApellidoEtiqueta,
                icono: Icons.person_outline_rounded,
                controller: _apellidos,
                enabled: !enviando && !identidadFija,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.familyName],
                keyboardType: TextInputType.name,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(_largoNombre),
                ],
                onChanged: (_) => setState(() {}),
                errorServidor: error('apellidos'),
              ),
            ] else ...[
              CampoCedulaRegistro(
                key: const Key('editar-datos-cedula'),
                controller: _cedula,
                enabled: !enviando && !identidadFija,
                onChanged: (_) => setState(() {}),
                error: error('documento_identidad'),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              CampoFormularioMarketplace(
                key: const Key('editar-datos-celular'),
                etiqueta: t.registroCelularEtiqueta,
                prefijo: t.registroCelularPrefijo,
                prefijoChip: true,
                controller: _celular,
                enabled: !enviando,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: const [FormatoCelularBolivia()],
                onChanged: (_) => setState(() {}),
                errorServidor: error('telefono'),
              ),
            ],
            if (_porSolicitud && !identidadFija) ...[
              const SizedBox(height: EspaciadoCampo.m),
              CampoFormularioMarketplace(
                key: const Key('editar-datos-motivo'),
                etiqueta: t.editarDatosMotivoEtiqueta,
                ayuda: t.editarDatosMotivoAyuda,
                icono: Icons.edit_note_rounded,
                controller: _motivo,
                enabled: !enviando,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                errorServidor: error('motivo'),
              ),
            ],
            const SizedBox(height: EspaciadoCampo.xl),
            BotonPrincipalMarketplace(
              key: const Key('editar-datos-guardar'),
              texto: siguiente
                  ? t.cuentaContinuar
                  : (_porSolicitud
                        ? t.editarDatosEnviarSolicitud
                        : t.editarDatosGuardar),
              enviando: enviando,
              alto: operador
                  ? ObjetivoTactilCampo.guantes
                  : BotonPrincipalMarketplace.altoMinimo,
              onPressed: enviando ? null : _guardar,
            ),
          ],
        );
      },
    );
  }
}

/// El cambio de nombre o cédula quedó pendiente de la oficina.
class _SolicitudEnviada extends StatelessWidget {
  const _SolicitudEnviada();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final operador = context.temaCampo.flavor == Flavor.operador;
    return ListView(
      key: const Key('editar-datos-solicitud-enviada'),
      padding: PaginaPerfilCampo.relleno,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.editarDatosPendienteTitulo,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Text(
          t.editarDatosPendienteDetalle,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: context.paleta.textoSecundario,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.xl),
        BotonPrincipalMarketplace(
          key: const Key('editar-datos-listo'),
          texto: t.editarDatosListo,
          alto: operador
              ? ObjetivoTactilCampo.guantes
              : BotonPrincipalMarketplace.altoMinimo,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
