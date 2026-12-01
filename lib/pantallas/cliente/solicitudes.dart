import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import 'solicitud_detalle.dart';

/// Solicitudes de obra del cliente (GET /solicitudes).
class SolicitudesPantalla extends StatelessWidget {
  const SolicitudesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: () async => await Api.instancia.get('solicitudes') as List<dynamic>,
      construir: (context, lista, recargar) {
        if (lista.isEmpty) {
          return const MensajeVacio(
            icono: Icons.description_outlined,
            titulo: 'Aún no tienes solicitudes',
            texto: 'Toca «Nueva solicitud» para contar qué obra necesitas y recibir cotizaciones.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final s = lista[i] as Map<String, dynamic>;
            final envios = s['envios_count'] as int? ?? 0;
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => SolicitudDetallePantalla(id: s['id_solicitud'] as int)),
                  );
                  recargar();
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text('${s['tipo_obra']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                        ChipEstado(s['estado'] as String?),
                      ]),
                      const SizedBox(height: 6),
                      Text('${s['descripcion']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 10),
                      Row(children: [
                        Text(pesos(s['presupuesto_estimado']), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(envios == 0 ? 'Sin enviar' : 'Enviada a $envios ${envios == 1 ? 'empresa' : 'empresas'}',
                            style: const TextStyle(fontSize: 12, color: Colores.suave)),
                      ]),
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
