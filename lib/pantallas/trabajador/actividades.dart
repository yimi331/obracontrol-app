import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import '../comun/obra_detalle.dart';

/// Actividades asignadas al trabajador (GET /trabajador/actividades),
/// agrupadas en "por hacer" y "completadas".
class ActividadesPantalla extends StatelessWidget {
  const ActividadesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: () async => await Api.instancia.get('trabajador/actividades') as List<dynamic>,
      construir: (context, lista, recargar) {
        if (lista.isEmpty) {
          return const MensajeVacio(
            icono: Icons.task_alt,
            titulo: 'No tienes actividades asignadas',
            texto: 'Cuando la empresa te asigne a una actividad de un cronograma, aparecerá aquí.',
          );
        }
        final todas = lista.cast<Map<String, dynamic>>();
        final pendientes = todas.where((a) => a['estado'] != 'COMPLETADA').toList();
        final hechas = todas.where((a) => a['estado'] == 'COMPLETADA').toList();
        final hoy = DateTime.now();

        Widget tarjeta(Map<String, dynamic> a) {
          final fin = DateTime.tryParse('${a['fecha_fin']}');
          final vencida = a['estado'] != 'COMPLETADA' && fin != null && fin.isBefore(DateTime(hoy.year, hoy.month, hoy.day));
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ObraDetallePantalla(id: a['id_obra'] as int)));
                recargar();
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text('${a['nombre']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                      ChipEstado(a['estado'] as String?),
                    ]),
                    const SizedBox(height: 4),
                    Text('${a['tipo_obra']} · ${a['direccion_obra']}', style: const TextStyle(color: Colores.suave)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.event, size: 16, color: vencida ? Colores.rojo : Colores.suave),
                      const SizedBox(width: 4),
                      Text('${fecha(a['fecha_inicio'])} → ${fecha(a['fecha_fin'])}${vencida ? ' · vencida' : ''}',
                          style: TextStyle(fontSize: 12, color: vencida ? Colores.rojo : Colores.suave, fontWeight: vencida ? FontWeight.w700 : null)),
                      const Spacer(),
                      Text(a['rol_en_actividad'] == 'RESPONSABLE' ? 'Responsable' : 'Apoyo',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ]),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Titulo('Por hacer (${pendientes.length})'),
            if (pendientes.isEmpty) const Text('¡Todo al día!', style: TextStyle(color: Colores.suave)),
            for (final a in pendientes) ...[tarjeta(a), const SizedBox(height: 10)],
            if (hechas.isNotEmpty) ...[
              Titulo('Completadas (${hechas.length})'),
              for (final a in hechas) ...[tarjeta(a), const SizedBox(height: 10)],
            ],
          ],
        );
      },
    );
  }
}
