import 'package:flutter/material.dart';
import '../services/carrito_service.dart';
import '../widgets/papelink_bottom_nav.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'pedidos_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends StatefulWidget {
  final int initialIndex;

  const MainShellScreen({super.key, this.initialIndex = 0});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  final GlobalKey<PedidosScreenState> _pedidosKey =
      GlobalKey<PedidosScreenState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _alCrearPedido() {
    _homeKey.currentState?.cargarProductos();
    _pedidosKey.currentState?.recargar();
    setState(() {
      _currentIndex = 2; // cambia directo a la pestaña Pedidos
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(key: _homeKey),
      CartScreen(onPedidoCreado: _alCrearPedido),
      PedidosScreen(key: _pedidosKey),
      const ProfileScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: CarritoService.instance,
        builder: (context, _) => PapelinkBottomNav(
          currentIndex: _currentIndex,
          cartCount: CarritoService.instance.totalPiezas,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
            // Refresca stock al volver a Inicio o lista al entrar a Pedidos
            if (index == 0) _homeKey.currentState?.cargarProductos();
            if (index == 2) _pedidosKey.currentState?.recargar();
          },
        ),
      ),
    );
  }
}