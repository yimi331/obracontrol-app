import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obracontrol_app/config.dart';
import 'package:obracontrol_app/pantallas/acceso/login.dart';
import 'package:obracontrol_app/tema.dart';
import 'package:obracontrol_app/util/acciones_movil.dart';
import 'package:obracontrol_app/util/calculos.dart';
import 'package:obracontrol_app/util/formato.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('es');
  });

  group('Config.normalizar (dirección del servidor)', () {
    test('agrega http, puerto 8000 y /api/v1 a una IP sola', () {
      expect(Config.normalizar('192.168.1.75'), 'http://192.168.1.75:8000/api/v1');
    });
    test('respeta el puerto y quita la barra final', () {
      expect(Config.normalizar('http://10.0.2.2:8001/'), 'http://10.0.2.2:8001/api/v1');
    });
    test('una dirección de túnel va por https y sin puerto', () {
      expect(Config.normalizar('algo-raro.trycloudflare.com'), 'https://algo-raro.trycloudflare.com/api/v1');
    });
    test('detecta una dirección incompleta', () {
      expect(Config.esValida('http://.trycloudflare.com:8000/api/v1'), isFalse);
      expect(Config.esValida('https://algo-raro.trycloudflare.com/api/v1'), isTrue);
    });
    test('no duplica /api/v1', () {
      expect(Config.normalizar('http://localhost:8000/api/v1'), 'http://localhost:8000/api/v1');
    });
  });

  group('Formatos', () {
    test('pesos colombianos sin decimales', () {
      expect(pesos(6934000), r'$ 6.934.000');
      expect(pesos(null), '—');
    });
    test('fecha en español', () {
      expect(fecha('2026-11-18'), '18 nov 2026');
    });
    test('estados con texto legible', () {
      expect(Estado.de('EN_EJECUCION').texto, 'En ejecución');
      expect(Estado.de('COMPLETADA').texto, 'Completada');
    });
  });

  group('Calculadora de materiales', () {
    test('pintura: 10 m × 2,4 m menos 2 m², 2 manos → 22 m² y 2 galones', () {
      final r = calcularPintura(largo: 10, alto: 2.4, descuentos: 2);
      expect(r.areaNeta, closeTo(22, 1e-9));
      expect(r.galones, 2);
    });
    test('pintura: 30 galones son 6 cuñetes', () {
      final r = calcularPintura(largo: 45, alto: 10, manos: 2);
      expect(r.galones, 30);
      expect(r.cunetes, 6);
      expect(r.galonesSueltos, 0);
    });
    test('piso: 4 × 3 m con cajas de 1,44 m² → 13,2 m² y 10 cajas', () {
      final r = calcularPiso(largo: 4, ancho: 3, m2PorCaja: 1.44);
      expect(r.areaConDesperdicio, closeTo(13.2, 1e-9));
      expect(r.cajas, 10);
      expect(r.bultosPegante, 3);
    });
    test('drywall: muro 3 × 2,4 m a dos caras → 6 láminas', () {
      final r = calcularDrywall(largo: 3, alto: 2.4);
      expect(r.laminas, 6);
      expect(r.perfilesParal, 6);
    });
    test('valores vacíos no dan negativos ni errores', () {
      expect(calcularPintura(largo: 0, alto: 2.4, descuentos: 5).galones, 0);
      expect(calcularPiso(largo: 0, ancho: 0, m2PorCaja: 0).cajas, 0);
    });
  });

  group('Acciones del celular', () {
    test('número colombiano para llamar y WhatsApp', () {
      expect(AccionesMovil.numeroInternacional('+57 300 123 4567'), '573001234567');
      expect(AccionesMovil.numeroInternacional('3001234567'), '573001234567');
      expect(AccionesMovil.numeroInternacional('+576017451820'), '576017451820');
    });
    test('el mapa agrega Bogotá y Colombia', () {
      final u = AccionesMovil.enlaceMapa('Cra. 13 # 58-24, Chapinero');
      expect(u.queryParameters['query'], 'Cra. 13 # 58-24, Chapinero, Bogotá, Colombia');
    });
    test('WhatsApp lleva el mensaje', () {
      final u = AccionesMovil.enlaceWhatsApp('3001234567', 'Hola');
      expect(u.toString(), 'https://wa.me/573001234567?text=Hola');
    });
  });

  testWidgets('la pantalla de login muestra los campos y valida', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: temaObraControl(), home: const LoginPantalla()));
    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pump();
    expect(find.text('Escribe un correo válido'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
  });
}
