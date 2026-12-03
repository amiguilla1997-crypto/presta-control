import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/calculos.dart';

/// Funciones de ayuda para mostrar datos de forma uniforme en toda la app.
final _moneda =
    NumberFormat.currency(locale: 'es_CO', symbol: '\$', decimalDigits: 0);

String pesos(double valor) => _moneda.format(valor);

String fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

/// Etiqueta de color según el estado del préstamo.
class ChipEstado extends StatelessWidget {
  final EstadoPrestamo estado;
  const ChipEstado(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    final (texto, color) = switch (estado) {
      EstadoPrestamo.alDia => ('Al día', Colors.green),
      EstadoPrestamo.enMora => ('En mora', Colors.red),
      EstadoPrestamo.pagado => ('Pagado', Colors.blueGrey),
    };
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
