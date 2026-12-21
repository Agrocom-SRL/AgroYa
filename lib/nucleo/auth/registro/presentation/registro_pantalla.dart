import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/campo_otro_contacto.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/codigo_celular_vista.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/paso_celular_vista.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/paso_nombre_vista.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/presentation/lienzo_acceso.dart';
import 'package:agroya/nucleo/auth/presentation/tarjeta_paso_acceso.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_cubit.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/nucleo/legal/presentation/bloque_legal_registro.dart';
import 'package:agroya/nucleo/legal/presentation/legal_cubit.dart';
import 'package:agroya/nucleo/marketplace/ui/aviso_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Registro con el contacto verificado, sin usuario ni contraseña
/// (ADR 0045), común a las dos apps (ADR 0060, fase 1c): nombre con la
/// empresa opcional, la mayoría de edad y la aceptación legal (la
/// aceptación va antes de pedir datos, ADR 0099 A.4), el contacto, el código
/// y la creación de la cuenta, un paso por pantalla. Después, los pasos
/// propios de la app (`ContenidoRegistro.pasosTrasCrearCuenta`: el dron y
/// sus fotos en el operador). El servidor decide todo; la pantalla solo
/// muestra el estado del [RegistroCubit] y entrega la sesión en [alEntrar].
/// «Atrás» retrocede un paso; en el primero, [alVolver].
///
/// Lo que cambia de una app a otra lo lee de `ConfiguracionDeApp`.
///
/// [RegistroPantalla.entrada] es la entrada (ADR 0045, etapa 3): pide
/// primero el contacto, verifica el código y abre la sesión; si no tiene
/// cuenta, pide el nombre y la crea con la misma verificación.
class RegistroPantalla<S extends SesionDeAcceso> extends StatefulWidget {
  const RegistroPantalla({
    required this.acceso,
    required this.alEntrar,
    required VoidCallback this.alVolver,
    this.prerregistro = const PrerregistroStore(),
    this.editarNombre = false,
    this.ahora,
    super.key,
  }) : entrar = false,
       alCrearCuenta = null,
       nota = null;

  const RegistroPantalla.entrada({
    required this.acceso,
    required this.alEntrar,
    this.alCrearCuenta,
    this.alVolver,
    this.nota,
    this.prerregistro = const PrerregistroStore(),
    this.ahora,
    super.key,
  }) : entrar = true,
       editarNombre = false;

  final AccesoRepositorio<S, Object?> acceso;

  /// La cuenta existe y la sesión está abierta (tras los pasos propios de
  /// la app, si la cuenta se acaba de crear).
  final ValueChanged<S> alEntrar;

  /// Sale del registro (a la entrada) o de la entrada (a la portada).
  final VoidCallback? alVolver;

  /// Entrada por el contacto en lugar del registro.
  final bool entrar;

  /// Entrada: abre el registro. Sin él no se ofrece «Crear cuenta».
  final VoidCallback? alCrearCuenta;

  /// Entrada: aviso sobre el título (p. ej. sesión vencida).
  final String? nota;

  final PrerregistroStore prerregistro;

  /// Retoma un registro a medias por el nombre guardado («Editar»).
  final bool editarNombre;

  /// Reloj de las cuentas regresivas del código (pruebas y goldens lo fijan).
  final DateTime Function()? ahora;

  @override
  State<RegistroPantalla<S>> createState() => _RegistroPantallaState<S>();
}

class _RegistroPantallaState<S extends SesionDeAcceso>
    extends State<RegistroPantalla<S>> {
  late final ConfiguracionDeApp _configuracion = context
      .read<ConfiguracionDeApp>();
  late final RegistroCubit<S> _registro = RegistroCubit<S>(
    acceso: widget.acceso,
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

  /// La persona intentó seguir sin marcar las casillas.
  bool _intentado = false;

  /// Se retomó un registro a medias directo en el contacto: la aceptación
  /// no se guarda en el teléfono, así que las casillas se piden ahí.
  bool _legalEnContacto = false;

  /// La cuenta se creó y la app tiene pasos propios: se muestran antes de
  /// entrar.
  S? _creada;

  @override
  void initState() {
    super.initState();
    _registro.cargar().whenComplete(() {
      if (!mounted) return;
      final e = _registro.state;
      setState(() {
        _cargado = true;
        _legalEnContacto =
            !widget.entrar && e.paso == PasoRegistro.celular && !e.aceptado;
      });
    });
  }

  @override
  void dispose() {
    _codigo.close();
    _registro.close();
    super.dispose();
  }

  void _alCambiarPaso(BuildContext context, RegistroEstado<S> estado) {
    switch (estado.paso) {
      case PasoRegistro.listo:
        HapticaCampo.confirmacion();
        final sesion = estado.sesion;
        if (sesion == null) return;
        final pasos = _configuracion.registro.pasosTrasCrearCuenta;
        if (estado.cuentaCreada && pasos != null) {
          setState(() => _creada = sesion);
        } else {
          widget.alEntrar(sesion);
        }
      case PasoRegistro.codigo:
        // Con el contacto ya verificado (entrada sin cuenta) no se reenvía.
        if (!_registro.conToken) {
          _codigo.iniciar(estado.telefono, _configuracion.registro.app);
        }
      case PasoRegistro.nombre || PasoRegistro.celular:
        _codigo.cambiarNumero();
      case PasoRegistro.creando:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final creada = _creada;
    final pasos = _configuracion.registro.pasosTrasCrearCuenta;
    if (creada != null && pasos != null) {
      // La cuenta ya existe: no se vuelve a los datos.
      return PopScope(
        canPop: false,
        child: KeyedSubtree(
          key: const Key('registro-pasos-de-la-app'),
          child: pasos(context, () => widget.alEntrar(creada)),
        ),
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _registro),
        BlocProvider.value(value: _codigo),
      ],
      child: BlocConsumer<RegistroCubit<S>, RegistroEstado<S>>(
        listenWhen: (antes, ahora) =>
            antes.paso != ahora.paso &&
            !(antes.paso == PasoRegistro.codigo &&
                ahora.paso == PasoRegistro.creando) &&
            !(antes.paso == PasoRegistro.creando &&
                ahora.paso == PasoRegistro.codigo),
        listener: _alCambiarPaso,
        builder: (context, estado) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (salio, _) {
              if (salio || estado.enviando) return;
              if (widget.entrar) {
                if (estado.paso == PasoRegistro.celular && !estado.sinCuenta) {
                  widget.alVolver?.call();
                } else if (estado.sinCuenta &&
                    estado.paso == PasoRegistro.nombre) {
                  _registro.cambiarNumero();
                } else {
                  _registro.volver();
                }
              } else if (estado.paso == PasoRegistro.nombre) {
                widget.alVolver?.call();
              } else {
                _registro.volver();
              }
            },
            child: LienzoAcceso(
              rol: _configuracion.rol,
              foto: _configuracion.registro.foto,
              conVolver:
                  !widget.entrar ||
                  widget.alVolver != null ||
                  estado.paso != PasoRegistro.celular,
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

  String _clave(RegistroEstado<S> e) {
    if (!_cargado) return 'cargando';
    if (_sinVersiones(e)) return 'error-versiones';
    return switch (e.paso) {
      // La vista del código no se reconstruye al crear la cuenta: repetiría
      // el aviso de «verificado».
      PasoRegistro.creando || PasoRegistro.listo => 'codigo',
      final p => p.name,
    };
  }

  /// No hay versiones legales que mostrar: no se puede seguir sin ellas.
  /// La entrada no las necesita hasta crear una cuenta.
  bool _sinVersiones(RegistroEstado<S> e) =>
      !widget.entrar &&
      e.vigentes == null &&
      (e.falla == FallaRegistro.versionesNoDisponibles ||
          e.falla == FallaRegistro.sinConexion);

  /// Las casillas legales, con la falta marcada si ya se intentó seguir.
  Widget _legal(RegistroEstado<S> estado) => _Legal(
    estado: estado,
    mostrarFaltantes: _intentado,
    alCambiar: (v) => _registro.aceptar(
      mayorDeEdad: v.mayorDeEdad,
      terminos: v.legal,
      privacidad: v.legal,
    ),
    alReintentar: _registro.cargar,
  );

  Widget _cuerpo(BuildContext context, RegistroEstado<S> estado) {
    final l10n = AppLocalizations.of(context);
    if (!_cargado) {
      return _Progreso(texto: l10n.registroLegalCargando);
    }
    if (_sinVersiones(estado)) {
      final sinRed = estado.falla == FallaRegistro.sinConexion;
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
      PasoRegistro.nombre => PasoNombreVista(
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
        etiquetaEmpresa: _configuracion.registro.etiquetaEmpresa(l10n),
        alEmpresa: _registro.empresa,
        empresaInicial: estado.empresa,
        // La aceptación legal va en el primer paso, antes de pedir el
        // contacto (ADR 0099 A.4).
        antesDelBoton: _legal(estado),
        alContinuar: (nombre, apellido) {
          // Sin las casillas no se sigue: así nadie queda atascado después
          // de usar un código.
          if (!_registro.state.aceptado) {
            setState(() => _intentado = true);
            return;
          }
          _registro.confirmarNombre(nombre, apellido);
        },
      ),
      PasoRegistro.celular => _celular(context, estado),
      PasoRegistro.codigo ||
      PasoRegistro.creando ||
      PasoRegistro.listo => _codigoOCreando(context, estado),
    };
  }

  Widget _celular(BuildContext context, RegistroEstado<S> estado) {
    final l10n = AppLocalizations.of(context);
    if (widget.entrar && !estado.sinCuenta) {
      final nota = widget.nota;
      final alCrearCuenta = widget.alCrearCuenta;
      return PasoCelularVista(
        key: const Key('entrada-celular'),
        titulo: l10n.entradaCelularTitulo,
        apoyo: l10n.entradaCelularApoyo,
        telefonoInicial: estado.telefono,
        errorDelServidor: estado.falla == FallaRegistro.tokenInvalido
            ? l10n.entradaCelularTokenInvalido
            : null,
        encabezado: nota == null
            ? null
            : AvisoMarketplace(mensaje: nota, tono: TonoAviso.alerta),
        despuesDelBoton: alCrearCuenta == null
            ? null
            : TextButton(
                key: const Key('entrada-crear-cuenta'),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(
                    BotonPrincipalMarketplace.altoMinimo,
                  ),
                ),
                onPressed: alCrearCuenta,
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
      errorDelServidor: estado.falla == FallaRegistro.tokenInvalido
          ? l10n.registroCelularTokenInvalido
          : null,
      alVolver: _registro.volver,
      alIniciarSesion: widget.entrar
          ? _registro.cambiarNumero
          : widget.alVolver,
      antesDelBoton: _legalEnContacto ? _legal(estado) : null,
      alEnviar: (telefono) {
        // Sin las casillas no se verifica el contacto: así nadie queda
        // atascado después de usar un código.
        if (!estado.aceptado) {
          setState(() {
            _intentado = true;
            _legalEnContacto = true;
          });
          return;
        }
        _registro.confirmarCelular(telefono);
      },
    );
  }

  Widget _codigoOCreando(BuildContext context, RegistroEstado<S> estado) {
    final l10n = AppLocalizations.of(context);
    final creando = estado.paso == PasoRegistro.creando;
    final falla = estado.falla;
    final legalNueva =
        falla == FallaRegistro.versionLegalDesactualizada ||
        falla == FallaRegistro.aceptacionIncompleta;
    final Widget? panel;
    if (creando || estado.paso == PasoRegistro.listo) {
      panel = _Progreso(texto: l10n.envioCreandoCuenta);
    } else if (legalNueva) {
      panel = _LegalNueva(
        estado: estado,
        cambiaron: falla == FallaRegistro.versionLegalDesactualizada,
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
        tono: falla == FallaRegistro.desconocida
            ? TonoAviso.error
            : TonoAviso.alerta,
        icono: falla == FallaRegistro.sinConexion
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

  String _mensajeDeFalla(AppLocalizations l10n, RegistroEstado<S> e) {
    return switch (e.falla) {
      FallaRegistro.sinConexion => l10n.cuentaFallaSinConexion,
      FallaRegistro.demasiadosIntentos => _espera(l10n, e.esperaSegundos),
      FallaRegistro.noDisponible => l10n.codigoCelularCanalNoDisponible,
      FallaRegistro.tokenInvalido => l10n.registroCelularTokenInvalido,
      FallaRegistro.versionesNoDisponibles => l10n.registroLegalError,
      FallaRegistro.cuentaDeshabilitada =>
        l10n.entradaCelularCuentaDeshabilitada,
      FallaRegistro.telefonoEnConflicto =>
        l10n.entradaCelularTelefonoEnConflicto,
      FallaRegistro.cuentaAjena => l10n.entradaCelularCuentaAjena,
      _ => l10n.cuentaFallaDesconocida,
    };
  }

  /// Reintentar con el mismo contacto no cambia la respuesta del servidor.
  bool _sinSalida(FallaRegistro f) =>
      f == FallaRegistro.cuentaDeshabilitada ||
      f == FallaRegistro.telefonoEnConflicto ||
      f == FallaRegistro.cuentaAjena;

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

  final RegistroEstado<SesionDeAcceso> estado;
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

  final RegistroEstado<SesionDeAcceso> estado;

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
