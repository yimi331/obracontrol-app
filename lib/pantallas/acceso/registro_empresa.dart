import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../tema.dart';

/// Registro de empresa (POST /auth/registro-entidad). Mismas reglas que la web:
/// la empresa queda EN REVISIÓN y no puede iniciar sesión hasta que el
/// super admin revise el NIT y el certificado y la verifique.
class RegistroEmpresaPantalla extends StatefulWidget {
  const RegistroEmpresaPantalla({super.key});

  @override
  State<RegistroEmpresaPantalla> createState() => _RegistroEmpresaPantallaState();
}

class _RegistroEmpresaPantallaState extends State<RegistroEmpresaPantalla> {
  static const _maxBytes = 20 * 1024 * 1024; // 20 MB, igual que la web

  final _llave = GlobalKey<FormState>();
  final _razon = TextEditingController();
  final _nit = TextEditingController();
  final _telefono = TextEditingController();
  final _descripcion = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  XFile? _certificado;
  int _pesoCertificado = 0;
  bool _acepta = false;
  bool _ver = false;
  bool _enviando = false;
  Map<String, List<String>> _errores = {};
  String? _error;

  String? _errorDe(String campo) => _errores[campo]?.first;

  @override
  void dispose() {
    for (final c in [_razon, _nit, _telefono, _descripcion, _correo, _clave]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _elegirCertificado() async {
    final archivo = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'], mimeTypes: ['application/pdf'], uniformTypeIdentifiers: ['com.adobe.pdf']),
    ]);
    if (archivo == null) return;
    final peso = await archivo.length();
    setState(() {
      _errores.remove('certificado');
      if (!archivo.name.toLowerCase().endsWith('.pdf')) {
        _errores['certificado'] = ['El certificado debe ser un archivo PDF.'];
        return;
      }
      if (peso > _maxBytes) {
        _errores['certificado'] = ['El certificado no puede pesar más de 20 MB.'];
        return;
      }
      _certificado = archivo;
      _pesoCertificado = peso;
    });
  }

  Future<void> _enviar() async {
    setState(() {
      _errores = {};
      _error = null;
    });
    final formularioBien = _llave.currentState!.validate();
    if (_certificado == null) {
      setState(() => _errores['certificado'] = ['Adjunta el certificado de Cámara de Comercio (PDF).']);
    }
    if (!formularioBien || _certificado == null) {
      setState(() => _error = 'Revisa los datos marcados en rojo.');
      return;
    }
    if (!_acepta) {
      setState(() => _error = 'Debes aceptar la política de tratamiento de datos.');
      return;
    }

    setState(() => _enviando = true);
    try {
      final r = await Api.instancia.multipart(
        'auth/registro-entidad',
        {
          'razon_social': _razon.text.trim(),
          'nit': _nit.text.trim(),
          'telefono_contacto': _telefono.text.trim(),
          'descripcion': _descripcion.text.trim(),
          'correo': _correo.text.trim(),
          'password': _clave.text,
          'acepta_politica': '1',
        },
        [_certificado!],
        campoArchivo: 'certificado',
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.hourglass_top_rounded, size: 40, color: Colores.amarillo),
          title: const Text('Empresa en revisión'),
          content: Text(
            (r is Map ? r['mensaje'] as String? : null) ??
                'Recibimos el registro. Podrás iniciar sesión cuando el administrador lo verifique.',
          ),
          actions: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Entendido'))],
        ),
      );
      if (mounted) Navigator.of(context).pop(_correo.text.trim());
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
    final errorCert = _errorDe('certificado');
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar mi empresa')),
      body: Form(
        key: _llave,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colores.amarillo.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined, color: Colores.antracita),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Para proteger a los clientes, cada empresa se valida antes de usar ObraControl. '
                      'El administrador revisa el NIT y el certificado de Cámara de Comercio; '
                      'mientras tanto la cuenta queda en revisión.',
                      style: TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _Seccion('Datos de la empresa'),
            TextFormField(
              controller: _razon,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'Razón social', hintText: 'Constructora Ejemplo S.A.S.', errorText: _errorDe('razon_social')),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe la razón social' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nit,
              decoration: InputDecoration(
                labelText: 'NIT con dígito de verificación',
                hintText: '900123456-7',
                errorText: _errorDe('nit'),
              ),
              validator: (v) {
                final t = (v ?? '').replaceAll(RegExp(r'[\s.]'), '');
                return RegExp(r'^[0-9]{8,10}-[0-9]$').hasMatch(t) ? null : 'Formato: 900123456-7';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: 'Teléfono de contacto', hintText: '6012345678', errorText: _errorDe('telefono_contacto')),
              validator: (v) {
                final t = (v ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
                return RegExp(r'^(\+57)?[0-9]{7,10}$').hasMatch(t) ? null : 'Entre 7 y 10 números';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descripcion,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: '¿A qué se dedica la empresa?',
                hintText: 'Ej.: Construcción de vivienda y remodelación de cocinas y baños en Bogotá.',
                alignLabelWithHint: true,
                errorText: _errorDe('descripcion'),
              ),
              validator: (v) => (v ?? '').trim().length < 20 ? 'Escribe al menos 20 caracteres' : null,
            ),
            const SizedBox(height: 4),
            const _Seccion('Certificado de Cámara de Comercio'),
            OutlinedButton.icon(
              onPressed: _enviando ? null : _elegirCertificado,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                alignment: Alignment.centerLeft,
                side: BorderSide(color: errorCert != null ? Colores.rojo : Colores.linea),
              ),
              icon: Icon(_certificado == null ? Icons.upload_file_rounded : Icons.picture_as_pdf_rounded,
                  color: _certificado == null ? Colores.antracita : Colores.rojo),
              label: Text(
                _certificado == null
                    ? 'Elegir PDF (máximo 20 MB)'
                    : '${_certificado!.name}  ·  ${(_pesoCertificado / 1024).ceil()} KB',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                errorCert ?? 'Certificado de existencia y representación legal, no mayor a 30 días.',
                style: TextStyle(fontSize: 12, color: errorCert != null ? Colores.rojo : Colores.suave),
              ),
            ),
            const SizedBox(height: 18),
            const _Seccion('Cuenta del administrador de la empresa'),
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: 'Correo electrónico', errorText: _errorDe('correo')),
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Escribe un correo válido',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clave,
              obscureText: !_ver,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                helperText: 'Mínimo 8 caracteres, con letras y números',
                errorText: _errorDe('password'),
                suffixIcon: IconButton(
                  tooltip: _ver ? 'Ocultar' : 'Mostrar',
                  icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _ver = !_ver),
                ),
              ),
              validator: (v) {
                final t = v ?? '';
                if (t.length < 8) return 'Mínimo 8 caracteres';
                if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'[0-9]').hasMatch(t)) return 'Incluye letras y números';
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
                'Acepto los términos de uso y autorizo el tratamiento de los datos (Ley 1581 de 2012).',
                style: TextStyle(fontSize: 13),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: const TextStyle(color: Colores.rojo, fontWeight: FontWeight.w600)),
              ),
            FilledButton(
              onPressed: _enviando ? null : _enviar,
              child: _enviando
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Enviar a revisión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(texto.toUpperCase(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .6, color: Colores.suave)),
      );
}
