import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';
import 'editar_solicitud_cubit.dart';

/// El mensaje en español de un fallo al editar. [mensajeServidor] es el que
/// escribió el servidor, si lo hay (solo se usa en `422`).
String textoDeFalloEdicion(
  AppLocalizations l10n,
  FalloEdicion fallo,
  String? mensajeServidor,
) => switch (fallo) {
  FalloEdicion.sinConexion => l10n.solicitudesSinConexionGuardoCambio,
  FalloEdicion.noPermitida => l10n.editarErrorNoPermitida,
  FalloEdicion.noEncontrada => l10n.editarErrorNoEncontrada,
  FalloEdicion.cuentaNoAprobada => l10n.editarErrorCuentaNoAprobada,
  FalloEdicion.regla =>
    mensajeServidor == null || mensajeServidor.isEmpty
        ? l10n.solicitudesPudimosCompletarOperacion
        : l10n.editarErrorRegla(mensajeServidor),
  FalloEdicion.rechazada =>
    mensajeServidor ?? l10n.solicitudesPudimosCompletarOperacion,
};

/// Abre la edición de [solicitud] y devuelve la solicitud guardada, o `null`
/// si el cliente salió sin guardar.
Future<Solicitud?> abrirEditarSolicitud(
  BuildContext context,
  Solicitud solicitud,
) => Navigator.of(context).push<Solicitud>(
  MaterialPageRoute(
    builder: (_) => EditarSolicitudPantalla(solicitud: solicitud),
  ),
);

/// Edita una solicitud con los datos precargados. Solo se habilitan los
/// campos que el servidor deja editar (`acciones.campos_editables`); la app
/// no replica la regla de estado ni la de qué cambio es «de fondo» (ADR 0038
/// de la app, ADR 0065 de la API).
class EditarSolicitudPantalla extends StatelessWidget {
  const EditarSolicitudPantalla({required this.solicitud, super.key});

  final Solicitud solicitud;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        EditarSolicitudCubit(context.read<SolicitudesRepositorio>(), solicitud),
    child: _Formulario(solicitud: solicitud),
  );
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.solicitud});

  final Solicitud solicitud;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  late final TextEditingController _hectareas;
  late final TextEditingController _cultivo;
  late final TextEditingController _producto;
  late final TextEditingController _observaciones;
  late final TextEditingController _precio;
  late final TextEditingController _justificacion;
  late DateTime _desde;
  late DateTime _hasta;
  String? _errorHectareas;
  String? _errorPrecio;

  Solicitud get _s => widget.solicitud;

  @override
  void initState() {
    super.initState();
    _hectareas = TextEditingController(text: '${_s.hectareas}');
    _cultivo = TextEditingController(text: _s.cultivo);
    _producto = TextEditingController(text: _s.producto);
    _observaciones = TextEditingController(text: _s.observaciones ?? '');
    _precio = TextEditingController(text: '${_s.precioHaPropuesto}');
    _justificacion = TextEditingController();
    _desde = _s.ventanaDesde;
    _hasta = _s.ventanaHasta;
  }

  @override
  void dispose() {
    for (final c in [
      _hectareas,
      _cultivo,
      _producto,
      _observaciones,
      _precio,
      _justificacion,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _edita(String campo) => _s.acciones.edita(campo);

  /// Lo que cambió entre lo escrito y lo que ya tenía la solicitud, solo de
  /// los campos habilitados. `null` si algo escrito no es válido.
  CambiosSolicitud? _cambios() {
    final l10n = AppLocalizations.of(context);
    Decimal? hectareas;
    Decimal? precio;
    setState(() {
      _errorHectareas = null;
      _errorPrecio = null;
    });
    if (_edita('hectareas_solicitadas')) {
      final d = Decimal.tryParse(_hectareas.text.trim().replaceAll(',', '.'));
      if (d == null || d <= Decimal.zero) {
        setState(() => _errorHectareas = l10n.editarHectareasInvalidas);
        return null;
      }
      if (d != _s.hectareas) hectareas = d;
    }
    if (_edita('precio_ha_propuesto')) {
      final d = Decimal.tryParse(_precio.text.trim().replaceAll(',', '.'));
      if (d == null || d <= Decimal.zero) {
        setState(() => _errorPrecio = l10n.editarPrecioInvalido);
        return null;
      }
      if (d != _s.precioHaPropuesto) precio = d;
    }
    String? cambiado(String campo, TextEditingController c, String? antes) =>
        _edita(campo) && c.text.trim() != (antes ?? '').trim()
        ? c.text.trim()
        : null;
    final fechasCambian =
        _desde != _s.ventanaDesde || _hasta != _s.ventanaHasta;
    return CambiosSolicitud(
      hectareas: hectareas,
      cultivo: cambiado('cultivo', _cultivo, _s.cultivo),
      productoIndicado: cambiado('producto_indicado', _producto, _s.producto),
      ventanaDesde: _edita('ventana_desde') && fechasCambian ? _desde : null,
      ventanaHasta: _edita('ventana_hasta') && fechasCambian ? _hasta : null,
      observaciones: cambiado(
        'observaciones',
        _observaciones,
        _s.observaciones,
      ),
      precioHa: precio,
      justificacionPrecio:
          _edita('justificacion_precio') &&
              _justificacion.text.trim().isNotEmpty
          ? _justificacion.text.trim()
          : null,
    );
  }

  Future<void> _guardar() async {
    final cambios = _cambios();
    if (cambios == null) return;
    final cubit = context.read<EditarSolicitudCubit>();
    if (cambios.vacio) {
      Navigator.of(context).pop();
      return;
    }
    // Con ofertas recibidas se avisa antes: el servidor decide si el cambio
    // las anula (si es de fondo); la app no clasifica los campos.
    if (_s.estado == EstadoSolicitud.conOfertas && !await _confirmar()) return;
    await cubit.guardar(cambios);
  }

  Future<bool> _confirmar() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.editarConfirmarTitulo),
        content: Text(l10n.editarConfirmarOfertas),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.solicitudesVolver),
          ),
          FilledButton(
            key: const ValueKey('confirmar-editar'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.editarGuardar),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _elegirFecha({required bool desde}) async {
    final inicial = desde ? _desde : _hasta;
    final hoy = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: inicial.isBefore(hoy) ? inicial : hoy,
      lastDate: DateTime(hoy.year + 2, hoy.month, hoy.day),
    );
    if (fecha == null) return;
    setState(() {
      if (desde) {
        _desde = fecha;
        if (_hasta.isBefore(fecha)) _hasta = fecha;
      } else {
        _hasta = fecha;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loc = MaterialLocalizations.of(context);
    return BlocConsumer<EditarSolicitudCubit, EditarSolicitudEstado>(
      listenWhen: (a, b) => b.editada != null,
      listener: (context, estado) {
        if (estado.ofertasAnuladas) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.editarOfertasAnuladas)));
        }
        Navigator.of(context).pop(estado.editada);
      },
      builder: (context, estado) {
        final sinCampos = !_s.acciones.puedeEditar;
        return Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabeceraPaginaCliente(titulo: l10n.editarTitulo),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  children: [
                    if (sinCampos)
                      AvisoMarketplace(
                        key: const ValueKey('editar-sin-permiso'),
                        tono: TonoAviso.alerta,
                        mensaje: l10n.editarErrorNoPermitida,
                      ),
                    if (_s.estado == EstadoSolicitud.conOfertas)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EspaciadoCampo.m,
                        ),
                        child: AvisoMarketplace(
                          key: const ValueKey('editar-aviso-ofertas'),
                          tono: TonoAviso.alerta,
                          mensaje: l10n.editarConfirmarOfertas,
                        ),
                      ),
                    _campo(
                      'hectareas_solicitadas',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-hectareas'),
                        controller: _hectareas,
                        etiqueta: l10n.solicitarHectareasFumigar,
                        enabled: _edita('hectareas_solicitadas'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                        ],
                        errorServidor: _errorHectareas,
                      ),
                    ),
                    _campo(
                      'cultivo',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-cultivo'),
                        controller: _cultivo,
                        etiqueta: l10n.editarCultivo,
                        enabled: _edita('cultivo'),
                      ),
                    ),
                    _campo(
                      'producto_indicado',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-producto'),
                        controller: _producto,
                        etiqueta: l10n.editarProducto,
                        enabled: _edita('producto_indicado'),
                      ),
                    ),
                    if (_edita('ventana_desde') || _edita('ventana_hasta'))
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EspaciadoCampo.m,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: BotonSecundarioCampo(
                                key: const ValueKey('editar-desde'),
                                anchoCompleto: true,
                                texto:
                                    '${l10n.editarDesde}: ${loc.formatShortDate(_desde)}',
                                onPressed: _edita('ventana_desde')
                                    ? () => _elegirFecha(desde: true)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: EspaciadoCampo.s),
                            Expanded(
                              child: BotonSecundarioCampo(
                                key: const ValueKey('editar-hasta'),
                                anchoCompleto: true,
                                texto:
                                    '${l10n.editarHasta}: ${loc.formatShortDate(_hasta)}',
                                onPressed: _edita('ventana_hasta')
                                    ? () => _elegirFecha(desde: false)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    _campo(
                      'observaciones',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-observaciones'),
                        controller: _observaciones,
                        etiqueta: l10n.editarObservaciones,
                        enabled: _edita('observaciones'),
                        minLines: 2,
                        maxLines: 4,
                        opcional: true,
                      ),
                    ),
                    _campo(
                      'precio_ha_propuesto',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-precio'),
                        controller: _precio,
                        etiqueta: l10n.editarPrecio,
                        enabled: _edita('precio_ha_propuesto'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                        ],
                        errorServidor: _errorPrecio,
                      ),
                    ),
                    _campo(
                      'justificacion_precio',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-justificacion'),
                        controller: _justificacion,
                        etiqueta: l10n.editarJustificacion,
                        enabled: _edita('justificacion_precio'),
                        maxLength: 500,
                        opcional: true,
                      ),
                    ),
                    if (estado.fallo != null)
                      Semantics(
                        liveRegion: true,
                        child: AvisoMarketplace(
                          key: const ValueKey('editar-error'),
                          tono: TonoAviso.error,
                          icono: estado.fallo == FalloEdicion.sinConexion
                              ? Icons.wifi_off_rounded
                              : null,
                          mensaje: textoDeFalloEdicion(
                            l10n,
                            estado.fallo!,
                            estado.mensaje,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  child: BotonPrimarioCampo(
                    key: const ValueKey('editar-guardar'),
                    anchoCompleto: true,
                    texto: l10n.editarGuardar,
                    enviando: estado.enviando,
                    textoEnviando: l10n.editarGuardando,
                    onPressed: sinCampos ? null : _guardar,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Un campo del formulario: solo aparece si el servidor lo deja editar.
  Widget _campo(String campo, Widget hijo) => _edita(campo)
      ? Padding(
          padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
          child: hijo,
        )
      : const SizedBox.shrink();
}
