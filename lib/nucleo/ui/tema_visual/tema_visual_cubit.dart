import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../flavor.dart';
import '../../preferencias/preferencias_de_app.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';

/// Dónde se guarda el tema elegido. Es una preferencia de interfaz: no es un
/// secreto ni compite con los datos de sincronización (ver
/// `PreferenciasStore`), así que vive en `shared_preferences`.
abstract interface class AlmacenTemaVisual {
  /// El tema elegido, o `null` si la persona nunca eligió uno.
  Future<ModoVisualCampo?> leer();

  Future<void> guardar(ModoVisualCampo modo);
}

class AlmacenTemaVisualLocal implements AlmacenTemaVisual {
  AlmacenTemaVisualLocal([Future<SharedPreferences>? preferencias])
    : _preferencias = preferencias;

  final Future<SharedPreferences>? _preferencias;

  static const _clave = 'tema_visual';

  Future<SharedPreferences> get _prefs =>
      _preferencias ?? SharedPreferences.getInstance();

  @override
  Future<ModoVisualCampo?> leer() async {
    final valor = (await _prefs).getString(_clave);
    return ModoVisualCampo.values.asNameMap()[valor];
  }

  @override
  Future<void> guardar(ModoVisualCampo modo) async {
    await (await _prefs).setString(_clave, modo.name);
  }
}

/// Almacén en memoria para la demo y las pruebas.
class AlmacenTemaVisualMemoria implements AlmacenTemaVisual {
  AlmacenTemaVisualMemoria([this.modo]);

  ModoVisualCampo? modo;

  @override
  Future<ModoVisualCampo?> leer() async => modo;

  @override
  Future<void> guardar(ModoVisualCampo nuevo) async => modo = nuevo;
}

/// El tema que eligió la persona (Claro o Oscuro). `null` es «sin
/// elegir»: los dos flavors arrancan en claro. Se guarda en el teléfono y,
/// con sesión, también en el servidor (`/api/preferencias/app`, ADR 0099
/// punto 5): así el tema sigue a la cuenta en cualquier teléfono.
class TemaVisualCubit extends Cubit<ModoVisualCampo?> {
  TemaVisualCubit(this._almacen) : super(null);

  final AlmacenTemaVisual _almacen;
  PreferenciasDeAppRepositorio? _servidor;

  Future<void> cargar() async {
    try {
      final guardado = await _almacen.leer();
      if (!isClosed && guardado != null) emit(guardado);
    } on Object {
      // Sin preferencia legible, se queda el tema predeterminado.
    }
  }

  /// Con sesión: adopta el tema que la cuenta guardó en el servidor (manda
  /// sobre el del teléfono) y, desde ahí, cada elección se guarda también
  /// allá. Sin red se queda el del teléfono.
  Future<void> sincronizarCon(PreferenciasDeAppRepositorio servidor) async {
    _servidor = servidor;
    try {
      final remoto = await servidor.leerTema();
      if (isClosed || remoto == null || remoto == state) return;
      emit(remoto);
      await _almacen.guardar(remoto);
    } on Object {
      // Sin servidor se queda el tema del teléfono.
    }
  }

  Future<void> elegir(ModoVisualCampo modo) async {
    emit(modo);
    try {
      await _almacen.guardar(modo);
    } on Object {
      // El tema ya cambió en pantalla; si no se pudo guardar, vuelve a
      // preguntarse la próxima vez.
    }
    try {
      await _servidor?.guardarTema(modo);
    } on Object {
      // Sin red queda en este teléfono; el servidor lo recibe en la
      // próxima elección.
    }
  }
}

/// Lo que recibe `MaterialApp` para un tema elegido.
class ConfiguracionTema {
  const ConfiguracionTema({
    required this.claro,
    required this.oscuro,
    required this.modo,
  });

  final ThemeData claro;
  final ThemeData oscuro;
  final ThemeMode modo;

  /// Con [elegido] nulo se usa [predeterminado]; el tema es siempre el
  /// mismo para `theme` y `darkTheme`: no se sigue el modo oscuro del sistema.
  /// [flavor] elige la paleta clara y las medidas de componentes de la app.
  factory ConfiguracionTema.de({
    required ModoVisualCampo? elegido,
    required ModoVisualCampo predeterminado,
    Flavor flavor = Flavor.operador,
  }) {
    final tema = AgrocomThemeCampo.construir(
      modo: elegido ?? predeterminado,
      flavor: flavor,
    );
    return ConfiguracionTema(claro: tema, oscuro: tema, modo: ThemeMode.light);
  }
}
