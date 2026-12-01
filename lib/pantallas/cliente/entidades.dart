import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';

/// Empresas verificadas (GET /entidades) y su detalle con reseñas.
class EntidadesPantalla extends StatelessWidget {
  const EntidadesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: () async => await Api.instancia.get('entidades') as List<dynamic>,
      construir: (context, lista, _) {
        if (lista.isEmpty) {
          return const MensajeVacio(icono: Icons.business_outlined, titulo: 'No hay empresas verificadas todavía');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final e = lista[i] as Map<String, dynamic>;
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => EntidadDetallePantalla(id: e['id_entidad'] as int, nombre: '${e['razon_social']}')),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Avatar(nombre: '${e['razon_social']}', radio: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e['razon_social']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              const Row(children: [
                                Icon(Icons.verified_user_outlined, size: 14, color: Colores.verde),
                                SizedBox(width: 4),
                                Text('Verificada', style: TextStyle(fontSize: 12, color: Colores.verde, fontWeight: FontWeight.w600)),
                              ]),
                            ],
                          ),
                        ),
                        _Calificacion(e['calificacion_promedio']),
                      ]),
                      const SizedBox(height: 10),
                      Text('${e['descripcion'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text('${e['trabajadores_activos']} trabajadores · ${e['obras_realizadas']} obras realizadas',
                          style: const TextStyle(fontSize: 12, color: Colores.suave)),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Calificacion extends StatelessWidget {
  const _Calificacion(this.valor);
  final dynamic valor;

  @override
  Widget build(BuildContext context) {
    final n = num.tryParse('${valor ?? ''}');
    if (n == null) return const Text('Sin calificar', style: TextStyle(fontSize: 11, color: Colores.suave));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star, size: 18, color: Color(0xFFE0A800)),
      Text(n.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800)),
    ]);
  }
}

class EntidadDetallePantalla extends StatelessWidget {
  const EntidadDetallePantalla({super.key, required this.id, required this.nombre});
  final int id;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(nombre, overflow: TextOverflow.ellipsis)),
      body: Cargador<Map<String, dynamic>>(
        cargar: () async => await Api.instancia.get('entidades/$id') as Map<String, dynamic>,
        construir: (context, e, _) {
          final resenas = (e['resenas'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Avatar(nombre: '${e['razon_social']}', radio: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('${e['razon_social']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        _Calificacion(e['calificacion_promedio']),
                      ]),
                      const SizedBox(height: 12),
                      Text('${e['descripcion'] ?? ''}'),
                      const SizedBox(height: 8),
                      Dato('Teléfono', '${e['telefono_contacto'] ?? '—'}', icono: Icons.phone_outlined),
                      Dato('Equipo', '${e['trabajadores_activos']} trabajadores activos', icono: Icons.groups_outlined),
                      Dato('Experiencia en ObraControl', '${e['obras_realizadas']} obras realizadas', icono: Icons.home_work_outlined),
                    ],
                  ),
                ),
              ),
              Titulo('Reseñas (${resenas.length})'),
              if (resenas.isEmpty)
                const Text('Esta empresa aún no tiene reseñas.', style: TextStyle(color: Colores.suave)),
              for (final r in resenas) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          ...List.generate(
                            5,
                            (i) => Icon(i < (r['calificacion_estrellas'] as int? ?? 0) ? Icons.star : Icons.star_border,
                                size: 18, color: const Color(0xFFE0A800)),
                          ),
                          const Spacer(),
                          Text(fecha(r['fecha']), style: const TextStyle(fontSize: 12, color: Colores.suave)),
                        ]),
                        if ('${r['comentario'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 6), Text('${r['comentario']}')],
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
