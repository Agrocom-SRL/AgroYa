import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';
import 'package:agroya/operador/dron/presentation/dron_gestion_cubit.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_pantalla.dart';

/// Registra un dron (con [dron] nulo) o corrige uno `pendiente` o `rechazado`:
/// los datos que pide la API. Página del perfil ([PaginaPerfilCampo]) con la
/// acción principal al pie; se cierra con `true`.
///
/// El dron se crea sin esperar fotos (ADR 0063): al registrarlo sigue la
/// página de sus fotos ([FotosDronPantalla]). Al corregirlo se ven sus vistas
/// previas, y cada una abre su propia página.
class DronFormularioPantalla extends StatelessWidget {
  const DronFormularioPantalla({this.dron, super.key});

  final Dron? dron;

  @override
  Widget build(BuildContext context) {
    // Los textos se toman aquí: `create` corre al primer uso del cubit, ya
    // dentro de un `build` que no puede escuchar las localizaciones.
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          DronGestionCubit(context.read<DronesRepositorio>(), l10n, dron: dron),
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

  void _enviar(DronGestionCubit cubit) {
    if (!(_clave.currentState?.validate() ?? false)) return;
    cubit.enviar(
      DatosDron(
        marca: _marca.text,
        modelo: _modelo.text,
        capacidadTanqueL: _aDecimal(_capacidad),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final cubit = context.read<DronGestionCubit>();
    final dron = widget.dron;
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
        final registrado = estado.registrado;
        if (registrado != null) {
          return FotosDronPantalla(dron: registrado, recienRegistrado: true);
        }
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
            ? l10n.proveedorDronRegistrar
            : cubit.reenvia
            ? l10n.proveedorDronCorregirReenviar
            : l10n.proveedorDronGuardarCambios;
        return PantallaEnviandoCampo(
          enviando: estado.enviando,
          mensaje: widget.dron == null
              ? l10n.proveedorDronEnviandoRegistro
              : l10n.proveedorDronGuardando,
          child: PaginaPerfilCampo(
            titulo: titulo,
            pie: BotonPrimarioCampo(
              key: const Key('dron-enviar'),
              texto: textoBoton,
              anchoCompleto: true,
              onPressed: estado.enviando ? null : () => _enviar(cubit),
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
                    detalle: dron == null
                        ? l10n.proveedorDronFotosTrasRegistrar
                        : l10n.proveedorDronFotosAyuda,
                  ),
                  if (dron != null) ...[
                    const SizedBox(height: EspaciadoCampo.m),
                    ProveedorFotosDron(
                      dronId: dron.id,
                      child: const SeccionFotosDron(),
                    ),
                  ],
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
      IconData? icono,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
      child: CampoFormularioMarketplace(
        key: clave == null ? null : Key('dron-campo-$clave'),
        etiqueta: etiqueta,
        icono: icono,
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
          campo(
            l10n.proveedorAccesoMarca,
            _marca,
            clave: 'marca',
            icono: Icons.precision_manufacturing_outlined,
          ),
          campo(
            l10n.proveedorAccesoModelo,
            _modelo,
            clave: 'modelo',
            icono: Icons.category_outlined,
          ),
          campo(
            l10n.proveedorAccesoCapacidadDelTanqueLitros,
            _capacidad,
            clave: 'capacidad_tanque_l',
            icono: Icons.water_drop_outlined,
            validator: _decimal,
            teclado: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
    );
  }
}

/// El estado final de una corrección.
class _Final extends StatelessWidget {
  const _Final({required this.resultado});

  final ResultadoGestionDron resultado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (titulo, detalle) = switch (resultado) {
      ResultadoGestionDron.registrado || ResultadoGestionDron.guardado => (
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
