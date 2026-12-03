import 'package:flutter_test/flutter_test.dart';
import 'package:presta_control/services/calculos.dart';

void main() {
  group('Interés y totales', () {
    test('1.000.000 al 2 % mensual en 4 cuotas mensuales = 80.000 de interés', () {
      final interes = Calculos.interesTotal(
          monto: 1000000, tasaMensual: 2, numCuotas: 4, frecuenciaDias: 30);
      expect(interes, closeTo(80000, 0.01));
    });

    test('Cuotas semanales: 8 semanas son 56 días = 1,8667 meses', () {
      final total = Calculos.totalAPagar(
          monto: 300000, tasaMensual: 2, numCuotas: 8, frecuenciaDias: 7);
      expect(total, closeTo(300000 + 300000 * 0.02 * (56 / 30), 0.01));
    });
  });

  group('Tasa de usura', () {
    test('28,34 % EA equivale a ~2,10 % mensual', () {
      expect(Calculos.tasaMensualDesdeEA(28.34), closeTo(2.10, 0.01));
    });

    test('2 % mensual NO supera la usura de 28,34 % EA', () {
      expect(Calculos.superaUsura(2.0, 28.34), isFalse);
    });

    test('10 % mensual (tipo "gota a gota") SÍ supera la usura', () {
      expect(Calculos.superaUsura(10.0, 28.34), isTrue);
    });
  });

  group('Cuotas vencidas y estado', () {
    final inicio = DateTime(2026, 1, 1);

    test('Antes del primer periodo no hay cuotas vencidas', () {
      expect(
          Calculos.cuotasVencidas(
              fechaInicio: inicio,
              frecuenciaDias: 30,
              numCuotas: 4,
              hoy: DateTime(2026, 1, 20)),
          0);
    });

    test('Nunca hay más cuotas vencidas que cuotas del préstamo', () {
      expect(
          Calculos.cuotasVencidas(
              fechaInicio: inicio,
              frecuenciaDias: 30,
              numCuotas: 4,
              hoy: DateTime(2027, 1, 1)),
          4);
    });

    test('Cuotas mensuales caen el mismo día de cada mes', () {
      final f = Calculos.fechaCuota(DateTime(2026, 12, 2), 30, 2);
      expect(f, DateTime(2027, 2, 2));
    });

    test('Debe 2 cuotas y pagó 1 → en mora', () {
      expect(
          Calculos.estado(
              totalAPagar: 400, valorCuota: 100, pagado: 100, cuotasVencidas: 2),
          EstadoPrestamo.enMora);
    });

    test('Pagó lo que debía a la fecha → al día', () {
      expect(
          Calculos.estado(
              totalAPagar: 400, valorCuota: 100, pagado: 200, cuotasVencidas: 2),
          EstadoPrestamo.alDia);
    });

    test('Pagó todo → pagado', () {
      expect(
          Calculos.estado(
              totalAPagar: 400, valorCuota: 100, pagado: 400, cuotasVencidas: 1),
          EstadoPrestamo.pagado);
    });
  });
}
