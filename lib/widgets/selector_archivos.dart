import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Elegir fotos: tomar con la cámara o escoger de la galería (en el APK y en la web).
/// Muestra las miniaturas con opción de quitar cada una.
class SelectorFotos extends StatefulWidget {
  const SelectorFotos({super.key, required this.fotos, required this.alCambiar, this.maximo = 10});

  final List<XFile> fotos;
  final VoidCallback alCambiar;
  final int maximo;

  @override
  State<SelectorFotos> createState() => _SelectorFotosState();
}

class _SelectorFotosState extends State<SelectorFotos> {
  final _picker = ImagePicker();
  final Map<String, Uint8List> _miniaturas = {};

  Future<void> _agregar(ImageSource origen) async {
    final libres = widget.maximo - widget.fotos.length;
    if (libres <= 0) return;
    List<XFile> nuevas;
    if (origen == ImageSource.camera) {
      final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80, maxWidth: 2000);
      nuevas = f == null ? [] : [f];
    } else {
      nuevas = await _picker.pickMultiImage(imageQuality: 80, maxWidth: 2000, limit: libres > 1 ? libres : null);
    }
    for (final f in nuevas.take(libres)) {
      _miniaturas[f.path] = await f.readAsBytes();
      widget.fotos.add(f);
    }
    widget.alCambiar();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.fotos.isNotEmpty)
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.fotos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = widget.fotos[i];
                final bytes = _miniaturas[f.path];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: bytes == null
                          ? Container(width: 104, height: 104, color: Colores.linea)
                          : Image.memory(bytes, width: 104, height: 104, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: () {
                          widget.fotos.removeAt(i);
                          widget.alCambiar();
                          setState(() {});
                        },
                        child: const CircleAvatar(radius: 13, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 16, color: Colors.white)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        if (widget.fotos.isNotEmpty) const SizedBox(height: 10),
        Row(
          children: [
            // En la web el navegador del celular abre la cámara (input con "capture")
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.fotos.length >= widget.maximo ? null : () => _agregar(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Tomar foto'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.fotos.length >= widget.maximo ? null : () => _agregar(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(kIsWeb ? 'Elegir fotos' : 'Galería'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('${widget.fotos.length} de ${widget.maximo} fotos', style: const TextStyle(fontSize: 12, color: Colores.suave)),
      ],
    );
  }
}
