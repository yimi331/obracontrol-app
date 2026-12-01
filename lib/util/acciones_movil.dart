import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'formato.dart';

/// Funciones propias del celular (no están en la página web):
/// mapas, llamada, WhatsApp y compartir.
class AccionesMovil {
  /// Número colombiano listo para marcar o para WhatsApp: "+57 300 123 4567" → "573001234567".
  static String numeroInternacional(String telefono) {
    var n = telefono.replaceAll(RegExp(r'[^0-9]'), '');
    if (n.length == 10) n = '57$n'; // celular o fijo (601...) sin indicativo de país
    return n;
  }

  /// Enlace de Google Maps con la dirección de la obra (agrega Bogotá si no dice la ciudad).
  static Uri enlaceMapa(String direccion) {
    final d = direccion.toLowerCase().contains('bogot') ? direccion : '$direccion, Bogotá';
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$d, Colombia'});
  }

  static Uri enlaceWhatsApp(String telefono, String mensaje) =>
      Uri.https('wa.me', '/${numeroInternacional(telefono)}', {'text': mensaje});

  static Uri enlaceLlamada(String telefono) => Uri(scheme: 'tel', path: '+${numeroInternacional(telefono)}');

  /// Texto para compartir el estado de la obra por WhatsApp, correo, etc.
  static String resumenObra(Map<String, dynamic> obra) {
    final avance = num.tryParse('${obra['porcentaje_avance']}') ?? 0;
    return [
      '🏗️ ${obra['tipo_obra']} — ${obra['entidad']}',
      '📍 ${obra['direccion_obra']}',
      '📊 Avance: ${porcentaje(avance)} · ${Estado.de(obra['estado'] as String?).texto}',
      '📅 Entrega estimada: ${fecha(obra['fecha_fin_estimada'])}',
      if ((obra['novedades_abiertas'] ?? 0) != 0) '⚠️ Novedades abiertas: ${obra['novedades_abiertas']}',
      '',
      'Enviado desde la app ObraControl',
    ].join('\n');
  }

  static Future<bool> abrir(Uri enlace) => launchUrl(enlace, mode: LaunchMode.externalApplication);

  static Future<void> compartir(String texto, {String? asunto}) =>
      SharePlus.instance.share(ShareParams(text: texto, subject: asunto));
}
