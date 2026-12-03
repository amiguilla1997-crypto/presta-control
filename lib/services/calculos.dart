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

  /// Cuántas cuotas ya deberían estar pagadas a la fecha [hoy]:
  /// se cuentan las cuotas cuya fecha de pago ya llegó.
  static int cuotasVencidas({
    required DateTime fechaInicio,
    required int frecuenciaDias,
    required int numCuotas,
    required DateTime hoy,
  }) {
    int vencidas = 0;
    for (int n = 1; n <= numCuotas; n++) {
      if (!fechaCuota(fechaInicio, frecuenciaDias, n).isAfter(hoy)) {
        vencidas++;
      }
    }
    return vencidas;
  }

  /// Fecha de pago de la cuota número [n] (empieza en 1).
  /// Las mensuales caen el mismo día de cada mes (ej. el 2 de cada mes);
  /// las demás se cuentan en días (1, 7 o 15).
  static DateTime fechaCuota(DateTime fechaInicio, int frecuenciaDias, int n) {
    if (frecuenciaDias == 30) {
      return DateTime(fechaInicio.year, fechaInicio.month + n, fechaInicio.day);
    }
    return fechaInicio.add(Duration(days: frecuenciaDias * n));
  }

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
