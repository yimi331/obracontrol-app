import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../sesion.dart';
import '../../tema.dart';

/// Lista de chequeo de seguridad del día (función solo de la app).
/// El trabajador la revisa en la obra antes de empezar; queda guardada en
/// su teléfono con la fecha, una vez por día.
class Seguridad {
  static const puntos = [
    ('Casco puesto y en buen estado', Icons.construction),
    ('Botas de seguridad', Icons.hiking),
    ('Guantes adecuados para la tarea', Icons.back_hand_outlined),
    ('Gafas o careta de protección', Icons.visibility_outlined),
    ('Chaleco reflectivo', Icons.checkroom_outlined),
    ('Arnés y línea de vida si trabajo a más de 1,5 m', Icons.height),
    ('Zona de trabajo señalizada y despejada', Icons.warning_amber_rounded),
    ('Herramientas y extensiones revisadas', Icons.handyman_outlined),
  ];

  static String _llave() => 'seguridad_${Sesion.instancia.usuario?.id ?? 0}';
  static String hoy([DateTime? ahora]) => DateFormat('yyyy-MM-dd').format(ahora ?? DateTime.now());

  static Future<bool> completaHoy() async =>
      (await SharedPreferences.getInstance()).getString(_llave()) == hoy();

  static Future<void> marcarHoy() async =>
      (await SharedPreferences.getInstance()).setString(_llave(), hoy());
}

/// Aviso arriba de "Mis actividades": pendiente (amarillo) o lista (verde).
class AvisoSeguridad extends StatefulWidget {
  const AvisoSeguridad({super.key});

  @override
  State<AvisoSeguridad> createState() => _AvisoSeguridadState();
}

class _AvisoSeguridadState extends State<AvisoSeguridad> {
  bool? _lista;

  @override
  void initState() {
    super.initState();
    _leer();
  }

  Future<void> _leer() async {
    final lista = await Seguridad.completaHoy();
    if (mounted) setState(() => _lista = lista);
  }

  @override
  Widget build(BuildContext context) {
    if (_lista == null) return const SizedBox.shrink();
    final lista = _lista!;
    return Material(
      color: lista ? Colores.verde.withValues(alpha: .1) : Colores.amarillo.withValues(alpha: .25),
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SeguridadPantalla()));
          _leer();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Icon(lista ? Icons.verified_user : Icons.health_and_safety_outlined, color: lista ? Colores.verde : Colores.antracita),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                lista ? 'Lista de seguridad de hoy completa' : 'Antes de empezar: revisa tu lista de seguridad de hoy',
                style: TextStyle(fontWeight: FontWeight.w700, color: lista ? Colores.verde : Colores.antracita),
              ),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}

class SeguridadPantalla extends StatefulWidget {
  const SeguridadPantalla({super.key});

  @override
  State<SeguridadPantalla> createState() => _SeguridadPantallaState();
}

class _SeguridadPantallaState extends State<SeguridadPantalla> {
  final _marcados = <int>{};
  bool _yaHoy = false;

  @override
  void initState() {
    super.initState();
    Seguridad.completaHoy().then((v) {
      if (mounted && v) {
        setState(() {
          _yaHoy = true;
          _marcados.addAll(List.generate(Seguridad.puntos.length, (i) => i));
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final todos = _marcados.length == Seguridad.puntos.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Seguridad de hoy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now()),
              style: const TextStyle(color: Colores.suave, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Revisa cada punto antes de empezar a trabajar.', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (var i = 0; i < Seguridad.puntos.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: CheckboxListTile(
                value: _marcados.contains(i),
                onChanged: _yaHoy ? null : (v) => setState(() => v == true ? _marcados.add(i) : _marcados.remove(i)),
                secondary: Icon(Seguridad.puntos[i].$2, color: Colores.antracita),
                title: Text(Seguridad.puntos[i].$1),
              ),
            ),
          const SizedBox(height: 12),
          if (_yaHoy)
            const Text('✓ Ya completaste la lista hoy. Mañana se vuelve a pedir.',
                textAlign: TextAlign.center, style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w700))
          else ...[
            FilledButton.icon(
              onPressed: todos
                  ? () async {
                      await Seguridad.marcarHoy();
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  : null,
              icon: const Icon(Icons.verified_user_outlined),
              label: Text(todos ? 'Listo, empezar a trabajar' : 'Faltan ${Seguridad.puntos.length - _marcados.length} puntos'),
            ),
            const SizedBox(height: 8),
            const Text('Si te falta algún elemento, avísale al líder de obra antes de empezar.',
                textAlign: TextAlign.center, style: TextStyle(color: Colores.suave, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}
