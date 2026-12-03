import 'package:flutter/material.dart';

import '../data/db_helper.dart';
import '../models/prestamo.dart';
import '../services/calculos.dart';
import '../widgets/formato.dart';
import 'prestamo_detalle_screen.dart';
import 'prestamo_form_screen.dart';

/// Lista de préstamos con filtro por estado.
class PrestamosScreen extends StatefulWidget {
  const PrestamosScreen({super.key});

  @override
  State<PrestamosScreen> createState() => _PrestamosScreenState();
}

class _PrestamosScreenState extends State<PrestamosScreen> {
  List<Prestamo> _prestamos = [];
  EstadoPrestamo? _filtro; // null = todos

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final lista = await DbHelper.instance.getPrestamos();
    if (mounted) setState(() => _prestamos = lista);
  }

  Future<void> _nuevo() async {
    final clientes = await DbHelper.instance.getClientes();
    if (!mounted) return;
    if (clientes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Primero registra un cliente en la pestaña Clientes')));
      return;
    }
    final guardo = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => PrestamoFormScreen(clientes: clientes)));
    if (guardo == true) _cargar();
  }

  Widget _chip(String texto, EstadoPrestamo? valor) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(texto),
          selected: _filtro == valor,
          onSelected: (_) => setState(() => _filtro = valor),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final visibles = _filtro == null
        ? _prestamos
        : _prestamos.where((p) => p.estado() == _filtro).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo préstamo'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              _chip('Todos', null),
              _chip('Al día', EstadoPrestamo.alDia),
              _chip('En mora', EstadoPrestamo.enMora),
              _chip('Pagados', EstadoPrestamo.pagado),
            ]),
          ),
          Expanded(
            child: visibles.isEmpty
                ? const Center(child: Text('No hay préstamos'))
                : RefreshIndicator(
                    onRefresh: _cargar,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: visibles.length,
                      itemBuilder: (_, i) {
                        final p = visibles[i];
                        final progreso =
                            (p.pagado / p.totalAPagar).clamp(0.0, 1.0);
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: InkWell(
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          PrestamoDetalleScreen(p.id!)));
                              _cargar();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(
                                      child: Text(p.clienteNombre,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium),
                                    ),
                                    ChipEstado(p.estado()),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(
                                      '${pesos(p.monto)} · ${p.numCuotas} cuotas ${p.frecuenciaTexto.toLowerCase()}es · ${p.tasaMensual}% mensual'),
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(value: progreso),
                                  const SizedBox(height: 4),
                                  Text(
                                      'Pagado ${pesos(p.pagado)} de ${pesos(p.totalAPagar)}',
                                      style:
                                          Theme.of(context).textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
