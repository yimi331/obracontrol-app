import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../widgets/comunes.dart';
import '../../widgets/selector_archivos.dart';
import 'solicitud_detalle.dart';

/// Crear una solicitud de obra (POST /solicitudes). Nace en borrador; después
/// se envía a las empresas desde el detalle.
class SolicitudNuevaPantalla extends StatefulWidget {
  const SolicitudNuevaPantalla({super.key});

  @override
  State<SolicitudNuevaPantalla> createState() => _SolicitudNuevaPantallaState();
}

class _SolicitudNuevaPantallaState extends State<SolicitudNuevaPantalla> {
  final _llave = GlobalKey<FormState>();
  final _tipo = TextEditingController();
  final _descripcion = TextEditingController();
  final _presupuesto = TextEditingController();
  final _direccion = TextEditingController();
  final List<XFile> _fotos = [];
  Map<String, List<String>> _errores = {};
  bool _enviando = false;

  static const _sugerencias = [
    'Remodelación de cocina',
    'Remodelación de baño',
    'Pintura de apartamento',
    'Instalación eléctrica',
    'Reparación de humedad',
    'Cambio de pisos',
  ];

  Future<void> _guardar() async {
    setState(() => _errores = {});
    if (!_llave.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      final r = await Api.instancia.multipart('solicitudes', {
        'tipo_obra': _tipo.text.trim(),
        'descripcion': _descripcion.text.trim(),
        'presupuesto_estimado': _presupuesto.text.replaceAll(RegExp(r'[^0-9]'), ''),
        'direccion_obra': _direccion.text.trim(),
      }, _fotos) as Map<String, dynamic>;
      if (!mounted) return;
      avisar(context, 'Solicitud creada. Ahora elige a qué empresas enviarla.');
      // Se cierra este formulario y se abre el detalle para enviarla de una vez
      final navegador = Navigator.of(context);
      navegador.pop(true);
      navegador.push(MaterialPageRoute(builder: (_) => SolicitudDetallePantalla(id: r['id_solicitud'] as int)));
    } on ApiError catch (e) {
      setState(() => _errores = e.errores);
      if (e.errores.isEmpty && mounted) avisar(context, e.mensaje, error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva solicitud')),
      body: Form(
        key: _llave,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tipo,
              maxLength: 150,
              decoration: InputDecoration(labelText: 'Tipo de obra', errorText: _errores['tipo_obra']?.first),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el tipo de obra' : null,
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in _sugerencias)
                  ActionChip(label: Text(s, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => _tipo.text = s)),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descripcion,
              maxLength: 1000,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Describe lo que necesitas',
                hintText: 'Medidas, materiales que prefieres, estado actual…',
                alignLabelWithHint: true,
                errorText: _errores['descripcion']?.first,
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe la descripción' : null,
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _presupuesto,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Presupuesto estimado (COP)',
                prefixText: r'$ ',
                errorText: _errores['presupuesto_estimado']?.first,
              ),
              validator: (v) {
                final n = int.tryParse((v ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
                return (n == null || n <= 0) ? 'Escribe un valor mayor a 0' : null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _direccion,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Dirección de la obra',
                hintText: 'Cra. 13 # 58-24, Chapinero',
                errorText: _errores['direccion_obra']?.first,
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe la dirección' : null,
            ),
            const SizedBox(height: 6),
            const Text('Fotos del lugar (opcional)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SelectorFotos(fotos: _fotos, alCambiar: () => setState(() {})),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _enviando ? null : _guardar,
              child: _enviando
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Crear solicitud'),
            ),
          ],
        ),
      ),
    );
  }
}
