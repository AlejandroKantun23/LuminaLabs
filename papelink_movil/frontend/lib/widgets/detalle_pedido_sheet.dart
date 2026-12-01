import 'dart:async';
import 'package:flutter/material.dart';
import '../models/pedido.dart';
import '../services/pedido_service.dart';
import 'pedido_card.dart';
import 'progreso_pedido.dart';

/// Hoja inferior con los artículos del pedido, su progreso en vivo y el botón de cancelar.
class DetallePedidoSheet extends StatefulWidget {
  const DetallePedidoSheet({super.key, required this.pedido});

  final Pedido pedido;

  @override
  State<DetallePedidoSheet> createState() => _DetallePedidoSheetState();
}

class _DetallePedidoSheetState extends State<DetallePedidoSheet> {
  Pedido? _detalle;
  String? _error;
  bool _cancelando = false;
  bool _consultando = false;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _cargar();
    // Revisa cada 5 segundos si el personal confirmó, marcó listo o cobró en la web
    _syncTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _cargar(silencioso: true),
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargar({bool silencioso = false}) async {
    if (_consultando) return;
    _consultando = true;

    try {
      final detalle = await PedidoService.obtenerPedido(widget.pedido.id);
      if (!mounted) return;
      setState(() {
        _detalle = detalle;
        _error = null;
      });
      // Si ya llegó a estado final (completado o cancelado), detiene el sondeo
      if (!detalle.activo) {
        _syncTimer?.cancel();
      }
    } on PedidoException catch (e) {
      if (!mounted) return;
      if (!silencioso || _detalle == null) {
        setState(() => _error = e.mensaje);
      }
    } finally {
      _consultando = false;
    }
  }

  Future<void> _cancelar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar apartado?'),
        content: const Text(
          'Los productos volverán a estar disponibles en la tienda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _cancelando = true);
    try {
      await PedidoService.cancelarPedido(widget.pedido.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on PedidoException catch (e) {
      if (!mounted) return;
      setState(() => _cancelando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensaje)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Usa siempre el estado más reciente traído del backend
    final pedido = _detalle ?? widget.pedido;
    final colores = coloresEstadoPedido(pedido.estado);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    pedido.folio,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  BadgeEstadoPedido(
                    texto: pedido.etiquetaEstado,
                    colores: colores,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (pedido.paso >= 0) ...[
                ProgresoPedido(paso: pedido.paso),
                const SizedBox(height: 16),
              ],
              _buildMensajeEstado(pedido),
              const Text(
                'Artículos',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              _buildArticulos(),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    pedido.estado == 'completado'
                        ? 'Total pagado en tienda'
                        : 'Total a pagar en tienda',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '\$${pedido.total.toStringAsFixed(2)} MXN',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (pedido.puedeCancelar)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _cancelando ? null : _cancelar,
                    icon: const Icon(Icons.close_rounded, size: 20),
                    label: Text(
                      _cancelando ? 'Cancelando...' : 'Cancelar apartado',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              if (pedido.puedeCancelar) const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0088CC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Cerrar',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMensajeEstado(Pedido pedido) {
    if (pedido.estado == 'completado') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          '¡Pedido entregado y cobrado! Gracias por tu compra.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF047857),
          ),
        ),
      );
    }

    if (pedido.estado == 'cancelado') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Este apartado fue cancelado y los productos regresaron a tienda.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFFB91C1C),
          ),
        ),
      );
    }

    if (pedido.estado == 'listo_en_tienda') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          pedido.fechaLimite == null
              ? 'Tu pedido está listo. Pasa por él y paga en tienda.'
              : 'Tu pedido está listo. Pasa por él antes del '
                  '${formatearFechaPedido(pedido.fechaLimite!)} y paga en tienda.',
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF047857),
          ),
        ),
      );
    }

    if (pedido.estado == 'confirmado_apartado') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFE0F2FE),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          pedido.fechaLimite == null
              ? 'La tienda confirmó tu apartado y lo está preparando.'
              : 'Apartado confirmado. Se guarda hasta el '
                  '${formatearFechaPedido(pedido.fechaLimite!)}.',
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF0369A1),
          ),
        ),
      );
    }

    if (pedido.activo && pedido.fechaLimite != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(
          'Se guarda hasta el ${formatearFechaPedido(pedido.fechaLimite!)}.',
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildArticulos() {
    if (_error != null) {
      return Text(
        _error!,
        style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
      );
    }
    final detalle = _detalle;
    if (detalle == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: detalle.items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item.cantidad}×',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.nombre,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '\$${item.precioUnitario.toStringAsFixed(2)} c/u',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '\$${item.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}