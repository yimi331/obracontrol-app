import 'package:material_ui/material_ui.dart';

import '../api/api.dart';
import '../tema.dart';
import '../util/formato.dart';

/// Carga datos de la API y muestra "cargando", el error con botón de reintentar,
/// o el contenido. Se puede refrescar arrastrando hacia abajo.
class Cargador<T> extends StatefulWidget {
  const Cargador({super.key, required this.cargar, required this.construir});

  final Future<T> Function() cargar;
  final Widget Function(BuildContext context, T datos, Future<void> Function() recargar) construir;

  @override
  State<Cargador<T>> createState() => CargadorState<T>();
}

class CargadorState<T> extends State<Cargador<T>> {
  late Future<T> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = widget.cargar();
  }

  Future<void> recargar() async {
    final f = widget.cargar();
    setState(() => _futuro = f);
    try {
      await f;
    } catch (_) {
      // El error se muestra en pantalla
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _futuro,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: Colores.antracita));
        }
        if (s.hasError) {
          return MensajeVacio(
            icono: Icons.wifi_off_rounded,
            titulo: 'No se pudo cargar',
            texto: '${s.error}',
            accion: FilledButton.icon(onPressed: recargar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          );
        }
        return RefreshIndicator(
          color: Colores.antracita,
          onRefresh: recargar,
          child: widget.construir(context, s.data as T, recargar),
        );
      },
    );
  }
}

class MensajeVacio extends StatelessWidget {
  const MensajeVacio({super.key, required this.icono, required this.titulo, this.texto, this.accion});

  final IconData icono;
  final String titulo;
  final String? texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    // ListView para que el "arrastrar para refrescar" funcione aunque no haya datos
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(icono, size: 56, color: Colores.suave),
        const SizedBox(height: 16),
        Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        if (texto != null) ...[
          const SizedBox(height: 8),
          Text(texto!, textAlign: TextAlign.center, style: const TextStyle(color: Colores.suave)),
        ],
        if (accion != null) ...[const SizedBox(height: 24), Center(child: SizedBox(width: 220, child: accion))],
      ],
    );
  }
}

class ChipEstado extends StatelessWidget {
  const ChipEstado(this.codigo, {super.key});
  final String? codigo;

  @override
  Widget build(BuildContext context) {
    final e = Estado.de(codigo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: e.color.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
      child: Text(e.texto, style: TextStyle(color: e.color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class BarraAvance extends StatelessWidget {
  const BarraAvance(this.valor, {super.key, this.alto = 8});
  final num valor;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: (valor / 100).clamp(0, 1).toDouble(),
        minHeight: alto,
        backgroundColor: const Color(0xFFE8EAE5),
        color: Colores.amarillo,
      ),
    );
  }
}

class Titulo extends StatelessWidget {
  const Titulo(this.texto, {super.key, this.accion});
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(texto.toUpperCase(),
                style: const TextStyle(fontSize: 12, letterSpacing: .8, fontWeight: FontWeight.w800, color: Colores.suave)),
          ),
          ?accion,
        ],
      ),
    );
  }
}

class Dato extends StatelessWidget {
  const Dato(this.etiqueta, this.valor, {super.key, this.icono});
  final String etiqueta;
  final String valor;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icono != null) ...[Icon(icono, size: 18, color: Colores.suave), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: const TextStyle(fontSize: 12, color: Colores.suave)),
                const SizedBox(height: 2),
                Text(valor, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Foto de la API con indicador de carga y aviso si no carga.
class FotoRed extends StatelessWidget {
  const FotoRed(this.url, {super.key, this.alto = 180, this.ancho, this.radio = 8, this.alTocar = true});
  final String? url;
  final double? alto;
  final double? ancho;
  final double radio;
  final bool alTocar;

  @override
  Widget build(BuildContext context) {
    final imagen = ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: Container(
        height: alto,
        width: ancho,
        color: const Color(0xFFE8EAE5),
        child: url == null
            ? const Icon(Icons.image_not_supported_outlined, color: Colores.suave)
            : Image.network(
                url!,
                fit: BoxFit.cover,
                // En el navegador, si el servidor no manda permiso CORS para /storage,
                // se muestra como <img> normal (en Android no aplica).
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                loadingBuilder: (c, w, p) => p == null ? w : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                errorBuilder: (c, e, s) => const Center(child: Icon(Icons.broken_image_outlined, color: Colores.suave)),
              ),
      ),
    );
    if (!alTocar || url == null) return imagen;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _FotoCompleta(url!))),
      child: imagen,
    );
  }
}

class _FotoCompleta extends StatelessWidget {
  const _FotoCompleta(this.url);
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(child: Image.network(url, webHtmlElementStrategy: WebHtmlElementStrategy.fallback)),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.nombre, this.foto, this.radio = 20});
  final String nombre;
  final String? foto;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final iniciales = nombre.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    return CircleAvatar(
      radius: radio,
      backgroundColor: Colores.antracita,
      foregroundImage: foto != null ? NetworkImage(foto!, webHtmlElementStrategy: WebHtmlElementStrategy.fallback) : null,
      child: Text(iniciales, style: TextStyle(color: Colores.amarillo, fontWeight: FontWeight.w800, fontSize: radio * .7)),
    );
  }
}

// ---------- Mensajes y confirmaciones ----------

void avisar(BuildContext context, String mensaje, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mensaje),
      backgroundColor: error ? Colores.rojo : Colores.antracita,
    ));
}

/// Ejecuta una acción de la API mostrando un indicador y el resultado.
/// Devuelve true si salió bien.
Future<bool> ejecutar(BuildContext context, Future<dynamic> Function() accion, {String? exito}) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator(color: Colores.amarillo)),
  );
  try {
    final r = await accion();
    if (!context.mounted) return true;
    Navigator.of(context).pop();
    final msg = exito ??
        (r is Map && r['mensaje'] is String
            ? r['mensaje'] as String
            : r is Map && r['message'] is String
                ? r['message'] as String
                : null);
    if (msg != null) avisar(context, msg);
    return true;
  } on ApiError catch (e) {
    if (!context.mounted) return false;
    Navigator.of(context).pop();
    avisar(context, e.mensaje, error: true);
    return false;
  }
}

Future<bool> confirmar(BuildContext context, String titulo, String texto, {String si = 'Sí, continuar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(si),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Pide un texto obligatorio (motivo de rechazo, observación...).
Future<String?> pedirTexto(BuildContext context, String titulo, String etiqueta, {String boton = 'Enviar', int max = 300}) {
  final ctrl = TextEditingController();
  final llave = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Form(
        key: llave,
        child: TextFormField(
          controller: ctrl,
          autofocus: true,
          maxLines: 4,
          maxLength: max,
          decoration: InputDecoration(labelText: etiqueta, alignLabelWithHint: true),
          validator: (v) => (v ?? '').trim().isEmpty ? 'Este campo es obligatorio' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            if (llave.currentState!.validate()) Navigator.pop(c, ctrl.text.trim());
          },
          child: Text(boton),
        ),
      ],
    ),
  );
}
