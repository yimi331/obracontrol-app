import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../sesion.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';

/// Reseñas que le tocan a cada rol (GET /resenas):
/// el cliente ve las que dejó; la entidad, el líder y el trabajador, las de su empresa;
/// el super admin, todas.
class ResenasPantalla extends StatelessWidget {
  const ResenasPantalla({super.key});

  static const _dorado = Color(0xFFE0A800);

  @override
  Widget build(BuildContext context) {
    final u = Sesion.instancia.usuario;
    final titulo = u?.esCliente == true
        ? 'Mis reseñas'
        : u?.esSuperAdmin == true
            ? 'Reseñas'
            : 'Reseñas de mi empresa';

    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Cargador<Map<String, dynamic>>(
        cargar: () async => (await Api.instancia.get('resenas')) as Map<String, dynamic>,
        construir: (context, datos, _) {
          final resenas = (datos['resenas'] as List? ?? []).cast<Map<String, dynamic>>();
          if (resenas.isEmpty) {
            return const MensajeVacio(
              icono: Icons.star_border_rounded,
              titulo: 'Todavía no hay reseñas',
              texto: 'Aparecen cuando un cliente recibe la obra y califica a la empresa.',
            );
          }
          final promedio = num.tryParse('${datos['promedio']}') ?? 0;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Text(promedio.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Estrellas(promedio.round(), tamano: 22),
                            const SizedBox(height: 4),
                            Text('${resenas.length} ${resenas.length == 1 ? 'reseña' : 'reseñas'}',
                                style: const TextStyle(color: Colores.suave)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final r in resenas) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _Estrellas(r['calificacion_estrellas'] as int? ?? 0),
                          const Spacer(),
                          Text(fecha(r['fecha']), style: const TextStyle(fontSize: 12, color: Colores.suave)),
                        ]),
                        const SizedBox(height: 6),
                        Text('${r['obra']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          u?.esCliente == true ? '${r['empresa']}' : 'Cliente: ${r['cliente']}',
                          style: const TextStyle(fontSize: 13, color: Colores.suave),
                        ),
                        if ('${r['comentario'] ?? ''}'.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('“${r['comentario']}”'),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Estrellas extends StatelessWidget {
  const _Estrellas(this.valor, {this.tamano = 18});
  final int valor;
  final double tamano;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Icon(i < valor ? Icons.star : Icons.star_border, size: tamano, color: ResenasPantalla._dorado),
        ),
      );
}
