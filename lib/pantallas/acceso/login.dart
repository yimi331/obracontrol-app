import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../config.dart';
import '../../sesion.dart';
import '../../tema.dart';
import 'registro.dart';
import 'registro_empresa.dart';
import 'servidor.dart';

class _BotonRegistro extends StatelessWidget {
  const _BotonRegistro({required this.icono, required this.texto, required this.alTocar});
  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: alTocar,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colores.amarillo,
          side: const BorderSide(color: Colores.amarillo),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        ),
        child: Column(
          children: [
            Icon(icono),
            const SizedBox(height: 4),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      );
}

/// Logo "G" de Google en sus cuatro colores, dibujado (sin imágenes extra).
class _LogoGoogle extends StatelessWidget {
  const _LogoGoogle();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 22, height: 22, child: CustomPaint(painter: _PintorG()));
}

class _PintorG extends CustomPainter {
  const _PintorG();

  static const _azul = Color(0xFF4285F4);
  static const _verde = Color(0xFF34A853);
  static const _amarillo = Color(0xFFFBBC05);
  static const _rojo = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final grosor = size.width * 0.2;
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, size.width - grosor, size.height - grosor);
    double g(double grados) => grados * math.pi / 180;
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;

    // Arcos en sentido horario desde la derecha (0°); queda abierta arriba a la derecha
    canvas.drawArc(rect, g(0), g(45), false, p(_azul));
    canvas.drawArc(rect, g(45), g(90), false, p(_verde));
    canvas.drawArc(rect, g(135), g(75), false, p(_amarillo));
    canvas.drawArc(rect, g(210), g(105), false, p(_rojo));
    // Barra horizontal azul de la G
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2, size.height / 2 - grosor / 2, size.width / 2, grosor),
      Paint()..color = _azul,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotonGoogle extends StatelessWidget {
  const _BotonGoogle({required this.alTocar});
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: alTocar,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3C4043),
          side: const BorderSide(color: Color(0xFFDADCE0), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LogoGoogle(),
            SizedBox(width: 12),
            Text('Iniciar sesión con Google', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

/// Texto pequeño centrado entre secciones ("Inicia sesión con:", "o introduce:").
class _Separador extends StatelessWidget {
  const _Separador(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
        texto,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colores.suave, fontSize: 17, fontWeight: FontWeight.w300),
      );
}

class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _llave = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _ver = false;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Sesion.correoRecordado().then((c) {
      if (mounted && _correo.text.isEmpty) _correo.text = c;
    });
  }

  Future<void> _entrar() async {
    if (!_llave.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.entrar(_correo.text, _clave.text);
      // La Puerta (main.dart) cambia de pantalla sola al tener sesión
    } on ApiError catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// Continuar con Google. Si el correo es nuevo, abre el registro para completar los datos.
  Future<void> _conGoogle() async {
    // Versión de navegador (/app): Google no deja usar aquí el inicio de sesión
    // del teléfono, así que se usa el de la página web (misma cuenta).
    if (kIsWeb) {
      final raiz = Config.apiUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
      await launchUrl(Uri.parse('$raiz/auth/google'), webOnlyWindowName: '_self');
      return;
    }
    if (!Sesion.conGoogle) {
      setState(() => _error = 'El acceso con Google todavía no está activado. '
          'Por ahora entra con tu correo y contraseña.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final pendiente = await Sesion.instancia.entrarConGoogle();
      if (pendiente != null && mounted) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegistroPantalla(google: pendiente)));
      }
      // Si entró, la Puerta (main.dart) cambia de pantalla sola
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      // El motivo exacto ayuda a saber qué falta (credencial Android, Google Play...)
      final motivo = switch (e.code) {
        // Android también responde "cancelado" cuando Google no reconoce la app
        // (falta la credencial Android o no coincide la huella SHA-1)
        GoogleSignInExceptionCode.canceled =>
          'No se completó el inicio con Google. Si elegiste tu correo y volviste aquí, '
              'falta la credencial Android en Google Cloud (paquete co.obracontrol.obracontrol_app y huella SHA-1).',
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google no reconoce esta app. Revisa la credencial Android en Google Cloud '
              '(paquete co.obracontrol.obracontrol_app y huella SHA-1).',
        GoogleSignInExceptionCode.uiUnavailable =>
          'Este teléfono no pudo abrir la ventana de Google. Revisa que tenga Google Play actualizado.',
        _ => 'No pudimos conectarnos con Google. Inténtalo de nuevo.',
      };
      setState(() => _error = '$motivo\n(${e.code.name}${e.description == null ? '' : ': ${e.description}'})');
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// Pide el correo y el servidor envía el enlace (el mismo correo que manda la web).
  Future<void> _olvidePassword(BuildContext context) async {
    final ctrl = TextEditingController(text: _correo.text.trim());
    final llave = GlobalKey<FormState>();
    final correo = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: Form(
          key: llave,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Escribe el correo de tu cuenta y te enviaremos un enlace para crear una contraseña nueva.'),
              const SizedBox(height: 14),
              TextFormField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo electrónico'),
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Escribe un correo válido',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              if (llave.currentState!.validate()) Navigator.pop(c, ctrl.text.trim());
            },
            child: const Text('Enviar enlace'),
          ),
        ],
      ),
    );
    if (correo == null || !context.mounted) return;
    try {
      final r = await Api.instancia.post('auth/olvide-password', {'correo': correo});
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined, size: 40, color: Colores.verde),
          title: const Text('Revisa tu correo'),
          content: Text((r is Map ? r['mensaje'] as String? : null) ?? 'Te enviamos un enlace.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Entendido'))],
        ),
      );
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colores.antracita,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset('assets/logo.png', height: 84),
                  const SizedBox(height: 12),
                  const Text('ObraControl',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Cada obra, bajo control.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _llave,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _Separador('Inicia sesión con:'),
                            const SizedBox(height: 14),
                            _BotonGoogle(alTocar: _enviando ? null : _conGoogle),
                            const SizedBox(height: 6),
                            const Text('¿Primera vez? Con Google también creas tu cuenta.',
                                textAlign: TextAlign.center, style: TextStyle(color: Colores.suave, fontSize: 12)),
                            const SizedBox(height: 18),
                            const _Separador('o introduce:'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _correo,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.mail_outline)),
                              validator: (v) => (v ?? '').contains('@') ? null : 'Escribe un correo válido',
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _clave,
                              obscureText: !_ver,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _entrar(),
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _ver ? 'Ocultar' : 'Mostrar',
                                  icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                  onPressed: () => setState(() => _ver = !_ver),
                                ),
                              ),
                              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña' : null,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _olvidePassword(context),
                                child: const Text('¿Olvidaste tu contraseña?'),
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colores.rojo.withValues(alpha: .08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(_error!, style: const TextStyle(color: Colores.rojo)),
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _enviando ? null : _entrar,
                              child: _enviando
                                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                                  : const Text('Iniciar sesión'),
                            ),
                            const SizedBox(height: 8),
                            const Text('Usa la misma cuenta de la página web.',
                                textAlign: TextAlign.center, style: TextStyle(color: Colores.suave, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('¿No tienes cuenta?',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _BotonRegistro(
                          icono: Icons.person_add_alt_1_outlined,
                          texto: 'Soy cliente',
                          alTocar: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegistroPantalla())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BotonRegistro(
                          icono: Icons.business_outlined,
                          texto: 'Registrar mi empresa',
                          alTocar: () async {
                            final correo = await Navigator.of(context).push<String>(
                              MaterialPageRoute(builder: (_) => const RegistroEmpresaPantalla()),
                            );
                            if (correo != null && mounted) {
                              setState(() {
                                _correo.text = correo;
                                _error = null;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Las empresas quedan en revisión hasta que el administrador valide su NIT y certificado.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  // Antes era la tuerca de arriba: tocar aquí abre la dirección del servidor
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () async {
                      await mostrarServidor(context);
                      setState(() {});
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('Servidor: ${Config.apiUrl}  ·  Cambiar',
                          textAlign: TextAlign.center, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
