import 'package:material_ui/material_ui.dart';

import '../sesion.dart';
import '../tema.dart';
import '../widgets/comunes.dart';

/// Empresas (ADMIN_ENTIDAD) y super admin trabajan desde la página web:
/// la API móvil es para clientes y trabajadores.
class SinAccesoPantalla extends StatelessWidget {
  const SinAccesoPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final u = Sesion.instancia.usuario!;
    return Scaffold(
      appBar: AppBar(title: const Text('ObraControl')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.computer_rounded, size: 64, color: Colores.suave),
              const SizedBox(height: 16),
              Text('Hola, ${u.nombre}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (u.entidad != null) ...[
                ChipEstado(u.entidad!['estado'] == 'PENDIENTE' ? 'EN_REVISION' : u.entidad!['estado'] as String?),
                const SizedBox(height: 12),
              ],
              if (u.entidad?['estado'] == 'RECHAZADA') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colores.rojo.withValues(alpha: .08), borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    'El administrador rechazó la validación de tu empresa.\n'
                    'Motivo: ${u.entidad!['motivo_rechazo'] ?? 'sin motivo'}\n\n'
                    'Corrige los datos o el certificado desde la página web y envíala de nuevo a revisión.',
                    style: const TextStyle(color: Colores.rojo, height: 1.4),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                'Las cuentas de ${u.nombreRol.toLowerCase()} se gestionan desde la página web de ObraControl '
                '(trabajadores, cotizaciones y obras). La app móvil es para clientes, trabajadores de obra '
                'y la validación de empresas.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colores.suave, height: 1.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: OutlinedButton.icon(
                  onPressed: Sesion.instancia.salir,
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesión'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
