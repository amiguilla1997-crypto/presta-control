import 'dart:math';

/// Estado de un préstamo según los pagos recibidos.
enum EstadoPrestamo { alDia, enMora, pagado }

/// Toda la lógica financiera de la app. Son funciones puras (no tocan la BD
/// ni la pantalla), por eso se pueden probar fácilmente con pruebas unitarias.
class Calculos {
  /// Interés simple: monto x tasa mensual x número de meses del préstamo.
  /// Los meses se calculan con las cuotas y su frecuencia (7, 15 o 30 días).
  static double interesTotal({
    required double monto,
    required double tasaMensual, // en porcentaje, ej. 2.0 = 2 %
    required int numCuotas,
    required int frecuenciaDias,
  }) {
    final meses = numCuotas * frecuenciaDias / 30;
    return monto * (tasaMensual / 100) * meses;
  }

  static double totalAPagar({
    required double monto,
    required double tasaMensual,
    required int numCuotas,
    required int frecuenciaDias,
  }) =>
      monto +
      interesTotal(
        monto: monto,
        tasaMensual: tasaMensual,
        numCuotas: numCuotas,
        frecuenciaDias: frecuenciaDias,
      );

  /// Convierte la tasa de usura efectiva anual (EA) a su equivalente mensual.
  /// Fórmula: (1 + EA)^(1/12) - 1
  static double tasaMensualDesdeEA(double tasaEA) =>
      (pow(1 + tasaEA / 100, 1 / 12) - 1) * 100;

  /// true si la tasa mensual cobrada supera el límite legal de usura.
  static bool superaUsura(double tasaMensual, double usuraEA) =>
      tasaMensual > tasaMensualDesdeEA(usuraEA);

  /// Cuántas cuotas ya deberían estar pagadas a la fecha [hoy].
  /// La primera cuota vence un periodo después de la fecha de inicio.
  static int cuotasVencidas({
    required DateTime fechaInicio,
    required int frecuenciaDias,
    required int numCuotas,
    required DateTime hoy,
  }) {
    final dias = hoy.difference(fechaInicio).inDays;
    if (dias < frecuenciaDias) return 0;
    return min(numCuotas, dias ~/ frecuenciaDias);
  }

  /// Fecha de vencimiento de la cuota número [n] (empieza en 1).
  static DateTime fechaCuota(DateTime fechaInicio, int frecuenciaDias, int n) =>
      fechaInicio.add(Duration(days: frecuenciaDias * n));

  /// Determina si el préstamo está pagado, al día o en mora.
  static EstadoPrestamo estado({
    required double totalAPagar,
    required double valorCuota,
    required double pagado,
    required int cuotasVencidas,
  }) {
    // Se usa un margen de 1 peso para evitar errores de redondeo con decimales.
    if (pagado >= totalAPagar - 1) return EstadoPrestamo.pagado;
    final debioPagar = cuotasVencidas * valorCuota;
    if (pagado < debioPagar - 1) return EstadoPrestamo.enMora;
    return EstadoPrestamo.alDia;
  }
}
