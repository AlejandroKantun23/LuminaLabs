import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:frontend/models/producto.dart';
import 'package:frontend/services/producto_service.dart';

import '../widgets/home_header.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/category_chips.dart';
import '../widgets/product_grid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  List<Producto> _productos = [];
  bool _cargando = true;
  String? _error;

  int? _categoriaSeleccionada;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  Future<void> cargarProductos() async {
    if (!mounted) return;
    setState(() {
      _error = null;
      if (_productos.isEmpty) _cargando = true;
    });

    try {
      final lista = await ProductoService.listarProductos();
      if (!mounted) return;
      setState(() {
        _productos = lista;
        _cargando = false;
      });
    } on ProductoException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.mensaje;
        _cargando = false;
      });
    }
  }

  List<Producto> get _productosFiltrados {
    final query =  _busqueda.trim().toLowerCase(); 
//ver donde obtiene el producto nobre para a ese hacerle el remove diatrictic
    return _productos.where((producto) {
      final coincideCategoria = _categoriaSeleccionada == null ||
          producto.categoriaId == _categoriaSeleccionada;

      final coincideBusqueda = query.isEmpty ||
          removeDiacritics(producto.nombre.toLowerCase()).contains(query) ||
          (producto.sku?.toLowerCase().contains(query) ?? false);

      return coincideCategoria && coincideBusqueda;
    }).toList();
  }

  String get _tituloSeccion {
    if (_categoriaSeleccionada == null) return 'Artículos Destacados';
    return Producto.categorias[_categoriaSeleccionada] ?? 'Artículos';
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _productosFiltrados;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: cargarProductos,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PreferredSize(
                  preferredSize: Size.fromHeight(100),
                  child: HomeHeader(),
                ),
                SearchBarWidget(
                  onChanged: (valor) {
                    setState(() => _busqueda = valor);
                  },
                ),
                const SizedBox(height: 16),
                CategoryChips(
                  productos: _productos,
                  categoriaSeleccionada: _categoriaSeleccionada,
                  onCategoriaChanged: (nuevaCategoria) {
                    setState(() => _categoriaSeleccionada = nuevaCategoria);
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _tituloSeccion,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      '${filtrados.length} artículos',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_cargando)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: cargarProductos,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  )
                else if (_productos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No hay productos registrados en la base de datos.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  )
                else if (filtrados.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No hay artículos que coincidan con este filtro.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  )
                else
                  ProductGrid(productos: filtrados),
              ],
            ),
          ),
        ),
      ),
    );
  }
}