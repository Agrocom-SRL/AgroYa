import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/foto_perfil_widgets.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/ajustes/menu_configuracion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/cliente/calificar/domain/calificacion_repositorio.dart';
import 'package:agroya/cliente/contactos/domain/contacto.dart';
import 'package:agroya/cliente/contactos/domain/contactos_repositorio.dart';
import 'package:agroya/cliente/contactos/presentation/contactos_pantalla.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_pantalla.dart';

/// Perfil del cliente (pestaña Perfil): lo propio de la persona y su cuenta,
/// cada opción en un solo sitio.
///
/// - Cabecera: foto (un toque la cambia), nombre, rol y empresa, estado de
///   la cuenta (ícono y texto), estrellas (solo lectura) y el menú ⋮ con la
///   configuración de la app ([MenuConfiguracionCampo]).
/// - Cifras: propiedades, servicios y hectáreas.
/// - «Mi cuenta»: datos personales, teléfono y contraseña.
/// - «Actividad»: calificaciones y, si es empresa, contactos de referencia.
/// - «Privacidad y datos»: eliminar la cuenta.
/// - «Cerrar sesión», con confirmación.
///
/// La bandeja de notificaciones vive en la campana del inicio y no se repite
/// aquí.
class CuentaPantalla extends StatefulWidget {
  const CuentaPantalla({this.alCerrarSesion, super.key});

  /// Acción de cerrar sesión; sin ella no se ofrecen ni salir ni eliminar la
  /// cuenta.
  final VoidCallback? alCerrarSesion;

  @override
  State<CuentaPantalla> createState() => _CuentaPantallaState();
}

class _CuentaPantallaState extends State<CuentaPantalla> {
  /// Cambia al reintentar para que la carga vuelva a empezar.
  int _intento = 0;

  /// El repositorio de contactos existe solo si la app lo provee.
  bool get conContactos => context.read<ContactosRepositorio?>() != null;

  static String _iniciales(String nombre) => nombre
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  static Future<_Datos> _cargar(
    CuentaRepositorio cuentas,
    CalificacionRepositorio calificaciones,
    SolicitudRepositorio solicitudes,
  ) async {
    final (cuenta, resumen, lotes) = await (
      cuentas.cuenta(),
      calificaciones.recibidas(),
      solicitudes.lotesDelCliente(),
    ).wait;
    return _Datos(cuenta, resumen, lotes);
  }

  /// Sale de la app: antes cierra lo apilado sobre la navegación.
  void _salir() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    widget.alCerrarSesion?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FuturoEstable<_Datos>(
      key: ValueKey(_intento),
      crear: () => _cargar(
        context.read<CuentaRepositorio>(),
        context.read<CalificacionRepositorio>(),
        context.read<SolicitudRepositorio>(),
      ),
      builder: (context, snap) {
        if (snap.hasError) {
          return EstadoErrorMarketplace(
            titulo: t.perfilErrorCargaTitulo,
            detalle: t.perfilErrorCargaDetalle,
            onReintentar: () => setState(() => _intento++),
          );
        }
        final d = snap.data;
        if (d == null) {
          return const SingleChildScrollView(
            physics: NeverScrollableScrollPhysics(),
            child: EsqueletoPerfilCuenta(),
          );
        }
        final cuenta = d.cuenta;
        final resumen = d.resumen;
        final promedio = resumen.promedio
            .toStringAsFixed(1)
            .replaceAll('.', ',');
        final hectareas = d.lotes.fold<Decimal>(
          Decimal.zero,
          (suma, lote) => suma + lote.hectareas,
        );
        void abrir(Widget pantalla) => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
        final miCuenta = [
          if (context.read<MisDatosRepositorio?>() != null)
            FilaMisDatosPerfil(
              alToque: () => abrir(
                MisDatosPantalla(
                  alCerrarSesion: widget.alCerrarSesion == null ? null : _salir,
                ),
              ),
            ),
          if (BotonVerificarIdentidad.disponible(context))
            FilaVerificacionPerfil(
              titulo: t.verificacionTitulo,
              detalle: t.verificacionFilaDetalle,
              alToque: () => abrirVerificacion(context),
            ),
          ...SeccionesCuentaPerfil.filasMiCuenta(context),
        ];
        return FotoPerfilProveedor(
          child: CustomScrollView(
            slivers: [
              SliverCabeceraPerfilCampo(
                imagen: ImagenesCampo.perfilCliente,
                alineacionImagen: const Alignment(-0.6, 0),
                accion: const MenuConfiguracionCampo(),
                insignia: InsigniaEstadoPerfil(
                  estado: _estadoPerfil(cuenta.estado),
                ),
                avatar: AvatarFotoPerfil(
                  iniciales: _iniciales(cuenta.nombre),
                  nombre: cuenta.nombre,
                  tamano: 88,
                ),
                nombre: cuenta.nombre,
                detalle: cuenta.empresa.isEmpty
                    ? t.perfilClienteRol
                    : '${t.perfilClienteRol} · ${cuenta.empresa}',
                // Solo lectura: las calificaciones se abren desde su
                // fila en «Actividad».
                extra: EstrellasPerfilCampo(
                  key: const Key('perfil-estrellas'),
                  valor: resumen.total == 0 ? 5 : resumen.promedio,
                  total: resumen.total,
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
                  child: AccionesFotoPerfil(compacta: true),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.all(
                  EspaciadoCampo.l,
                ).copyWith(bottom: EspaciadoCampo.l + context.insetInferior),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    EntradaCampo.escalonar([
                      CifrasPerfilCampo(
                        cifras: [
                          (
                            valor: '${d.lotes.length}',
                            etiqueta: t.perfilClienteEstadLotes,
                          ),
                          (
                            valor: '${cuenta.serviciosTotales}',
                            etiqueta: t.perfilClienteEstadServicios,
                          ),
                          (
                            valor: FormatoMarketplace.hectareasNumero(
                              hectareas,
                            ),
                            etiqueta: t.perfilCli2EstadHectareas,
                          ),
                        ],
                      ),
                      if (context.read<EstadoCuentaRepositorio?>() != null) ...[
                        const SizedBox(height: EspaciadoCampo.xl),
                        // El estado de la cuenta es la página común de las
                        // dos apps (ADR 0060, fase 2).
                        GrupoFilasCampo(
                          filas: [
                            FilaAjusteCampo(
                              clave: const Key('estado-cuenta-abrir'),
                              icono: Icons.verified_user_outlined,
                              titulo: t.estadoCuentaVer,
                              detalle: t.estadoCuentaVerDetalle,
                              alToque: () =>
                                  EstadoCuentaPantalla.abrir(context),
                            ),
                          ],
                        ),
                      ],
                      if (miCuenta.isNotEmpty) ...[
                        const SizedBox(height: EspaciadoCampo.xl),
                        GrupoFilasCampo(
                          titulo: t.perfilR3MiCuenta,
                          filas: miCuenta,
                        ),
                      ],
                      const SizedBox(height: EspaciadoCampo.xl),
                      GrupoFilasCampo(
                        titulo: t.perfilGrupoActividad,
                        filas: [
                          FilaCalificacionesPerfil(
                            detalle: resumen.total == 0
                                ? t.perfilCliCalificacionesSinDatos
                                : t.perfilCliCalificacionesDetalle(
                                    promedio,
                                    resumen.total,
                                  ),
                            alToque: () => abrir(
                              CalificacionesPantalla(
                                resumen: resumen,
                                cargarPagina: (pagina) => context
                                    .read<CalificacionRepositorio>()
                                    .recibidas(pagina: pagina),
                              ),
                            ),
                          ),
                          if (cuenta.empresa.isNotEmpty && conContactos)
                            const _FilaContactos(),
                        ],
                      ),
                      if (widget.alCerrarSesion != null) ...[
                        if (GrupoAyudaPerfil.disponible(context)) ...[
                          const SizedBox(height: EspaciadoCampo.xl),
                          const GrupoAyudaPerfil(),
                        ],
                        const SizedBox(height: EspaciadoCampo.xl),
                        const GrupoPrivacidadPerfil(),
                        const SizedBox(height: EspaciadoCampo.xl),
                        BotonCerrarSesionPerfil(alSalir: _salir),
                      ],
                    ]),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Estado de la cuenta en la cabecera, con ícono y texto (no solo color).
/// Lo informa el servidor; la app no decide si se puede publicar.
EstadoCuentaPerfil _estadoPerfil(EstadoCuentaCliente e) => switch (e) {
  EstadoCuentaCliente.aprobado => EstadoCuentaPerfil.aprobado,
  EstadoCuentaCliente.pendiente => EstadoCuentaPerfil.pendiente,
  EstadoCuentaCliente.rechazado => EstadoCuentaPerfil.rechazado,
  EstadoCuentaCliente.suspendido => EstadoCuentaPerfil.suspendido,
};

/// «Contactos de referencia · N personas»: abre la pantalla de contactos.
class _FilaContactos extends StatelessWidget {
  const _FilaContactos();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FuturoEstable<List<ContactoCliente>>(
      crear: () => context.read<ContactosRepositorio>().listar(),
      builder: (context, snap) => FilaAjusteCampo(
        clave: const Key('perfil-contactos'),
        icono: Icons.groups_outlined,
        titulo: t.contactosPerfilFila,
        detalle: snap.data == null
            ? null
            : t.contactosPerfilDetalle(snap.data!.length),
        alToque: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ContactosPantalla()),
        ),
      ),
    );
  }
}

class _Datos {
  const _Datos(this.cuenta, this.resumen, this.lotes);

  final CuentaCliente cuenta;
  final ResumenCalificaciones resumen;
  final List<Lote> lotes;
}
