import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import '../../widgets/selector_archivos.dart';

/// Registrar un avance de una actividad con fotos (POST /actividades/{id}/avances).
/// El servidor exige al menos una foto o archivo como evidencia.
class AvanceNuevoPantalla extends StatefulWidget {
  const AvanceNuevoPantalla({super.key, required this.actividad});
  final Map<String, dynamic> actividad;

  @override
  State<AvanceNuevoPantalla> createState() => _AvanceNuevoPantallaState();
}

class _AvanceNuevoPantallaState extends State<AvanceNuevoPantalla> {
  final _llave = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _descripcion = TextEditingController();
  final List<XFile> _fotos = [];
  bool _enviando = false;

  Future<void> _enviar() async {
    if (!_llave.currentState!.validate()) return;
    if (_fotos.isEmpty) {
      avisar(context, 'Agrega al menos una foto del avance.', error: true);
      return;
    }
    setState(() => _enviando = true);
    try {
      final r = await Api.instancia.multipart(
        'actividades/${widget.actividad['id_actividad']}/avances',
        {
          'titulo': _titulo.text.trim(),
          if (_descripcion.text.trim().isNotEmpty) 'descripcion': _descripcion.text.trim(),
        },
        _fotos,
      );
      if (!mounted) return;
      avisar(context, (r is Map && r['message'] is String) ? r['message'] as String : 'Avance registrado.');
      Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (mounted) avisar(context, e.mensaje, error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar avance')),
      body: Form(
        key: _llave,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.construction),
                title: Text('${widget.actividad['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Actividad'),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titulo,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Título del avance', hintText: 'Ej.: Muro norte enchapado'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe un título' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descripcion,
              maxLength: 500,
              maxLines: 4,
              decoration: const InputDecoration(labelText: '¿Qué se hizo? (opcional)', alignLabelWithHint: true),
            ),
            const SizedBox(height: 8),
            const Text('Fotos del avance', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SelectorFotos(fotos: _fotos, alCambiar: () => setState(() {})),
            const SizedBox(height: 10),
            const Text(
              'El cliente verá el avance cuando se publique (proceso nocturno de ObraControl).',
              style: TextStyle(fontSize: 12, color: Colores.suave),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _enviando ? null : _enviar,
              icon: _enviando
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(_enviando ? 'Subiendo…' : 'Guardar avance'),
            ),
          ],
        ),
      ),
    );
  }
}
