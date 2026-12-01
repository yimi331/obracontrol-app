/// Cálculos de la calculadora de materiales (solo en la app). Son aproximados:
/// sirven para estimar en la obra, no reemplazan la cotización del proveedor.
library;

double _area(double ancho, double alto) => ancho > 0 && alto > 0 ? ancho * alto : 0;

class ResultadoPintura {
  const ResultadoPintura(this.areaNeta, this.galones, this.cunetes, this.galonesSueltos);
  final double areaNeta;
  final int galones;
  final int cunetes;        // cuñete = 5 galones
  final int galonesSueltos; // lo que no completa un cuñete
}

/// Muro de [largo] × [alto] metros menos [descuentos] m² (puertas y ventanas).
/// [rendimiento] m² que cubre un galón por mano (vinilo tipo 1: ~30 m²).
ResultadoPintura calcularPintura({
  required double largo,
  required double alto,
  double descuentos = 0,
  int manos = 2,
  double rendimiento = 30,
}) {
  final neta = (_area(largo, alto) - descuentos).clamp(0, double.infinity).toDouble();
  final galones = neta == 0 ? 0 : (neta * manos / rendimiento).ceil();
  return ResultadoPintura(neta, galones, galones ~/ 5, galones % 5);
}

class ResultadoPiso {
  const ResultadoPiso(this.area, this.areaConDesperdicio, this.cajas, this.bultosPegante);
  final double area;
  final double areaConDesperdicio;
  final int cajas;
  final int bultosPegante; // bulto de 25 kg ≈ 4 m²
}

/// Piso o enchape de [largo] × [ancho] metros con cajas de [m2PorCaja] m².
ResultadoPiso calcularPiso({
  required double largo,
  required double ancho,
  required double m2PorCaja,
  double desperdicio = 0.10,
  double m2PorBultoPegante = 4,
}) {
  final area = _area(largo, ancho);
  final total = area * (1 + desperdicio);
  return ResultadoPiso(
    area,
    total,
    area == 0 || m2PorCaja <= 0 ? 0 : (total / m2PorCaja - 1e-9).ceil(),
    area == 0 ? 0 : (area / m2PorBultoPegante - 1e-9).ceil(),
  );
}

class ResultadoDrywall {
  const ResultadoDrywall(this.area, this.laminas, this.tornillos, this.perfilesParal);
  final double area;
  final int laminas;
  final int tornillos;
  final int perfilesParal; // parales de 2,44 m cada 0,61 m
}

/// Muro de drywall de [largo] × [alto] metros, forrado por [caras] caras.
/// Lámina estándar 1,22 × 2,44 m (2,98 m²) y 5 % de desperdicio.
ResultadoDrywall calcularDrywall({required double largo, required double alto, int caras = 2}) {
  const areaLamina = 1.22 * 2.44;
  final area = _area(largo, alto);
  final laminas = area == 0 ? 0 : (area * caras * 1.05 / areaLamina - 1e-9).ceil();
  final parales = largo <= 0 ? 0 : (largo / 0.61).ceil() + 1;
  return ResultadoDrywall(area, laminas, laminas * 30, parales);
}
