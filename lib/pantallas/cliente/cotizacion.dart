import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';

/// Detalle de una cotización (GET /cotizaciones/{id}) con sus ítems.
/// El cliente la acepta o la rechaza con un motivo.
class CotizacionPantalla extends StatefulWidget {
  const CotizacionPantalla({super.key, required this.id});
  final int id;

  @override
  State<CotizacionPantalla> createState() => _CotizacionPantallaState();
}

class _CotizacionPantallaState extends State<CotizacionPantalla> {
  final _cargador = GlobalKey<CargadorState<Map<String, dynamic>>>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cotización')),
      body: Cargador<Map<String, dynamic>>(
        key: _cargador,
        cargar: () async => await Api.instancia.get('cotizaciones/${widget.id}') as Map<String, dynamic>,
        construir: (context, c, recargar) {
          final items = (c['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
          final entidad = c['entidad'] as Map? ?? {};
          final solicitud = c['solicitud'] as Map? ?? {};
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
                        Expanded(
                          child: Text('${entidad['razon_social']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        ),
                        ChipEstado(c['estado'] as String?),
                      ]),
                      const SizedBox(height: 4),
                      Text('Para: ${solicitud['tipo_obra']} · versión ${c['version']}', style: const TextStyle(color: Colores.suave)),
                      const SizedBox(height: 14),
                      const Text('Valor total', style: TextStyle(color: Colores.suave, fontSize: 12)),
                      Text(pesos(c['monto_total']), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Dato('Plazo estimado', '${c['plazo_estimado']} días ${c['tipo_plazo'] == 'HABILES' ? 'hábiles' : 'calendario'}',
                          icono: Icons.schedule),
                      Dato('Enviada', fechaHora(c['fecha_envio']), icono: Icons.calendar_today_outlined),
                      if (c['motivo_rechazo'] != null)
                        Dato('Motivo del rechazo', '${c['motivo_rechazo']}', icono: Icons.block),
                    ],
                  ),
                ),
              ),
              Titulo('Detalle (${items.length} ítems)'),
              Card(
                child: Column(
                  children: [
                    for (final (i, it) in items.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        title: Text('${it['detalle'] ?? it['material']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${it['cantidad']} ${it['unidad_medida']} × ${pesos(it['valor_unitario'])}'),
                        trailing: Text(pesos(it['subtotal']), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
                      trailing: Text(pesos(c['monto_total']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ],
                ),
              ),
              if (c['puede_responder'] == true) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () async {
                    final ok = await confirmar(
                      context,
                      'Aceptar cotización',
                      'Al aceptarla, las demás cotizaciones de esta solicitud se cancelan y la empresa programará la obra.',
                      si: 'Aceptar',
                    );
                    if (!ok || !context.mounted) return;
                    if (await ejecutar(context, () => Api.instancia.post('cotizaciones/${widget.id}/aceptar'))) recargar();
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Aceptar cotización'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final motivo = await pedirTexto(context, 'Rechazar cotización', 'Motivo (la empresa lo verá)', boton: 'Rechazar');
                    if (motivo == null || !context.mounted) return;
                    if (await ejecutar(context, () => Api.instancia.post('cotizaciones/${widget.id}/rechazar', {'motivo': motivo}))) {
                      recargar();
                    }
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('Rechazar'),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
