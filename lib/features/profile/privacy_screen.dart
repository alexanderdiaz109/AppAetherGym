import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;

  bool _isPrivate = false;
  bool _hideWeights = false;
  bool _showStreak = true;

  @override
  void initState() {
    super.initState();
    _loadPrivacySettings();
  }

  Future<void> _loadPrivacySettings() async {
    final userId = _supabase.auth.currentUser!.id;
    final data = await _supabase.from('profiles').select().eq('id', userId).single();

    setState(() {
      _isPrivate = data['is_private'] ?? false;
      _hideWeights = data['hide_weights'] ?? false;
      _showStreak = data['show_streak_to_others'] ?? true;
      _isLoading = false;
    });
  }

  Future<void> _updateSetting(String column, bool value) async {
    final userId = _supabase.auth.currentUser!.id;
    try {
      await _supabase.from('profiles').update({column: value}).eq('id', userId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar en la nube'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF050505),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(title: const Text('PRIVACIDAD Y SEGURIDAD', style: TextStyle(letterSpacing: 1)), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(25),
        children: [
          _buildSectionHeader('VISIBILIDAD DEL TEMPLO'),
          _buildSwitchTile(
            'Perfil Privado',
            'Oculta tu perfil de las búsquedas globales.',
            _isPrivate,
            (v) { setState(() => _isPrivate = v); _updateSetting('is_private', v); },
          ),
          _buildSwitchTile(
            'Ocultar Pesos',
            'Nadie verá cuántos kilos levantas en feeds globales.',
            _hideWeights,
            (v) { setState(() => _hideWeights = v); _updateSetting('hide_weights', v); },
          ),
          _buildSwitchTile(
            'Mostrar Racha',
            'Muestra tu fuego 🔥 a otros guerreros.',
            _showStreak,
            (v) { setState(() => _showStreak = v); _updateSetting('show_streak_to_others', v); },
          ),
          const SizedBox(height: 30),
          _buildSectionHeader('GESTIÓN DE DATOS'),
          Container(
            decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                  title: const Text('Eliminar Cuenta', style: TextStyle(color: Colors.redAccent)),
                  subtitle: const Text('Elimina permanentemente tus datos', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white24),
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 5),
      child: Text(title, style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(12)),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        value: value,
        activeColor: const Color(0xFF00E5FF),
        onChanged: onChanged,
      ),
    );
  }
}
