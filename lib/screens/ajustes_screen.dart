import 'package:flutter/material.dart';

import '../data/db_helper.dart';
import '../services/calculos.dart';
import '../widgets/formato.dart';

/// Permite actualizar la tasa de usura que certifica la Superfinanciera cada mes.
class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    DbHelper.instance.getUsuraEA().then((v) {
      if (mounted) setState(() => _ctrl.text = v.toString());
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double? get _valor => double.tryParse(_ctrl.text.replaceAll(',', '.'));

  Future<void> _guardar() async {
    final v = _valor;
    if (v == null || v <= 0) return;
    await DbHelper.instance.setUsuraEA(v);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tasa de usura actualizada')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final v = _valor;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
              'La Superintendencia Financiera certifica cada mes la tasa de usura. '
              'PrestaControl no deja registrar préstamos con un interés mayor.'),
          const SizedBox(height: 16),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tasa de usura (% E.A.)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          if (v != null && v > 0)
            Text(
                'Equivale a ${porcentaje(Calculos.tasaMensualDesdeEA(v))} M.V. (mes vencido)'),
          const SizedBox(height: 24),
          FilledButton(onPressed: _guardar, child: const Text('Guardar')),
        ],
      ),
    );
  }
}
