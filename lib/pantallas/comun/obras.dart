import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import 'obra_detalle.dart';

/// Obras del usuario (GET /obras): las del cliente o en las que trabaja.
class ObrasPantalla extends StatelessWidget {
  const ObrasPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: () async => await Api.instancia.get('obras') as List<dynamic>,
      construir: (context, obras, recargar) {
        if (obras.isEmpty) {
          return const MensajeVacio(
            icono: Icons.home_work_outlined,
            titulo: 'Todavía no hay obras',
            texto: 'Cuando aceptes una cotización (o te asignen a una obra) aparecerá aquí.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: obras.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => TarjetaObra(
            obra: obras[i] as Map<String, dynamic>,
            alVolver: recargar,
          ),
        );
      },
    );
  }
}

class TarjetaObra extends StatelessWidget {
  const TarjetaObra({super.key, required this.obra, this.alVolver});
  final Map<String, dynamic> obra;
  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    final avance = num.tryParse('${obra['porcentaje_avance']}') ?? 0;
    final novedades = obra['novedades_abiertas'] as int? ?? 0;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ObraDetallePantalla(id: obra['id_obra'] as int)));
          alVolver?.call();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${obra['tipo_obra']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  ChipEstado(obra['estado'] as String?),
                ],
              ),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.place_outlined, size: 16, color: Colores.suave),
                const SizedBox(width: 4),
                Expanded(child: Text('${obra['direccion_obra']}', style: const TextStyle(color: Colores.suave))),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.business_outlined, size: 16, color: Colores.suave),
                const SizedBox(width: 4),
                Expanded(child: Text('${obra['entidad']} · Líder: ${obra['lider'] ?? '—'}', style: const TextStyle(color: Colores.suave))),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: BarraAvance(avance)),
                const SizedBox(width: 10),
                Text(porcentaje(avance), style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('${fecha(obra['fecha_inicio'])} → ${fecha(obra['fecha_fin_estimada'])}',
                      style: const TextStyle(fontSize: 12, color: Colores.suave)),
                  const Spacer(),
                  if (novedades > 0)
                    Row(children: [
                      const Icon(Icons.report_problem_outlined, size: 16, color: Colores.naranja),
                      const SizedBox(width: 4),
                      Text('$novedades ${novedades == 1 ? 'novedad' : 'novedades'}',
                          style: const TextStyle(fontSize: 12, color: Colores.naranja, fontWeight: FontWeight.w700)),
                    ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
