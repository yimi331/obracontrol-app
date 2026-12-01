import 'package:material_ui/material_ui.dart';

import '../../sesion.dart';
import '../comun/notificaciones.dart';
import '../comun/obras.dart';
import '../comun/perfil.dart';
import '../herramientas/calculadora.dart';
import 'actividades.dart';
import 'seguridad.dart';

/// Inicio del trabajador / líder de obra: actividades, obras, avisos y perfil.
class InicioTrabajador extends StatefulWidget {
  const InicioTrabajador({super.key});

  @override
  State<InicioTrabajador> createState() => _InicioTrabajadorState();
}

class _InicioTrabajadorState extends State<InicioTrabajador> {
  int _pestana = 0;

  static const _titulos = ['Mis actividades', 'Mis obras', 'Avisos', 'Mi perfil'];

  @override
  Widget build(BuildContext context) {
    final nombre = Sesion.instancia.usuario?.nombre.split(' ').first ?? '';
    return Scaffold(
      appBar: AppBar(
        title: Text(_pestana == 0 ? 'Hola, $nombre' : _titulos[_pestana]),
        actions: const [BotonCalculadora()],
      ),
      body: Column(
        children: [
          if (_pestana == 0) const AvisoSeguridad(),
          Expanded(
            child: IndexedStack(
              index: _pestana,
              children: const [ActividadesPantalla(), ObrasPantalla(), NotificacionesPantalla(), PerfilPantalla()],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: (i) => setState(() => _pestana = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.task_alt), label: 'Actividades'),
          NavigationDestination(icon: Icon(Icons.home_work_outlined), selectedIcon: Icon(Icons.home_work), label: 'Obras'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Avisos'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
