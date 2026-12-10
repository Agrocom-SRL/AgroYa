import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/cuenta/domain/cuenta_seguridad.dart';
import '../../auth/cuenta/presentation/ajustes_seguridad_cubit.dart';
import '../../auth/cuenta/presentation/cambiar_contrasena_pantalla.dart'
    as seguridad;
import '../../auth/cuenta/presentation/eliminar_cuenta_pantalla.dart';
import '../../auth/cuenta/presentation/textos_cuenta_seguridad.dart';
import '../../auth/cuenta/presentation/verificar_celular_cuenta_pantalla.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../moderacion/domain/moderacion.dart';
import '../../moderacion/presentation/bloqueos_pantalla.dart';
import '../../soporte/domain/soporte.dart';
import '../../soporte/presentation/ayuda_soporte_pantalla.dart';
import '../../ui/paleta_campo.dart';
import '../datos/domain/datos_personales_repositorio.dart';
import '../datos/presentation/datos_personales_pantalla.dart';
import '../domain/contrasena_repositorio.dart';
import 'cambiar_contrasena_pantalla.dart';

/// Las piezas de cuenta que comparten los perfiles del cliente y del operador:
/// las filas de «Mi cuenta» (datos personales, teléfono y contraseña), el
/// grupo «Privacidad y datos» (usuarios bloqueados y eliminar la cuenta) y «Cerrar sesión». Cada
/// una existe una sola vez en la app: aquí. Las que dependen de un
/// repositorio que la app no compuso no se muestran.
abstract final class SeccionesCuentaPerfil {
  /// `true` si el árbol tiene el repositorio de seguridad de la cuenta.
  static bool conSeguridad(BuildContext context) =>
      context.read<CuentaSeguridadRepositorio?>() != null;

  /// Datos personales, teléfono y contraseña, en ese orden.
  static List<Widget> filasMiCuenta(BuildContext context) {
    final t = AppLocalizations.of(context);
    final conDatos =
        context.read<DatosPersonalesRepositorio?>()?.disponible ?? false;
    final conContrasena = context.read<ContrasenaRepositorio?>() != null;
    final seguridadDisponible = conSeguridad(context);
    void abrir(Widget pantalla) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
    return [
      if (conDatos)
        FilaAjusteCampo(
          clave: const Key('perfil-datos-personales'),
          icono: Icons.badge_outlined,
          titulo: t.datosPersonalesTitulo,
          detalle: t.datosPersonalesAjustesDetalle,
          alToque: () => abrir(const DatosPersonalesPantalla()),
        ),
      if (seguridadDisponible) const FilaTelefonoPerfil(),
      // Una sola fila de contraseña: el flujo con código propio si la app lo
      // compuso; si no, el de la seguridad de la cuenta.
      if (conContrasena || seguridadDisponible)
        FilaAjusteCampo(
          clave: const Key('perfil-contrasena'),
          icono: Icons.lock_outline_rounded,
          titulo: t.contrasenaFilaAjustes,
          detalle: t.contrasenaFilaAjustesDetalle,
          alToque: () => abrir(
            conContrasena
                ? const CambiarContrasenaPantalla()
                : const seguridad.CambiarContrasenaPantalla(),
          ),
        ),
    ];
  }
}

/// «Teléfono»: si falta confirmarlo, lo confirma con un código (hoja
/// inferior). Lee el estado del servidor; sin red ofrece reintentar.
class FilaTelefonoPerfil extends StatelessWidget {
  const FilaTelefonoPerfil({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          AjustesSeguridadCubit(context.read<CuentaSeguridadRepositorio>())
            ..cargar(),
      child: const _FilaTelefono(),
    );
  }
}

class _FilaTelefono extends StatelessWidget {
  const _FilaTelefono();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<AjustesSeguridadCubit>();
    return BlocBuilder<AjustesSeguridadCubit, AjustesSeguridadEstado>(
      builder: (context, estado) => switch (estado) {
        AjustesSeguridadCargando() => FilaAjusteCampo(
          clave: const Key('perfil-telefono'),
          icono: Icons.phone_android_rounded,
          titulo: t.perfilTelefono,
        ),
        AjustesSeguridadError(:final falla) => FilaAjusteCampo(
          clave: const Key('perfil-telefono'),
          icono: falla is CuentaSinConexion
              ? Icons.cloud_off_rounded
              : Icons.phone_android_rounded,
          titulo: t.perfilTelefono,
          detalle: t.perfilTelefonoReintentar(
            TextosCuentaSeguridad.falla(t, falla),
          ),
          trailing: Icon(
            Icons.refresh_rounded,
            color: context.paleta.textoSecundario,
          ),
          alToque: cubit.cargar,
        ),
        AjustesSeguridadListo(:final perfil) => FilaAjusteCampo(
          clave: const Key('perfil-telefono'),
          icono: Icons.phone_android_rounded,
          titulo: t.perfilTelefono,
          detalle: perfil.telefonoVerificado
              ? t.perfilTelefonoConfirmado
              : t.cuentaAjustesTelefonoPendienteDetalle,
          alToque: perfil.telefonoVerificado
              ? null
              : () async {
                  final ok = await abrirVerificarCelularCuenta(context);
                  if (ok) await cubit.cargar();
                },
        ),
      },
    );
  }
}

/// «Ayuda»: «Ayuda y soporte» (canales de contacto y tickets). Sin
/// [SoporteRepositorio] en el árbol, la app no lo compuso y no se muestra.
class GrupoAyudaPerfil extends StatelessWidget {
  const GrupoAyudaPerfil({super.key});

  /// `true` si el árbol tiene el repositorio de soporte.
  static bool disponible(BuildContext context) =>
      context.read<SoporteRepositorio?>() != null;

  @override
  Widget build(BuildContext context) {
    if (!disponible(context)) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return GrupoFilasCampo(
      titulo: t.soporteGrupoAyuda,
      filas: [
        FilaAjusteCampo(
          clave: const Key('perfil-ayuda-soporte'),
          icono: Icons.support_agent_rounded,
          titulo: t.soporteTitulo,
          detalle: t.soporteFilaDetalle,
          alToque: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AyudaSoportePantalla(),
            ),
          ),
        ),
      ],
    );
  }
}

/// «Privacidad y datos»: usuarios bloqueados y eliminar la cuenta (ADR 0025).
/// El servidor dice si se puede eliminar y por qué no; la app no replica sus
/// reglas.
class GrupoPrivacidadPerfil extends StatelessWidget {
  const GrupoPrivacidadPerfil({required this.alCerrarSesion, super.key});

  /// Limpia la sesión local cuando la eliminación queda pedida.
  final VoidCallback alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final conSeguridad = SeccionesCuentaPerfil.conSeguridad(context);
    final conBloqueos = context.read<ModeracionRepositorio?>() != null;
    if (!conSeguridad && !conBloqueos) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return GrupoFilasCampo(
      titulo: t.cuentaAjustesPrivacidad,
      filas: [
        if (conBloqueos)
          FilaAjusteCampo(
            clave: const Key('perfil-usuarios-bloqueados'),
            icono: Icons.block_rounded,
            titulo: t.bloqueadosTitulo,
            detalle: t.bloqueadosDetalle,
            alToque: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BloqueosPantalla()),
            ),
          ),
        if (conSeguridad)
          FilaAjusteCampo(
            clave: const Key('perfil-eliminar-cuenta'),
            icono: Icons.delete_outline_rounded,
            destructiva: true,
            titulo: t.cuentaEliminarMiCuenta,
            detalle: t.cuentaAjustesEliminarDetalle,
            alToque: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    EliminarCuentaPantalla(alCerrarSesion: alCerrarSesion),
              ),
            ),
          ),
      ],
    );
  }
}

/// «Cerrar sesión» al pie del perfil: un grupo de una sola fila que pide
/// confirmación antes de salir. Es una fila y no un botón de contorno: un
/// `OutlinedButton` al final de la lista rompía el árbol de semántica al
/// cambiar el tema desde Apariencia.
class BotonCerrarSesionPerfil extends StatelessWidget {
  const BotonCerrarSesionPerfil({required this.alSalir, super.key});

  final VoidCallback alSalir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return GrupoFilasCampo(
      filas: [
        FilaAjusteCampo(
          clave: const Key('perfil-cerrar-sesion'),
          icono: Icons.logout_rounded,
          titulo: t.ajustesCerrarSesion,
          alToque: () => _confirmar(context),
        ),
      ],
    );
  }

  Future<void> _confirmar(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.ajustesCerrarSesionPregunta),
        content: Text(t.ajustesCerrarSesionAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.ajustesCancelar),
          ),
          TextButton(
            key: const Key('perfil-confirmar-salida'),
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: context.paleta.error),
            child: Text(t.ajustesCerrarSesion),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    // Por si quedó algo apilado sobre la navegación principal.
    Navigator.of(context).popUntil((ruta) => ruta.isFirst);
    alSalir();
  }
}

/// El estado de la cuenta, igual para cliente y proveedor: la insignia de la
/// cabecera del perfil. Cada app mapea el suyo a [EstadoCuentaPerfil].
enum EstadoCuentaPerfil { aprobado, pendiente, suspendido, rechazado }

class InsigniaEstadoPerfil extends StatelessWidget {
  const InsigniaEstadoPerfil({required this.estado, super.key});

  final EstadoCuentaPerfil estado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (icono, etiqueta) = switch (estado) {
      EstadoCuentaPerfil.aprobado => (
        Icons.verified_rounded,
        t.perfilEstadoAprobado,
      ),
      EstadoCuentaPerfil.pendiente => (
        Icons.hourglass_top_rounded,
        t.perfilEstadoEnRevision,
      ),
      EstadoCuentaPerfil.rechazado => (
        Icons.cancel_outlined,
        t.perfilEstadoRechazado,
      ),
      EstadoCuentaPerfil.suspendido => (
        Icons.pause_circle_outline_rounded,
        t.perfilEstadoSuspendido,
      ),
    };
    return InsigniaCabeceraCampo(
      key: const Key('perfil-insignia-estado'),
      intensa: estado == EstadoCuentaPerfil.aprobado,
      icono: icono,
      etiqueta: etiqueta,
      etiquetaSemantica: t.uiEstado(etiqueta),
    );
  }
}

/// «Verificación»: la fila que lleva a subir lo que pide la aprobación
/// (selfie y documento, o los documentos del proveedor). Mismo sitio, clave e
/// ícono en las dos apps; el título y la pantalla son de cada una.
class FilaVerificacionPerfil extends StatelessWidget {
  const FilaVerificacionPerfil({
    required this.titulo,
    required this.detalle,
    required this.alToque,
    super.key,
  });

  final String titulo;
  final String detalle;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) => FilaAjusteCampo(
    clave: const Key('perfil-verificacion'),
    icono: Icons.verified_user_outlined,
    titulo: titulo,
    detalle: detalle,
    alToque: alToque,
  );
}

/// «Calificaciones» del grupo «Actividad»: misma fila, ícono y rótulo en las
/// dos apps; el detalle y la pantalla los pone cada una.
class FilaCalificacionesPerfil extends StatelessWidget {
  const FilaCalificacionesPerfil({
    required this.detalle,
    required this.alToque,
    super.key,
  });

  final String detalle;
  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) => FilaAjusteCampo(
    clave: const Key('perfil-calificaciones'),
    icono: Icons.star_outline_rounded,
    titulo: AppLocalizations.of(context).perfilUxCalificacionesTitulo,
    detalle: detalle,
    alToque: alToque,
  );
}

/// «Mis datos»: la fila que abre la pantalla de datos de la cuenta; la
/// pantalla es de cada app, la fila es la misma.
class FilaMisDatosPerfil extends StatelessWidget {
  const FilaMisDatosPerfil({required this.alToque, super.key});

  final VoidCallback alToque;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FilaAjusteCampo(
      clave: const Key('perfil-mis-datos'),
      icono: Icons.person_outline_rounded,
      titulo: t.misDatosFilaTitulo,
      detalle: t.misDatosFilaDetalle,
      alToque: alToque,
    );
  }
}
