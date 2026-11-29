import 'package:flutter/material.dart';
import 'package:frontend/models/producto.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.productos,
    required this.categoriaSeleccionada,
    required this.onCategoriaChanged,
  });

  final List<Producto> productos;
  final int? categoriaSeleccionada; // null = Todos
  final ValueChanged<int?> onCategoriaChanged;

  int _contarPorCategoria(int categoriaId) {
    return productos.where((p) => p.categoriaId == categoriaId).length;
  }

  @override
  Widget build(BuildContext context) {
    final entradasCategorias = Producto.categorias.entries.toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'Todos (${productos.length})',
            isSelected: categoriaSeleccionada == null,
            onTap: () => onCategoriaChanged(null),
          ),
          ...entradasCategorias.map((entry) {
            final cantidad = _contarPorCategoria(entry.key);
            final isSelected = categoriaSeleccionada == entry.key;
            return _buildChip(
              label: '${entry.value} ($cantidad)',
              isSelected: isSelected,
              onTap: () => onCategoriaChanged(entry.key),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: const Color(0xFF0088CC),
        backgroundColor: Colors.white,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? Colors.transparent : Colors.grey.shade200,
          ),
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}