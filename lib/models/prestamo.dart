import '../services/calculos.dart';

/// Un préstamo hecho a un cliente.
class Prestamo {
  final int? id;
  final int clienteId;
  final double monto; // capital prestado
  final double tasaMensual; // % de interés mensual
  final int numCuotas;
  final int frecuenciaDias; // 1 = diaria, 7 = semanal, 15 = quincenal, 30 = mensual
  final DateTime fechaInicio;

  // Campos que no se guardan en la tabla: vienen de la consulta con JOIN.
  final String clienteNombre;
  final String clienteTelefono;
  final double pagado;

  Prestamo({
    this.id,
    required this.clienteId,
    required this.monto,
    required this.tasaMensual,
    required this.numCuotas,
    required this.frecuenciaDias,
    required this.fechaInicio,
    this.clienteNombre = '',
    this.clienteTelefono = '',
    this.pagado = 0,
  });

  // ---- Valores calculados (usan la clase Calculos) ----
  double get totalAPagar => Calculos.totalAPagar(
        monto: monto,
        tasaMensual: tasaMensual,
        numCuotas: numCuotas,
        frecuenciaDias: frecuenciaDias,
      );

  double get valorCuota => totalAPagar / numCuotas;

  double get saldo => (totalAPagar - pagado).clamp(0.0, double.infinity);

  int cuotasVencidas([DateTime? hoy]) => Calculos.cuotasVencidas(
        fechaInicio: fechaInicio,
        frecuenciaDias: frecuenciaDias,
        numCuotas: numCuotas,
        hoy: hoy ?? DateTime.now(),
      );

  EstadoPrestamo estado([DateTime? hoy]) => Calculos.estado(
        totalAPagar: totalAPagar,
        valorCuota: valorCuota,
        pagado: pagado,
        cuotasVencidas: cuotasVencidas(hoy),
      );

  /// Dinero que el cliente debería haber pagado ya y no ha pagado.
  double valorEnMora([DateTime? hoy]) {
    final debe = cuotasVencidas(hoy) * valorCuota - pagado;
    return debe > 0 ? debe : 0;
  }

  String get frecuenciaTexto {
    if (frecuenciaDias == 1) return 'Diaria';
    if (frecuenciaDias == 7) return 'Semanal';
    if (frecuenciaDias == 15) return 'Quincenal';
    return 'Mensual';
  }

  /// Para frases como "8 cuotas semanales".
  String get frecuenciaPlural {
    if (frecuenciaDias == 1) return 'diarias';
    if (frecuenciaDias == 7) return 'semanales';
    if (frecuenciaDias == 15) return 'quincenales';
    return 'mensuales';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'cliente_id': clienteId,
        'monto': monto,
        'tasa_mensual': tasaMensual,
        'num_cuotas': numCuotas,
        'frecuencia_dias': frecuenciaDias,
        'fecha_inicio': fechaInicio.toIso8601String(),
      };

  factory Prestamo.fromMap(Map<String, dynamic> m) => Prestamo(
        id: m['id'] as int?,
        clienteId: m['cliente_id'] as int,
        monto: (m['monto'] as num).toDouble(),
        tasaMensual: (m['tasa_mensual'] as num).toDouble(),
        numCuotas: m['num_cuotas'] as int,
        frecuenciaDias: m['frecuencia_dias'] as int,
        fechaInicio: DateTime.parse(m['fecha_inicio'] as String),
        clienteNombre: (m['cliente_nombre'] ?? '') as String,
        clienteTelefono: (m['cliente_telefono'] ?? '') as String,
        pagado: ((m['pagado'] ?? 0) as num).toDouble(),
      );
}
