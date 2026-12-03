/// Representa a una persona a la que se le presta dinero.
class Cliente {
  final int? id; // null cuando todavía no se ha guardado en la BD
  final String nombre;
  final String cedula;
  final String telefono;
  final String direccion;

  Cliente({
    this.id,
    required this.nombre,
    required this.cedula,
    required this.telefono,
    this.direccion = '',
  });

  /// Convierte el objeto a un Map para guardarlo en SQLite.
  Map<String, dynamic> toMap() => {
        'id': id,
        'nombre': nombre,
        'cedula': cedula,
        'telefono': telefono,
        'direccion': direccion,
      };

  /// Crea un Cliente a partir de una fila de la base de datos.
  factory Cliente.fromMap(Map<String, dynamic> m) => Cliente(
        id: m['id'] as int?,
        nombre: m['nombre'] as String,
        cedula: m['cedula'] as String,
        telefono: m['telefono'] as String,
        direccion: (m['direccion'] ?? '') as String,
      );
}
