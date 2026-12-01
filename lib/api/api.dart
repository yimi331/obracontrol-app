import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config.dart';

/// Error que devuelve la API, ya con un mensaje para mostrar al usuario.
class ApiError implements Exception {
  ApiError(this.mensaje, {this.estado = 0, this.codigo, this.errores = const {}});

  final String mensaje;
  final int estado;
  /// "CAMBIAR_PASSWORD" o "ACEPTAR_POLITICA" (middleware cuenta.completa.api)
  final String? codigo;
  /// Errores por campo (validación de Laravel, código 422)
  final Map<String, List<String>> errores;

  bool get sinSesion => estado == 401;

  @override
  String toString() => mensaje;
}

/// Cliente HTTP de la API de ObraControl (/api/v1).
/// Agrega el token (Authorization: Bearer ...) y convierte los errores de
/// Laravel en [ApiError] con mensajes en español.
class Api {
  Api._();
  static final Api instancia = Api._();

  String? token;

  /// Se llama cuando el servidor responde 401 (token vencido o cerrado).
  void Function()? alPerderSesion;

  static const _espera = Duration(seconds: 20);

  Uri _uri(String ruta) => Uri.parse('${Config.apiUrl}/$ruta');

  Map<String, String> get _cabeceras => {
        'Accept': 'application/json',
        // ngrok gratis muestra una página de aviso a los navegadores; esto la salta
        'ngrok-skip-browser-warning': '1',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> get(String ruta) => _enviar(() => http.get(_uri(ruta), headers: _cabeceras));

  Future<dynamic> post(String ruta, [Map<String, dynamic>? datos]) => _enviar(() => http.post(
        _uri(ruta),
        headers: {..._cabeceras, 'Content-Type': 'application/json'},
        body: jsonEncode(datos ?? {}),
      ));

  Future<dynamic> put(String ruta, Map<String, dynamic> datos) => _enviar(() => http.put(
        _uri(ruta),
        headers: {..._cabeceras, 'Content-Type': 'application/json'},
        body: jsonEncode(datos),
      ));

  /// Envío con archivos (fotos de avances, adjuntos de novedades y solicitudes).
  /// Los archivos van como archivos[] igual que en la web.
  /// [campoArchivo] cambia el nombre del campo (ej. "certificado" en el registro de empresa).
  Future<dynamic> multipart(String ruta, Map<String, String> campos, List<XFile> archivos,
      {String campoArchivo = 'archivos[]'}) {
    return _enviar(() async {
      final req = http.MultipartRequest('POST', _uri(ruta))
        ..headers.addAll(_cabeceras)
        ..fields.addAll(campos);
      for (final a in archivos) {
        req.files.add(http.MultipartFile.fromBytes(campoArchivo, await a.readAsBytes(), filename: a.name));
      }
      return http.Response.fromStream(await req.send());
    }, espera: const Duration(minutes: 3));
  }

  Future<dynamic> _enviar(Future<http.Response> Function() peticion, {Duration espera = _espera}) async {
    http.Response r;
    try {
      try {
        r = await peticion().timeout(espera);
        // 530/502: el túnel de antes ya no existe (el portátil se reinició)
        if ((r.statusCode == 530 || r.statusCode == 502) && await Config.descubrir()) {
          r = await peticion().timeout(espera);
        }
      } on TimeoutException {
        rethrow;
      } catch (_) {
        // Sin conexión con la dirección guardada: pregunta la dirección de hoy y reintenta una vez
        if (!await Config.descubrir()) rethrow;
        r = await peticion().timeout(espera);
      }
    } on TimeoutException {
      throw ApiError('El servidor tardó demasiado en responder. Revisa la conexión.');
    } catch (_) {
      throw ApiError(
        'No se pudo conectar con el servidor (${Config.apiUrl}).\n'
        'Revisa que el computador con ObraControl esté encendido y que la dirección '
        'sea correcta (botón ⚙ → «Por defecto»).',
      );
    }

    dynamic cuerpo;
    try {
      cuerpo = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      cuerpo = null;
    }

    if (r.statusCode >= 200 && r.statusCode < 300) return cuerpo;

    final mapa = cuerpo is Map<String, dynamic> ? cuerpo : <String, dynamic>{};
    final errores = <String, List<String>>{};
    if (mapa['errors'] is Map) {
      (mapa['errors'] as Map).forEach((k, v) => errores['$k'] = List<String>.from((v as List).map((e) => '$e')));
    }
    final mensaje = errores.isNotEmpty
        ? errores.values.first.first
        : switch (r.statusCode) {
            401 => 'Tu sesión terminó. Vuelve a iniciar sesión.',
            403 => mapa['message'] ?? 'No tienes permiso para hacer esto.',
            404 => 'No se encontró lo que buscabas.',
            413 => 'Los archivos pesan demasiado.',
            429 => 'Demasiados intentos. Espera un momento.',
            >= 500 => 'El servidor tuvo un error. Intenta de nuevo.',
            _ => mapa['message'] ?? 'Ocurrió un error (${r.statusCode}).',
          };

    final error = ApiError('$mensaje', estado: r.statusCode, codigo: mapa['codigo'] as String?, errores: errores);
    if (error.sinSesion && token != null) alPerderSesion?.call();
    throw error;
  }
}
