import 'package:flutter/material.dart';
import 'package:frontend/models/pedido.dart';
import 'package:frontend/models/producto.dart';
import 'package:frontend/services/carrito_service.dart';
import 'package:frontend/services/pedido_service.dart';
import 'package:frontend/widgets/cart_item_card.dart';
import 'package:frontend/widgets/cart_summary_sheet.dart';
import 'package:frontend/widgets/confirmacion_dialog.dart';
import 'package:frontend/widgets/home_header.dart';

import 'login_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.onPedidoCreado});

  final VoidCallback? onPedidoCreado;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _enviando = false;

  Future<void> _confirmarEliminar(ItemCarrito item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => ConfirmacionDialog(
        title: '¿Eliminar producto?',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Se eliminará este producto del carrito:'),
            const SizedBox(height: 12),
            Text(
              item.producto.nombre,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text('Cantidad: ${item.cantidad}'),
            Text('Total parcial: \$${item.total.toStringAsFixed(2)}'),
          ],
        ),
        confirmText: 'Eliminar',
        cancelText: 'Conservar producto',
      ),
    );
    if (confirmar == true && mounted) {
      await _runCartAction(
        () => CarritoService.instance.quitar(item.producto.id),
      );
    }
  }

  Future<void> _apartarPedido() async {
    final carrito = CarritoService.instance;
    final items = carrito.items;
    if (items.isEmpty || _enviando) return;

    setState(() => _enviando = true);
    try {
      final pedido = await PedidoService.crearPedido(items);
      await carrito.vaciar();
      if (!mounted) return;

      await _mostrarConfirmacion(pedido);
      widget.onPedidoCreado?.call();
    } on PedidoException catch (e) {
      if (!mounted) return;
      if (e.sesionExpirada) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensaje)),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _mostrarConfirmacion(Pedido pedido) {
    final folioTexto = pedido.folio.isNotEmpty ? pedido.folio : '#${pedido.id}';
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Color(0xFF1E7E34), size: 28),
            SizedBox(width: 10),
            Text('¡Pedido apartado!', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: Text(
          'Tu apartado $folioTexto se registró correctamente. '
          'Ya puedes verlo en la pestaña Pedidos para recogerlo en tienda.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0088CC),
              foregroundColor: Colors.white,
            ),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _runCartAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el carrito: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = CarritoService.instance;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: const HomeHeader(),
      body: AnimatedBuilder(
        animation: carrito,
        builder: (context, _) {
          final items = carrito.items;
          final total = carrito.total;
          final subtotal = total / 1.16;
          final iva = total - subtotal;

          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 260),
                children: [
                  _buildHeader(carrito.totalArticulos),
                  const SizedBox(height: 16),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text('Tu carrito está vacío. Agrega productos.'),
                      ),
                    )
                  else
                    ...items.map(
                      (item) => CartItemCard(
                        item: item,
                        puedeIncrementar: carrito.puedeAgregar(item.producto),
                        onIncrementar: () => _runCartAction(
                          () => carrito.incrementar(item.producto.id),
                        ),
                        onDecrementar: () => _runCartAction(
                          () => carrito.decrementar(item.producto.id),
                        ),
                        onEliminar: () => _confirmarEliminar(item),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: CartSummarySheet(
                  totalPieces: carrito.totalPiezas,
                  subtotal: subtotal,
                  iva: iva,
                  total: total,
                  habilitado: items.isNotEmpty,
                  enviando: _enviando,
                  onApartar: _apartarPedido,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(int itemCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Carrito de compras',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Apartado para recoger en tienda',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$itemCount artículos',
            style: const TextStyle(
              color: Color(0xFF0369A1),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
