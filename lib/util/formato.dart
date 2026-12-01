import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

// "$ 6.934.000" (en Colombia el signo va adelante)
final _pesos = NumberFormat('#,##0', 'es_CO');
final _fecha = DateFormat('d MMM yyyy', 'es');
final _fechaHora = DateFormat("d MMM yyyy, h:mm a", 'es');

String pesos(dynamic valor) => valor == null ? '—' : '\$ ${_pesos.format(num.tryParse('$valor') ?? 0)}';

String fecha(dynamic texto) {
  final f = DateTime.tryParse('${texto ?? ''}');
  return f == null ? '—' : _fecha.format(f);
}

String fechaHora(dynamic texto) {
  final f = DateTime.tryParse('${texto ?? ''}');
  return f == null ? '—' : _fechaHora.format(f);
}

String porcentaje(dynamic valor) {
  final n = num.tryParse('$valor') ?? 0;
  return '${n.toStringAsFixed(n == n.roundToDouble() ? 0 : 1)} %';
}

/// Texto y color de cada estado que manda la API.
class Estado {
  const Estado(this.texto, this.color);
  final String texto;
  final Color color;

  static Estado de(String? codigo) => switch (codigo) {
        // Obra
        'EN_EJECUCION' => const Estado('En ejecución', Colores.azul),
        'FINALIZADA_LIDER' => const Estado('Terminada por el líder', Colores.naranja),
        'APROBADA_ENTIDAD' => const Estado('Aprobada por la empresa', Colores.naranja),
        'APROBADA_CLIENTE' => const Estado('Recibida por el cliente', Colores.verde),
        'CERRADA' => const Estado('Cerrada', Colores.suave),
        // Actividad
        'PENDIENTE' => const Estado('Pendiente', Colores.suave),
        'EN_CURSO' => const Estado('En curso', Colores.azul),
        'COMPLETADA' => const Estado('Completada', Colores.verde),
        // Solicitud / envío / cotización / novedad
        'BORRADOR' => const Estado('Borrador', Colores.suave),
        'ABIERTA' => const Estado('Abierta', Colores.azul),
        'APROBADA' => const Estado('Aprobada', Colores.verde),
        'ACEPTADA' => const Estado('Aceptada', Colores.verde),
        'RECHAZADA' => const Estado('Rechazada', Colores.rojo),
        'EXPIRADA' => const Estado('Expirada', Colores.suave),
        'CANCELADA' => const Estado('Cancelada', Colores.suave),
        'ADJUDICADA' => const Estado('Adjudicada', Colores.verde),
        'EN_OBRA' => const Estado('En obra', Colores.verde),
        // Empresa (verificación)
        'VERIFICADA' => const Estado('Verificada', Colores.verde),
        'EN_REVISION' => const Estado('En revisión', Colores.naranja),
        _ => Estado((codigo ?? '—').replaceAll('_', ' ').toLowerCase(), Colores.suave),
      };
}
