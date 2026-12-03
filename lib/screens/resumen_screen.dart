import 'package:flutter/material.dart';

import '../data/db_helper.dart';
import '../models/prestamo.dart';
import '../services/calculos.dart';
import '../widgets/formato.dart';
import 'prestamo_detalle_screen.dart';

/// Panel con los indicadores del negocio y la lista de préstamos en mora.
class ResumenScreen extends StatefulWidget {
  const ResumenScreen({super.key});

  @override
  State<ResumenScreen> createState() => _ResumenScreenState();
}

class _ResumenScreenState extends State<ResumenScreen> {
  List<Prestamo> _prestamos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final lista = await DbHelper.instance.getPrestamos();
    if (!mounted) return;
    setState(() {
      _prestamos = lista;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());

    final activos =
        _prestamos.where((p) => p.estado() != EstadoPrestamo.pagado).toList();
    final enMora =
        _prestamos.where((p) => p.estado() == EstadoPrestamo.enMora).toList();

    // fold = recorrer la lista acumulando una suma
    final capitalActivo = activos.fold<double>(0, (s, p) => s + p.monto);
    final recaudado = _prestamos.fold<double>(0, (s, p) => s + p.pagado);
    final porCobrar = activos.fold<double>(0, (s, p) => s + p.saldo);
    final valorMora = enMora.fold<double>(0, (s, p) => s + p.valorEnMora());

    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _Indicador('Plata prestada', pesos(capitalActivo),
                  Icons.account_balance_wallet_outlined, Colors.teal),
              _Indicador('Por cobrar', pesos(porCobrar),
                  Icons.pending_actions_outlined, Colors.indigo),
              _Indicador('Abonos recibidos', pesos(recaudado),
                  Icons.savings_outlined, Colors.green),
              _Indicador('Atrasado', pesos(valorMora),
                  Icons.warning_amber_rounded, Colors.red),
            ],
          ),
          const SizedBox(height: 8),
          Text('${activos.length} préstamos activos · ${enMora.length} clientes atrasados',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          Text('Clientes atrasados',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (enMora.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle, color: Colors.green),
                title: Text('Nadie está atrasado. ¡Todos van al día!'),
              ),
            ),
          ...enMora.map((p) => Card(
                child: ListTile(
                  leading: const CircleAvatar(
                      backgroundColor: Colors.red,
                      child: Icon(Icons.priority_high, color: Colors.white)),
                  title: Text(p.clienteNombre),
                  subtitle: Text('Debe ${pesos(p.valorEnMora())} en cuotas vencidas'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => PrestamoDetalleScreen(p.id!)));
                    _cargar();
                  },
                ),
              )),
        ],
      ),
    );
  }
}

/// Tarjeta pequeña con un indicador numérico.
class _Indicador extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icono;
  final MaterialColor color;
  const _Indicador(this.titulo, this.valor, this.icono, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icono, color: color.shade700),
            FittedBox(
              child: Text(valor,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color.shade900)),
            ),
            Text(titulo, style: TextStyle(color: color.shade800)),
          ],
        ),
      ),
    );
  }
}
