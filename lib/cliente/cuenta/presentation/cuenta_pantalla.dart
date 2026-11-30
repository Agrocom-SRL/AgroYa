import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../nucleo/ui/imagenes_campo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/auth/bloqueo_biometrico.dart';
import '../../../nucleo/auth/cuenta/presentation/ajustes_seguridad_pantalla.dart';
import '../../../nucleo/auth/cuenta/presentation/fila_seguridad_perfil.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/foto_perfil/presentation/foto_perfil_widgets.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/notificaciones/bandeja/presentation/bandeja_notificaciones_pantalla.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/ajustes/ajustes_pantalla.dart';
import '../../../nucleo/ui/ajustes/apariencia_pantalla.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../calificar/domain/calificacion_repositorio.dart';
import '../../contactos/domain/contacto.dart';
import '../../contactos/domain/contactos_repositorio.dart';
import '../../contactos/presentation/contactos_pantalla.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/cuenta_repositorio.dart';

/// Perfil del cliente (pantalla 17): cabecera con su calificación, métricas y
/// accesos a Mis lotes, Contactos, Calificaciones y Ajustes. Cerrar sesión
/// vive en el menú de tres puntos y en Ajustes.
class CuentaPantalla extends StatefulWidget {
  const CuentaPantalla({this.alCerrarSesion, this.bloqueo, super.key});

  /// Si está, ofrece activar el desbloqueo con huella o rostro (ADR 0026).
  final BloqueoBiometrico? bloqueo;

  /// Acción de cerrar sesión; sin ella el botón no se muestra.
  final VoidCallback? alCerrarSesion;

  @override
  State<CuentaPantalla> createState() => _CuentaPantallaState();
}

class _CuentaPantallaState extends State<CuentaPantalla> {
  /// Cambia al reintentar para que la carga vuelva a empezar.
  int _intento = 0;

  VoidCallback? get alCerrarSesion => widget.alCerrarSesion;
  BloqueoBiometrico? get bloqueo => widget.bloqueo;

  /// El repositorio de contactos existe solo si la app lo provee.
  bool get conContactos {
    try {
      context.read<ContactosRepositorio>();
      return true;
    } on ProviderNotFoundException {
      return false;
    }
  }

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
          return const Padding(
            padding: EdgeInsets.all(EspaciadoCampo.l),
            child: EsqueletoCampo(alto: 160),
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
        void abrirCalificaciones() =>
            abrir(CalificacionesPantalla(resumen: resumen));
        void abrirAjustes() => abrir(AjustesPantalla(alSalir: alCerrarSesion));
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            FotoPerfilProveedor(
              child: Column(
                children: [
                  CabeceraPerfilCampo(
                    imagen: ImagenesCampo.perfilCliente,
                    alineacionImagen: const Alignment(-0.6, 0),
                    alEditar: FilaSeguridadPerfil.disponible(context)
                        ? () => abrir(
                            AjustesSeguridadPantalla(
                              bloqueo: bloqueo,
                              alCerrarSesion: () {
                                Navigator.of(
                                  context,
                                ).popUntil((r) => r.isFirst);
                                alCerrarSesion?.call();
                              },
                            ),
                          )
                        : null,
                    etiquetaEditar: t.perfilEditarCuenta,
                    accion: MenuPerfilCampo(
                      alAjustes: abrirAjustes,
                      alApariencia: () => abrir(const AparienciaPantalla()),
                      alSalir: alCerrarSesion,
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
                    extra: EstrellasPerfilCampo(
                      key: const Key('perfil-estrellas'),
                      valor: resumen.total == 0 ? 5 : resumen.promedio,
                      total: resumen.total,
                      onTap: abrirCalificaciones,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
                    child: AccionesFotoPerfil(compacta: true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(EspaciadoCampo.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: EntradaCampo.escalonar([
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
                        valor: FormatoMarketplace.hectareasNumero(hectareas),
                        etiqueta: t.perfilCli2EstadHectareas,
                      ),
                    ],
                  ),
                  const SizedBox(height: EspaciadoCampo.xl),
                  _Grupo(
                    titulo: t.perfilR3MiCuenta,
                    filas: [
                      FilaAjusteCampo(
                        clave: const Key('perfil-calificaciones'),
                        icono: Icons.star_outline_rounded,
                        titulo: t.perfilUxCalificacionesTitulo,
                        detalle: resumen.total == 0
                            ? t.perfilCliCalificacionesSinDatos
                            : t.perfilCliCalificacionesDetalle(
                                promedio,
                                resumen.total,
                              ),
                        alToque: abrirCalificaciones,
                      ),
                      if (cuenta.empresa.isNotEmpty && conContactos)
                        _FilaContactos(),
                      FilaAjusteCampo(
                        clave: const Key('perfil-notificaciones'),
                        icono: Icons.notifications_none_rounded,
                        titulo: t.perfilCli2Notificaciones,
                        detalle: t.perfilCli2NotificacionesDetalle,
                        alToque: () =>
                            abrir(const BandejaNotificacionesPantalla()),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// «Contactos de referencia · N personas»: abre la pantalla de contactos.
class _FilaContactos extends StatelessWidget {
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

/// Un grupo del perfil: título discreto y una sola superficie con las filas
/// separadas por un divisor fino (mismo ritmo en todas).
class _Grupo extends StatelessWidget {
  const _Grupo({required this.titulo, required this.filas});

  final String titulo;
  final List<Widget> filas;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: EspaciadoCampo.xs,
            bottom: EspaciadoCampo.s,
          ),
          child: Semantics(
            header: true,
            child: Text(
              titulo,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: paleta.textoSecundario),
            ),
          ),
        ),
        SuperficieMarketplace(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < filas.length; i++) ...[
                if (i > 0) Divider(height: 1, color: paleta.borde),
                filas[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Datos {
  const _Datos(this.cuenta, this.resumen, this.lotes);

  final CuentaCliente cuenta;
  final ResumenCalificaciones resumen;
  final List<Lote> lotes;
}
