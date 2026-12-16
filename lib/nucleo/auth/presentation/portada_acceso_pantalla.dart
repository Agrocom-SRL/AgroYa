import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/boton_principal_marketplace.dart';
import '../../ui/colores_campo.dart';
import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/componentes/hoja_inferior_campo.dart';
import '../../ui/componentes/lista_de_capacidades.dart';
import '../../ui/sobre_foto_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tokens_campo.dart';

/// Ancho máximo del bloque de texto y acciones en pantallas amplias (iPad):
/// la foto ocupa todo el ancho y el texto queda en una columna legible.
const double _anchoMaximoTexto = 560;

/// En pantallas bajas la marca y el lema no crecen más de este factor, por
/// grande que sea la letra del sistema: así dejan ver la foto y el lema no
/// se corta bajo la marca (el mismo criterio de la portada del cliente). Los
/// botones y el enlace sí siguen el ajuste completo.
const double _alturaPantallaBaja = 700;
const double _escalaMaximaTextoPantallaBaja = 1.3;

/// Lo que cambia la portada de una app a otra (ADR 0047): la foto, el lema y
/// el texto del alta. La estructura, los velos y las acciones son los mismos.
class ContenidoPortadaAcceso {
  const ContenidoPortadaAcceso({
    required this.rol,
    required this.imagen,
    required this.imagenAncha,
    required this.lema,
    required this.registrarse,
  });

  final RolApp rol;

  /// Foto vertical a sangre y su versión apaisada (tableta o horizontal).
  final String imagen;
  final String imagenAncha;

  /// Textos ya traducidos.
  final String Function(AppLocalizations) lema;
  final String Function(AppLocalizations) registrarse;
}

/// Portada única de las dos apps antes del ingreso (ADR 0047): la foto de la
/// app a sangre, la marca «AgroYa» con su distintivo («Operador» o
/// «Cliente») arriba y, al pie, el lema y las acciones al alcance del pulgar
/// («Ingresar» y el alta), con objetivos de 56 dp. «Qué puedes hacer como…»
/// abre la lista de capacidades en una hoja. Cada app solo le pasa su
/// [contenido].
///
/// Todo texto va sobre un velo de 75 % o más ([SobreFotoCampo.veloMarcaAaa],
/// [SobreFotoCampo.veloTextoAaa]): AAA aun sobre la zona más clara de la
/// foto. Es la misma en claro y en oscuro (la foto manda). Con el texto
/// grande, el bloque del pie se desplaza y la marca queda fija.
class PortadaAccesoPantalla extends StatelessWidget {
  const PortadaAccesoPantalla({
    required this.contenido,
    required this.alEntrar,
    this.alRegistrarse,
    super.key,
  });

  final ContenidoPortadaAcceso contenido;
  final VoidCallback alEntrar;

  /// Si es nulo (registro cerrado en este build) no se ofrece el alta.
  final VoidCallback? alRegistrarse;

  void _verCapacidades(BuildContext context) => mostrarHojaInferiorCampo<void>(
    context: context,
    builder: (_) => ListaDeCapacidades(rol: contenido.rol),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rol = contenido.rol;
    final prefijo = 'portada-${rol.name}';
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
                    child: EncabezadoDeMarca(rol: rol, sobreFoto: true),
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
                        contenido.lema(l10n),
                        textScaler: escala,
                        style: texto.headlineMedium?.copyWith(
                          color: SobreFotoCampo.texto,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: Key('$prefijo-capacidades'),
                          onPressed: () => _verCapacidades(context),
                          icon: const Icon(Icons.info_outline_rounded),
                          label: Text(
                            rol == RolApp.operador
                                ? l10n.capacidadesTituloOperador
                                : l10n.capacidadesTituloCliente,
                          ),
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
                        key: Key('$prefijo-entrar'),
                        texto: l10n.proveedorAccesoEntrar,
                        alto: ObjetivoTactilCampo.guantes,
                        onPressed: alEntrar,
                      ),
                      if (alRegistrarse != null) ...[
                        const SizedBox(height: EspaciadoCampo.m),
                        OutlinedButton(
                          key: Key('$prefijo-registro'),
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
                            contenido.registrarse(l10n),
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
                  ancha ? contenido.imagenAncha : contenido.imagen,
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
                          key: Key('$prefijo-lista'),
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
