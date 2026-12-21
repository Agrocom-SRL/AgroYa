import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/presentation/lienzo_acceso.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/permisos/permiso_app.dart';
import 'package:agroya/nucleo/permisos/presentation/asegurar_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/barra_acciones_campo.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/componentes/capa_enviando_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/componentes/indicador_pasos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/alta_dron_cubit.dart';

/// Los pasos propios del operador tras crear su cuenta en el registro común
/// (ADR 0060, fase 1c, `ContenidoRegistro.pasosTrasCrearCuenta`): su dron y
/// las fotos del dron, y el aviso de que el registro queda en revisión. Los
/// dos pasos se pueden dejar para después («Agregar después»); un
/// administrador aprueba la cuenta antes de que pueda ofertar.
///
/// Con el lenguaje de «Publicar solicitud» del cliente: cabecera con el
/// título y «N de 3», el indicador de pasos ([IndicadorPasosCampo]) con
/// «Tus datos» ya hecho y una sola acción principal anclada al pie.
class AltaDronPasos extends StatefulWidget {
  const AltaDronPasos({required this.alTerminar, super.key});

  /// Lleva a la app: la sesión ya está abierta.
  final VoidCallback alTerminar;

  @override
  State<AltaDronPasos> createState() => _AltaDronPasosState();
}

class _AltaDronPasosState extends State<AltaDronPasos> {
  late final AltaDronCubit _cubit = AltaDronCubit(
    l10n: AppLocalizations.of(context),
    drones: context.read<RegistroDronesRepositorio>(),
    selector: context.read<SelectorImagen>(),
  );
  final _clave = GlobalKey<FormState>();
  final _lista = ScrollController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _capacidad = TextEditingController();
  PasoAltaDron _pasoMostrado = PasoAltaDron.dron;

  AppLocalizations get l10n => AppLocalizations.of(context);

  @override
  void dispose() {
    _cubit.close();
    _lista.dispose();
    for (final c in [_marca, _modelo, _capacidad]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _etiquetasPasos => [
    l10n.proveedorRegistroPasoDatos,
    l10n.proveedorRegistroPasoDron,
    l10n.proveedorRegistroPasoFotos,
  ];

  String? _obligatorio(String? v) =>
      (v ?? '').trim().isEmpty ? l10n.proveedorAccesoDatoObligatorio : null;

  String? _decimal(String? v) {
    final d = Decimal.tryParse((v ?? '').trim().replaceAll(',', '.'));
    return d == null || d <= Decimal.zero
        ? l10n.proveedorAccesoNumeroMayorCero
        : null;
  }

  void _siguiente(AltaDronEstado estado) {
    if (estado.paso == PasoAltaDron.dron) {
      if (!(_clave.currentState?.validate() ?? false)) return;
      _cubit.guardarDron(
        DatosDron(
          marca: _marca.text,
          modelo: _modelo.text,
          capacidadTanqueL: Decimal.parse(
            _capacidad.text.trim().replaceAll(',', '.'),
          ),
        ),
      );
    } else {
      _cubit.guardarFotos();
    }
  }

  Widget _campo(
    String etiqueta,
    TextEditingController c, {
    required IconData icono,
    FormFieldValidator<String>? validator,
    TextInputType? teclado,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
    child: CampoFormularioMarketplace(
      etiqueta: etiqueta,
      icono: icono,
      controller: c,
      validator: validator ?? _obligatorio,
      keyboardType: teclado,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
    ),
  );

  Widget _pasoDron() => Form(
    key: _clave,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ChipEstadoMarketplace(
              etiqueta: l10n.proveedorAccesoRevisionTerminarRegistro,
              tono: TonoEstado.info,
              icono: Icons.hourglass_top_rounded,
            ),
          ),
        ),
        _campo(
          l10n.proveedorAccesoMarca,
          _marca,
          icono: Icons.precision_manufacturing_outlined,
        ),
        _campo(
          l10n.proveedorAccesoModelo,
          _modelo,
          icono: Icons.category_outlined,
        ),
        _campo(
          l10n.proveedorAccesoCapacidadDelTanqueLitros,
          _capacidad,
          icono: Icons.water_drop_outlined,
          validator: _decimal,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocBuilder<AltaDronCubit, AltaDronEstado>(
        builder: (context, estado) {
          if (estado.terminado) {
            return Scaffold(body: _Listo(alTerminar: widget.alTerminar));
          }
          return _pasos(context, estado);
        },
      ),
    );
  }

  Widget _pasos(BuildContext context, AltaDronEstado estado) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    const margen = EspaciadoCampo.xl;
    final enFotos = estado.paso == PasoAltaDron.fotos;
    // «Tus datos» es el paso 0, ya hecho.
    final paso = enFotos ? 2 : 1;
    final titulo = enFotos
        ? l10n.proveedorAccesoFotosDelDron
        : l10n.proveedorAccesoEquipo;
    final apoyo = enFotos
        ? l10n.proveedorAccesoFotosDronApoyo
        : l10n.proveedorAccesoDronVehiculoRevisamosAntes;
    if (_pasoMostrado != estado.paso) {
      // Cada paso empieza arriba: la lista no arrastra el desplazamiento
      // del paso anterior.
      _pasoMostrado = estado.paso;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_lista.hasClients) _lista.jumpTo(0);
      });
    }
    final faltanFotos = enFotos && !estado.fotosListas;
    return PantallaEnviandoCampo(
      key: const Key('registro-operador-enviando'),
      enviando: estado.enviando,
      mensaje: l10n.envioCreandoCuenta,
      child: LienzoAcceso(
        rol: RolApp.operador,
        desplazable: false,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: EspaciadoCampo.m),
              _EncabezadoAltaDron(paso: paso, etiquetas: _etiquetasPasos),
              Expanded(
                child: ListView(
                  key: const Key('registro-operador-lista'),
                  controller: _lista,
                  padding: const EdgeInsets.fromLTRB(
                    margen,
                    EspaciadoCampo.xl,
                    margen,
                    EspaciadoCampo.xl,
                  ),
                  children: [
                    Semantics(
                      liveRegion: true,
                      header: true,
                      label: l10n.proveedorAccesoPaso(
                        paso + 1,
                        _etiquetasPasos.length,
                        titulo,
                      ),
                      excludeSemantics: true,
                      child: Text(titulo, style: texto.headlineMedium),
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    Text(
                      apoyo,
                      style: texto.bodyLarge?.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.xl),
                    AnimatedSwitcher(
                      duration: MovimientoCampo.duracion(
                        context,
                        MovimientoCampo.media,
                      ),
                      switchInCurve: MovimientoCampo.entrada,
                      switchOutCurve: MovimientoCampo.salida,
                      child: estado.mensaje == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              key: ValueKey(estado.mensaje),
                              padding: const EdgeInsets.only(
                                bottom: EspaciadoCampo.l,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: AvisoMarketplace(
                                  mensaje: estado.mensaje!,
                                  tono: TonoAviso.error,
                                ),
                              ),
                            ),
                    ),
                    if (enFotos) _PasoFotos(estado: estado) else _pasoDron(),
                  ],
                ),
              ),
              BarraAccionesCampo(
                margenHorizontal: margen,
                secundaria: BotonSecundarioCampo(
                  key: const Key('registro-operador-despues'),
                  texto: l10n.registroOperadorAgregarDespues,
                  onPressed: estado.enviando ? null : _cubit.omitir,
                ),
                nota: faltanFotos
                    ? Text(
                        l10n.proveedorAccesoFaltaUnaFoto,
                        style: texto.bodyMedium?.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      )
                    : null,
                principal: BotonPrincipalMarketplace(
                  key: const Key('registro-operador-continuar'),
                  texto: enFotos
                      ? l10n.registroOperadorGuardarFotos
                      : l10n.registroOperadorGuardarDron,
                  alto: ObjetivoTactilCampo.guantes,
                  enviando: estado.enviando,
                  textoEnviando: l10n.envioCreandoCuenta,
                  onPressed: faltanFotos ? null : () => _siguiente(estado),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cabecera de los pasos, la misma fila de «Publicar solicitud» del cliente:
/// el título «Registro de operador» con «N de 3» en mono; debajo, el
/// indicador de pasos, con «Tus datos» ya hecho. La cuenta ya existe, así
/// que no hay ✕ que cierre el registro. Con el texto muy grande el título
/// baja a su propia línea y el indicador queda en barras.
class _EncabezadoAltaDron extends StatelessWidget {
  const _EncabezadoAltaDron({required this.paso, required this.etiquetas});

  final int paso;
  final List<String> etiquetas;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    const margen = EspaciadoCampo.xl;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final sinCerrar = SizedBox(width: margen - EspaciadoCampo.xs);
    final titulo = Semantics(
      header: true,
      child: Text(
        l10n.proveedorAccesoRegistroOperador,
        style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
      ),
    );
    final cuenta = l10n.proveedorRegistroPasoDe(paso + 1, etiquetas.length);
    final pasoDe = ExcludeSemantics(
      child: Text(
        ampliado ? '$cuenta · ${etiquetas[paso]}' : cuenta,
        style: TipografiaCampo.metadato.copyWith(color: paleta.textoSecundario),
      ),
    );
    final margenTexto = EdgeInsets.symmetric(horizontal: margen);
    return Padding(
      padding: const EdgeInsets.only(top: EspaciadoCampo.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.xs),
            child: Row(
              children: [
                SizedBox(width: margen - EspaciadoCampo.xs),
                if (ampliado)
                  Expanded(child: pasoDe)
                else ...[
                  Expanded(child: titulo),
                  const SizedBox(width: EspaciadoCampo.s),
                  pasoDe,
                ],
                sinCerrar,
              ],
            ),
          ),
          if (ampliado) Padding(padding: margenTexto, child: titulo),
          const SizedBox(height: EspaciadoCampo.xs),
          Padding(
            padding: margenTexto,
            child: IndicadorPasosCampo(
              pasos: etiquetas,
              actual: paso,
              soloBarras: ampliado,
            ),
          ),
        ],
      ),
    );
  }
}

class _PasoFotos extends StatelessWidget {
  const _PasoFotos({required this.estado});

  final AltaDronEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final cubit = context.read<AltaDronCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.proveedorAccesoAdministradorLasRevisaAntes,
          style: texto.bodyLarge,
        ),
        const SizedBox(height: EspaciadoCampo.l),
        if (estado.fotoError != null) ...[
          AvisoMarketplace(mensaje: estado.fotoError!, tono: TonoAviso.error),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        for (final (i, e) in estado.fotos.entries.indexed) ...[
          _FotoElegida(
            key: Key('registro-foto-${e.key}'),
            numero: i + 1,
            bytes: e.value,
            alQuitar: () => cubit.quitarFoto(e.key),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        _AgregarFoto(
          hayFotos: estado.fotos.isNotEmpty,
          cargando: estado.fotoCargando,
          alCamara: () async {
            if (await asegurarPermiso(context, PermisoApp.camara)) {
              cubit.elegirFoto(deGaleria: false);
            }
          },
          alGaleria: () => cubit.elegirFoto(deGaleria: true),
        ),
      ],
    );
  }
}

/// Una foto elegida, lista para enviar, con «Quitar».
class _FotoElegida extends StatelessWidget {
  const _FotoElegida({
    required this.numero,
    required this.bytes,
    required this.alQuitar,
    super.key,
  });

  final int numero;
  final Uint8List bytes;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    return SuperficieMarketplace(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.proveedorDronFotoNumero(numero),
                  style: texto.titleMedium,
                ),
              ),
              ChipEstadoMarketplace(
                etiqueta: l10n.proveedorAccesoLista,
                tono: TonoEstado.exito,
                icono: Icons.check_circle_rounded,
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.s),
          ClipRRect(
            borderRadius: BorderRadius.circular(RadioCampo.chip),
            child: Image.memory(
              bytes,
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
              semanticLabel: l10n.proveedorDronFotoNumeroDelDron(numero),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(
                ObjetivoTactilCampo.guantes,
                ObjetivoTactilCampo.guantes,
              ),
            ),
            onPressed: alQuitar,
            child: Text(l10n.proveedorAccesoQuitar),
          ),
        ],
      ),
    );
  }
}

/// Agrega una foto más del dron, de la cámara o de la galería.
class _AgregarFoto extends StatelessWidget {
  const _AgregarFoto({
    required this.hayFotos,
    required this.cargando,
    required this.alCamara,
    required this.alGaleria,
  });

  final bool hayFotos;
  final bool cargando;
  final VoidCallback alCamara;
  final VoidCallback alGaleria;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    return SuperficieMarketplace(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hayFotos
                      ? l10n.proveedorDronAgregarOtraFoto
                      : l10n.proveedorDronAgregarFoto,
                  style: texto.titleMedium,
                ),
              ),
              if (!hayFotos)
                ChipEstadoMarketplace(
                  etiqueta: l10n.proveedorAccesoFalta,
                  tono: TonoEstado.alerta,
                  icono: Icons.add_a_photo_outlined,
                ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              BotonSecundarioCampo(
                key: const Key('registro-foto-camara'),
                icono: Icons.photo_camera_outlined,
                onPressed: cargando ? null : alCamara,
                texto: l10n.proveedorAccesoCamara,
              ),
              BotonSecundarioCampo(
                key: const Key('registro-foto-galeria'),
                icono: Icons.photo_library_outlined,
                onPressed: cargando ? null : alGaleria,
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

class _Listo extends StatelessWidget {
  const _Listo({required this.alTerminar});

  final VoidCallback alTerminar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(margen),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Estado final con el círculo green-100 de 96 de las
                    // páginas del perfil: ícono, título y detalle centrados.
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: paleta.acentoContenedor,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension:
                              ObjetivoTactilCampo.campo + EspaciadoCampo.xl,
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            size: ObjetivoTactilCampo.minimo,
                            color: paleta.sobreAcentoContenedor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.xl),
                    Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        l10n.proveedorAccesoRegistroEstaRevision,
                        style: texto.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                    Text(
                      l10n.proveedorAccesoAdministradorRevisaDron,
                      style: texto.bodyLarge?.copyWith(
                        color: paleta.textoSecundario,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        BarraAccionesCampo(
          principal: BotonPrincipalMarketplace(
            key: const Key('registro-operador-entrar-app'),
            texto: l10n.proveedorAccesoEntrarApp,
            alto: ObjetivoTactilCampo.guantes,
            onPressed: alTerminar,
          ),
        ),
      ],
    );
  }
}
