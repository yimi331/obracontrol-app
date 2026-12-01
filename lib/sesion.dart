import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/api.dart';

/// Usuario que inició sesión (respuesta de /me y del login).
class Usuario {
  Usuario(this.datos);
  final Map<String, dynamic> datos;

  int get id => datos['id_usuario'] as int;
  String get correo => datos['correo'] as String;
  String get rol => datos['rol'] as String? ?? '';
  String get nombre => datos['nombre'] as String? ?? correo;
  bool get debeCambiarPassword => datos['debe_cambiar_password'] == true;
  bool get politicaVigente => datos['politica_vigente'] == true;
  String get versionPolitica => '${datos['version_politica'] ?? '1.0'}';
  Map<String, dynamic>? get cliente => datos['cliente'] as Map<String, dynamic>?;
  Map<String, dynamic>? get trabajador => datos['trabajador'] as Map<String, dynamic>?;

  bool get esCliente => rol == 'CLIENTE';
  bool get esTrabajador => rol == 'TRABAJADOR' || rol == 'LIDER_OBRA';
  bool get esSuperAdmin => rol == 'SUPER_ADMIN';
  /// Cuenta corporativa: {razon_social, estado, motivo_rechazo}
  Map<String, dynamic>? get entidad => datos['entidad'] as Map<String, dynamic>?;

  String get nombreRol => switch (rol) {
        'CLIENTE' => 'Cliente',
        'TRABAJADOR' => 'Trabajador',
        'LIDER_OBRA' => 'Líder de obra',
        'ADMIN_ENTIDAD' => 'Empresa',
        'SUPER_ADMIN' => 'Super admin',
        _ => rol,
      };

  String get iniciales {
    final partes = nombre.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
    final txt = partes.map((p) => p[0].toUpperCase()).join();
    return txt.isEmpty ? 'OC' : txt;
  }
}

/// Estado de la sesión: token guardado en el teléfono y datos del usuario.
class Sesion extends ChangeNotifier {
  Sesion._();
  static final Sesion instancia = Sesion._();

  static const _llaveToken = 'token';

  Usuario? usuario;
  bool cargando = true;

  bool get activa => usuario != null;

  /// Al abrir la app: si hay token guardado, pide /me para seguir la sesión.
  Future<void> iniciar() async {
    Api.instancia.alPerderSesion = () => _limpiar();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_llaveToken);
    if (token != null) {
      Api.instancia.token = token;
      try {
        usuario = Usuario(await Api.instancia.get('me') as Map<String, dynamic>);
      } on ApiError catch (e) {
        if (e.sinSesion) await _limpiar(notificar: false);
      }
    }
    cargando = false;
    notifyListeners();
  }

  Future<void> entrar(String correo, String password) async {
    final r = await Api.instancia.post('auth/login', {
      'correo': correo.trim(),
      'password': password,
      'dispositivo': 'app-movil',
    }) as Map<String, dynamic>;
    await _guardar(r);
  }

  Future<void> registrarCliente(Map<String, dynamic> datos) async {
    final r = await Api.instancia.post('auth/registro-cliente', datos) as Map<String, dynamic>;
    await _guardar(r);
  }

  Future<void> _guardar(Map<String, dynamic> r) async {
    Api.instancia.token = r['token'] as String;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_llaveToken, Api.instancia.token!);
    usuario = Usuario(r['usuario'] as Map<String, dynamic>);
    notifyListeners();
  }

  /// Vuelve a pedir /me (después de cambiar la contraseña, aceptar la política...).
  Future<void> refrescar() async {
    usuario = Usuario(await Api.instancia.get('me') as Map<String, dynamic>);
    notifyListeners();
  }

  void actualizar(Map<String, dynamic> datos) {
    usuario = Usuario(datos);
    notifyListeners();
  }

  Future<void> salir() async {
    try {
      await Api.instancia.post('auth/logout');
    } catch (_) {
      // Si no hay conexión igual se cierra la sesión en el teléfono
    }
    await _limpiar();
  }

  Future<void> _limpiar({bool notificar = true}) async {
    Api.instancia.token = null;
    usuario = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_llaveToken);
    if (notificar) notifyListeners();
  }
}
