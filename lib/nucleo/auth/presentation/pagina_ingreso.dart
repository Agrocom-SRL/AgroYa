import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../flavor.dart';
import '../../marketplace/ui/aviso_marketplace.dart';
import '../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../ui/componentes/armazon_ondas_campo.dart';
import '../../ui/componentes/contenido_envio_campo.dart';
import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/sobre_foto_campo.dart';
import '../../ui/tema_campo.dart';
import '../../ui/tokens_campo.dart';

/// Claves de los controles del ingreso: cada app conserva las suyas para sus
/// pruebas; el diseño es el mismo.
class ClavesIngreso {
  const ClavesIngreso({
    required this.usuario,
    required this.contrasena,
    required this.ingresar,
    required this.recuperar,
    required this.registro,
  });

  final Key usuario;
  final Key contrasena;
  final Key ingresar;
  final Key recuperar;
  final Key registro;
}

/// Página de ingreso de las dos apps, sobre el armazón de ondas: la marca
/// arriba, el formulario al centro y, sobre la onda inferior, el enlace al
/// registro y la única acción («Ingresar»). Cliente y operador la componen
/// con los mismos estilos; solo cambian el distintivo, los textos y el alto
/// de los objetivos táctiles (por flavor). La lógica (cubit, llamadas) queda
/// en cada app.
class PaginaIngreso extends StatelessWidget {
  const PaginaIngreso({
    required this.rol,
    required this.claves,
    required this.formulario,
    required this.autovalidar,
    required this.usuario,
    required this.contrasena,
    required this.titulo,
    required this.subtitulo,
    required this.etiquetaUsuario,
    required this.etiquetaContrasena,
    required this.validarUsuario,
    required this.validarContrasena,
    required this.textoIngresar,
    required this.textoRegistro,
    required this.enviando,
    required this.enEspera,
    required this.alIngresar,
    required this.alRecuperar,
    this.alRegistrar,
    this.mensaje,
    this.tonoMensaje = TonoAviso.error,
    this.iconoMensaje,
    this.errorUsuario,
    this.errorContrasena,
    this.alEscribir,
    this.nota,
    super.key,
  });

  final RolApp rol;
  final ClavesIngreso claves;
  final GlobalKey<FormState> formulario;
  final bool autovalidar;
  final TextEditingController usuario;
  final TextEditingController contrasena;
  final String titulo;
  final String subtitulo;
  final String etiquetaUsuario;
  final String etiquetaContrasena;
  final FormFieldValidator<String> validarUsuario;
  final FormFieldValidator<String> validarContrasena;

  /// Texto del botón («Ingresar»).
  final String textoIngresar;

  /// Texto del enlace al registro («Regístrate»).
  final String textoRegistro;
  final bool enviando;

  /// Hay una operación en curso o la sesión ya está resuelta: sin toques.
  final bool enEspera;
  final VoidCallback alIngresar;
  final VoidCallback alRecuperar;

  /// Sin él no hay enlace al registro.
  final VoidCallback? alRegistrar;
  final String? mensaje;
  final TonoAviso tonoMensaje;
  final IconData? iconoMensaje;
  final String? errorUsuario;
  final String? errorContrasena;
  final ValueChanged<String>? alEscribir;
  final String? nota;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final alto = context.temaCampo.flavor == Flavor.cliente
        ? ObjetivoTactilCampo.minimo
        : ObjetivoTactilCampo.guantes;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    return ArmazonOndasCampo(
      cabecera: EncabezadoDeMarca(
        rol: rol,
        compacto: true,
        reducido: ampliado,
        sobreNaranja: true,
      ),
      cuerpo: Form(
        key: formulario,
        autovalidateMode: autovalidar
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(titulo, style: texto.headlineMedium),
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                subtitulo,
                style: texto.bodyLarge?.copyWith(color: paleta.textoSecundario),
              ),
              const SizedBox(height: EspaciadoCampo.xl),
              AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                switchInCurve: MovimientoCampo.entrada,
                switchOutCurve: MovimientoCampo.salida,
                child: mensaje == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        key: ValueKey(mensaje),
                        padding: const EdgeInsets.only(
                          bottom: EspaciadoCampo.l,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: AvisoMarketplace(
                            mensaje: mensaje!,
                            tono: tonoMensaje,
                            icono: iconoMensaje,
                          ),
                        ),
                      ),
              ),
              CampoFormularioMarketplace(
                key: claves.usuario,
                estilo: EstiloCampo.contorno,
                icono: Icons.person_outline_rounded,
                etiqueta: etiquetaUsuario,
                controller: usuario,
                enabled: !enviando,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                validator: validarUsuario,
                errorServidor: errorUsuario,
                onChanged: alEscribir,
              ),
              const SizedBox(height: EspaciadoCampo.l),
              CampoFormularioMarketplace(
                key: claves.contrasena,
                estilo: EstiloCampo.contorno,
                icono: Icons.lock_outline_rounded,
                etiqueta: etiquetaContrasena,
                controller: contrasena,
                enabled: !enviando,
                obscureText: true,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: validarContrasena,
                errorServidor: errorContrasena,
                onChanged: alEscribir,
                onFieldSubmitted: (_) => alIngresar(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: claves.recuperar,
                  onPressed: enviando ? null : alRecuperar,
                  style: TextButton.styleFrom(
                    minimumSize: Size(ObjetivoTactilCampo.minimo, alto),
                    foregroundColor: paleta.acentoTexto,
                    textStyle: texto.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(l10n.cuentaOlvideContrasena),
                ),
              ),
              if (ampliado && alRegistrar != null)
                Padding(
                  padding: const EdgeInsets.only(top: EspaciadoCampo.s),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.accesoNoTienesCuenta,
                        style: texto.bodyMedium?.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                      TextButton(
                        key: claves.registro,
                        onPressed: enviando ? null : alRegistrar,
                        style: TextButton.styleFrom(
                          minimumSize: Size(ObjetivoTactilCampo.minimo, alto),
                          foregroundColor: paleta.acentoTexto,
                          textStyle: texto.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: Text(textoRegistro),
                      ),
                    ],
                  ),
                ),
              if (nota != null) ...[
                const SizedBox(height: EspaciadoCampo.l),
                AvisoMarketplace(mensaje: nota!),
              ],
            ],
          ),
        ),
      ),
      pie: Row(
        children: [
          if (alRegistrar != null && !ampliado)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.accesoNoTienesCuenta,
                    style: texto.bodyMedium?.copyWith(
                      color: ArmazonOndasCampo.tinta,
                    ),
                  ),
                  TextButton(
                    key: claves.registro,
                    onPressed: enviando ? null : alRegistrar,
                    style: TextButton.styleFrom(
                      minimumSize: Size(ObjetivoTactilCampo.minimo, alto),
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      foregroundColor: ArmazonOndasCampo.tinta,
                      textStyle: texto.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    child: Text(textoRegistro),
                  ),
                ],
              ),
            )
          else if (!ampliado)
            const Spacer(),
          if (!ampliado) const SizedBox(width: EspaciadoCampo.l),
          _EnAncho(
            ancho: ampliado,
            child: semanticaDeEnvio(
              context,
              enviando: enviando,
              textoEnviando: l10n.envioIngresando,
              child: FilledButton(
                key: claves.ingresar,
                onPressed: enEspera ? null : alIngresar,
                style: FilledButton.styleFrom(
                  minimumSize: Size(ampliado ? double.infinity : 144, alto),
                  backgroundColor: SobreFotoCampo.texto,
                  foregroundColor: ArmazonOndasCampo.tinta,
                  disabledBackgroundColor: enviando
                      ? SobreFotoCampo.texto
                      : SobreFotoCampo.texto.withValues(alpha: 0.6),
                  disabledForegroundColor: enviando
                      ? ArmazonOndasCampo.tinta
                      : ArmazonOndasCampo.tinta.withValues(alpha: 0.7),
                  textStyle: texto.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: ContenidoEnvioCampo(
                  enviando: enviando,
                  textoEnviando: l10n.envioIngresando,
                  color: ArmazonOndasCampo.tinta,
                  child: Text(textoIngresar, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Con el texto muy ampliado el botón ocupa todo el ancho de la onda.
class _EnAncho extends StatelessWidget {
  const _EnAncho({required this.ancho, required this.child});

  final bool ancho;
  final Widget child;

  @override
  Widget build(BuildContext context) => ancho
      ? Expanded(
          child: SizedBox(width: double.infinity, child: child),
        )
      : child;
}
