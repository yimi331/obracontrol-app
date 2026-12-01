import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import 'cotizacion.dart';

/// Detalle de una solicitud (GET /solicitudes/{id}): datos, adjuntos, a qué
/// empresas se envió y sus cotizaciones. Desde aquí se envía a más empresas.
class SolicitudDetallePantalla extends StatefulWidget {
  const SolicitudDetallePantalla({super.key, required this.id});
  final int id;

  @override
  State<SolicitudDetallePantalla> createState() => _SolicitudDetallePantallaState();
}

class _SolicitudDetallePantallaState extends State<SolicitudDetallePantalla> {
  final _cargador = GlobalKey<CargadorState<Map<String, dynamic>>>();

  Future<void> _recargar() async => _cargador.currentState?.recargar();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitud')),
      body: Cargador<Map<String, dynamic>>(
        key: _cargador,
        cargar: () async => await Api.instancia.get('solicitudes/${widget.id}') as Map<String, dynamic>,
        construir: (context, s, _) {
          final envios = (s['envios'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
          final adjuntos = (s['adjuntos'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
          final permisos = (s['permisos'] as Map?)?.cast<String, dynamic>() ?? {};
          final yaEnviadas = envios.map((e) => (e['entidad'] as Map)['id_entidad'] as int).toSet();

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
                        Expanded(child: Text('${s['tipo_obra']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                        ChipEstado(s['estado'] as String?),
                      ]),
                      const SizedBox(height: 10),
                      Text('${s['descripcion']}'),
                      const SizedBox(height: 10),
                      Dato('Presupuesto estimado', pesos(s['presupuesto_estimado']), icono: Icons.payments_outlined),
                      Dato('Dirección de la obra', '${s['direccion_obra']}', icono: Icons.place_outlined),
                      Dato('Creada', fechaHora(s['fecha_creacion']), icono: Icons.calendar_today_outlined),
                    ],
                  ),
                ),
              ),
              Titulo(
                'Adjuntos (${adjuntos.length})',
                accion: permisos['adjuntar'] == true
                    ? TextButton.icon(
                        onPressed: () => _adjuntar(context),
                        icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                        label: const Text('Agregar'),
                      )
                    : null,
              ),
              if (adjuntos.isEmpty)
                const Text('Sin fotos ni documentos.', style: TextStyle(color: Colores.suave))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in adjuntos)
                      a['tipo'] == 'FOTO'
                          ? FotoRed(a['url'] as String?, alto: 90, ancho: 120)
                          : Chip(avatar: const Icon(Icons.attach_file, size: 16), label: Text('${a['nombre']}')),
                  ],
                ),
              Titulo('Empresas (${envios.length})'),
              if (envios.isEmpty)
                const Text('Todavía no la has enviado a ninguna empresa.', style: TextStyle(color: Colores.suave)),
              for (final e in envios) ...[_Envio(envio: e, alVolver: _recargar), const SizedBox(height: 10)],
              if (permisos['enviar'] == true) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => _enviar(context, yaEnviadas),
                  icon: const Icon(Icons.send_outlined),
                  label: Text(envios.isEmpty ? 'Enviar a empresas' : 'Enviar a más empresas'),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Future<void> _adjuntar(BuildContext context) async {
    final fotos = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 2000, limit: 10);
    if (fotos.isEmpty || !context.mounted) return;
    if (await ejecutar(context, () => Api.instancia.multipart('solicitudes/${widget.id}/adjuntos', {}, fotos),
        exito: 'Adjuntos agregados.')) {
      _recargar();
    }
  }

  /// Elegir empresas verificadas y enviar la solicitud (POST /solicitudes/{id}/enviar).
  Future<void> _enviar(BuildContext context, Set<int> yaEnviadas) async {
    final elegidas = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ElegirEmpresas(yaEnviadas: yaEnviadas),
    );
    if (elegidas == null || elegidas.isEmpty || !context.mounted) return;
    if (await ejecutar(context, () => Api.instancia.post('solicitudes/${widget.id}/enviar', {'entidades': elegidas}),
        exito: 'Solicitud enviada. Las empresas tienen unos días para responder.')) {
      _recargar();
    }
  }
}

class _Envio extends StatelessWidget {
  const _Envio({required this.envio, required this.alVolver});
  final Map<String, dynamic> envio;
  final Future<void> Function() alVolver;

  @override
  Widget build(BuildContext context) {
    final entidad = envio['entidad'] as Map<String, dynamic>;
    final cotizaciones = (envio['cotizaciones'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Avatar(nombre: '${entidad['razon_social']}', radio: 18),
              const SizedBox(width: 10),
              Expanded(child: Text('${entidad['razon_social']}', style: const TextStyle(fontWeight: FontWeight.w700))),
              ChipEstado(envio['estado'] as String?),
            ]),
            const SizedBox(height: 6),
            Text('Enviada ${fechaHora(envio['fecha_envio'])}'
                '${envio['fecha_limite_respuesta'] != null ? ' · responde antes del ${fecha(envio['fecha_limite_respuesta'])}' : ''}',
                style: const TextStyle(fontSize: 12, color: Colores.suave)),
            if (envio['motivo_rechazo'] != null) ...[
              const SizedBox(height: 6),
              Text('Motivo: ${envio['motivo_rechazo']}', style: const TextStyle(color: Colores.rojo)),
            ],
            if (cotizaciones.isEmpty && envio['estado'] == 'APROBADA')
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('La empresa aceptó revisar tu solicitud y está preparando la cotización.',
                    style: TextStyle(fontSize: 13)),
              ),
            for (final c in cotizaciones)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Material(
                  color: Colores.cementoClaro,
                  borderRadius: BorderRadius.circular(8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    leading: const Icon(Icons.request_quote_outlined),
                    title: Text('Cotización v${c['version']} · ${pesos(c['monto_total'])}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Plazo: ${c['plazo_estimado']} días ${c['tipo_plazo'] == 'HABILES' ? 'hábiles' : 'calendario'}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      ChipEstado(c['estado'] as String?),
                      const Icon(Icons.chevron_right),
                    ]),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => CotizacionPantalla(id: c['id_cotizacion'] as int)),
                      );
                      alVolver();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ElegirEmpresas extends StatefulWidget {
  const _ElegirEmpresas({required this.yaEnviadas});
  final Set<int> yaEnviadas;

  @override
  State<_ElegirEmpresas> createState() => _ElegirEmpresasState();
}

class _ElegirEmpresasState extends State<_ElegirEmpresas> {
  final Set<int> _elegidas = {};

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * .75,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('¿A qué empresas la envías?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Cargador<List<dynamic>>(
              cargar: () async => await Api.instancia.get('entidades') as List<dynamic>,
              construir: (context, lista, _) => ListView(
                children: [
                  for (final e in lista.cast<Map<String, dynamic>>())
                    CheckboxListTile(
                      value: widget.yaEnviadas.contains(e['id_entidad']) || _elegidas.contains(e['id_entidad']),
                      onChanged: widget.yaEnviadas.contains(e['id_entidad'])
                          ? null
                          : (v) => setState(() => v == true ? _elegidas.add(e['id_entidad'] as int) : _elegidas.remove(e['id_entidad'])),
                      title: Text('${e['razon_social']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        widget.yaEnviadas.contains(e['id_entidad']) ? 'Ya se la enviaste' : '${e['descripcion'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: _elegidas.isEmpty ? null : () => Navigator.pop(context, _elegidas.toList()),
                child: Text(_elegidas.isEmpty
                    ? 'Elige al menos una empresa'
                    : 'Enviar a ${_elegidas.length} ${_elegidas.length == 1 ? 'empresa' : 'empresas'}'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
