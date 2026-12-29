import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:agroya/cliente/solicitar/presentation/campo_detalle_hectareas.dart';
import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart' show DiaBolivia, Lote;
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../../solicitar/domain/reglas_solicitud.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';
import 'editar_solicitud_campos.dart';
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
  FalloEdicion.bloqueada || FalloEdicion.rechazada =>
    mensajeServidor ?? l10n.solicitudesPudimosCompletarOperacion,
};

/// Abre la edición de [solicitud] y devuelve la solicitud guardada, o `null`
/// si el cliente salió sin guardar.
Future<Solicitud?> abrirEditarSolicitud(
  BuildContext context,
  Solicitud solicitud,
) => Navigator.of(context).push<Solicitud>(
  MaterialPageRoute(
    builder: (_) => EditarSolicitudPantalla(
      solicitud: solicitud,
      cargarTerrenos: context.read<SolicitudRepositorio>().lotesDelCliente,
    ),
  ),
);

/// Edita una solicitud con los datos precargados. Solo se habilitan los
/// campos que el servidor deja editar (`acciones.campos_editables`); la app
/// no replica la regla de estado ni la de qué cambio es «de fondo» (ADR 0038
/// de la app, ADR 0065 de la API).
class EditarSolicitudPantalla extends StatelessWidget {
  const EditarSolicitudPantalla({
    required this.solicitud,
    this.cargarTerrenos,
    this.reloj = DateTime.now,
    super.key,
  });

  final Solicitud solicitud;

  /// El reloj del día de hoy, para el rango de fechas (se cambia en pruebas).
  final DateTime Function() reloj;

  /// Las propiedades del cliente, para cambiar la de la solicitud. Sin ella
  /// (o sin red) solo se ofrece la actual.
  final Future<List<Lote>> Function()? cargarTerrenos;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        EditarSolicitudCubit(context.read<SolicitudesRepositorio>(), solicitud),
    child: _Formulario(
      solicitud: solicitud,
      cargarTerrenos: cargarTerrenos,
      reloj: reloj,
    ),
  );
}

class _Formulario extends StatefulWidget {
  const _Formulario({
    required this.solicitud,
    required this.reloj,
    this.cargarTerrenos,
  });

  final DateTime Function() reloj;

  final Solicitud solicitud;
  final Future<List<Lote>> Function()? cargarTerrenos;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  late final TextEditingController _hectareas;
  late final TextEditingController _cultivo;
  late final TextEditingController _producto;
  late final TextEditingController _detalle;
  late final TextEditingController _observaciones;
  late final TextEditingController _precio;
  late final TextEditingController _justificacion;
  late DateTime _desde;
  bool _fechaCambiada = false;

  /// La fecha elegida quedó atrás con la pantalla abierta.
  bool _fechaVencida = false;
  late FechaEnCuadros _cuadros;
  late DateTime _ahora;
  late BorradorAplicacion _borrador;
  List<Lote> _terrenos = const [];
  String? _errorHectareas;
  String? _errorPrecio;
  String? _errorCultivo;
  String? _errorFechaLimite;

  Solicitud get _s => widget.solicitud;

  /// El día de hoy en Bolivia, el que usa el servidor.
  DateTime _hoy() => DiaBolivia.de(widget.reloj());

  @override
  void initState() {
    super.initState();
    _hectareas = TextEditingController(text: '${_s.hectareas}');
    _cultivo = TextEditingController(text: _s.cultivo);
    _producto = TextEditingController(text: _s.producto);
    _detalle = TextEditingController(text: _s.detalleHectareas ?? '');
    _observaciones = TextEditingController(text: _s.observaciones ?? '');
    _precio = TextEditingController(text: '${_s.precioHaPropuesto}');
    _justificacion = TextEditingController();
    _desde = _s.ventanaDesde;
    _ahora = _hoy();
    // Una fecha que ya pasó no se preselecciona: se pide elegir una nueva.
    _cuadros = ReglasSolicitud.errorDeFecha(_desde, _ahora) == null
        ? FechaEnCuadros.de(_desde)
        : FechaEnCuadros.vacia;
    _borrador = BorradorAplicacion.de(_s);
    if (_edita('terreno_id')) _cargarTerrenos();
  }

  Future<void> _cargarTerrenos() async {
    try {
      final lotes = await widget.cargarTerrenos?.call();
      if (lotes != null && mounted) setState(() => _terrenos = lotes);
    } on Object {
      // Sin red solo se ofrece la propiedad actual.
    }
  }

  Future<void> _elegirFechaLimite() async {
    final dias = ReglasSolicitud.fechasLimiteDisponibles(_hoy());
    final previa = _borrador.fechaLimite ?? dias.first;
    // Una fecha límite que ya pasó (o que excede el tope) no puede ser la
    // inicial del calendario: se acerca al día elegible más próximo.
    final inicial = previa.isBefore(dias.first)
        ? dias.first
        : previa.isAfter(dias.last)
        ? dias.last
        : previa;
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: dias.first,
      lastDate: dias.last,
      currentDate: dias.first,
    );
    if (fecha != null) {
      setState(() {
        _borrador = _borrador.copiarCon(fechaLimite: fecha);
        _errorFechaLimite = null;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _hectareas,
      _cultivo,
      _producto,
      _detalle,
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
      _errorCultivo = null;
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
    if (_edita('cultivo') &&
        _cultivo.text.trim().isEmpty &&
        _s.cultivo.trim().isNotEmpty) {
      setState(() => _errorCultivo = l10n.solicitarFaltaCultivo);
      return null;
    }
    String? cambiado(String campo, TextEditingController c, String? antes) =>
        _edita(campo) && c.text.trim() != (antes ?? '').trim()
        ? c.text.trim()
        : null;
    final b = _borrador;
    final urgenteCambia = _edita('urgente') && b.urgente != _s.urgente;
    if (_edita('urgente') && b.urgente && b.fechaLimite == null) {
      setState(() => _errorFechaLimite = l10n.publicarFechaLimite);
      return null;
    }
    final productosCambian =
        _edita('productos') &&
        !(b.productos.length == _s.productos.toSet().length &&
            b.productos.containsAll(_s.productos));
    final fechasCambian = _fechaCambiada && _editaFecha;
    // La pantalla pudo quedar abierta de un día para otro: la fecha elegida
    // se vuelve a revisar con el día de hoy.
    final hoy = _hoy();
    if (fechasCambian && ReglasSolicitud.errorDeFecha(_desde, hoy) != null) {
      setState(() {
        _ahora = hoy;
        _cuadros = FechaEnCuadros.vacia;
        _fechaVencida = true;
      });
      return null;
    }
    final ventana = ReglasSolicitud.ventanaPara(
      _desde,
      fechaLimite: b.urgente ? b.fechaLimite : null,
    );
    return CambiosSolicitud(
      hectareas: hectareas,
      cultivo: cambiado('cultivo', _cultivo, _s.cultivo),
      productoIndicado: cambiado('producto_indicado', _producto, _s.producto),
      ventanaDesde: fechasCambian ? ventana.desde : null,
      ventanaHasta: fechasCambian ? ventana.hasta : null,
      detalleHectareas: cambiado(
        'detalle_hectareas',
        _detalle,
        _s.detalleHectareas,
      ),
      observaciones: cambiado(
        'observaciones',
        _observaciones,
        _s.observaciones,
      ),
      precioHa: precio,
      terrenoId: _edita('terreno_id') && b.terrenoId != _s.lote.id
          ? b.terrenoId
          : null,
      tipoAplicacion:
          _edita('tipo_aplicacion') && b.tipoAplicacion != _s.tipoAplicacion
          ? b.tipoAplicacion
          : null,
      tipoInsumo: _edita('tipo_insumo') && b.tipoInsumo != _s.tipoInsumo
          ? b.tipoInsumo
          : null,
      productos: productosCambian ? b.productos.toList() : null,
      numeroAplicaciones:
          _edita('numero_aplicaciones') &&
              b.aplicaciones != _s.numeroAplicaciones
          ? b.aplicaciones
          : null,
      aportaProducto: _edita('aporta_producto') && b.aporta != _s.aportaProducto
          ? b.aporta
          : null,
      urgente: urgenteCambia ? b.urgente : null,
      fechaLimite:
          _edita('fecha_limite') && b.urgente && b.fechaLimite != _s.fechaLimite
          ? b.fechaLimite
          : null,
      motivoUrgencia:
          _edita('motivo_urgencia') &&
              b.urgente &&
              b.motivo != _s.motivoUrgencia
          ? b.motivo
          : null,
      // Con otra propiedad viaja siempre: sin ella el servidor pondría lo que
      // declaró ese terreno en vez de lo que se ve en el formulario.
      limpieza:
          _edita('limpieza') &&
              (b.limpieza != _s.limpieza || b.terrenoId != _s.lote.id)
          ? b.limpieza
          : null,
      disposicionLotes:
          _edita('disposicion_lotes') &&
              b.disposicionLotes != _s.disposicionLotes
          ? b.disposicionLotes
          : null,
      quitarDisposicionLotes:
          _edita('disposicion_lotes') &&
          b.disposicionLotes == null &&
          _s.disposicionLotes != null,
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
    // Con ofertas recibidas se confirma antes. Si el cambio toca un campo de
    // fondo (`camposDeFondo`, ADR 0065) se avisa que las ofertas se anulan;
    // el servidor es quien las cierra.
    if (_s.estado == EstadoSolicitud.conOfertas &&
        !await _confirmar(fondo: cambios.tocaFondo)) {
      return;
    }
    await cubit.guardar(cambios);
  }

  Future<bool> _confirmar({required bool fondo}) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.editarConfirmarTitulo),
        content: Text(
          fondo ? l10n.editarConfirmarFondo : l10n.editarConfirmarMenor,
        ),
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

  /// La fecha deseada elegida en los tres cuadros: pide el mismo día para el
  /// inicio y el fin de la ventana, como al solicitar.
  void _cambiarCuadros(FechaEnCuadros cuadros) {
    setState(() {
      _cuadros = cuadros;
      final fecha = cuadros.fecha;
      if (fecha != null) {
        _desde = fecha;
        _fechaVencida = false;
        _fechaCambiada = fecha != _s.ventanaDesde;
      }
    });
  }

  /// La fecha se edita solo si el servidor deja las dos puntas del periodo.
  bool get _editaFecha => _edita('ventana_desde') && _edita('ventana_hasta');

  Widget _campoFecha(AppLocalizations l10n) {
    final fechas = ReglasSolicitud.fechasDisponibles(_ahora);
    final pasada = ReglasSolicitud.errorDeFecha(
      _fechaVencida ? _desde : _s.ventanaDesde,
      _ahora,
    );
    final sinElegir = _cuadros.fecha == null && pasada != null;
    return BloqueEditable(
      habilitado: _editaFecha,
      titulo: l10n.publicarFechaDeseada,
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectorFechaTresCuadrosCampo(
            key: const ValueKey('editar-calendario-fecha'),
            primerDia: fechas.first,
            ultimoDia: fechas.last,
            valor: _cuadros,
            etiqueta: l10n.publicarFechaDeseada,
            prefijoClave: 'editar-fecha',
            hoy: _ahora,
            habilitado: _editaFecha,
            alCambiar: (c) {
              HapticaCampo.seleccion();
              _cambiarCuadros(c);
            },
            claveDia: (dia) =>
                ValueKey('fecha-${_diasEntre(fechas.first, dia)}'),
          ),
          if (sinElegir)
            Padding(
              padding: const EdgeInsets.only(top: EspaciadoCampo.m),
              child: AvisoMarketplace(
                key: const ValueKey('editar-fecha-pasada'),
                mensaje: pasada,
                tono: TonoAviso.error,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<EditarSolicitudCubit, EditarSolicitudEstado>(
      listenWhen: (a, b) =>
          b.editada != null || b.fallo == FalloEdicion.bloqueada,
      listener: (context, estado) {
        if (estado.fallo == FalloEdicion.bloqueada) {
          unawaited(mostrarCuentaBloqueada(context, estado.mensaje!));
          return;
        }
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
                      'detalle_hectareas',
                      CampoDetalleHectareas(
                        key: const ValueKey('editar-detalle-hectareas'),
                        controller: _detalle,
                        enabled: _edita('detalle_hectareas'),
                      ),
                    ),
                    _campo(
                      'cultivo',
                      CampoFormularioMarketplace(
                        key: const ValueKey('editar-cultivo'),
                        controller: _cultivo,
                        etiqueta: l10n.editarCultivo,
                        enabled: _edita('cultivo'),
                        errorServidor: _errorCultivo,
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
                    _campoFecha(l10n),
                    CamposAplicacionEdicion(
                      borrador: _borrador,
                      onCambio: (b) => setState(() => _borrador = b),
                      edita: _edita,
                      terrenos: _terrenos,
                      solicitud: _s,
                      onElegirFechaLimite: _elegirFechaLimite,
                    ),
                    if (_errorFechaLimite != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EspaciadoCampo.m,
                        ),
                        child: AvisoMarketplace(
                          key: const ValueKey('editar-error-fecha-limite'),
                          tono: TonoAviso.error,
                          mensaje: _errorFechaLimite!,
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
                        ayuda: l10n.solicitarObservacionesAyuda,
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

  /// Un campo del formulario: siempre se ve; si el servidor no lo deja editar
  /// va deshabilitado con su valor.
  Widget _campo(String campo, Widget hijo) => Padding(
    padding: const EdgeInsets.only(bottom: EspaciadoCampo.m),
    child: hijo,
  );
}

int _diasEntre(DateTime desde, DateTime hasta) =>
    (DateTime(
              hasta.year,
              hasta.month,
              hasta.day,
            ).difference(DateTime(desde.year, desde.month, desde.day)).inHours /
            24)
        .round();
