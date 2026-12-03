import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/cliente.dart';
import '../models/pago.dart';
import '../models/prestamo.dart';

/// Maneja toda la comunicación con la base de datos SQLite.
/// Usa el patrón Singleton: existe una sola instancia en toda la app.
class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  /// Tasa de usura por defecto (consumo y ordinario, noviembre 2026: 28,34 % EA).
  /// Se puede cambiar desde la pantalla de Ajustes.
  static const double usuraPorDefecto = 28.34;

  Database? _db;

  Future<Database> get db async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), 'presta_control.db');
    return openDatabase(
      ruta,
      version: 1,
      // SQLite trae las llaves foráneas desactivadas; aquí se activan.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE clientes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL,
            cedula TEXT NOT NULL UNIQUE,
            telefono TEXT NOT NULL,
            direccion TEXT
          )''');
        await db.execute('''
          CREATE TABLE prestamos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cliente_id INTEGER NOT NULL REFERENCES clientes(id),
            monto REAL NOT NULL,
            tasa_mensual REAL NOT NULL,
            num_cuotas INTEGER NOT NULL,
            frecuencia_dias INTEGER NOT NULL,
            fecha_inicio TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE pagos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            prestamo_id INTEGER NOT NULL REFERENCES prestamos(id) ON DELETE CASCADE,
            valor REAL NOT NULL,
            fecha TEXT NOT NULL,
            nota TEXT
          )''');
        await db.execute('''
          CREATE TABLE ajustes (
            clave TEXT PRIMARY KEY,
            valor TEXT NOT NULL
          )''');
      },
    );
  }

  // ------------------------- CLIENTES -------------------------
  Future<List<Cliente>> getClientes() async {
    final filas = await (await db).query('clientes', orderBy: 'nombre');
    return filas.map(Cliente.fromMap).toList();
  }

  Future<int> guardarCliente(Cliente c) async {
    final d = await db;
    if (c.id == null) return d.insert('clientes', c.toMap());
    return d.update('clientes', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  /// Devuelve false si el cliente tiene préstamos y por eso no se puede borrar.
  Future<bool> eliminarCliente(int id) async {
    final d = await db;
    final n = Sqflite.firstIntValue(await d.rawQuery(
        'SELECT COUNT(*) FROM prestamos WHERE cliente_id = ?', [id]));
    if ((n ?? 0) > 0) return false;
    await d.delete('clientes', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  // ------------------------- PRÉSTAMOS -------------------------
  /// Trae los préstamos con el nombre del cliente y el total pagado,
  /// todo en una sola consulta (JOIN + subconsulta).
  Future<List<Prestamo>> getPrestamos({int? id}) async {
    final filas = await (await db).rawQuery('''
      SELECT p.*,
             c.nombre   AS cliente_nombre,
             c.telefono AS cliente_telefono,
             IFNULL((SELECT SUM(valor) FROM pagos WHERE prestamo_id = p.id), 0) AS pagado
      FROM prestamos p
      JOIN clientes c ON c.id = p.cliente_id
      ${id != null ? 'WHERE p.id = ?' : ''}
      ORDER BY p.fecha_inicio DESC
    ''', id != null ? [id] : []);
    return filas.map(Prestamo.fromMap).toList();
  }

  Future<Prestamo?> getPrestamo(int id) async {
    final lista = await getPrestamos(id: id);
    return lista.isEmpty ? null : lista.first;
  }

  Future<int> insertarPrestamo(Prestamo p) async =>
      (await db).insert('prestamos', p.toMap());

  /// Al borrar el préstamo, sus pagos se borran solos (ON DELETE CASCADE).
  Future<void> eliminarPrestamo(int id) async =>
      (await db).delete('prestamos', where: 'id = ?', whereArgs: [id]);

  // ------------------------- PAGOS -------------------------
  Future<List<Pago>> getPagos(int prestamoId) async {
    final filas = await (await db).query('pagos',
        where: 'prestamo_id = ?', whereArgs: [prestamoId], orderBy: 'fecha DESC');
    return filas.map(Pago.fromMap).toList();
  }

  Future<int> insertarPago(Pago p) async => (await db).insert('pagos', p.toMap());

  Future<void> eliminarPago(int id) async =>
      (await db).delete('pagos', where: 'id = ?', whereArgs: [id]);

  // ------------------------- AJUSTES -------------------------
  Future<double> getUsuraEA() async {
    final filas = await (await db)
        .query('ajustes', where: 'clave = ?', whereArgs: ['usura_ea']);
    if (filas.isEmpty) return usuraPorDefecto;
    return double.tryParse(filas.first['valor'] as String) ?? usuraPorDefecto;
  }

  Future<void> setUsuraEA(double valor) async => (await db).insert(
        'ajustes',
        {'clave': 'usura_ea', 'valor': valor.toString()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}
