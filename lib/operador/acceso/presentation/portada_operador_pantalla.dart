import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/colores_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/componentes/hoja_inferior_campo.dart';
import 'package:agroya/nucleo/ui/componentes/lista_de_capacidades.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/sobre_foto_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';

/// Ancho máximo del bloque de texto y acciones en pantallas amplias (iPad):
/// la foto ocupa todo el ancho y el texto queda en una columna legible.
const double _anchoMaximoTexto = 560;

/// En pantallas bajas la marca y el lema no crecen más de este factor, por
/// grande que sea la letra del sistema: así dejan ver la foto y el lema no
/// se corta bajo la marca (el mismo criterio de la portada del cliente). Los
/// botones y el enlace sí siguen el ajuste completo.
const double _alturaPantallaBaja = 700;
const double _escalaMaximaTextoPantallaBaja = 1.3;

/// Portada de la app del operador, antes del ingreso, con el lenguaje de la
/// portada del cliente: la foto de un dron fumigando a sangre, la marca
/// «AgroYa» con el distintivo «Operador» arriba y, al pie, el lema y las
/// acciones al alcance del pulgar («Ingresar» y «Soy operador y quiero
/// registrarme»), con objetivos de 56 dp. «Qué puedes hacer como operador»
/// abre la lista de capacidades en una hoja.
///
/// Todo texto va sobre un velo de 75 % o más ([SobreFotoCampo.veloMarcaAaa],
/// [SobreFotoCampo.veloTextoAaa]): AAA aun sobre la zona más clara de la
/// foto. Es la misma en claro y en oscuro (la foto manda). Con el texto
/// grande, el bloque del pie se desplaza y la marca queda fija.
class PortadaOperadorPantalla extends StatelessWidget {
  const PortadaOperadorPantalla({
    required this.alEntrar,
    this.alRegistrarse,
    super.key,
  });

  final VoidCallback alEntrar;

  /// Si es nulo (registro cerrado en este build) no se ofrece el alta.
  final VoidCallback? alRegistrarse;

  void _verCapacidades(BuildContext context) => mostrarHojaInferiorCampo<void>(
    context: context,
    builder: (_) => const ListaDeCapacidades(rol: RolApp.operador),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final tema = context.temaCampo;
    final estiloBoton = texto.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Íconos claros de la barra de estado: arriba siempre hay velo oscuro.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ColoresCampo.fondoProfundo,
        body: LayoutBuilder(
          builder: (context, c) {
            final margen = EspaciadoCampo.margenLateral(c.maxWidth);
            final lateral = c.maxWidth > _anchoMaximoTexto + margen * 2
                ? (c.maxWidth - _anchoMaximoTexto) / 2
                : margen;
            final ancha = c.maxWidth > c.maxHeight;
            final escalaSistema = MediaQuery.textScalerOf(context);
            final escala = c.maxHeight < _alturaPantallaBaja
                ? escalaSistema.clamp(
                    maxScaleFactor: _escalaMaximaTextoPantallaBaja,
                  )
                : escalaSistema;
            final marca = DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: SobreFotoCampo.veloMarcaAaa,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    lateral,
                    EspaciadoCampo.l,
                    lateral,
                    EspaciadoCampo.l,
                  ),
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: escala),
                    child: const EncabezadoDeMarca(
                      rol: RolApp.operador,
                      sobreFoto: true,
                    ),
                  ),
                ),
              ),
            );
            final pie = DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: SobreFotoCampo.veloTextoAaa,
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    lateral,
                    EspaciadoCampo.s,
                    lateral,
                    EspaciadoCampo.l,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.portadaOperadorLema,
                        textScaler: escala,
                        style: texto.headlineMedium?.copyWith(
                          color: SobreFotoCampo.texto,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('portada-operador-capacidades'),
                          onPressed: () => _verCapacidades(context),
                          icon: const Icon(Icons.info_outline_rounded),
                          label: Text(l10n.capacidadesTituloOperador),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(
                              ObjetivoTactilCampo.guantes,
                              ObjetivoTactilCampo.guantes,
                            ),
                            foregroundColor: SobreFotoCampo.texto,
                            textStyle: estiloBoton,
                          ),
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                      BotonPrincipalMarketplace(
                        key: const Key('portada-operador-entrar'),
                        texto: l10n.proveedorAccesoEntrar,
                        alto: ObjetivoTactilCampo.guantes,
                        onPressed: alEntrar,
                      ),
                      if (alRegistrarse != null) ...[
                        const SizedBox(height: EspaciadoCampo.m),
                        OutlinedButton(
                          key: const Key('portada-operador-registro'),
                          onPressed: alRegistrarse,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              ObjetivoTactilCampo.guantes,
                            ),
                            foregroundColor: SobreFotoCampo.texto,
                            side: BorderSide(
                              color: SobreFotoCampo.texto,
                              width: tema.bordeBotonSecundario,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                tema.radioBotonSecundario,
                              ),
                            ),
                            textStyle: estiloBoton,
                          ),
                          child: Text(
                            l10n.proveedorAccesoSoyOperadorQuieroRegistrarme,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  ancha
                      ? ImagenesCampo.portadaOperadorAncha
                      : ImagenesCampo.portadaOperador,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    marca,
                    const _Fundido(haciaAbajo: true),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: SingleChildScrollView(
                          key: const Key('portada-operador-lista'),
                          reverse: true,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [const _Fundido(haciaAbajo: false), pie],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Franja sin texto que funde la foto con un velo AAA, para que el velo no
/// corte en seco.
class _Fundido extends StatelessWidget {
  const _Fundido({required this.haciaAbajo});

  /// Bajo la marca el velo se aclara hacia abajo; sobre el pie, al revés.
  final bool haciaAbajo;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: EspaciadoCampo.xxl,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: haciaAbajo ? Alignment.bottomCenter : Alignment.topCenter,
              end: haciaAbajo ? Alignment.topCenter : Alignment.bottomCenter,
              colors: SobreFotoCampo.fundidoAaa,
            ),
          ),
        ),
      ),
    );
  }
}
