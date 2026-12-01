import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../sesion.dart';
import '../../tema.dart';

/// Registro de cliente (POST /auth/registro-cliente). Mismas reglas que la web.
/// Con [google], completa el registro de un correo de Google: no pide correo
/// ni contraseña (POST /auth/google-registro).
class RegistroPantalla extends StatefulWidget {
  const RegistroPantalla({super.key, this.google});

  final RegistroGoogle? google;

  @override
  State<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends State<RegistroPantalla> {
  final _llave = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _documento = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  String _tipo = 'NATURAL';
  bool _acepta = false;
  bool _enviando = false;
  Map<String, List<String>> _errores = {};
  String? _error;

  String? _errorDe(String campo) => _errores[campo]?.first;

  @override
  void initState() {
    super.initState();
    _nombre.text = widget.google?.nombre ?? '';
  }

  Future<void> _enviar() async {
    setState(() {
      _errores = {};
      _error = null;
    });
    if (!_llave.currentState!.validate()) return;
    if (!_acepta) {
      setState(() => _error = 'Debes aceptar la política de tratamiento de datos.');
      return;
    }
    setState(() => _enviando = true);
    try {
      final datos = {
        'tipo_persona': _tipo,
        'nombre_razon_social': _nombre.text.trim(),
        'documento': _documento.text.trim(),
        'telefono': _telefono.text.trim(),
        'acepta_politica': true,
      };
      final google = widget.google;
      if (google != null) {
        await Sesion.instancia.registrarConGoogle(google, {...datos, 'password': _clave.text});
      } else {
        await Sesion.instancia.registrarCliente({...datos, 'correo': _correo.text.trim(), 'password': _clave.text});
      }
      if (mounted) Navigator.of(context).pop();
    } on ApiError catch (e) {
      setState(() {
        _errores = e.errores;
        _error = e.errores.isEmpty ? e.mensaje : 'Revisa los datos marcados en rojo.';
      });
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.google == null ? 'Crear cuenta de cliente' : 'Completa tu registro')),
      body: Form(
        key: _llave,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.google != null) ...[
              Text(
                'Vas a crear tu cuenta con ${widget.google!.correo}. '
                'Completa estos datos una sola vez; después podrás entrar con Google '
                'o con tu correo y la contraseña que crees aquí.',
              ),
              const SizedBox(height: 16),
            ],
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'NATURAL', label: Text('Persona natural'), icon: Icon(Icons.person_outline)),
                ButtonSegment(value: 'JURIDICA', label: Text('Empresa'), icon: Icon(Icons.business_outlined)),
              ],
              selected: {_tipo},
              onSelectionChanged: (s) => setState(() => _tipo = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombre,
              decoration: InputDecoration(
                labelText: _tipo == 'NATURAL' ? 'Nombre completo' : 'Razón social',
                errorText: _errorDe('nombre_razon_social'),
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _documento,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _tipo == 'NATURAL' ? 'Número de cédula' : 'NIT con dígito (900123456-7)',
                errorText: _errorDe('documento'),
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Teléfono',
                hintText: '3001234567',
                errorText: _errorDe('telefono'),
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
            ),
            if (widget.google == null) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: 'Correo electrónico', errorText: _errorDe('correo')),
                validator: (v) => (v ?? '').contains('@') ? null : 'Escribe un correo válido',
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _clave,
              obscureText: true,
              decoration: InputDecoration(
                labelText: widget.google == null ? 'Contraseña' : 'Crea una contraseña',
                helperText: 'Mínimo 8 caracteres, con letras y números',
                errorText: _errorDe('password'),
              ),
              validator: (v) {
                final t = v ?? '';
                if (t.length < 8) return 'Mínimo 8 caracteres';
                if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'[0-9]').hasMatch(t)) {
                  return 'Incluye letras y números';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _acepta,
              onChanged: (v) => setState(() => _acepta = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Acepto los términos de uso y autorizo el tratamiento de mis datos personales (Ley 1581 de 2012).',
                style: TextStyle(fontSize: 13),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colores.rojo, fontWeight: FontWeight.w600),
                ),
              ),
            FilledButton(
              onPressed: _enviando ? null : _enviar,
              child: _enviando
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Crear cuenta'),
            ),
          ],
        ),
      ),
    );
  }
}
