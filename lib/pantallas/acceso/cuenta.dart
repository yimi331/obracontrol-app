import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../sesion.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

/// Cambiar contraseña. Es obligatoria para los trabajadores nuevos
/// (la contraseña se la generó la empresa).
class CambiarPasswordPantalla extends StatefulWidget {
  const CambiarPasswordPantalla({super.key, this.obligatoria = false});
  final bool obligatoria;

  @override
  State<CambiarPasswordPantalla> createState() => _CambiarPasswordPantallaState();
}

class _CambiarPasswordPantallaState extends State<CambiarPasswordPantalla> {
  final _llave = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetir = TextEditingController();
  bool _enviando = false;
  Map<String, List<String>> _errores = {};

  Future<void> _guardar() async {
    setState(() => _errores = {});
    if (!_llave.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await Api.instancia.put('cuenta/password', {
        'password_actual': _actual.text,
        'password': _nueva.text,
        'password_confirmation': _repetir.text,
      });
      await Sesion.instancia.refrescar();
      if (!mounted) return;
      avisar(context, 'Tu contraseña se cambió correctamente.');
      if (!widget.obligatoria) Navigator.of(context).pop();
    } on ApiError catch (e) {
      setState(() => _errores = e.errores);
      if (e.errores.isEmpty && mounted) avisar(context, e.mensaje, error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cambiar contraseña'),
        automaticallyImplyLeading: !widget.obligatoria,
        actions: [
          if (widget.obligatoria)
            TextButton(onPressed: Sesion.instancia.salir, child: const Text('Salir', style: TextStyle(color: Colors.white))),
        ],
      ),
      body: Form(
        key: _llave,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.obligatoria)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF7D9), borderRadius: BorderRadius.circular(8)),
                child: const Text('Antes de continuar, cambia la contraseña que te asignó la empresa por una tuya.'),
              ),
            TextFormField(
              controller: _actual,
              obscureText: true,
              decoration: InputDecoration(labelText: 'Contraseña actual', errorText: _errores['password_actual']?.first),
              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña actual' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nueva,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Contraseña nueva',
                helperText: 'Mínimo 8 caracteres, con letras y números',
                errorText: _errores['password']?.first,
              ),
              validator: (v) {
                final t = v ?? '';
                if (t.length < 8) return 'Mínimo 8 caracteres';
                if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'[0-9]').hasMatch(t)) return 'Incluye letras y números';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _repetir,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Repite la contraseña nueva'),
              validator: (v) => v != _nueva.text ? 'Las contraseñas no coinciden' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _enviando ? null : _guardar,
              child: _enviando
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Guardar contraseña'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aceptar la Política de Tratamiento de Datos (Ley 1581) cuando falta.
class PoliticaPantalla extends StatefulWidget {
  const PoliticaPantalla({super.key});

  @override
  State<PoliticaPantalla> createState() => _PoliticaPantallaState();
}

class _PoliticaPantallaState extends State<PoliticaPantalla> {
  bool _acepta = false;

  @override
  Widget build(BuildContext context) {
    final version = Sesion.instancia.usuario?.versionPolitica ?? '1.0';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tratamiento de datos'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: Sesion.instancia.salir, child: const Text('Salir', style: TextStyle(color: Colors.white)))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Política de Tratamiento de Datos · versión $version',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const Text(
            'ObraControl usa tus datos (nombre, documento, teléfono y correo) solo para prestar el servicio: '
            'gestionar solicitudes, cotizaciones y el seguimiento de las obras. Se tratan según la Ley 1581 de 2012. '
            'Puedes conocer, actualizar o pedir que se eliminen tus datos escribiendo al administrador.',
            style: TextStyle(height: 1.5),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _acepta,
            onChanged: (v) => setState(() => _acepta = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Acepto la política de tratamiento de datos.'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: !_acepta
                ? null
                : () async {
                    final ok = await ejecutar(context, () => Api.instancia.post('cuenta/politica', {'acepta_politica': true}));
                    if (ok) await Sesion.instancia.refrescar();
                  },
            child: const Text('Continuar'),
          ),
          const SizedBox(height: 8),
          const Text('Si no aceptas, no podrás usar la app.', textAlign: TextAlign.center, style: TextStyle(color: Colores.suave)),
        ],
      ),
    );
  }
}
