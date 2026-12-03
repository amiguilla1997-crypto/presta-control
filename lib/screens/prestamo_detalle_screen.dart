import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/db_helper.dart';
import '../models/pago.dart';
import '../models/prestamo.dart';
import '../services/calculos.dart';
import '../widgets/formato.dart';

/// Detalle de un préstamo: resumen, plan de cuotas, pagos y acciones.
class PrestamoDetalleScreen extends StatefulWidget {
  final int prestamoId;
  const PrestamoDetalleScreen(this.prestamoId, {super.key});

  @override
  State<PrestamoDetalleScreen> createState() => _PrestamoDetalleScreenState();
}

class _PrestamoDetalleScreenState extends State<PrestamoDetalleScreen> {
  Prestamo? _p;
  List<Pago> _pagos = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final p = await DbHelper.instance.getPrestamo(widget.prestamoId);
    final pagos = await DbHelper.instance.getPagos(widget.prestamoId);
    if (mounted) {
      setState(() {
        _p = p;
        _pagos = pagos;
      });
    }
  }

  /// Muestra un diálogo para registrar un abono. Por defecto sugiere
  /// el valor de una cuota (o el saldo si es menor).
  Future<void> _registrarPago() async {
    final p = _p!;
    final sugerido = p.valorCuota < p.saldo ? p.valorCuota : p.saldo;
    final ctrl = TextEditingController(text: sugerido.round().toString());

    final valor = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar abono'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
              labelText: 'Valor del abono',
              helperText: 'Saldo pendiente: ${pesos(p.saldo)}'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text)),
              child: const Text('Guardar')),
        ],
      ),
    );

    if (valor == null || valor <= 0) return;
    if (valor > p.saldo + 1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('El abono no puede ser mayor al saldo (${pesos(p.saldo)})')));
      return;
    }
    await DbHelper.instance.insertarPago(
        Pago(prestamoId: p.id!, valor: valor, fecha: DateTime.now()));
    _cargar();
  }

  /// Abre WhatsApp con un mensaje de recordatorio ya escrito.
  Future<void> _recordatorioWhatsApp() async {
    final p = _p!;
    // La próxima cuota es la primera que todavía no está cubierta por los abonos.
    int proxima = ((p.pagado + 1) ~/ p.valorCuota) + 1;
    if (proxima > p.numCuotas) proxima = p.numCuotas;
    final mensaje = p.estado() == EstadoPrestamo.enMora
        ? 'Buen día, ${p.clienteNombre}. Le recuerdo que tiene cuotas atrasadas por '
            '${pesos(p.valorEnMora())}. El saldo total de su préstamo es ${pesos(p.saldo)}. '
            'Quedo atento a su abono. ¡Muchas gracias!'
        : 'Buen día, ${p.clienteNombre}. Le recuerdo que su próxima cuota de '
            '${pesos(p.valorCuota)} vence el '
            '${fecha(Calculos.fechaCuota(p.fechaInicio, p.frecuenciaDias, proxima))}. ¡Muchas gracias!';
    // wa.me requiere el número con indicativo de país (57 = Colombia).
    final url = Uri.parse(
        'https://wa.me/57${p.clienteTelefono}?text=${Uri.encodeComponent(mensaje)}');
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir WhatsApp')));
    }
  }

  Future<void> _eliminarPrestamo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar préstamo'),
        content: const Text(
            'Se borrará el préstamo y todos sus abonos. Esta acción no se puede deshacer.'),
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
    if (ok != true) return;
    await DbHelper.instance.eliminarPrestamo(widget.prestamoId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final estado = p.estado();
    final vencidas = p.cuotasVencidas();

    return Scaffold(
      appBar: AppBar(
        title: Text(p.clienteNombre),
        actions: [
          IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: _eliminarPrestamo),
        ],
      ),
      floatingActionButton: estado == EstadoPrestamo.pagado
          ? null
          : FloatingActionButton.extended(
              onPressed: _registrarPago,
              icon: const Icon(Icons.payments),
              label: const Text('Registrar abono'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          // ---- Resumen ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(pesos(p.saldo),
                          style: Theme.of(context).textTheme.headlineMedium),
                    ),
                    ChipEstado(estado),
                  ]),
                  const Text('Saldo pendiente'),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                      value: (p.pagado / p.totalAPagar).clamp(0.0, 1.0),
                      minHeight: 8),
                  const SizedBox(height: 12),
                  _dato('Valor prestado', pesos(p.monto)),
                  _dato('Interés', '${porcentaje(p.tasaMensual)} M.V.'),
                  _dato('Total a pagar', pesos(p.totalAPagar)),
                  _dato('Cuota ${p.frecuenciaTexto.toLowerCase()}',
                      '${pesos(p.valorCuota)} x ${p.numCuotas}'),
                  _dato('Abonado', pesos(p.pagado)),
                  _dato('Fecha del préstamo', fecha(p.fechaInicio)),
                  if (estado == EstadoPrestamo.enMora)
                    _dato('Cuotas vencidas sin pagar', pesos(p.valorEnMora()),
                        color: Colors.red),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _recordatorioWhatsApp,
            icon: const Icon(Icons.chat),
            label: const Text('Enviar recordatorio por WhatsApp'),
          ),
          const SizedBox(height: 16),

          // ---- Plan de cuotas ----
          Text('Plan de cuotas', style: Theme.of(context).textTheme.titleMedium),
          Card(
            child: Column(
              children: List.generate(p.numCuotas, (i) {
                final n = i + 1;
                // Una cuota se considera cubierta si lo pagado alcanza a cubrirla.
                final cubierta = p.pagado >= n * p.valorCuota - 1;
                final vencida = n <= vencidas;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    cubierta
                        ? Icons.check_circle
                        : (vencida ? Icons.error : Icons.schedule),
                    color: cubierta
                        ? Colors.green
                        : (vencida ? Colors.red : Colors.grey),
                  ),
                  title: Text('Cuota $n · ${pesos(p.valorCuota)}'),
                  trailing: Text(fecha(Calculos.fechaCuota(
                      p.fechaInicio, p.frecuenciaDias, n))),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),

          // ---- Historial de pagos ----
          Text('Abonos recibidos (${_pagos.length})',
              style: Theme.of(context).textTheme.titleMedium),
          if (_pagos.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Aún no hay abonos registrados'),
            ),
          ..._pagos.map((pago) => Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long, color: Colors.teal),
                  title: Text(pesos(pago.valor)),
                  subtitle: Text(fecha(pago.fecha)),
                  trailing: IconButton(
                    icon: const Icon(Icons.undo),
                    tooltip: 'Anular abono',
                    onPressed: () async {
                      await DbHelper.instance.eliminarPago(pago.id!);
                      _cargar();
                    },
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _dato(String etiqueta, String valor, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(etiqueta),
            Text(valor,
                style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      );
}
