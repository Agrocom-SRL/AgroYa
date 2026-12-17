import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/permisos/presentation/hoja_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/dron_gestion_cubit.dart';
import 'package:agroya/operador/dron/presentation/foto_dron_remota.dart';

/// Registra un dron (con [dron] nulo) o corrige uno `pendiente` o `rechazado`:
/// los datos que pide la API y sus fotos (cámara o galería). Página del
/// perfil ([PaginaPerfilCampo]) con la acción principal al pie. Al terminar
/// queda «En revisión» y la página lo dice; se cierra con `true`.
class DronFormularioPantalla extends StatelessWidget {
  const DronFormularioPantalla({this.dron, super.key});

  final Dron? dron;

  @override
  Widget build(BuildContext context) {
    // Los textos se toman aquí: `create` corre al primer uso del cubit, ya
    // dentro de un `build` que no puede escuchar las localizaciones.
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => DronGestionCubit(
        context.read<DronesRepositorio>(),
        context.read<PreparadorFoto>(),
        l10n,
        dron: dron,
      )..iniciar(),
      child: _Formulario(dron: dron),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.dron});

  final Dron? dron;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _clave = GlobalKey<FormState>();
  late final _marca = TextEditingController(text: widget.dron?.marca);
  late final _modelo = TextEditingController(text: widget.dron?.nombreModelo);
  late final _capacidad = TextEditingController(
    text: widget.dron?.capacidadLitros.toString(),
  );
  var _intentoEnviar = false;

  @override
  void dispose() {
    for (final c in [_marca, _modelo, _capacidad]) {
      c.dispose();
    }
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String? _obligatorio(String? v) =>
      (v ?? '').trim().isEmpty ? _l10n.proveedorAccesoDatoObligatorio : null;

  String? _decimal(String? v) {
    final d = Decimal.tryParse((v ?? '').trim().replaceAll(',', '.'));
    return d == null || d <= Decimal.zero
        ? _l10n.proveedorAccesoNumeroMayorCero
        : null;
  }

  Decimal _aDecimal(TextEditingController c) =>
      Decimal.parse(c.text.trim().replaceAll(',', '.'));

  void _enviar(DronGestionCubit cubit, DronGestionEstado estado) {
    setState(() => _intentoEnviar = true);
    if (!(_clave.currentState?.validate() ?? false)) return;
    if ((!cubit.esEdicion || cubit.reenvia) && !estado.fotosListas) {
      return;
    }
    cubit.enviar(
      DatosDron(
        marca: _marca.text,
        modelo: _modelo.text,
        capacidadTanqueL: _aDecimal(_capacidad),
      ),
    );
  }

  Future<void> _elegir(DronGestionCubit cubit, OrigenFoto origen) async {
    if (origen == OrigenFoto.camara) {
      final gestor = context.read<GestorPermisos>();
      final permiso = await pedirPermisoConExplicacion(
        context,
        gestor,
        PermisoApp.camara,
      );
      if (permiso != ResultadoPermiso.concedido || !mounted) return;
    }
    await cubit.elegirFoto(
      origen: origen,
      alDenegar: () {
        context.read<GestorPermisos>().registrarDenegadoParaSiempre(
          PermisoApp.camara,
        );
        pedirPermisoConExplicacion(
          context,
          context.read<GestorPermisos>(),
          PermisoApp.camara,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final cubit = context.read<DronGestionCubit>();
    return BlocConsumer<DronGestionCubit, DronGestionEstado>(
      // Un `422` por campo vuelve a validar para que el mensaje se vea.
      listenWhen: (a, b) => a.erroresPorCampo != b.erroresPorCampo,
      listener: (context, e) => _clave.currentState?.validate(),
      builder: (context, estado) {
        final titulo = widget.dron == null
            ? l10n.proveedorDronAgregar
            : cubit.reenvia
            ? l10n.proveedorDronCorregir
            : l10n.proveedorDronEditar;
        if (estado.terminado) {
          return PaginaPerfilCampo(
            titulo: titulo,
            conVolver: false,
            cuerpo: _Final(resultado: estado.resultado!),
            pie: BotonPrimarioCampo(
              key: const Key('dron-listo'),
              texto: l10n.proveedorDronListo,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          );
        }
        final textoBoton = widget.dron == null
            ? l10n.proveedorDronEnviarRevision
            : cubit.reenvia
            ? l10n.proveedorDronCorregirReenviar
            : l10n.proveedorDronGuardarCambios;
        final exigeFotos = widget.dron == null || cubit.reenvia;
        final faltanFotos =
            exigeFotos && !estado.cargando && !estado.fotosListas;
        return PantallaEnviandoCampo(
          enviando: estado.enviando,
          mensaje: widget.dron == null
              ? l10n.proveedorDronEnviandoRegistro
              : l10n.proveedorDronGuardando,
          progreso: cubit.progreso,
          child: PaginaPerfilCampo(
            titulo: titulo,
            pie: BotonPrimarioCampo(
              key: const Key('dron-enviar'),
              texto: textoBoton,
              anchoCompleto: true,
              onPressed: estado.enviando || estado.cargando
                  ? null
                  : () => _enviar(cubit, estado),
            ),
            // Una columna y no un `ListView`: el formulario no se descarta al
            // salir de pantalla, así validar siempre ve todos los campos.
            cuerpo: SingleChildScrollView(
              padding: PaginaPerfilCampo.relleno,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.dron?.motivoEstado != null &&
                      widget.dron!.aprobacion ==
                          EstadoAprobacion.rechazado) ...[
                    AvisoMarketplace(
                      key: const Key('dron-motivo-rechazo'),
                      mensaje: l10n.proveedorDronMotivoRechazo(
                        widget.dron!.motivoEstado!,
                      ),
                      tono: TonoAviso.error,
                    ),
                    const SizedBox(height: PaginaPerfilCampo.separacion),
                  ],
                  if (estado.mensaje != null) ...[
                    AvisoMarketplace(
                      key: const Key('dron-error'),
                      mensaje: estado.mensaje!,
                      tono: TonoAviso.error,
                    ),
                    const SizedBox(height: PaginaPerfilCampo.separacion),
                  ],
                  TituloSeccionPaginaCampo(
                    titulo: l10n.proveedorDronDatosTitulo,
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                  TarjetaPaginaCampo(child: _datos(estado)),
                  const SizedBox(height: PaginaPerfilCampo.separacion),
                  TituloSeccionPaginaCampo(
                    titulo: l10n.proveedorDronFotosTitulo,
                    detalle: l10n.proveedorDronFotosAyuda,
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                  if (estado.avisoFoto != null) ...[
                    AvisoMarketplace(
                      mensaje: estado.avisoFoto!,
                      tono: TonoAviso.error,
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                  ],
                  if (estado.cargando)
                    const EsqueletoColumnaCampo(
                      separacion: EspaciadoCampo.m,
                      hijos: [EsqueletoTarjetaDron()],
                    )
                  else ...[
                    for (final (i, f) in estado.existentes.indexed) ...[
                      _TarjetaFoto(
                        key: Key('dron-foto-existente-${f.id}'),
                        clave: 'existente-${f.id}',
                        numero: i + 1,
                        existente: f,
                        bloqueada: estado.fotoCargando || estado.enviando,
                        alQuitar: () => cubit.quitarExistente(f.id),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                    ],
                    for (final (i, e) in estado.nuevas.entries.indexed) ...[
                      _TarjetaFoto(
                        key: Key('dron-foto-nueva-${e.key}'),
                        clave: 'nueva-${e.key}',
                        numero: estado.existentes.length + i + 1,
                        nueva: e.value,
                        bloqueada: estado.fotoCargando || estado.enviando,
                        alQuitar: () => cubit.quitarNueva(e.key),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                    ],
                    _AgregarFoto(
                      hayFotos: estado.fotosListas,
                      cargando: estado.fotoCargando,
                      bloqueada: estado.enviando,
                      alElegir: (origen) => _elegir(cubit, origen),
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                  ],
                  if (faltanFotos && _intentoEnviar)
                    AvisoMarketplace(
                      key: const Key('dron-faltan-fotos'),
                      mensaje: l10n.proveedorDronFaltaUnaFoto,
                      tono: TonoAviso.alerta,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _datos(DronGestionEstado estado) {
    final l10n = _l10n;
    final errores = estado.erroresPorCampo;
    Widget campo(
      String etiqueta,
      TextEditingController c, {
      String? clave,
      FormFieldValidator<String>? validator,
      TextInputType? teclado,
      bool opcional = false,
      TextCapitalization mayusculas = TextCapitalization.words,
      String? sufijo,
      List<TextInputFormatter>? formatos,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
      child: CampoFormularioMarketplace(
        key: clave == null ? null : Key('dron-campo-$clave'),
        etiqueta: etiqueta,
        controller: c,
        validator: validator ?? _obligatorio,
        keyboardType: teclado,
        errorServidor: clave == null ? null : errores[clave],
        textCapitalization: mayusculas,
        opcional: opcional,
        sufijo: sufijo,
        inputFormatters: formatos,
        textInputAction: TextInputAction.next,
      ),
    );
    return Form(
      key: _clave,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          campo(l10n.proveedorAccesoMarca, _marca, clave: 'marca'),
          campo(l10n.proveedorAccesoModelo, _modelo, clave: 'modelo'),
          campo(
            l10n.proveedorAccesoCapacidadDelTanqueLitros,
            _capacidad,
            clave: 'capacidad_tanque_l',
            validator: _decimal,
            teclado: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
    );
  }
}

/// El estado final: el dron quedó «En revisión» (o los cambios se guardaron).
class _Final extends StatelessWidget {
  const _Final({required this.resultado});

  final ResultadoGestionDron resultado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (titulo, detalle) = switch (resultado) {
      ResultadoGestionDron.registrado => (
        l10n.proveedorDronRegistradoTitulo,
        l10n.proveedorDronRegistradoDetalle,
      ),
      ResultadoGestionDron.guardado => (
        l10n.proveedorDronGuardadoTitulo,
        l10n.proveedorDronGuardadoDetalle,
      ),
      ResultadoGestionDron.reenviado => (
        l10n.proveedorDronReenviadoTitulo,
        l10n.proveedorDronReenviadoDetalle,
      ),
    };
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        const SizedBox(height: EspaciadoCampo.xl),
        EstadoFinalPaginaCampo(
          icono: Icons.hourglass_top_rounded,
          titulo: titulo,
          detalle: detalle,
        ),
      ],
    );
  }
}

/// Una foto del dron: la que ya tiene el servidor (con su estado y, si la
/// rechazaron, el motivo) o la recién elegida, con «Quitar» de 56 dp. Una
/// aprobada no se quita. Las fotos son libres, sin tipo (ADR 0054).
class _TarjetaFoto extends StatelessWidget {
  const _TarjetaFoto({
    required this.clave,
    required this.numero,
    required this.bloqueada,
    required this.alQuitar,
    this.nueva,
    this.existente,
    super.key,
  });

  /// `nueva-<clave local>` o `existente-<id del servidor>`.
  final String clave;
  final int numero;
  final Uint8List? nueva;
  final FotoDelDron? existente;
  final bool bloqueada;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nueva = this.nueva;
    final existente = this.existente;
    final aprobada =
        nueva == null && existente?.estado == EstadoFotoDron.aprobada;
    final (tono, icono, texto) = switch ((nueva, existente?.estado)) {
      (Uint8List _, _) => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
        l10n.proveedorAccesoLista,
      ),
      (_, EstadoFotoDron.aprobada) => (
        TonoEstado.exito,
        Icons.check_circle_rounded,
        EstadoFotoDron.aprobada.etiqueta,
      ),
      (_, EstadoFotoDron.rechazada) => (
        TonoEstado.error,
        Icons.cancel_outlined,
        EstadoFotoDron.rechazada.etiqueta,
      ),
      _ => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
        EstadoFotoDron.enRevision.etiqueta,
      ),
    };
    final estilo = EscalaPaginaCampo.secundario(context);
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: EspaciadoCampo.m,
            runSpacing: EspaciadoCampo.s,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.proveedorDronFotoNumero(numero),
                  style: EscalaPaginaCampo.tituloFila(context),
                ),
              ),
              ChipEstadoMarketplace(etiqueta: texto, tono: tono, icono: icono),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
          ClipRRect(
            borderRadius: BorderRadius.circular(RadioCampo.chip),
            child: SizedBox(
              height: 120,
              child: nueva != null
                  ? Image.memory(
                      nueva,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      semanticLabel: l10n.proveedorDronFotoNumeroDelDron(
                        numero,
                      ),
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: paleta.borde,
                        child: Icon(
                          Icons.image_outlined,
                          color: paleta.textoSecundario,
                        ),
                      ),
                    )
                  : FotoDronRemota(
                      foto: existente!,
                      etiqueta: l10n.proveedorDronFotoDeServidor(
                        numero,
                        existente.estado.etiqueta.toLowerCase(),
                      ),
                    ),
            ),
          ),
          if (nueva == null &&
              existente?.estado == EstadoFotoDron.rechazada &&
              existente?.motivo != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.proveedorDronFotoRechazada(existente!.motivo!),
              style: estilo.copyWith(color: paleta.error),
            ),
          ],
          if (!aprobada) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: Key('dron-foto-quitar-$clave'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    ObjetivoTactilCampo.guantes,
                    ObjetivoTactilCampo.guantes,
                  ),
                ),
                onPressed: bloqueada ? null : alQuitar,
                child: Text(l10n.proveedorAccesoQuitar),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Agrega una foto más del dron, de la cámara o de la galería, con
/// objetivos de 56 dp.
class _AgregarFoto extends StatelessWidget {
  const _AgregarFoto({
    required this.hayFotos,
    required this.cargando,
    required this.bloqueada,
    required this.alElegir,
  });

  final bool hayFotos;
  final bool cargando;
  final bool bloqueada;
  final void Function(OrigenFoto) alElegir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inactivo = cargando || bloqueada;
    return TarjetaPaginaCampo(
      child: Column(
        key: const Key('dron-foto-agregar'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              hayFotos
                  ? l10n.proveedorDronAgregarOtraFoto
                  : l10n.proveedorDronAgregarFoto,
              style: EscalaPaginaCampo.tituloFila(context),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              BotonSecundarioCampo(
                key: const Key('dron-foto-camara'),
                icono: Icons.photo_camera_outlined,
                onPressed: inactivo ? null : () => alElegir(OrigenFoto.camara),
                texto: l10n.proveedorAccesoCamara,
              ),
              BotonSecundarioCampo(
                key: const Key('dron-foto-galeria'),
                icono: Icons.photo_library_outlined,
                onPressed: inactivo ? null : () => alElegir(OrigenFoto.galeria),
                texto: l10n.proveedorAccesoGaleria,
              ),
            ],
          ),
          if (cargando)
            const Padding(
              padding: EdgeInsets.only(top: EspaciadoCampo.s),
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
