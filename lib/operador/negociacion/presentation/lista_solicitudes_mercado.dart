import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/aviso_estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// Si la cuenta no ve el mercado, el estado que lo explica: lo dice el
/// servidor en el estado de la cuenta (`ve_solicitudes`, ADR 0058) o con
/// `403 cuenta_en_espera` al leer las solicitudes (ADR 0066). Nulo si las ve.
/// Lo usan el mapa del inicio y «Disponibles» de «Mis ofertas».
EstadoCuenta? esperaDelMercado(
  EstadoCuenta servidor,
  MapaSolicitudesEstado estado,
) {
  if (servidor.veSolicitudes && estado.estado != EstadoMapa.enEspera) {
    return null;
  }
  return EstadoCuenta(
    enEspera: true,
    motivoEspera: servidor.motivoEspera ?? estado.motivoEspera,
    documentosFaltantes: servidor.documentosFaltantes,
    documentosPorSubir: servidor.documentosPorSubir,
    siguientePaso: servidor.siguientePaso,
    rechazos: servidor.rechazos,
    drones: servidor.drones,
    lectura: servidor.lectura,
    puedePublicar: false,
    recibeSolicitudes: false,
    veSolicitudes: false,
    puedeOfertar: false,
  );
}

/// Las solicitudes abiertas del mercado (`GET /api/solicitudes-abiertas`)
/// como tarjetas, con sus estados (carga, vacío, error y sin red) y su
/// salida. Es la misma lista en la hoja del mapa y en «Disponibles» de «Mis
/// ofertas»: lee el [MapaSolicitudesCubit] del contexto, así los filtros del
/// servidor (departamentos de trabajo, silencio) y sus errores
/// (`proveedor_no_habilitado`, `cuenta_en_espera`) son los mismos en los dos
/// lugares. Ofertar sigue siendo del detalle, que abre [alAbrir]
/// (`403 cuenta_no_aprobada` lo decide el servidor ahí).
class ListaSolicitudesMercado extends StatelessWidget {
  const ListaSolicitudesMercado({
    required this.estado,
    required this.visibles,
    required this.ahora,
    required this.alAbrir,
    this.claveDe,
    this.alVolverDeDocumentos,
    this.filtrosActivos = const [],
    this.alVerTodas,
    super.key,
  });

  final MapaSolicitudesEstado estado;
  final List<SolicitudAbierta> visibles;
  final DateTime ahora;
  final ValueChanged<SolicitudAbierta> alAbrir;

  /// Clave de cada tarjeta, para que la hoja del mapa la muestre al tocar su
  /// pin; fuera del mapa no hace falta.
  final GlobalKey Function(int id)? claveDe;

  /// Relee el estado de la cuenta al volver de «Mis documentos».
  final VoidCallback? alVolverDeDocumentos;

  /// Las etiquetas de los filtros rápidos activos: si dejan la lista vacía,
  /// el estado vacío las nombra y ofrece «Ver todas» con [alVerTodas].
  final List<String> filtrosActivos;
  final VoidCallback? alVerTodas;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<MapaSolicitudesCubit>();
    switch (estado.estado) {
      case EstadoMapa.cargando:
        return Semantics(
          label: l10n.operadorMercadoCargando,
          liveRegion: true,
          excludeSemantics: true,
          child: const Column(
            children: [
              EsqueletoTarjetaSolicitud(),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoTarjetaSolicitud(),
              SizedBox(height: EspaciadoCampo.l),
              EsqueletoTarjetaSolicitud(),
            ],
          ),
        );
      case EstadoMapa.sinRed:
        return EstadoErrorMarketplace(
          sinConexion: true,
          compacto: true,
          titulo: l10n.proveedorNegociacionSinConexion,
          detalle: l10n.proveedorNegociacionMapaSolicitudesNecesitaSenal,
          onReintentar: cubit.cargar,
        );
      case EstadoMapa.error:
        return EstadoErrorMarketplace(
          compacto: true,
          titulo: l10n.proveedorNegociacionPudimosCargarLasSolicitudes,
          detalle:
              estado.mensaje ?? l10n.proveedorNegociacionIntentaNuevoMomento,
          onReintentar: cubit.cargar,
        );
      case EstadoMapa.enEspera:
        // El mapa lo reemplaza entero por [MercadoEnEspera]; en una lista
        // va el mismo aviso, con el acceso a los documentos.
        return AvisoEstadoCuenta(
          estado: esperaDelMercado(EstadoCuenta.sinDato, estado)!,
          paraOperador: true,
          alVolver: alVolverDeDocumentos,
        );
      case EstadoMapa.listo:
        if (visibles.isEmpty) {
          final hay =
              estado.filtros.hayFiltros || estado.solicitudes.isNotEmpty;
          if (!hay) {
            // Sin nada abierto: la foto del equipo listo orienta mejor que
            // un ícono suelto.
            return TarjetaFotoProgresoCampo(
              key: const ValueKey('mercado-vacio'),
              foto: ImagenesCampo.operadorCargandoDron,
              titulo: l10n.proveedorNegociacionHaySolicitudesAbiertasAhora,
              descripcion: l10n.proveedorNegociacionActivaLosAvisosPerfil,
            );
          }
          final nombrados = filtrosActivos.isNotEmpty;
          return EstadoVacioMarketplace(
            key: const ValueKey('mercado-vacio-filtros'),
            icono: Icons.filter_alt_off_outlined,
            ilustracion: IlustracionCampo.vacioMapaOperador,
            titulo: nombrados
                ? l10n.operadorMercadoVacioConFiltro(filtrosActivos.join(', '))
                : l10n.proveedorNegociacionNingunaSolicitudConEstos,
            detalle: l10n.proveedorNegociacionQuitaAlgunFiltroPrueba,
            etiquetaAccion: alVerTodas == null
                ? null
                : l10n.operadorMercadoVerTodas,
            alAccion: alVerTodas,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, s) in visibles.indexed) ...[
              if (i > 0) const SizedBox(height: EspaciadoCampo.m),
              KeyedSubtree(
                key:
                    claveDe?.call(s.id) ??
                    ValueKey('mercado-solicitud-${s.id}'),
                child: TarjetaSolicitudAbierta(
                  solicitud: s,
                  ahora: ahora,
                  seleccionada: s.id == estado.seleccionada,
                  alTocar: () => alAbrir(s),
                ),
              ),
            ],
            if (estado.hayMas) ...[
              const SizedBox(height: EspaciadoCampo.l),
              BotonSecundarioCampo(
                enAcento: true,
                texto: estado.cargandoMas
                    ? l10n.proveedorNegociacionCargando
                    : l10n.proveedorNegociacionVerMasSolicitudes,
                onPressed: estado.cargandoMas ? null : cubit.cargarMas,
              ),
            ],
          ],
        );
    }
  }
}

/// Entrega el estado de la cuenta del servidor; sin cubit (pruebas mínimas),
/// no bloquea nada. La usan el mapa y «Disponibles» de «Mis ofertas».
class ConEstadoCuentaMercado extends StatelessWidget {
  const ConEstadoCuentaMercado({
    required this.cubit,
    required this.builder,
    super.key,
  });

  final EstadoCuentaCubit? cubit;
  final Widget Function(BuildContext, EstadoCuenta) builder;

  @override
  Widget build(BuildContext context) => cubit == null
      ? builder(context, EstadoCuenta.sinDato)
      : BlocBuilder<EstadoCuentaCubit, EstadoCuenta>(
          bloc: cubit,
          builder: builder,
        );
}
