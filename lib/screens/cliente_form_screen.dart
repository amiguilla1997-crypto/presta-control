import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db_helper.dart';
import '../models/cliente.dart';

/// Formulario para crear o editar un cliente.
/// Si recibe un cliente, está en modo edición.
class ClienteFormScreen extends StatefulWidget {
  final Cliente? cliente;
  const ClienteFormScreen({super.key, this.cliente});

  @override
  State<ClienteFormScreen> createState() => _ClienteFormScreenState();
}

class _ClienteFormScreenState extends State<ClienteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.cliente?.nombre);
  late final _cedula = TextEditingController(text: widget.cliente?.cedula);
  late final _telefono = TextEditingController(text: widget.cliente?.telefono);
  late final _direccion = TextEditingController(text: widget.cliente?.direccion);

  @override
  void dispose() {
    _nombre.dispose();
    _cedula.dispose();
    _telefono.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    final cliente = Cliente(
      id: widget.cliente?.id,
      nombre: _nombre.text.trim(),
      cedula: _cedula.text.trim(),
      telefono: _telefono.text.trim(),
      direccion: _direccion.text.trim(),
    );
    try {
      await DbHelper.instance.guardarCliente(cliente);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      // La columna cédula es UNIQUE: si se repite, SQLite lanza un error.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Ya existe un cliente con esa cédula')));
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final soloNumeros = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.cliente == null ? 'Nuevo cliente' : 'Editar cliente')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nombre,
              decoration: const InputDecoration(
                  labelText: 'Nombre completo', prefixIcon: Icon(Icons.person)),
              textCapitalization: TextCapitalization.words,
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cedula,
              decoration: const InputDecoration(
                  labelText: 'Cédula de ciudadanía', prefixIcon: Icon(Icons.badge)),
              keyboardType: TextInputType.number,
              inputFormatters: soloNumeros,
              // En Colombia la cédula tiene entre 6 y 10 dígitos
              validator: (v) => (v == null || v.length < 6 || v.length > 10)
                  ? 'La cédula debe tener entre 6 y 10 dígitos'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telefono,
              decoration: const InputDecoration(
                  labelText: 'Celular (10 dígitos)', prefixIcon: Icon(Icons.phone)),
              keyboardType: TextInputType.phone,
              inputFormatters: soloNumeros,
              // Los celulares en Colombia tienen 10 dígitos y empiezan por 3
              validator: (v) {
                if (v == null || v.length != 10) return 'Debe tener 10 dígitos';
                if (!v.startsWith('3')) return 'Un celular colombiano empieza por 3';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _direccion,
              decoration: const InputDecoration(
                  labelText: 'Dirección y barrio (opcional)', prefixIcon: Icon(Icons.home)),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _guardar,
              icon: const Icon(Icons.save),
              label: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
