import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import '../../widgets/selector_archivos.dart';

/// Reportar una novedad de la obra (POST /obras/{id}/novedades).
/// Los tipos vienen de /catalogos/tipos-novedad y se filtran según quién reporta:
/// el cliente solo ve los que permite "CLIENTE" o "AMBOS"; el líder, "LIDER" o "AMBOS".
class NovedadNuevaPantalla extends StatefulWidget {
  const NovedadNuevaPantalla({super.key, required this.idObra, required this.comoCliente});
  final int idObra;
  final bool comoCliente;

  @override
  State<NovedadNuevaPantalla> createState() => _NovedadNuevaPantallaState();
}

class _NovedadNuevaPantallaState extends State<NovedadNuevaPantalla> {
  final _llave = GlobalKey<FormState>();
  final _descripcion = TextEditingController();
  final _dias = TextEditingController();
  final List<XFile> _fotos = [];
  Map<String, dynamic>? _tipo;
  bool _pedirDias = false;
  bool _enviando = false;

  Future<List<Map<String, dynamic>>> _cargarTipos() async {
    final todos = (await Api.instancia.get('catalogos/tipos-novedad') as List).cast<Map<String, dynamic>>();
    final quien = widget.comoCliente ? 'CLIENTE' : 'LIDER';
    return todos.where((t) => t['autor_permitido'] == quien || t['autor_permitido'] == 'AMBOS').toList();
  }

  Future<void> _enviar() async {
    if (!_llave.currentState!.validate()) return;
    if (_tipo?['requiere_adjunto'] == true && _fotos.isEmpty) {
      avisar(context, 'Este tipo de novedad necesita al menos una foto.', error: true);
      return;
    }
    setState(() => _enviando = true);
    try {
      await Api.instancia.multipart(
        'obras/${widget.idObra}/novedades',
        {
          'tipo_novedad': '${_tipo!['codigo']}',
          'descripcion': _descripcion.text.trim(),
          if (_pedirDias && _dias.text.trim().isNotEmpty) 'dias_solicitados': _dias.text.trim(),
        },
        _fotos,
      );
      if (!mounted) return;
      avisar(context, 'Novedad reportada.');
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
      appBar: AppBar(title: const Text('Reportar novedad')),
      body: Cargador<List<Map<String, dynamic>>>(
        cargar: _cargarTipos,
        construir: (context, tipos, _) => Form(
          key: _llave,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                initialValue: _tipo,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tipo de novedad'),
                items: [
                  for (final t in tipos) DropdownMenuItem(value: t, child: Text('${t['descripcion']}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (t) => setState(() {
                  _tipo = t;
                  if (t?['permite_extension'] != true) _pedirDias = false;
                }),
                validator: (v) => v == null ? 'Elige el tipo' : null,
              ),
              if (_tipo?['es_interna'] == true)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Novedad interna: la ve la empresa, no el cliente.', style: TextStyle(fontSize: 12, color: Colores.suave)),
                ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descripcion,
                maxLength: 500,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Describe lo que pasó', alignLabelWithHint: true),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe la descripción' : null,
              ),
              if (_tipo?['permite_extension'] == true) ...[
                SwitchListTile(
                  value: _pedirDias,
                  onChanged: (v) => setState(() => _pedirDias = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pedir más días de plazo'),
                  subtitle: const Text('La empresa y el cliente deben aprobarlos'),
                ),
                if (_pedirDias)
                  TextFormField(
                    controller: _dias,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Días que se necesitan'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      return (n == null || n < 1 || n > 365) ? 'Escribe un número entre 1 y 365' : null;
                    },
                  ),
              ],
              const SizedBox(height: 14),
              Text(
                _tipo?['requiere_adjunto'] == true ? 'Fotos (obligatorio para este tipo)' : 'Fotos (opcional)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SelectorFotos(fotos: _fotos, alCambiar: () => setState(() {})),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _enviando ? null : _enviar,
                icon: _enviando
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.send_outlined),
                label: Text(_enviando ? 'Enviando…' : 'Reportar novedad'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
