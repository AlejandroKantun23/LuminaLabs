import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/producto.dart';
import 'package:frontend/screens/cart_screen.dart';
import 'package:frontend/services/carrito_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el catálogo centraliza disponibilidad y características', () {
    final lapiz = Producto.buscarPorId('lapiz-grafito-hb');
    final papel = Producto.buscarPorId('papel-bond-500h');

    expect(lapiz?.precio, 10);
    expect(lapiz?.stock, 15);
    expect(lapiz?.disponible, isTrue);
    expect(papel?.disponible, isFalse);
    expect(papel?.textoDisponibilidad, '¡Sin existencia!');
  });

  test('el carrito comparte cantidades y las guarda localmente', () async {
    SharedPreferences.setMockInitialValues({});
    final carrito = CarritoService.instance;
    await carrito.cargar();

    final lapiz = Producto.buscarPorId('lapiz-grafito-hb')!;
    expect(await carrito.agregar(lapiz), isTrue);
    expect(carrito.totalPiezas, 1);
    expect(carrito.total, 10);

    final preferences = await SharedPreferences.getInstance();
    final savedCart = jsonDecode(
      preferences.getString('carrito_productos_v1')!,
    );
    expect(savedCart, {'lapiz-grafito-hb': 1});

    await carrito.quitar(lapiz.id);
    expect(carrito.items, isEmpty);
  });

  testWidgets('confirma la eliminación mostrando los datos del carrito', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(
            'plugins.it_nomads.com/flutter_secure_storage',
          ),
          (call) async => null,
        );

    final carrito = CarritoService.instance;
    carrito.reiniciar();
    SharedPreferences.setMockInitialValues({});
    await carrito.cargar();

    final lapiz = Producto.buscarPorId('2')!;
    await carrito.agregar(lapiz);

    await tester.pumpWidget(const MaterialApp(home: CartScreen()));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('¿Eliminar producto?'), findsOneWidget);
    expect(find.text(lapiz.nombre), findsNWidgets(2));
    expect(find.text('Cantidad: 1'), findsOneWidget);
    expect(find.text('Total parcial: \$6.00'), findsOneWidget);

    await tester.tap(find.text('Conservar producto'));
    await tester.pumpAndSettle();
    expect(carrito.items, hasLength(1));

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(carrito.items, isEmpty);
  });
}
