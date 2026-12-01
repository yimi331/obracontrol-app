import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../sesion.dart';
import '../../tema.dart';
import '../../util/formato.dart';
import '../../widgets/comunes.dart';
import '../comun/resenas.dart';

/// Super admin: valida las empresas que se registran (web o app).
/// Revisa NIT y certificado y las verifica o rechaza con un motivo.
class EmpresasAdminPantalla extends StatelessWidget {
  const EmpresasAdminPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Validar empresas'),
          actions: [
            IconButton(
              tooltip: 'Reseñas',
              icon: const Icon(Icons.star_outline_rounded),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ResenasPantalla())),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                if (await confirmar(context, 'Cerrar sesión', '¿Quieres salir de tu cuenta?', si: 'Salir')) {
                  Sesion.instancia.salir();
                }
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [Tab(text: 'En revisión'), Tab(text: 'Verificadas'), Tab(text: 'Rechazadas')],
          ),
        ),
        body: const TabBarView(
          children: [
            _ListaEmpresas('PENDIENTE'),
            _ListaEmpresas('VERIFICADA'),
            _ListaEmpresas('RECHAZADA'),
          ],
        ),
      ),
    );
  }
}

class _ListaEmpresas extends StatefulWidget {
  const _ListaEmpresas(this.estado);
  final String estado;

  @override
  State<_ListaEmpresas> createState() => _ListaEmpresasState();
}

class _ListaEmpresasState extends State<_ListaEmpresas> {
  Future<List<dynamic>> _cargar() async {
    final r = await Api.instancia.get('admin/entidades?estado=${widget.estado}');
    return (r['data'] as List?) ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Cargador<List<dynamic>>(
      cargar: _cargar,
      construir: (context, empresas, recargar) {
        if (empresas.isEmpty) {
          return ListView(children: [
            const SizedBox(height: 60),
            MensajeVacio(
              icono: widget.estado == 'PENDIENTE' ? Icons.task_alt_rounded : Icons.business_outlined,
              titulo: switch (widget.estado) {
                'PENDIENTE' => 'No hay empresas por revisar',
                'VERIFICADA' => 'Aún no hay empresas verificadas',
                _ => 'No hay empresas rechazadas',
              },
              texto: widget.estado == 'PENDIENTE' ? 'Cuando una empresa se registre aparecerá aquí.' : null,
            ),
          ]);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: empresas.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _TarjetaEmpresa(
            empresas[i] as Map<String, dynamic>,
            alCambiar: recargar,
          ),
        );
      },
    );
  }
}

class _TarjetaEmpresa extends StatelessWidget {
  const _TarjetaEmpresa(this.e, {required this.alCambiar});
  final Map<String, dynamic> e;
  final Future<void> Function() alCambiar;

  Future<void> _verCertificado(BuildContext context) async {
    final url = e['certificado_url'] as String?;
    if (url == null) {
      avisar(context, 'Esta empresa no tiene certificado.', error: true);
      return;
    }
    final abierto = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!abierto && context.mounted) avisar(context, 'No se pudo abrir el certificado.', error: true);
  }

  Future<void> _verificar(BuildContext context) async {
    final si = await confirmar(
      context,
      'Verificar empresa',
      '¿Revisaste el NIT ${e['nit']} y el certificado de ${e['razon_social']}? '
          'Al verificarla podrá iniciar sesión y recibir solicitudes de clientes.',
      si: 'Sí, verificar',
    );
    if (!si || !context.mounted) return;
    if (await ejecutar(context, () => Api.instancia.post('admin/entidades/${e['id_entidad']}/verificar'))) {
      await alCambiar();
    }
  }

  Future<void> _rechazar(BuildContext context) async {
    final motivo = await pedirTexto(
      context,
      'Rechazar ${e['razon_social']}',
      'Motivo (la empresa lo verá para corregir)',
      boton: 'Rechazar',
    );
    if (motivo == null || !context.mounted) return;
    if (await ejecutar(context, () => Api.instancia.post('admin/entidades/${e['id_entidad']}/rechazar', {'motivo': motivo}))) {
      await alCambiar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendiente = e['estado'] == 'PENDIENTE';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Avatar(nombre: '${e['razon_social']}'),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${e['razon_social']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
                ChipEstado(pendiente ? 'EN_REVISION' : e['estado'] as String?),
              ],
            ),
            const SizedBox(height: 12),
            Dato('NIT', '${e['nit'] ?? '—'}', icono: Icons.badge_outlined),
            Dato('Correo', '${e['correo'] ?? '—'}', icono: Icons.mail_outline),
            Dato('Teléfono', '${e['telefono_contacto'] ?? '—'}', icono: Icons.phone_outlined),
            if (e['fecha_registro'] != null) Dato('Registro', fechaHora(e['fecha_registro'] as String), icono: Icons.event_outlined),
            if ((e['descripcion'] as String?)?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text('${e['descripcion']}', style: const TextStyle(color: Colores.suave, height: 1.4)),
            ],
            if (e['motivo_rechazo'] != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colores.rojo.withValues(alpha: .08), borderRadius: BorderRadius.circular(8)),
                child: Text('Motivo del rechazo: ${e['motivo_rechazo']}', style: const TextStyle(color: Colores.rojo)),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _verCertificado(context),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Ver certificado (PDF)'),
            ),
            if (pendiente) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colores.rojo, side: const BorderSide(color: Colores.rojo)),
                      onPressed: () => _rechazar(context),
                      child: const Text('Rechazar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colores.verde, foregroundColor: Colors.white),
                      onPressed: () => _verificar(context),
                      child: const Text('Verificar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
