import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../tema.dart';

/// Diálogo para cambiar la dirección del servidor Laravel.
/// En un celular real se escribe la IP del PC, por ejemplo 192.168.1.75
Future<void> mostrarServidor(BuildContext context) {
  final ctrl = TextEditingController(text: Config.apiUrl);
  String? resultado;
  var probando = false;

  return showDialog(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: const Text('Servidor de ObraControl'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Normalmente no hay que cambiar nada: toca «Por defecto». '
                'Si te dieron otra dirección, escríbela completa, por ejemplo '
                'nombre-largo.trycloudflare.com (desde cualquier red) o 192.168.1.75 (mismo Wi-Fi).',
                style: TextStyle(color: Colores.suave, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(labelText: 'Dirección', hintText: '192.168.1.75'),
              ),
              const SizedBox(height: 8),
              Text('Se guardará como: ${Config.normalizar(ctrl.text)}', style: const TextStyle(fontSize: 12, color: Colores.suave)),
              if (resultado != null) ...[
                const SizedBox(height: 10),
                Text(resultado!,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: resultado!.startsWith('✔') ? Colores.verde : Colores.rojo)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: probando
                ? null
                : () async {
                    setState(() {
                      probando = true;
                      resultado = null;
                    });
                    final base = Config.normalizar(ctrl.text).replaceFirst(RegExp(r'/api/v1$'), '');
                    try {
                      final r = await http.get(Uri.parse('$base/up')).timeout(const Duration(seconds: 6));
                      resultado = r.statusCode == 200 ? '✔ El servidor responde' : '✖ Respondió con código ${r.statusCode}';
                    } catch (_) {
                      resultado = '✖ No responde. Revisa la IP, el Wi-Fi y que Laravel esté encendido.';
                    }
                    setState(() => probando = false);
                  },
            child: Text(probando ? 'Probando…' : 'Probar'),
          ),
          TextButton(
            onPressed: () async {
              await Config.usarAutomatica();
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Por defecto'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () async {
              if (!Config.esValida(Config.normalizar(ctrl.text))) {
                setState(() => resultado = '✖ La dirección está incompleta. Escríbela completa.');
                return;
              }
              await Config.guardar(ctrl.text);
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
