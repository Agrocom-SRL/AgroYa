import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import '../../../nucleo/auth/cuenta/presentation/campo_otro_contacto.dart';
import '../../../nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart';
import '../../../nucleo/auth/cuenta/presentation/codigo_celular_vista.dart';
import '../../../nucleo/auth/cuenta/presentation/paso_celular_vista.dart';
import '../../../nucleo/auth/cuenta/presentation/paso_nombre_vista.dart';
import '../../../nucleo/auth/prerregistro_store.dart';
import '../../../nucleo/auth/presentation/tarjeta_paso_acceso.dart';
import '../../../nucleo/legal/domain/legal.dart';
import '../../../nucleo/legal/presentation/bloque_legal_registro.dart';
import '../../../nucleo/legal/presentation/legal_cubit.dart';
import '../../../nucleo/marketplace/ui/aviso_marketplace.dart';
import '../../../nucleo/marketplace/ui/boton_principal_marketplace.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/presentation/lienzo_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart'
    show RolApp;
import 'registro_celular_cubit.dart';

/// Registro del cliente con celular verificado, sin usuario ni contraseña
/// (ADR 0045): nombre, celular con las casillas legales, código de verificación y
/// creación de la cuenta, un paso por pantalla. El servidor decide todo; la
/// pantalla solo muestra el estado del [RegistroCelularCubit] y entrega la
/// sesión en [alEntrar]. «Atrás» retrocede un paso; en el primero, [alVolver].
///
/// [RegistroCelularPantalla.entrada] es la entrada del cliente (ADR 0045,
/// etapa 3): pide primero el celular, verifica el código y abre la sesión; si
/// el número no tiene cuenta, pide el nombre y la crea con la misma
/// verificación.
class RegistroCelularPantalla extends StatefulWidget {
  const RegistroCelularPantalla({
    required this.alEntrar,
    required VoidCallback this.alVolver,
    this.prerregistro = const PrerregistroStore(),
    this.editarNombre = false,
    this.ahora,
    super.key,
  }) : entrar = false,
       alCrearCuenta = null,
       nota = null;

  const RegistroCelularPantalla.entrada({
    required this.alEntrar,
    required VoidCallback this.alCrearCuenta,
    this.alVolver,
    this.nota,
    this.prerregistro = const PrerregistroStore(),
    this.ahora,
    super.key,
  }) : entrar = true,
       editarNombre = false;

  /// La cuenta ya existe y la sesión está abierta.
  final ValueChanged<SesionCliente> alEntrar;

  /// Sale del registro (a la entrada) o de la entrada (a la portada), como en
  /// el operador.
  final VoidCallback? alVolver;

  /// Entrada por celular en lugar del registro.
  final bool entrar;

  /// Entrada: abre el registro (nombre, celular y código).
  final VoidCallback? alCrearCuenta;

  /// Entrada: aviso sobre el título (p. ej. sesión vencida).
  final String? nota;

  final PrerregistroStore prerregistro;

  /// Retoma un registro a medias por el nombre guardado («Editar»).
  final bool editarNombre;

  /// Reloj de las cuentas regresivas del código (pruebas y goldens lo fijan).
  final DateTime Function()? ahora;

  @override
  State<RegistroCelularPantalla> createState() =>
      _RegistroCelularPantallaState();
}

class _RegistroCelularPantallaState extends State<RegistroCelularPantalla> {
  late final RegistroCelularCubit _registro = RegistroCelularCubit(
    acceso: context.read<AccesoRepositorio>(),
    legal: context.read<LegalRepositorio>(),
    prerregistro: widget.prerregistro,
    entrar: widget.entrar,
    editarNombre: widget.editarNombre,
  );
  late final CodigoCelularCubit _codigo = CodigoCelularCubit(
    repositorio: context.read<VerificacionCodigoRepositorio>(),
    ahora: widget.ahora,
  );

  bool _cargado = false;

  /// La persona intentó enviar el código sin marcar las casillas.
  bool _intentado = false;

  @override
  void initState() {
    super.initState();
    _registro.cargar().whenComplete(() {
      if (mounted) setState(() => _cargado = true);
    });
  }

  @override
  void dispose() {
    _codigo.close();
    _registro.close();
    super.dispose();
  }

  void _alCambiarPaso(BuildContext context, RegistroCelularEstado estado) {
    switch (estado.paso) {
      case PasoRegistroCelular.listo:
        HapticaCampo.confirmacion();
        // La cuenta nace con el celular verificado. Si [falta] trae el
        // documento o el correo, el perfil los pide ya dentro de la app.
        final sesion = estado.sesion;
        if (sesion != null) widget.alEntrar(sesion);
      case PasoRegistroCelular.codigo:
        // Con el celular ya verificado (entrada sin cuenta) no se reenvía.
        if (!_registro.conToken) {
          _codigo.iniciar(estado.telefono, AppCuenta.cliente);
        }
      case PasoRegistroCelular.nombre || PasoRegistroCelular.celular:
        _codigo.cambiarNumero();
      case PasoRegistroCelular.creando:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _registro),
        BlocProvider.value(value: _codigo),
      ],
      child: BlocConsumer<RegistroCelularCubit, RegistroCelularEstado>(
        listenWhen: (antes, ahora) =>
            antes.paso != ahora.paso &&
            !(antes.paso == PasoRegistroCelular.codigo &&
                ahora.paso == PasoRegistroCelular.creando) &&
            !(antes.paso == PasoRegistroCelular.creando &&
                ahora.paso == PasoRegistroCelular.codigo),
        listener: _alCambiarPaso,
        builder: (context, estado) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (salio, _) {
              if (salio || estado.enviando) return;
              if (widget.entrar) {
                if (estado.paso == PasoRegistroCelular.celular &&
                    !estado.sinCuenta) {
                  widget.alVolver?.call();
                } else if (estado.sinCuenta &&
                    estado.paso == PasoRegistroCelular.nombre) {
                  _registro.cambiarNumero();
                } else {
                  _registro.volver();
                }
              } else if (estado.paso == PasoRegistroCelular.nombre) {
                widget.alVolver?.call();
              } else {
                _registro.volver();
              }
            },
            child: LienzoAcceso(
              rol: RolApp.cliente,
              foto: ImagenesCampo.perfilCliente,
              conVolver:
                  !widget.entrar ||
                  widget.alVolver != null ||
                  estado.paso != PasoRegistroCelular.celular,
              desplazable: false,
              child: AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.rapida,
                ),
                switchInCurve: MovimientoCampo.entrada,
                switchOutCurve: MovimientoCampo.salida,
                layoutBuilder: (actual, anteriores) => Stack(
                  fit: StackFit.expand,
                  children: [...anteriores, ?actual],
                ),
                child: KeyedSubtree(
                  key: ValueKey(_clave(estado)),
                  child: _cuerpo(context, estado),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _clave(RegistroCelularEstado e) {
    if (!_cargado) return 'cargando';
    if (_sinVersiones(e)) return 'error-versiones';
    return switch (e.paso) {
      // La vista del código no se reconstruye al crear la cuenta: repetiría
      // el aviso de «verificado».
      PasoRegistroCelular.creando || PasoRegistroCelular.listo => 'codigo',
      final p => p.name,
    };
  }

  /// No hay versiones legales que mostrar: no se puede seguir sin ellas.
  /// La entrada no las necesita hasta crear una cuenta.
  bool _sinVersiones(RegistroCelularEstado e) =>
      !widget.entrar &&
      e.vigentes == null &&
      (e.falla == FallaRegistroCelular.versionesNoDisponibles ||
          e.falla == FallaRegistroCelular.sinConexion);

  Widget _cuerpo(BuildContext context, RegistroCelularEstado estado) {
    final l10n = AppLocalizations.of(context);
    if (!_cargado) {
      return _Progreso(texto: l10n.registroLegalCargando);
    }
    if (_sinVersiones(estado)) {
      final sinRed = estado.falla == FallaRegistroCelular.sinConexion;
      return _PanelFalla(
        mensaje: sinRed
            ? l10n.registroLegalSinConexion
            : l10n.registroLegalError,
        tono: TonoAviso.alerta,
        icono: sinRed ? Icons.wifi_off_rounded : null,
        alReintentar: _registro.cargar,
      );
    }
    return switch (estado.paso) {
      PasoRegistroCelular.nombre => PasoNombreVista(
        nombreInicial: estado.nombre,
        apellidoInicial: estado.apellido,
        // Entrada sin cuenta: el correo ya se verificó, así que el celular
        // de contacto (obligatorio, ADR 0053) se pide acá.
        otroContacto: estado.sinCuenta && estado.telefono.isNotEmpty
            ? otroDestinoDe(
                esCorreoDestino(estado.telefono)
                    ? DestinoAcceso.correo
                    : DestinoAcceso.celular,
              )
            : null,
        alOtroContacto: _registro.otroContacto,
        otroContactoInicial: estado.otroContacto,
        alCedula: _registro.cedula,
        cedulaInicial: estado.cedula,
        alContinuar: _registro.confirmarNombre,
      ),
      PasoRegistroCelular.celular => _celular(context, estado),
      PasoRegistroCelular.codigo ||
      PasoRegistroCelular.creando ||
      PasoRegistroCelular.listo => _codigoOCreando(context, estado),
    };
  }

  Widget _celular(BuildContext context, RegistroCelularEstado estado) {
    final l10n = AppLocalizations.of(context);
    if (widget.entrar && !estado.sinCuenta) {
      final nota = widget.nota;
      return PasoCelularVista(
        key: const Key('entrada-celular'),
        titulo: l10n.entradaCelularTitulo,
        apoyo: l10n.entradaCelularApoyo,
        telefonoInicial: estado.telefono,
        errorDelServidor: estado.falla == FallaRegistroCelular.tokenInvalido
            ? l10n.entradaCelularTokenInvalido
            : null,
        encabezado: nota == null
            ? null
            : AvisoMarketplace(mensaje: nota, tono: TonoAviso.alerta),
        despuesDelBoton: TextButton(
          key: const Key('entrada-crear-cuenta'),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(
              BotonPrincipalMarketplace.altoMinimo,
            ),
          ),
          onPressed: widget.alCrearCuenta,
          child: Text(l10n.entradaCelularCrearCuenta),
        ),
        alEnviar: _registro.confirmarCelular,
      );
    }
    return PasoCelularVista(
      telefonoInicial: estado.telefono,
      otroContactoInicial: estado.otroContacto,
      alOtroContacto: _registro.otroContacto,
      alCedula: _registro.cedula,
      cedulaInicial: estado.cedula,
      yaTieneCuenta: estado.yaTieneCuenta,
      errorDelServidor: estado.falla == FallaRegistroCelular.tokenInvalido
          ? l10n.registroCelularTokenInvalido
          : null,
      alVolver: _registro.volver,
      alIniciarSesion: widget.entrar
          ? _registro.cambiarNumero
          : widget.alVolver,
      antesDelBoton: _Legal(
        estado: estado,
        mostrarFaltantes: _intentado,
        alCambiar: (v) => _registro.aceptar(
          mayorDeEdad: v.mayorDeEdad,
          terminos: v.legal,
          privacidad: v.legal,
        ),
        alReintentar: _registro.cargar,
      ),
      alEnviar: (telefono) {
        // Sin las tres casillas no se verifica el celular: así nadie queda
        // atascado después de usar un código.
        if (!estado.aceptado) {
          setState(() => _intentado = true);
          return;
        }
        _registro.confirmarCelular(telefono);
      },
    );
  }

  Widget _codigoOCreando(BuildContext context, RegistroCelularEstado estado) {
    final l10n = AppLocalizations.of(context);
    final creando = estado.paso == PasoRegistroCelular.creando;
    final falla = estado.falla;
    final legalNueva =
        falla == FallaRegistroCelular.versionLegalDesactualizada ||
        falla == FallaRegistroCelular.aceptacionIncompleta;
    final Widget? panel;
    if (creando || estado.paso == PasoRegistroCelular.listo) {
      panel = _Progreso(texto: l10n.envioCreandoCuenta);
    } else if (legalNueva) {
      panel = _LegalNueva(
        estado: estado,
        cambiaron: falla == FallaRegistroCelular.versionLegalDesactualizada,
        alCambiar: (v) => _registro.aceptar(
          mayorDeEdad: v.mayorDeEdad,
          terminos: v.legal,
          privacidad: v.legal,
        ),
        alContinuar: _registro.reintentar,
        alReintentar: _registro.cargar,
      );
    } else if (falla != null) {
      panel = _PanelFalla(
        mensaje: _mensajeDeFalla(l10n, estado),
        tono: falla == FallaRegistroCelular.desconocida
            ? TonoAviso.error
            : TonoAviso.alerta,
        icono: falla == FallaRegistroCelular.sinConexion
            ? Icons.wifi_off_rounded
            : null,
        alReintentar: _registro.reintentar,
        alCambiarNumero: _registro.cambiarNumero,
        conReintentar: !_sinSalida(falla),
      );
    } else {
      panel = null;
    }
    return Stack(
      children: [
        // La vista del código sigue montada: reconstruirla repetiría el aviso
        // de «verificado» y volvería a crear la cuenta.
        Offstage(
          offstage: panel != null,
          child: DesplazableTarjetaAcceso(
            child: CodigoCelularVista(
              telefono: estado.telefono,
              ahora: widget.ahora,
              alVerificar: _registro.codigoVerificado,
              alCambiarNumero: _registro.cambiarNumero,
            ),
          ),
        ),
        ?panel,
      ],
    );
  }

  String _mensajeDeFalla(AppLocalizations l10n, RegistroCelularEstado e) {
    return switch (e.falla) {
      FallaRegistroCelular.sinConexion => l10n.cuentaFallaSinConexion,
      FallaRegistroCelular.demasiadosIntentos => _espera(
        l10n,
        e.esperaSegundos,
      ),
      FallaRegistroCelular.noDisponible => l10n.codigoCelularCanalNoDisponible,
      FallaRegistroCelular.tokenInvalido => l10n.registroCelularTokenInvalido,
      FallaRegistroCelular.versionesNoDisponibles => l10n.registroLegalError,
      FallaRegistroCelular.cuentaDeshabilitada =>
        l10n.entradaCelularCuentaDeshabilitada,
      FallaRegistroCelular.telefonoEnConflicto =>
        l10n.entradaCelularTelefonoEnConflicto,
      FallaRegistroCelular.cuentaAjena => l10n.entradaCelularCuentaAjena,
      _ => l10n.cuentaFallaDesconocida,
    };
  }

  /// Reintentar con el mismo número no cambia la respuesta del servidor.
  bool _sinSalida(FallaRegistroCelular f) =>
      f == FallaRegistroCelular.cuentaDeshabilitada ||
      f == FallaRegistroCelular.telefonoEnConflicto ||
      f == FallaRegistroCelular.cuentaAjena;

  String _espera(AppLocalizations l10n, int? segundos) {
    if (segundos == null || segundos <= 0) {
      return l10n.cuentaDemasiadosIntentosEspera;
    }
    return segundos >= 60
        ? l10n.codigoCelularDemasiadosMinutos((segundos / 60).ceil())
        : l10n.codigoCelularDemasiadosSegundos(segundos);
  }
}

/// Lo que cambió en las casillas: la de mayoría de edad y la única de
/// términos y privacidad.
typedef _CasillasLegales = ({bool mayorDeEdad, bool legal});

/// Casillas legales del paso del celular, con las versiones vigentes.
class _Legal extends StatelessWidget {
  const _Legal({
    required this.estado,
    required this.mostrarFaltantes,
    required this.alCambiar,
    required this.alReintentar,
  });

  final RegistroCelularEstado estado;
  final bool mostrarFaltantes;
  final ValueChanged<_CasillasLegales> alCambiar;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final legal = estado.aceptaTerminos && estado.aceptaPrivacidad;
    return BloqueLegalRegistro(
      estado: EstadoLegal(fase: FaseLegal.lista, vigentes: estado.vigentes),
      mayorDeEdad: estado.mayorDeEdad,
      aceptaLegal: legal,
      mostrarFaltantes: mostrarFaltantes,
      habilitado: !estado.enviando,
      alReintentar: alReintentar,
      alCambiarMayorDeEdad: (v) => alCambiar((mayorDeEdad: v, legal: legal)),
      alCambiarAceptaLegal: (v) =>
          alCambiar((mayorDeEdad: estado.mayorDeEdad, legal: v)),
    );
  }
}

/// `version_legal_desactualizada`: los textos cambiaron mientras se verificaba
/// el celular; se aceptan de nuevo y se reintenta con el mismo código.
class _LegalNueva extends StatefulWidget {
  const _LegalNueva({
    required this.estado,
    required this.cambiaron,
    required this.alCambiar,
    required this.alContinuar,
    required this.alReintentar,
  });

  final RegistroCelularEstado estado;

  /// Los textos cambiaron mientras se verificaba (si no, faltaba aceptarlos,
  /// como al crear la cuenta desde la entrada).
  final bool cambiaron;
  final ValueChanged<_CasillasLegales> alCambiar;
  final VoidCallback alContinuar;
  final VoidCallback alReintentar;

  @override
  State<_LegalNueva> createState() => _LegalNuevaState();
}

class _LegalNuevaState extends State<_LegalNueva> {
  bool _intentado = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estado = widget.estado;
    final legal = estado.aceptaTerminos && estado.aceptaPrivacidad;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BloqueLegalRegistro(
            estado: EstadoLegal(
              fase: FaseLegal.lista,
              vigentes: estado.vigentes,
              cambiaron: widget.cambiaron,
            ),
            mayorDeEdad: estado.mayorDeEdad,
            aceptaLegal: legal,
            mostrarFaltantes: _intentado,
            alReintentar: widget.alReintentar,
            alCambiarMayorDeEdad: (v) =>
                widget.alCambiar((mayorDeEdad: v, legal: legal)),
            alCambiarAceptaLegal: (v) =>
                widget.alCambiar((mayorDeEdad: estado.mayorDeEdad, legal: v)),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          BotonPrincipalMarketplace(
            key: const Key('registro-celular-continuar'),
            texto: l10n.cuentaContinuar,
            alto: BotonPrincipalMarketplace.altoMinimo,
            onPressed: () {
              if (!estado.aceptado) {
                setState(() => _intentado = true);
                return;
              }
              widget.alContinuar();
            },
          ),
        ],
      ),
    );
  }
}

/// Falla con su salida: «Reintentar» y, si aplica, «Cambiar número».
class _PanelFalla extends StatelessWidget {
  const _PanelFalla({
    required this.mensaje,
    required this.tono,
    required this.alReintentar,
    this.icono,
    this.alCambiarNumero,
    this.conReintentar = true,
  });

  final String mensaje;
  final TonoAviso tono;
  final IconData? icono;
  final VoidCallback alReintentar;
  final VoidCallback? alCambiarNumero;
  final bool conReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: AvisoMarketplace(mensaje: mensaje, tono: tono, icono: icono),
          ),
          if (conReintentar) ...[
            const SizedBox(height: EspaciadoCampo.l),
            BotonPrincipalMarketplace(
              key: const Key('registro-celular-reintentar'),
              texto: l10n.accesoReintentar,
              alto: BotonPrincipalMarketplace.altoMinimo,
              onPressed: alReintentar,
            ),
          ],
          if (alCambiarNumero != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            TextButton(
              key: const Key('registro-celular-cambiar-numero'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  BotonPrincipalMarketplace.altoMinimo,
                ),
              ),
              onPressed: alCambiarNumero,
              child: Text(l10n.codigoCelularCambiarNumero),
            ),
          ],
        ],
      ),
    );
  }
}

class _Progreso extends StatelessWidget {
  const _Progreso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: texto,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Flexible(
                  child: Text(
                    texto,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
