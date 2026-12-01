import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import '../cliente/cotizacion.dart';
import '../cliente/solicitud_detalle.dart';
import 'obra_detalle.dart';

/// Avisos del usuario (GET /notificaciones): cotizaciones por responder,
/// avances nuevos, novedades por decidir...
class NotificacionesPantalla extends StatelessWidget {
  const NotificacionesPantalla({super.key});

  IconData _icono(String? tipo) => switch (tipo) {
        'COTIZACION' => Icons.request_quote_outlined,
        'AVANCE' => Icons.photo_camera_outlined,
        'NOVEDAD' => Icons.report_problem_outlined,
        'EXTENSION' => Icons.more_time,
        'CIERRE' => Icons.verified_outlined,
        'SOLICITUD' => Icons.description_outlined,
        'ACTIVIDAD' => Icons.task_alt,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: () async => await Api.instancia.get('notificaciones') as List<dynamic>,
      construir: (context, lista, recargar) {
        if (lista.isEmpty) {
          return const MensajeVacio(
            icono: Icons.notifications_off_outlined,
            titulo: 'Sin avisos por ahora',
            texto: 'Aquí verás las cotizaciones, avances y novedades que necesiten tu atención.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final n = lista[i] as Map<String, dynamic>;
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: CircleAvatar(
                  backgroundColor: Colores.amarillo.withValues(alpha: .25),
                  child: Icon(_icono(n['tipo'] as String?), color: Colores.antracita),
                ),
                title: Text('${n['titulo']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${n['detalle']}\n${fechaHora(n['fecha'])}'),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Widget? destino;
                  if (n['id_cotizacion'] != null) {
                    destino = CotizacionPantalla(id: n['id_cotizacion'] as int);
                  } else if (n['id_obra'] != null) {
                    destino = ObraDetallePantalla(id: n['id_obra'] as int);
                  } else if (n['id_solicitud'] != null) {
                    destino = SolicitudDetallePantalla(id: n['id_solicitud'] as int);
                  }
                  if (destino == null) return;
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => destino!));
                  recargar();
                },
              ),
            );
          },
        );
      },
    );
  }
}
