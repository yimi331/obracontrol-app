import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'pantallas/admin/empresas_admin.dart';
import 'pantallas/acceso/cuenta.dart';
import 'pantallas/acceso/login.dart';
import 'pantallas/cliente/inicio_cliente.dart';
import 'pantallas/sin_acceso.dart';
import 'pantallas/trabajador/inicio_trabajador.dart';
import 'sesion.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await Config.cargar();
  Sesion.instancia.iniciar();
  runApp(const ObraControlApp());
}

class ObraControlApp extends StatelessWidget {
  const ObraControlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ObraControl',
      debugShowCheckedModeBanner: false,
      theme: temaObraControl(),
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO'), Locale('es')],
      // Textos del sistema en español (calendario, "Pegar", "Cancelar"...)
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Puerta(),
    );
  }
}

/// Decide qué pantalla mostrar según la sesión y el rol del usuario.
class Puerta extends StatelessWidget {
  const Puerta({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sesion.instancia,
      builder: (context, _) {
        final sesion = Sesion.instancia;
        if (sesion.cargando) return const _Bienvenida();

        final u = sesion.usuario;
        if (u == null) return const LoginPantalla();

        // Igual que la web: primero cambiar la contraseña generada y aceptar la política
        if (u.debeCambiarPassword) return const CambiarPasswordPantalla(obligatoria: true);
        if (!u.politicaVigente) return const PoliticaPantalla();

        if (u.esCliente) return InicioCliente(key: ValueKey(u.id));
        if (u.esTrabajador) return InicioTrabajador(key: ValueKey(u.id));
        if (u.esSuperAdmin) return EmpresasAdminPantalla(key: ValueKey(u.id));
        return const SinAccesoPantalla();
      },
    );
  }
}

class _Bienvenida extends StatelessWidget {
  const _Bienvenida();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colores.antracita,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/logo.png', width: 96, height: 96),
            const SizedBox(height: 16),
            const Text('ObraControl', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: Colores.amarillo),
          ],
        ),
      ),
    );
  }
}
