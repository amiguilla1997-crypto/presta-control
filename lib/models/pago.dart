/// Un abono que el cliente hace a un préstamo.
class Pago {
  final int? id;
  final int prestamoId;
  final double valor;
  final DateTime fecha;
  final String nota;

  Pago({
    this.id,
    required this.prestamoId,
    required this.valor,
    required this.fecha,
    this.nota = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'prestamo_id': prestamoId,
        'valor': valor,
        'fecha': fecha.toIso8601String(), // SQLite no tiene tipo fecha: se guarda como texto
        'nota': nota,
      };

  factory Pago.fromMap(Map<String, dynamic> m) => Pago(
        id: m['id'] as int?,
        prestamoId: m['prestamo_id'] as int,
        valor: (m['valor'] as num).toDouble(),
        fecha: DateTime.parse(m['fecha'] as String),
        nota: (m['nota'] ?? '') as String,
      );
}
