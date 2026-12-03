import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db_helper.dart';
import '../models/cliente.dart';
import '../models/prestamo.dart';
import '../services/calculos.dart';
import '../widgets/formato.dart';

/// Formulario para registrar un préstamo nuevo.
/// Calcula en vivo el interés, el total y la cuota, y bloquea el registro
/// si la tasa supera el límite legal de usura.
class PrestamoFormScreen extends StatefulWidget {
  final List<Cliente> clientes;
  const PrestamoFormScreen({super.key, required this.clientes});

  @override
  State<PrestamoFormScreen> createState() => _PrestamoFormScreenState();
}

class _PrestamoFormScreenState extends State<PrestamoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _monto = TextEditingController();
  final _tasa = TextEditingController(text: '2');
  final _cuotas = TextEditingController(text: '4');

  int? _clienteId;
  int _frecuenciaDias = 30;
  DateTime _fechaInicio = DateTime.now();
  double _usuraEA = DbHelper.usuraPorDefecto;

  @override
  void initState() {
    super.initState();
    DbHelper.instance.getUsuraEA().then((v) {
      if (mounted) setState(() => _usuraEA = v);
    });
  }

  @override
  void dispose() {
    _monto.dispose();
    _tasa.dispose();
    _cuotas.dispose();
    super.dispose();
  }

  // Lectura segura de los campos (0 si están vacíos o mal escritos).
  double get _montoValor => double.tryParse(_monto.text) ?? 0;
  double get _tasaValor =>
      double.tryParse(_tasa.text.replaceAll(',', '.')) ?? 0;
  int get _cuotasValor => int.tryParse(_cuotas.text) ?? 0;

  bool get _superaUsura => Calculos.superaUsura(_tasaValor, _usuraEA);

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (f != null) setState(() => _fechaInicio = f);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_superaUsura) return; // seguridad extra: el botón ya está deshabilitado
    await DbHelper.instance.insertarPrestamo(Prestamo(
      clienteId: _clienteId!,
      monto: _montoValor,
      tasaMensual: _tasaValor,
      numCuotas: _cuotasValor,
      frecuenciaDias: _frecuenciaDias,
      fechaInicio: _fechaInicio,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final valido = _montoValor > 0 && _cuotasValor > 0;
    final total = valido
        ? Calculos.totalAPagar(
            monto: _montoValor,
            tasaMensual: _tasaValor,
            numCuotas: _cuotasValor,
            frecuenciaDias: _frecuenciaDias)
        : 0.0;
    final tasaMaxMensual = Calculos.tasaMensualDesdeEA(_usuraEA);
    final soloNumeros = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo préstamo')),
      body: Form(
        key: _formKey,
        // Cada vez que cambia un campo se redibuja para actualizar el cálculo.
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              value: _clienteId,
              decoration: const InputDecoration(
                  labelText: 'Cliente', prefixIcon: Icon(Icons.person)),
              items: widget.clientes
                  .map((c) =>
                      DropdownMenuItem(value: c.id, child: Text(c.nombre)))
                  .toList(),
              onChanged: (v) => setState(() => _clienteId = v),
              validator: (v) => v == null ? 'Selecciona un cliente' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _monto,
              decoration: InputDecoration(
                  labelText: 'Valor del préstamo',
                  prefixIcon: const Icon(Icons.attach_money),
                  // Muestra el valor con puntos de miles mientras se escribe
                  helperText: _montoValor > 0 ? pesos(_montoValor) : null),
              keyboardType: TextInputType.number,
              inputFormatters: soloNumeros,
              validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0
                  ? 'Ingresa un monto mayor a 0'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _tasa,
                  decoration: const InputDecoration(
                      labelText: 'Interés % M.V.', prefixIcon: Icon(Icons.percent)),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => double.tryParse(
                              (v ?? '').replaceAll(',', '.')) ==
                          null
                      ? 'Número inválido'
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cuotas,
                  decoration: const InputDecoration(
                      labelText: 'Número de cuotas', prefixIcon: Icon(Icons.numbers)),
                  keyboardType: TextInputType.number,
                  inputFormatters: soloNumeros,
                  validator: (v) =>
                      (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Mínimo 1' : null,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _frecuenciaDias,
              decoration: const InputDecoration(
                  labelText: 'Forma de pago',
                  prefixIcon: Icon(Icons.repeat)),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Diaria')),
                DropdownMenuItem(value: 7, child: Text('Semanal')),
                DropdownMenuItem(value: 15, child: Text('Quincenal')),
                DropdownMenuItem(value: 30, child: Text('Mensual')),
              ],
              onChanged: (v) => setState(() => _frecuenciaDias = v!),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Fecha del préstamo'),
              subtitle: Text(fecha(_fechaInicio)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _elegirFecha,
            ),
            const SizedBox(height: 12),

            // ---- Simulación en vivo ----
            Card(
              color: _superaUsura ? Colors.red.shade50 : Colors.teal.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _superaUsura
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(Icons.gavel, color: Colors.red.shade700),
                            const SizedBox(width: 8),
                            Text('Tasa por encima de la usura',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade800)),
                          ]),
                          const SizedBox(height: 8),
                          Text(
                              'El máximo legal es ${tasaMaxMensual.toStringAsFixed(2)} % M.V. '
                              '(${_usuraEA.toStringAsFixed(2)} % E.A.). Cobrar más es delito de usura en Colombia. '
                              'Baja la tasa para poder registrar el préstamo.'),
                        ],
                      )
                    : Column(
                        children: [
                          _fila('Intereses', pesos(total - _montoValor)),
                          _fila('Total a pagar', pesos(total)),
                          _fila(
                              'Valor de cada cuota',
                              pesos(_cuotasValor > 0
                                  ? total / _cuotasValor
                                  : 0)),
                          const Divider(),
                          Text(
                              'Tasa máxima legal (usura): ${tasaMaxMensual.toStringAsFixed(2)} % M.V.',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _superaUsura ? null : _guardar,
              icon: const Icon(Icons.save),
              label: const Text('Registrar préstamo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String etiqueta, String valor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(etiqueta),
            Text(valor, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
