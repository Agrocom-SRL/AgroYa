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
  late final _serie = TextEditingController(text: widget.dron?.matricula);
  late final _anio = TextEditingController(text: '${widget.dron?.anio ?? ''}');
  late final _capacidad = TextEditingController(
    text: widget.dron?.capacidadLitros.toString(),
  );
  late final _pasada = TextEditingController(
    text: widget.dron?.anchoPasadaM?.toString(),
  );
  var _intentoEnviar = false;

  @override
  void dispose() {
    for (final c in [_marca, _modelo, _serie, _anio, _capacidad, _pasada]) {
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

  String? _anioValido(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    return RegExp(r'^\d{4}$').hasMatch(t)
        ? null
        : _l10n.proveedorDronPonerNumeroValido;
  }

  Decimal _aDecimal(TextEditingController c) =>
      Decimal.parse(c.text.trim().replaceAll(',', '.'));

  void _enviar(DronGestionCubit cubit, DronGestionEstado estado) {
    setState(() => _intentoEnviar = true);
    if (!(_clave.currentState?.validate() ?? false)) return;
    if ((!cubit.esEdicion || cubit.reenvia) &&
        !estado.fotosObligatoriasListas) {
      return;
    }
    cubit.enviar(
      DatosDron(
        marca: _marca.text,
        modelo: _modelo.text,
        numeroSerie: _serie.text,
        anio: int.tryParse(_anio.text.trim()),
        capacidadTanqueL: _aDecimal(_capacidad),
        anchoPasadaM: _aDecimal(_pasada),
      ),
    );
  }

  Future<void> _elegir(
    DronGestionCubit cubit,
    TipoFotoDron tipo,
    OrigenFoto origen,
  ) async {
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
      tipo,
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
              tono: PaginaPerfilCampo.tonoPrincipal(context),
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
            exigeFotos && !estado.cargando && !estado.fotosObligatoriasListas;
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
              tono: PaginaPerfilCampo.tonoPrincipal(context),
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
                  else
                    for (final tipo in TipoFotoDron.values) ...[
                      _TarjetaFoto(
                        tipo: tipo,
                        estado: estado,
                        alElegir: (origen) => _elegir(cubit, tipo, origen),
                        alQuitar: () => cubit.quitarFoto(tipo),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                    ],
                  if (faltanFotos && _intentoEnviar)
                    AvisoMarketplace(
                      key: const Key('dron-faltan-fotos'),
                      mensaje: l10n.proveedorDronFaltanFotos,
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
            l10n.proveedorAccesoNumeroSerie,
            _serie,
            clave: 'numero_serie',
            mayusculas: TextCapitalization.characters,
          ),
          campo(
            l10n.proveedorAccesoAnoOpcional,
            _anio,
            clave: 'anio',
            validator: _anioValido,
            teclado: TextInputType.number,
            formatos: [FilteringTextInputFormatter.digitsOnly],
          ),
          campo(
            l10n.proveedorAccesoCapacidadDelTanqueLitros,
            _capacidad,
            clave: 'capacidad_tanque_l',
            validator: _decimal,
            teclado: const TextInputType.numberWithOptions(decimal: true),
          ),
          campo(
            l10n.proveedorAccesoAnchoPasadaMetros,
            _pasada,
            clave: 'ancho_pasada_m',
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

/// Una foto del dron por tipo: la que ya tiene el servidor (con su estado y,
/// si la rechazaron, el motivo) o la recién elegida; cámara, galería y
/// quitar con objetivos de 56 dp.
class _TarjetaFoto extends StatelessWidget {
  const _TarjetaFoto({
    required this.tipo,
    required this.estado,
    required this.alElegir,
    required this.alQuitar,
  });

  final TipoFotoDron tipo;
  final DronGestionEstado estado;
  final void Function(OrigenFoto) alElegir;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nueva = estado.nuevas[tipo];
    final existente = estado.existente(tipo);
    final cargando = estado.fotoCargando == tipo;
    final etiqueta = tipo.etiqueta.toLowerCase();
    final aprobada =
        nueva == null && existente?.estado == EstadoFotoDron.aprobada;
    final hay = nueva != null || existente != null;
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
      (_, EstadoFotoDron.enRevision) => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
        EstadoFotoDron.enRevision.etiqueta,
      ),
      _ => (
        tipo.obligatoria ? TonoEstado.alerta : TonoEstado.info,
        Icons.add_a_photo_outlined,
        l10n.proveedorAccesoFalta,
      ),
    };
    final estilo = EscalaPaginaCampo.secundario(context);
    return TarjetaPaginaCampo(
      child: Column(
        key: Key('dron-foto-${tipo.codigo}'),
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
                  tipo == TipoFotoDron.otra
                      ? l10n.proveedorDronFotoOtra
                      : l10n.proveedorAccesoFoto(etiqueta),
                  style: EscalaPaginaCampo.tituloFila(context),
                ),
              ),
              ChipEstadoMarketplace(etiqueta: texto, tono: tono, icono: icono),
            ],
          ),
          if (hay) ...[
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
                        semanticLabel: l10n.proveedorAccesoFotoDelDron(
                          etiqueta,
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
                          etiqueta,
                          existente.estado.etiqueta.toLowerCase(),
                        ),
                      ),
              ),
            ),
          ],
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
            const SizedBox(height: EspaciadoCampo.m),
            Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                BotonSecundarioCampo(
                  key: Key('dron-foto-camara-${tipo.codigo}'),
                  icono: Icons.photo_camera_outlined,
                  onPressed: cargando || estado.enviando
                      ? null
                      : () => alElegir(OrigenFoto.camara),
                  texto: hay
                      ? l10n.proveedorAccesoTomarOtra
                      : l10n.proveedorAccesoCamara,
                ),
                BotonSecundarioCampo(
                  key: Key('dron-foto-galeria-${tipo.codigo}'),
                  icono: Icons.photo_library_outlined,
                  onPressed: cargando || estado.enviando
                      ? null
                      : () => alElegir(OrigenFoto.galeria),
                  texto: l10n.proveedorAccesoGaleria,
                ),
                if (hay)
                  TextButton(
                    key: Key('dron-foto-quitar-${tipo.codigo}'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        ObjetivoTactilCampo.guantes,
                        ObjetivoTactilCampo.guantes,
                      ),
                    ),
                    onPressed: cargando || estado.enviando ? null : alQuitar,
                    child: Text(l10n.proveedorAccesoQuitar),
                  ),
              ],
            ),
          ],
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
