import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';
import '../../util/acciones_movil.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import 'avance_nuevo.dart';
import 'novedad_nueva.dart';

/// Detalle de una obra (GET /obras/{id}): cronograma con avances y fotos,
/// novedades, insumos y equipo. Las acciones dependen de "permisos",
/// que calcula el servidor con las mismas Policies de la web.
class ObraDetallePantalla extends StatefulWidget {
  const ObraDetallePantalla({super.key, required this.id});
  final int id;

  @override
  State<ObraDetallePantalla> createState() => _ObraDetallePantallaState();
}

class _ObraDetallePantallaState extends State<ObraDetallePantalla> {
  final _cargador = GlobalKey<CargadorState<Map<String, dynamic>>>();

  Future<void> _recargar() async => _cargador.currentState?.recargar();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Obra'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [Tab(text: 'Cronograma'), Tab(text: 'Novedades'), Tab(text: 'Materiales'), Tab(text: 'Equipo')],
          ),
        ),
        body: Cargador<Map<String, dynamic>>(
          key: _cargador,
          cargar: () async => await Api.instancia.get('obras/${widget.id}') as Map<String, dynamic>,
          construir: (context, d, recargar) {
            final obra = d['obra'] as Map<String, dynamic>;
            final permisos = (d['permisos'] as Map?)?.cast<String, dynamic>() ?? {};
            // La cabecera se desplaza con el contenido: en el celular deja más
            // espacio para el cronograma (las pestañas quedan fijas arriba).
            return NestedScrollView(
              headerSliverBuilder: (_, _) => [
                SliverToBoxAdapter(
                  child: _Cabecera(
                    obra: obra,
                    permisos: permisos,
                    resena: d['resena'],
                    contacto: (d['contacto'] as Map?)?.cast<String, dynamic>(),
                    alCambiar: _recargar,
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  _Cronograma(cronograma: d['cronograma'] as Map<String, dynamic>?, permisos: permisos, alCambiar: _recargar),
                  _Novedades(
                    obra: obra,
                    novedades: d['novedades'] as List<dynamic>? ?? [],
                    permisos: permisos,
                    alCambiar: _recargar,
                  ),
                  _Insumos(insumos: d['insumos'] as List<dynamic>? ?? []),
                  _Equipo(trabajadores: d['trabajadores'] as List<dynamic>? ?? [], obra: obra),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cabecera: avance, datos y acciones de la obra
// ---------------------------------------------------------------------------

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.obra, required this.permisos, required this.resena, required this.contacto, required this.alCambiar});
  final Map<String, dynamic> obra;
  final Map<String, dynamic> permisos;
  final dynamic resena;
  /// {quien: Empresa|Cliente, nombre, telefono}: a quién se llama o escribe desde la app
  final Map<String, dynamic>? contacto;
  final Future<void> Function() alCambiar;

  @override
  Widget build(BuildContext context) {
    final avance = num.tryParse('${obra['porcentaje_avance']}') ?? 0;
    final acciones = <Widget>[
      if (permisos['finalizar'] == true)
        FilledButton.icon(
          onPressed: () async {
            if (!await confirmar(context, 'Terminar obra', 'Se avisará a la empresa para que revise y apruebe la obra.')) return;
            if (!context.mounted) return;
            if (await ejecutar(context, () => Api.instancia.post('obras/${obra['id_obra']}/finalizar'))) alCambiar();
          },
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Marcar obra como terminada'),
        ),
      if (permisos['aprobar_cliente'] == true)
        FilledButton.icon(
          onPressed: () async {
            if (!await confirmar(context, 'Recibir obra', 'Confirmas que recibiste la obra a satisfacción.', si: 'Sí, la recibí')) return;
            if (!context.mounted) return;
            if (await ejecutar(context, () => Api.instancia.post('obras/${obra['id_obra']}/aprobar-cliente'))) alCambiar();
          },
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Recibir la obra'),
        ),
      if (permisos['calificar'] == true)
        FilledButton.icon(
          onPressed: () async {
            if (await _calificar(context, obra['id_obra'] as int)) alCambiar();
          },
          icon: const Icon(Icons.star_outline),
          label: const Text('Calificar a la empresa'),
        ),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('${obra['tipo_obra']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            ChipEstado(obra['estado'] as String?),
          ]),
          const SizedBox(height: 4),
          Text('${obra['direccion_obra']} · ${obra['entidad']}', style: const TextStyle(color: Colores.suave)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: BarraAvance(avance, alto: 10)),
            const SizedBox(width: 10),
            Text(porcentaje(avance), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              Text('Inicio: ${fecha(obra['fecha_inicio'])}', style: const TextStyle(fontSize: 12, color: Colores.suave)),
              Text('Entrega estimada: ${fecha(obra['fecha_fin_estimada'])}', style: const TextStyle(fontSize: 12, color: Colores.suave)),
              if (obra['monto_total'] != null)
                Text('Valor: ${pesos(obra['monto_total'])}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
          if (resena is Map) ...[
            const SizedBox(height: 10),
            Row(children: [
              ...List.generate(5, (i) => Icon(i < (resena['calificacion_estrellas'] as int? ?? 0) ? Icons.star : Icons.star_border,
                  size: 18, color: const Color(0xFFE0A800))),
              const SizedBox(width: 6),
              Expanded(child: Text('${resena['comentario'] ?? 'Calificaste esta obra'}', style: const TextStyle(fontSize: 12))),
            ]),
          ],
          const SizedBox(height: 12),
          _AccionesRapidas(obra: obra, contacto: contacto),
          for (final a in acciones) ...[const SizedBox(height: 10), a],
        ],
      ),
    );
  }

  Future<bool> _calificar(BuildContext context, int idObra) async {
    var estrellas = 5;
    final comentario = TextEditingController();
    final enviar = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setState) => AlertDialog(
          title: const Text('Califica a la empresa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    onPressed: () => setState(() => estrellas = i + 1),
                    icon: Icon(i < estrellas ? Icons.star : Icons.star_border, color: const Color(0xFFE0A800), size: 34),
                  ),
                ),
              ),
              TextField(
                controller: comentario,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Comentario (opcional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );
    if (enviar != true || !context.mounted) return false;
    return ejecutar(context, () => Api.instancia.post('obras/$idObra/resena', {
          'calificacion_estrellas': estrellas,
          if (comentario.text.trim().isNotEmpty) 'comentario': comentario.text.trim(),
        }));
  }
}

/// Funciones solo de la app: cómo llegar, llamar, WhatsApp y compartir el avance.
class _AccionesRapidas extends StatelessWidget {
  const _AccionesRapidas({required this.obra, required this.contacto});
  final Map<String, dynamic> obra;
  final Map<String, dynamic>? contacto;

  Future<void> _abrir(BuildContext context, Uri enlace) async {
    final ok = await AccionesMovil.abrir(enlace);
    if (!ok && context.mounted) avisar(context, 'No se pudo abrir en este dispositivo.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final tel = contacto?['telefono'] as String?;
    final quien = (contacto?['quien'] as String? ?? '').toLowerCase();
    final direccion = '${obra['direccion_obra'] ?? ''}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Rapida(
          icono: Icons.directions_outlined,
          texto: 'Cómo llegar',
          alTocar: direccion.isEmpty ? null : () => _abrir(context, AccionesMovil.enlaceMapa(direccion)),
        ),
        _Rapida(
          icono: Icons.call_outlined,
          texto: tel == null ? 'Llamar' : (quien == 'cliente' ? 'Llamar al cliente' : 'Llamar a la empresa'),
          alTocar: tel == null ? null : () => _abrir(context, AccionesMovil.enlaceLlamada(tel)),
        ),
        _Rapida(
          icono: Icons.chat_outlined,
          texto: 'WhatsApp',
          alTocar: tel == null
              ? null
              : () => _abrir(
                    context,
                    AccionesMovil.enlaceWhatsApp(
                      tel,
                      'Hola ${contacto?['nombre'] ?? ''}, te escribo por la obra "${obra['tipo_obra']}" '
                      '(${obra['direccion_obra']}) desde ObraControl.',
                    ),
                  ),
        ),
        _Rapida(
          icono: Icons.share_outlined,
          texto: 'Compartir avance',
          alTocar: () => AccionesMovil.compartir(AccionesMovil.resumenObra(obra), asunto: 'Avance de la obra'),
        ),
      ],
    );
  }
}

class _Rapida extends StatelessWidget {
  const _Rapida({required this.icono, required this.texto, required this.alTocar});
  final IconData icono;
  final String texto;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final activo = alTocar != null;
    return Expanded(
      child: InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: activo ? Colores.amarillo : Colores.cemento,
                child: Icon(icono, color: activo ? Colores.antracita : Colores.suave, size: 21),
              ),
              const SizedBox(height: 5),
              Text(texto,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: activo ? Colores.antracita : Colores.suave)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña Cronograma: actividades con sus avances y fotos
// ---------------------------------------------------------------------------

class _Cronograma extends StatelessWidget {
  const _Cronograma({required this.cronograma, required this.permisos, required this.alCambiar});
  final Map<String, dynamic>? cronograma;
  final Map<String, dynamic> permisos;
  final Future<void> Function() alCambiar;

  @override
  Widget build(BuildContext context) {
    final actividades = cronograma?['actividades'] as List<dynamic>? ?? [];
    if (cronograma == null || actividades.isEmpty) {
      return const MensajeVacio(
        icono: Icons.event_note_outlined,
        titulo: 'Sin cronograma publicado',
        texto: 'La empresa aún no ha publicado el cronograma de esta obra.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Cronograma versión ${cronograma!['version']} · publicado ${fechaHora(cronograma!['fecha_publicacion'])}',
            style: const TextStyle(fontSize: 12, color: Colores.suave)),
        const SizedBox(height: 10),
        for (final a in actividades) ...[
          _Actividad(actividad: a as Map<String, dynamic>, permisos: permisos, alCambiar: alCambiar),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _Actividad extends StatelessWidget {
  const _Actividad({required this.actividad, required this.permisos, required this.alCambiar});
  final Map<String, dynamic> actividad;
  final Map<String, dynamic> permisos;
  final Future<void> Function() alCambiar;

  @override
  Widget build(BuildContext context) {
    final avances = actividad['avances'] as List<dynamic>? ?? [];
    final trabajadores = actividad['trabajadores'] as List<dynamic>? ?? [];
    final completada = actividad['estado'] == 'COMPLETADA';
    final puedeTrabajar = permisos['registrar_avance'] == true && !completada;

    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: actividad['estado'] == 'EN_CURSO',
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Icon(
            completada ? Icons.check_circle : (actividad['estado'] == 'EN_CURSO' ? Icons.timelapse : Icons.radio_button_unchecked),
            color: Estado.de(actividad['estado'] as String?).color,
          ),
          title: Text('${actividad['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${fecha(actividad['fecha_inicio'])} → ${fecha(actividad['fecha_fin'])} · ${avances.length} '
              '${avances.length == 1 ? 'avance' : 'avances'}'),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(alignment: Alignment.centerLeft, child: ChipEstado(actividad['estado'] as String?)),
            if ('${actividad['descripcion'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${actividad['descripcion']}'),
            ],
            if (trabajadores.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final t in trabajadores)
                    Chip(
                      avatar: Avatar(nombre: '${t['nombre']}', foto: t['foto_url'] as String?, radio: 12),
                      label: Text('${t['nombre']} · ${t['rol_en_actividad'] == 'RESPONSABLE' ? 'Responsable' : 'Apoyo'}',
                          style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            for (final av in avances) ...[const SizedBox(height: 14), _Avance(avance: av as Map<String, dynamic>)],
            if (puedeTrabajar) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => AvanceNuevoPantalla(actividad: actividad)),
                  );
                  if (ok == true) alCambiar();
                },
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Registrar avance con fotos'),
              ),
              if (permisos['es_lider'] == true) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (!await confirmar(context, 'Completar actividad', '¿Marcar «${actividad['nombre']}» como completada?')) return;
                    if (!context.mounted) return;
                    if (await ejecutar(context, () => Api.instancia.post('actividades/${actividad['id_actividad']}/completar'))) {
                      alCambiar();
                    }
                  },
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Marcar como completada'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Avance extends StatelessWidget {
  const _Avance({required this.avance});
  final Map<String, dynamic> avance;

  @override
  Widget build(BuildContext context) {
    final evidencias = (avance['evidencias'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final fotos = evidencias.where((e) => e['tipo'] == 'FOTO').toList();
    final otros = evidencias.where((e) => e['tipo'] != 'FOTO').toList();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colores.cementoClaro, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('Avance ${avance['numero_avance']}: ${avance['titulo']}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Text(fecha(avance['fecha_avance']), style: const TextStyle(fontSize: 12, color: Colores.suave)),
          ]),
          if ('${avance['descripcion'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 4), Text('${avance['descripcion']}')],
          if (avance['notificado'] != true)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Pendiente de publicar al cliente (se publica en el proceso nocturno)',
                  style: TextStyle(fontSize: 12, color: Colores.naranja)),
            ),
          if (fotos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: fotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => FotoRed(fotos[i]['url'] as String?, alto: 120, ancho: 160),
              ),
            ),
          ],
          for (final o in otros)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                const Icon(Icons.attach_file, size: 16),
                const SizedBox(width: 4),
                Expanded(child: Text('${o['tipo']}: ${o['nombre']}', style: const TextStyle(fontSize: 12))),
              ]),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pestaña Novedades
// ---------------------------------------------------------------------------

class _Novedades extends StatelessWidget {
  const _Novedades({required this.obra, required this.novedades, required this.permisos, required this.alCambiar});
  final Map<String, dynamic> obra;
  final List<dynamic> novedades;
  final Map<String, dynamic> permisos;
  final Future<void> Function() alCambiar;

  @override
  Widget build(BuildContext context) {
    final puedeRegistrar = permisos['registrar_novedad'] == true;
    final boton = puedeRegistrar
        ? FilledButton.icon(
            onPressed: () async {
              final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
                builder: (_) => NovedadNuevaPantalla(idObra: obra['id_obra'] as int, comoCliente: permisos['es_cliente'] == true),
              ));
              if (ok == true) alCambiar();
            },
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('Reportar novedad'),
          )
        : null;

    if (novedades.isEmpty) {
      return MensajeVacio(
        icono: Icons.check_circle_outline,
        titulo: 'Sin novedades',
        texto: 'Aquí aparecen los imprevistos de la obra: clima, material, cambios, observaciones…',
        accion: boton,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (boton != null) ...[boton, const SizedBox(height: 14)],
        for (final n in novedades) ...[_Novedad(novedad: n as Map<String, dynamic>, alCambiar: alCambiar), const SizedBox(height: 12)],
      ],
    );
  }
}

class _Novedad extends StatelessWidget {
  const _Novedad({required this.novedad, required this.alCambiar});
  final Map<String, dynamic> novedad;
  final Future<void> Function() alCambiar;

  String _decision(String? d) => switch (d) {
        'APROBADA' => 'aprobó',
        'RECHAZADA' => 'rechazó',
        'PENDIENTE' => 'aún no decide',
        _ => '—',
      };

  @override
  Widget build(BuildContext context) {
    final n = novedad;
    final adjuntos = (n['adjuntos'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final autor = n['autor'] as Map? ?? {};
    final dias = n['dias_solicitados'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('${n['tipo_descripcion']}', style: const TextStyle(fontWeight: FontWeight.w800))),
              ChipEstado(n['estado'] as String?),
            ]),
            const SizedBox(height: 4),
            Text('${autor['nombre']} (${autor['rol'] == 'CLIENTE' ? 'cliente' : 'líder'}) · ${fecha(n['fecha_novedad'])}',
                style: const TextStyle(fontSize: 12, color: Colores.suave)),
            const SizedBox(height: 8),
            Text('${n['descripcion']}'),
            if (dias != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFFF7D9), borderRadius: BorderRadius.circular(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pide $dias ${dias == 1 ? 'día' : 'días'} más de plazo',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('La empresa ${_decision(n['decision_entidad'] as String?)}'
                        '${n['observacion_entidad'] != null ? ': ${n['observacion_entidad']}' : ''}'),
                    Text('El cliente ${_decision(n['decision_cliente'] as String?)}'
                        '${n['observacion_cliente'] != null ? ': ${n['observacion_cliente']}' : ''}'),
                  ],
                ),
              ),
            ],
            if (n['observacion_cierre'] != null) ...[
              const SizedBox(height: 8),
              Text('Cierre: ${n['observacion_cierre']}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
            if (adjuntos.isNotEmpty) ...[
              const SizedBox(height: 10),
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
            ],
            if (n['puede_decidir_cliente'] == true) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _decidir(context, 'RECHAZADA'),
                    child: const Text('Rechazar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _decidir(context, 'APROBADA'),
                    child: const Text('Aprobar días'),
                  ),
                ),
              ]),
            ],
            if (n['puede_cerrar'] == true) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final obs = await pedirTexto(context, 'Cerrar novedad', 'Cómo se resolvió', boton: 'Cerrar');
                  if (obs == null || !context.mounted) return;
                  if (await ejecutar(context, () => Api.instancia.post('novedades/${n['id_novedad']}/cerrar', {'observacion': obs}))) {
                    alCambiar();
                  }
                },
                icon: const Icon(Icons.check),
                label: const Text('Cerrar novedad'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _decidir(BuildContext context, String decision) async {
    final obs = await pedirTexto(
      context,
      decision == 'APROBADA' ? 'Aprobar extensión' : 'Rechazar extensión',
      'Observación para la empresa',
      boton: decision == 'APROBADA' ? 'Aprobar' : 'Rechazar',
    );
    if (obs == null || !context.mounted) return;
    final ok = await ejecutar(
      context,
      () => Api.instancia.post('novedades/${novedad['id_novedad']}/decision-cliente', {'decision': decision, 'observacion': obs}),
    );
    if (ok) alCambiar();
  }
}

// ---------------------------------------------------------------------------
// Pestañas Materiales y Equipo
// ---------------------------------------------------------------------------

class _Insumos extends StatelessWidget {
  const _Insumos({required this.insumos});
  final List<dynamic> insumos;

  @override
  Widget build(BuildContext context) {
    if (insumos.isEmpty) {
      return const MensajeVacio(icono: Icons.inventory_2_outlined, titulo: 'Sin materiales registrados');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: insumos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final m = insumos[i] as Map<String, dynamic>;
        final nombre = m['detalle'] ?? m['material'];
        return Card(
          child: ListTile(
            leading: Icon(m['tipo'] == 'MANO_OBRA' ? Icons.engineering_outlined : Icons.inventory_2_outlined),
            title: Text('$nombre', style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: m['detalle'] != null ? Text('${m['material']}') : null,
            trailing: Text('${m['cantidad']} ${m['unidad_medida']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        );
      },
    );
  }
}

class _Equipo extends StatelessWidget {
  const _Equipo({required this.trabajadores, required this.obra});
  final List<dynamic> trabajadores;
  final Map<String, dynamic> obra;

  @override
  Widget build(BuildContext context) {
    if (trabajadores.isEmpty) {
      return const MensajeVacio(icono: Icons.groups_outlined, titulo: 'Sin equipo asignado');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: trabajadores.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final t = trabajadores[i] as Map<String, dynamic>;
        final lider = t['id_trabajador'] == obra['id_lider'];
        return Card(
          child: ListTile(
            leading: Avatar(nombre: '${t['nombre']}', foto: t['foto_url'] as String?),
            title: Text('${t['nombre']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(lider ? 'Líder de la obra' : 'Trabajador'),
            trailing: lider ? const Icon(Icons.star, color: Color(0xFFE0A800)) : null,
          ),
        );
      },
    );
  }
}
