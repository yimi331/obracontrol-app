import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Dirección del servidor Laravel (la API de ObraControl).
///
/// Orden de prioridad:
///   1. La que el usuario guardó en la app (botón ⚙ del login).
///   2. La que se pasa al compilar:  --dart-define=API_URL=http://192.168.1.75:8000/api/v1
///   3. Una por defecto:
///        - Navegador (Edge/Chrome) en el mismo PC → http://localhost:8000/api/v1
///        - Emulador de Android                    → http://10.0.2.2:8000/api/v1
///          (10.0.2.2 es el "localhost" del PC visto desde el emulador)
///
/// En un celular real hay que usar la IP del PC (ipconfig → Dirección IPv4)
/// y el PC y el celular deben estar en la misma red Wi-Fi.
class Config {
  static const _llave = 'api_url';
  static const _desdeCompilacion = String.fromEnvironment('API_URL');

  static String get porDefecto {
    if (_desdeCompilacion.isNotEmpty) return _desdeCompilacion;
    if (kIsWeb) {
      // Versión rápida: la sirve el mismo Laravel en /app/ → la API está en el mismo servidor
      // (sirve igual en localhost:8000/app/ que en 192.168.1.75:8000/app/ desde el celular).
      if (Uri.base.path.startsWith('/app/')) return '${Uri.base.origin}/api/v1';
      return 'http://localhost:8000/api/v1';
    }
    return 'http://10.0.2.2:8000/api/v1';
  }

  static String _actual = porDefecto;
  static String get apiUrl => _actual;

  /// Guarda también la dirección por defecto de ese momento: si se instala
  /// un APK nuevo con otra dirección, la guardada antes ya no aplica.
  static const _llaveBase = 'api_url_base';

  static Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final guardada = prefs.getString(_llave);
    final vigente = guardada != null && prefs.getString(_llaveBase) == porDefecto && esValida(guardada);
    if (vigente) {
      _actual = guardada;   // la escribió el usuario en el botón ⚙
      return;
    }
    _actual = prefs.getString(_llaveDescubierta) ?? porDefecto;
    await descubrir();
  }

  // ---- Dirección automática ----
  // El portátil cambia de dirección de internet cada vez que se prende.
  // Al arrancar, iniciar_obracontrol.ps1 la publica en un buzón de ntfy.sh
  // con nombre aleatorio, y la app la lee de ahí.
  static const _buzon = String.fromEnvironment('BUZON');
  static const _llaveDescubierta = 'api_url_descubierta';
  static bool get automatica => _buzon.isNotEmpty && !kIsWeb;

  /// Lee la dirección de hoy. Devuelve true si cambió.
  static Future<bool> descubrir() async {
    if (!automatica) return false;
    try {
      final r = await http
          .get(Uri.parse('https://ntfy.sh/$_buzon/json?poll=1&since=all'))
          .timeout(const Duration(seconds: 6));
      if (r.statusCode != 200) return false;
      String? ultima;
      for (final linea in const LineSplitter().convert(r.body)) {
        final m = jsonDecode(linea);
        if (m is Map && m['event'] == 'message' && m['message'] is String) ultima = m['message'];
      }
      if (ultima == null) return false;
      final url = normalizar(ultima);
      if (!esValida(url) || url == _actual) return false;
      _actual = url;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_llaveDescubierta, url);
      return true;
    } catch (_) {
      return false;   // sin internet o buzón caído: se queda con la que tenía
    }
  }

  /// Botón «Automática» del ⚙: olvida la dirección escrita a mano.
  static Future<void> usarAutomatica() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_llave);
    _actual = prefs.getString(_llaveDescubierta) ?? porDefecto;
    await descubrir();
  }

  /// Descarta direcciones a medio escribir, como "http://.trycloudflare.com".
  static bool esValida(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return host.isNotEmpty && !host.startsWith('.') && !host.endsWith('.') && !host.contains('..');
  }

  /// Acepta "192.168.1.75", "192.168.1.75:8000", "http://..." y le agrega lo que falte.
  static String normalizar(String texto) {
    var url = texto.trim();
    if (url.isEmpty) return porDefecto;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      // IP o localhost → el PC en la misma red (http). Un nombre como
      // algo.trycloudflare.com → túnel de internet (https).
      final local = RegExp(r'^(localhost|\d{1,3}(\.\d{1,3}){3})(:|/|$)').hasMatch(url);
      url = '${local ? 'http' : 'https'}://$url';
    }
    url = url.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(url);
    if (!uri.hasPort && uri.scheme == 'http') url = url.replaceFirst(uri.host, '${uri.host}:8000');
    if (!url.endsWith('/api/v1')) url = '$url/api/v1';
    return url;
  }

  static Future<void> guardar(String url) async {
    _actual = normalizar(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_llave, _actual);
    await prefs.setString(_llaveBase, porDefecto);
  }
}
