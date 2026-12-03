import 'package:flutter/material.dart';

import 'ajustes_screen.dart';
import 'clientes_screen.dart';
import 'prestamos_screen.dart';
import 'resumen_screen.dart';

/// Pantalla principal con barra de navegación inferior de 3 pestañas.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indice = 0;

  static const _titulos = ['Resumen', 'Préstamos', 'Clientes'];

  @override
  Widget build(BuildContext context) {
    // Se construye la pestaña cada vez que se cambia, así recarga sus datos.
    final paginas = [
      const ResumenScreen(),
      const PrestamosScreen(),
      const ClientesScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_indice]),
        actions: [
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AjustesScreen()));
              if (mounted) setState(() {}); // recargar al volver
            },
          ),
        ],
      ),
      body: paginas[_indice],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Resumen'),
          NavigationDestination(
              icon: Icon(Icons.request_quote_outlined),
              selectedIcon: Icon(Icons.request_quote),
              label: 'Préstamos'),
          NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Clientes'),
        ],
      ),
    );
  }
}
