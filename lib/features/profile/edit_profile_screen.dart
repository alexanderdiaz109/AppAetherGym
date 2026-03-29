import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> initialData;
  const EditProfileScreen({super.key, required this.initialData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _heightCtrl;
  List<int> _selectedDays = [];
  String _selectedGoal = 'Ganar Músculo';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialData['full_name']);
    _bioCtrl = TextEditingController(text: widget.initialData['bio'] ?? '');
    _weightCtrl = TextEditingController(text: (widget.initialData['current_weight'] ?? '').toString());
    _heightCtrl = TextEditingController(text: (widget.initialData['height_cm'] ?? '').toString());
    _selectedDays = List<int>.from(widget.initialData['workout_schedule'] ?? [1, 2, 3, 4, 5]);
    _selectedGoal = widget.initialData['fitness_goal'] ?? 'Ganar Músculo';
  }

  Future<void> _updateProfile() async {
    // Validación de altura
    final height = int.tryParse(_heightCtrl.text) ?? 0;
    final weight = double.tryParse(_weightCtrl.text) ?? 0;

    if (height > 0 && (height < 100 || height > 250)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Altura inválida. Ingresa en cm (ej: 172 para 1.72m)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    if (weight > 0 && (weight < 30 || weight > 300)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Peso inválido. Ingresa en kg (ej: 74)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final userId = Supabase.instance.client.auth.currentUser!.id;
    await Supabase.instance.client.from('profiles').update({
      'full_name': _nameCtrl.text,
      'bio': _bioCtrl.text,
      'workout_schedule': _selectedDays,
      'current_weight': weight > 0 ? weight : null,
      'height_cm': height > 0 ? height : null,
      'fitness_goal': _selectedGoal,
    }).eq('id', userId);

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.pop(context, true); // true signals a refresh is needed
    }
  }

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(title: const Text('EDITAR TEMPLO', style: TextStyle(letterSpacing: 1.5)), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NOMBRE DEL GUERRERO', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF111111),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 28),
            const Text('META PERSONAL (BIO)', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            TextField(
              controller: _bioCtrl,
              maxLines: 3,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ej: Forjando el mejor cuerpo antes de los 30...',
                hintStyle: const TextStyle(color: Colors.white24),
                filled: true,
                fillColor: const Color(0xFF111111),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 36),
            const Text('MÉTRICAS FÍSICAS', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildMetricInput('Peso (kg)', _weightCtrl)),
                const SizedBox(width: 15),
                Expanded(child: _buildMetricInput('Altura (cm)', _heightCtrl)),
              ],
            ),
            const SizedBox(height: 24),
            const Text('META PRINCIPAL', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedGoal,
                  dropdownColor: const Color(0xFF1A1A1A),
                  isExpanded: true,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  items: ['Ganar Músculo', 'Perder Grasa', 'Resistencia', 'Fuerza Pura'].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedGoal = val!),
                ),
              ),
            ),
            const SizedBox(height: 36),
            const Text('DÍAS DE ENTRENAMIENTO', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(7, (index) {
                int day = index + 1;
                bool isSelected = _selectedDays.contains(day);
                return FilterChip(
                  label: Text(dayLabels[index], style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.black : Colors.white)),
                  selected: isSelected,
                  onSelected: (val) {
                    setState(() => val ? _selectedDays.add(day) : _selectedDays.remove(day));
                  },
                  selectedColor: const Color(0xFF00E5FF),
                  backgroundColor: const Color(0xFF1E1E1E),
                  checkmarkColor: Colors.black,
                  side: BorderSide(color: isSelected ? const Color(0xFF00E5FF) : Colors.white12),
                );
              }),
            ),
            const SizedBox(height: 50),
            ElevatedButton(
              onPressed: _isSaving ? null : _updateProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _isSaving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Text('GUARDAR CAMBIOS', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Widget _buildMetricInput(String label, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 12),
        filled: true,
        fillColor: const Color(0xFF111111),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}
