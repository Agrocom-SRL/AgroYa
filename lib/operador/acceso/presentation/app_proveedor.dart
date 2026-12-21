import 'package:flutter/material.dart';
import 'package:agroya/nucleo/ui/componentes/barras_sistema_campo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/puerta_acceso.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_app.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart'
    show RolApp;
import 'package:agroya/nucleo/version/presentation/compuerta_version.dart';
import 'package:agroya/nucleo/version/presentation/version_cubit.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/entrada_celular_pantalla.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';

/// La app real de `operador`: la puerta de acceso común ([PuertaAcceso],
/// ADR 0060 fase 1b) y, con sesión, la superficie que arma [construirShell]. Los repositorios van por
/// encima del `Navigator` para que las rutas apiladas los hereden.
class AppProveedor extends StatelessWidget {
  const AppProveedor({
    required this.proveedor,
    required this.acceso,
    required this.selectorImagen,
    required this.construirShell,
    this.permiteRegistro = true,
    this.version,
    super.key,
  });

  final DependenciasProveedor proveedor;
  final DependenciasAccesoProveedor acceso;
  final SelectorImagen selectorImagen;

  /// Versión mínima y recomendada (ADR 0099); nulo en demo y pruebas.
  final VersionCubit? version;
  final bool permiteRegistro;

  /// Arma la navegación del flavor; recibe cómo cerrar la sesión.
  final Widget Function(BuildContext, VoidCallback alSalir) construirShell;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AccesoOperador>.value(value: acceso.acceso),
        RepositoryProvider<RegistroDronesRepositorio>.value(
          value: acceso.registroDrones,
        ),
        RepositoryProvider<SelectorImagen>.value(value: selectorImagen),
      ],
      child: TemaVisualApp(
        predeterminado: ModoVisualCampo.claro,
        construir: (context, tema) => MaterialApp(
          title: 'AgroYa Operador',
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          debugShowCheckedModeBanner: false,
          theme: tema.claro,
          darkTheme: tema.oscuro,
          themeMode: tema.modo,
          builder: (context, child) => BarrasSistemaCampo(
            child: CompuertaVersion(
              cubit: version,
              rol: RolApp.operador,
              child: ProveedorBusDeCambios(
                crearPuente: proveedor.crearPuenteSocket,
                child: proveedor.proveer(child: child!),
              ),
            ),
          ),
          home: PuertaAcceso<SesionProveedor>(
            acceso: acceso.acceso,
            nota: acceso.nota,
            sesionExpirada: acceso.sesionExpirada,
            entrada: (context, control) => EntradaCelularOperadorPantalla(
              control: control,
              permiteRegistro: permiteRegistro,
            ),
            // El alta se apila sobre la entrada por celular: cerrarla
            // vuelve a la entrada, no a la portada.
            abrirRegistro: permiteRegistro
                ? (context, control) => abrirRegistro(
                    context,
                    telefono: control.telefono,
                    token: control.token,
                    alRegistrado: control.alRegistrado,
                  )
                : null,
            dentro: (context, sesion) => construirShell(
              context,
              () =>
                  context.read<ArranqueCubit<SesionProveedor>>().cerrarSesion(),
            ),
          ),
        ),
      ),
    );
  }
}
