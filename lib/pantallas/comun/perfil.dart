import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../config.dart';
import '../../sesion.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import '../acceso/cuenta.dart';
import 'resenas.dart';

class PerfilPantalla extends StatelessWidget {
  const PerfilPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sesion.instancia,
      builder: (context, _) {
        final u = Sesion.instancia.usuario;
        if (u == null) return const SizedBox.shrink();
        final c = u.cliente;
        final t = u.trabajador;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Avatar(nombre: u.nombre, foto: t?['foto_url'] as String?, radio: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.nombre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(u.correo, style: const TextStyle(color: Colores.suave)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(color: Colores.amarillo, borderRadius: BorderRadius.circular(99)),
                            child: Text(u.nombreRol, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (c != null) ...[
              const Titulo('Mis datos'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Dato(c['tipo_persona'] == 'JURIDICA' ? 'Razón social' : 'Nombre', '${c['nombre_razon_social']}',
                          icono: Icons.badge_outlined),
                      Dato(c['tipo_persona'] == 'JURIDICA' ? 'NIT' : 'Documento', '${c['documento']}', icono: Icons.numbers),
                      Dato('Teléfono', '${c['telefono']}', icono: Icons.phone_outlined),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _editarPerfil(context, c),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar nombre y teléfono'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (t != null) ...[
              const Titulo('Mi trabajo'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Dato('Empresa', '${(t['entidad'] as Map?)?['razon_social'] ?? '—'}', icono: Icons.business_outlined),
                      Dato('Cargo', t['es_lider'] == true ? 'Líder de obra' : 'Trabajador', icono: Icons.engineering_outlined),
                    ],
                  ),
                ),
              ),
            ],
            const Titulo('Cuenta'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.star_outline_rounded, color: Color(0xFFE0A800)),
                    title: Text(u.esCliente ? 'Mis reseñas' : 'Reseñas de mi empresa'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ResenasPantalla())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.key_outlined),
                    title: const Text('Cambiar contraseña'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CambiarPasswordPantalla())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: const Text('Servidor'),
                    subtitle: Text(Config.apiUrl, style: const TextStyle(fontSize: 12)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colores.rojo),
                    title: const Text('Cerrar sesión', style: TextStyle(color: Colores.rojo, fontWeight: FontWeight.w600)),
                    onTap: () async {
                      if (await confirmar(context, 'Cerrar sesión', '¿Quieres salir de tu cuenta en este teléfono?', si: 'Salir')) {
                        await Sesion.instancia.salir();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editarPerfil(BuildContext context, Map<String, dynamic> c) async {
    final nombre = TextEditingController(text: '${c['nombre_razon_social']}');
    final tel = TextEditingController(text: '${c['telefono']}');
    final guardar = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Editar mis datos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre o razón social')),
            const SizedBox(height: 12),
            TextField(controller: tel, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (guardar != true || !context.mounted) return;
    await ejecutar(context, () async {
      final r = await Api.instancia.put('cuenta/perfil', {'nombre_razon_social': nombre.text.trim(), 'telefono': tel.text.trim()});
      Sesion.instancia.actualizar(r as Map<String, dynamic>);
      return r;
    }, exito: 'Tus datos se guardaron.');
  }
}
