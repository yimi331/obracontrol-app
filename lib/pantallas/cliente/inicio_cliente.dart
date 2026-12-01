import 'package:material_ui/material_ui.dart';

import '../../sesion.dart';
import '../comun/notificaciones.dart';
import '../comun/obras.dart';
import '../comun/perfil.dart';
import '../herramientas/calculadora.dart';
import 'entidades.dart';
import 'solicitud_nueva.dart';
import 'solicitudes.dart';

/// Inicio del cliente: obras, solicitudes, empresas, avisos y perfil.
class InicioCliente extends StatefulWidget {
  const InicioCliente({super.key});

  @override
  State<InicioCliente> createState() => _InicioClienteState();
}

class _InicioClienteState extends State<InicioCliente> {
  int _pestana = 0;
  // Cambiar la llave obliga a recargar la lista de solicitudes después de crear una
  Key _llaveSolicitudes = UniqueKey();

  static const _titulos = ['Mis obras', 'Mis solicitudes', 'Empresas verificadas', 'Avisos', 'Mi perfil'];

  @override
  Widget build(BuildContext context) {
    final nombre = Sesion.instancia.usuario?.nombre.split(' ').first ?? '';
    final paginas = [
      const ObrasPantalla(),
      SolicitudesPantalla(key: _llaveSolicitudes),
      const EntidadesPantalla(),
      const NotificacionesPantalla(),
      const PerfilPantalla(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_pestana == 0 ? 'Hola, $nombre' : _titulos[_pestana]),
        actions: const [BotonCalculadora()],
      ),
      body: IndexedStack(index: _pestana, children: paginas),
      floatingActionButton: _pestana == 1
          ? FloatingActionButton.extended(
              onPressed: () async {
                final creada = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const SolicitudNuevaPantalla()),
                );
                if (creada == true) setState(() => _llaveSolicitudes = UniqueKey());
              },
              icon: const Icon(Icons.add),
              label: const Text('Nueva solicitud'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: (i) => setState(() => _pestana = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_work_outlined), selectedIcon: Icon(Icons.home_work), label: 'Obras'),
          NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Solicitudes'),
          NavigationDestination(icon: Icon(Icons.business_outlined), selectedIcon: Icon(Icons.business), label: 'Empresas'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Avisos'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
