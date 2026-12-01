import 'package:material_ui/material_ui.dart';

import '../../tema.dart';
import '../../util/calculos.dart';

/// Calculadora de materiales (función solo de la app): pintura, pisos/enchape y drywall.
/// Funciona sin internet.
class CalculadoraPantalla extends StatelessWidget {
  const CalculadoraPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Calculadora de materiales'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.format_paint_outlined), text: 'Pintura'),
            Tab(icon: Icon(Icons.grid_on_outlined), text: 'Pisos'),
            Tab(icon: Icon(Icons.view_week_outlined), text: 'Drywall'),
          ]),
        ),
        body: const TabBarView(children: [_Pintura(), _Piso(), _Drywall()]),
      ),
    );
  }
}

/// Botón de la barra superior que abre la calculadora.
class BotonCalculadora extends StatelessWidget {
  const BotonCalculadora({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Calculadora de materiales',
        icon: const Icon(Icons.calculate_outlined),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CalculadoraPantalla())),
      );
}

double _n(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.').trim()) ?? 0;
String _m2(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} m²';

class _Campo extends StatelessWidget {
  const _Campo(this.ctrl, this.etiqueta, {this.sufijo = 'm', required this.alCambiar});
  final TextEditingController ctrl;
  final String etiqueta;
  final String sufijo;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => alCambiar(),
          decoration: InputDecoration(labelText: etiqueta, suffixText: sufijo),
        ),
      );
}

class _Resultado extends StatelessWidget {
  const _Resultado({required this.filas, required this.nota});
  final List<(String, String)> filas;
  final String nota;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colores.antracita, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NECESITAS', style: TextStyle(color: Colores.amarillo, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: .8)),
            const SizedBox(height: 8),
            for (final (etiqueta, valor) in filas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(etiqueta, style: const TextStyle(color: Colors.white70))),
                  Text(valor, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                ]),
              ),
            const SizedBox(height: 8),
            Text(nota, style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
          ],
        ),
      );
}

class _Pintura extends StatefulWidget {
  const _Pintura();
  @override
  State<_Pintura> createState() => _PinturaState();
}

class _PinturaState extends State<_Pintura> {
  final _largo = TextEditingController(), _alto = TextEditingController(text: '2,4'), _desc = TextEditingController();
  int _manos = 2;

  @override
  Widget build(BuildContext context) {
    final r = calcularPintura(largo: _n(_largo), alto: _n(_alto), descuentos: _n(_desc), manos: _manos);
    void cambiar() => setState(() {});
    return ListView(padding: const EdgeInsets.all(18), children: [
      _Campo(_largo, 'Largo total de los muros', alCambiar: cambiar),
      _Campo(_alto, 'Altura', alCambiar: cambiar),
      _Campo(_desc, 'Descontar puertas y ventanas', sufijo: 'm²', alCambiar: cambiar),
      const Text('Manos de pintura', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      SegmentedButton<int>(
        segments: const [ButtonSegment(value: 1, label: Text('1')), ButtonSegment(value: 2, label: Text('2')), ButtonSegment(value: 3, label: Text('3'))],
        selected: {_manos},
        onSelectionChanged: (s) => setState(() => _manos = s.first),
      ),
      const SizedBox(height: 14),
      _Resultado(filas: [
        ('Área a pintar', _m2(r.areaNeta)),
        ('Galones', '${r.galones}'),
        if (r.galones >= 5) ('Equivale a', '${r.cunetes} cuñete${r.cunetes == 1 ? '' : 's'} + ${r.galonesSueltos} gal'),
      ], nota: 'Vinilo tipo 1: un galón cubre unos 30 m² por mano. Suma un galón si la pared es nueva o muy porosa.'),
    ]);
  }
}

class _Piso extends StatefulWidget {
  const _Piso();
  @override
  State<_Piso> createState() => _PisoState();
}

class _PisoState extends State<_Piso> {
  final _largo = TextEditingController(), _ancho = TextEditingController(), _caja = TextEditingController(text: '1,44');

  @override
  Widget build(BuildContext context) {
    final r = calcularPiso(largo: _n(_largo), ancho: _n(_ancho), m2PorCaja: _n(_caja));
    void cambiar() => setState(() {});
    return ListView(padding: const EdgeInsets.all(18), children: [
      _Campo(_largo, 'Largo del espacio', alCambiar: cambiar),
      _Campo(_ancho, 'Ancho del espacio (o alto del muro a enchapar)', alCambiar: cambiar),
      _Campo(_caja, 'Metros que trae cada caja', sufijo: 'm²', alCambiar: cambiar),
      _Resultado(filas: [
        ('Área', _m2(r.area)),
        ('Con 10 % de desperdicio', _m2(r.areaConDesperdicio)),
        ('Cajas', '${r.cajas}'),
        ('Pegante (bultos de 25 kg)', '${r.bultosPegante}'),
      ], nota: 'El 10 % extra cubre cortes y piezas partidas. Un bulto de pegante rinde unos 4 m².'),
    ]);
  }
}

class _Drywall extends StatefulWidget {
  const _Drywall();
  @override
  State<_Drywall> createState() => _DrywallState();
}

class _DrywallState extends State<_Drywall> {
  final _largo = TextEditingController(), _alto = TextEditingController(text: '2,4');
  int _caras = 2;

  @override
  Widget build(BuildContext context) {
    final r = calcularDrywall(largo: _n(_largo), alto: _n(_alto), caras: _caras);
    void cambiar() => setState(() {});
    return ListView(padding: const EdgeInsets.all(18), children: [
      _Campo(_largo, 'Largo del muro', alCambiar: cambiar),
      _Campo(_alto, 'Altura del muro', alCambiar: cambiar),
      const Text('Caras forradas', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      SegmentedButton<int>(
        segments: const [ButtonSegment(value: 1, label: Text('Una cara')), ButtonSegment(value: 2, label: Text('Dos caras'))],
        selected: {_caras},
        onSelectionChanged: (s) => setState(() => _caras = s.first),
      ),
      const SizedBox(height: 14),
      _Resultado(filas: [
        ('Área del muro', _m2(r.area)),
        ('Láminas 1,22 × 2,44', '${r.laminas}'),
        ('Parales (cada 61 cm)', '${r.perfilesParal}'),
        ('Tornillos', '${r.tornillos}'),
      ], nota: 'Incluye 5 % de desperdicio. Faltan canales, cinta y masilla: pídelos según el largo del muro.'),
    ]);
  }
}
