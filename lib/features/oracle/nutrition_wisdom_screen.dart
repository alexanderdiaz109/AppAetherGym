import 'package:flutter/material.dart';
import 'package:aether_gym/models/wisdom_item.dart';

class NutritionWisdomScreen extends StatelessWidget {
  NutritionWisdomScreen({super.key});

  final List<WisdomItem> foods = [
    WisdomItem(name: 'Avena', benefit: 'Carbohidratos de absorción lenta. Energía constante para tu entrenamiento.', icon: '🥣', category: 'Energía'),
    WisdomItem(name: 'Plátano', benefit: 'Rico en potasio. Evita calambres y apoya la función muscular.', icon: '🍌', category: 'Recuperación'),
    WisdomItem(name: 'Huevo', benefit: 'La proteína de mayor valor biológico para reparar tus fibras musculares.', icon: '🥚', category: 'Proteína'),
    WisdomItem(name: 'Agua', benefit: 'La hidratación es la clave del transporte de nutrientes y el rendimiento.', icon: '💧', category: 'Esencial'),
    WisdomItem(name: 'Pollo', benefit: 'Alto en proteína magra. Ideal para la síntesis muscular post-entrenamiento.', icon: '🍗', category: 'Proteína'),
    WisdomItem(name: 'Aguacate', benefit: 'Grasas saludables que apoyan la producción de testosterona.', icon: '🥑', category: 'Energía'),
    WisdomItem(name: 'Arroz integral', benefit: 'Fuente de carbohidratos complejos. Reablece el glucógeno muscular.', icon: '🍚', category: 'Energía'),
    WisdomItem(name: 'Arándanos', benefit: 'Antioxidantes que reducen el daño muscular post-esfuerzo.', icon: '🫐', category: 'Recuperación'),
    WisdomItem(name: 'Almendras', benefit: 'Vitamina E y grasas saludables. Protegen tus células musculares.', icon: '🌰', category: 'Recuperación'),
    WisdomItem(name: 'Salmón', benefit: 'Omega-3 que reduce la inflamación y acelera la recuperación.', icon: '🐟', category: 'Recuperación'),
  ];

  static const Map<String, Color> _categoryColors = {
    'Energía': Color(0xFFFFD600),
    'Proteína': Color(0xFFFF3D00),
    'Recuperación': Color(0xFF00E676),
    'Esencial': Color(0xFF00E5FF),
  };

  @override
  Widget build(BuildContext context) {
    final categories = ['Energía', 'Proteína', 'Recuperación', 'Esencial'];

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        title: const Text('SABIDURÍA DEL ORÁCULO', style: TextStyle(letterSpacing: 1)),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('🍏 Lo que comes forja lo que eres.', style: TextStyle(color: Colors.grey, fontSize: 13, fontStyle: FontStyle.italic)),
          const SizedBox(height: 20),
          for (final category in categories) ...[
            _buildCategoryHeader(category),
            ...foods.where((f) => f.category == category).map((food) => _buildFoodCard(food)),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryHeader(String category) {
    final color = _categoryColors[category] ?? Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 5),
      child: Row(
        children: [
          Container(width: 3, height: 14, color: color),
          const SizedBox(width: 8),
          Text(category.toUpperCase(), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        ],
      ),
    );
  }

  Widget _buildFoodCard(WisdomItem food) {
    final color = _categoryColors[food.category] ?? Colors.white;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(15),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(food.icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(food.name.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Text(food.benefit, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
