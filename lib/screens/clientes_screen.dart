import 'package:flutter/material.dart';

import '../data/db_helper.dart';
import '../models/cliente.dart';
import 'cliente_form_screen.dart';

/// Lista de clientes con búsqueda, creación, edición y eliminación.
class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  List<Cliente> _clientes = [];
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final lista = await DbHelper.instance.getClientes();
    if (mounted) setState(() => _clientes = lista);
  }

  Future<void> _abrirFormulario([Cliente? cliente]) async {
    final guardo = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => ClienteFormScreen(cliente: cliente)));
    if (guardo == true) _cargar();
  }

  Future<void> _eliminar(Cliente c) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text('¿Seguro que quieres eliminar a ${c.nombre}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar != true) return;

    final ok = await DbHelper.instance.eliminarCliente(c.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Cliente eliminado'
          : 'No se puede eliminar: el cliente tiene préstamos registrados'),
    ));
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _clientes
        .where((c) =>
            c.nombre.toLowerCase().contains(_filtro.toLowerCase()) ||
            c.cedula.contains(_filtro))
        .toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo cliente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre o cédula',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _filtro = v),
            ),
          ),
          Expanded(
            child: visibles.isEmpty
                ? const Center(child: Text('No hay clientes registrados'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: visibles.length,
                    itemBuilder: (_, i) {
                      final c = visibles[i];
                      return ListTile(
                        leading: CircleAvatar(
                            child: Text(c.nombre[0].toUpperCase())),
                        title: Text(c.nombre),
                        subtitle: Text('C.C. ${c.cedula} · Cel. ${c.telefono}'),
                        onTap: () => _abrirFormulario(c),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _eliminar(c),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
