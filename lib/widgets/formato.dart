import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/calculos.dart';

/// Funciones de ayuda para mostrar datos de forma uniforme en toda la app.
// En Colombia se escribe "$ 40.500": signo adelante y punto de miles.
final _miles = NumberFormat('#,##0', 'es_CO');

String pesos(double valor) => '\$ ${_miles.format(valor)}';

// Porcentajes con coma decimal y sin ceros de más: 2 -> "2", 2.1 -> "2,1".
final _decimal = NumberFormat('#,##0.##', 'es_CO');

String porcentaje(double valor) => '${_decimal.format(valor)} %';

String fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

/// Etiqueta de color según el estado del préstamo.
class ChipEstado extends StatelessWidget {
  final EstadoPrestamo estado;
  const ChipEstado(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    // Texto y color según el estado
    String texto = 'Al día';
    MaterialColor color = Colors.green;
    if (estado == EstadoPrestamo.enMora) {
      texto = 'Atrasado';
      color = Colors.red;
    } else if (estado == EstadoPrestamo.pagado) {
      texto = 'Cancelado';
      color = Colors.blueGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(texto,
          style: TextStyle(
              color: color.shade800, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}
