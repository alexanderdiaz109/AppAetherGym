import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _isLoading = true;
  final Map<String, bool> _settings = {
    'hydration': true,
    'routine': true,
    'equipment': true,
    'nutrition': false,
    'sleep': false,
    'streak': true,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _settings['hydration'] = prefs.getBool('hydration_active') ?? true;
      _settings['routine'] = prefs.getBool('routine_active') ?? true;
      _settings['equipment'] = prefs.getBool('equipment_active') ?? true;
      _settings['nutrition'] = prefs.getBool('wisdom_active') ?? false;
      _settings['sleep'] = prefs.getBool('sleep_active') ?? false;
      _settings['streak'] = prefs.getBool('streak_active') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _toggleSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Guardar dinámicamente según la llave
    String prefKey = '';
    if (key == 'hydration') prefKey = 'hydration_active';
    else if (key == 'routine') prefKey = 'routine_active';
    else if (key == 'equipment') prefKey = 'equipment_active';
    else if (key == 'nutrition') prefKey = 'wisdom_active';
    else if (key == 'sleep') prefKey = 'sleep_active';
    else if (key == 'streak') prefKey = 'streak_active';

    if (prefKey.isNotEmpty) {
      await prefs.setBool(prefKey, value);
    }
    
    setState(() => _settings[key] = value);

    // Acciones secundarias en Notificaciones
    if (key == 'hydration') {
      await NotificationService.scheduleHydrationAlerts(value);
    } else if (key == 'routine') {
      await NotificationService.scheduleRoutineAlerts(value);
    } else if (key == 'equipment') {
      await NotificationService.scheduleEquipmentAlerts(value);
    } else if (key == 'sleep') {
      await NotificationService.scheduleSleepAlerts(value);
    } else if (key == 'nutrition' && value) {
       await NotificationService.showWisdomTip('🥣 ORÁCULO ACTIVO', 'Recibirás sabiduría nutricional diariamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
       return const Scaffold(backgroundColor: Color(0xFF050505), body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        title: GestureDetector(
          onDoubleTap: () => NotificationService.testNotification(),
          child: const Text('ALERTAS DEL ORÁCULO', style: TextStyle(letterSpacing: 1)),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(25),
        children: [
          // Promo card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A1A1A), Color(0xFF0A0A0A)]),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Text('👁️', style: TextStyle(fontSize: 30)),
                const SizedBox(width: 15),
                const Expanded(
                  child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Text('SISTEMA DE ASISTENCIA', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 12)),
                       SizedBox(height: 4),
                       Text('Aether te guiará en nutrición, hidratación y descanso.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                     ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          _buildSectionHeader('HÁBITOS DIARIOS'),
          _buildToggle('hydration', 'Recordatorio de Hidratación', '4 alertas extremas: 9am, 12pm, 5pm, 9pm.', Icons.water_drop_outlined),
          _buildToggle('routine', 'Recordatorio de Rutina', '3 alertas al día para ir al Gym.', Icons.fitness_center_outlined),
          _buildToggle('equipment', 'Preparación de Equipo', 'Alertas a las 5:30am y 6:00am.', Icons.sports_gymnastics_outlined),
          _buildToggle('nutrition', 'Consejos de Nutrición', 'Recomendaciones de alimentos y beneficios.', Icons.restaurant_outlined),
          const SizedBox(height: 10),
          _buildSectionHeader('BIENESTAR'),
          _buildToggle('sleep', 'Higiene del Sueño', 'Apagar pantallas (9:30pm y 10:30pm).', Icons.bedtime_outlined),
          _buildToggle('streak', 'Estado de la Racha 🔥', 'Álerta si estás a punto de perder tu fuego.', Icons.local_fire_department_outlined),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 5),
      child: Text(title, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
    );
  }

  Widget _buildToggle(String key, String title, String subtitle, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(12)),
      child: SwitchListTile(
        secondary: Icon(icon, color: _settings[key]! ? const Color(0xFF00E5FF) : Colors.grey, size: 22),
        title: Text(title, style: const TextStyle(fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        value: _settings[key]!,
        activeTrackColor: const Color(0xFF00E5FF).withOpacity(0.5),
        activeColor: const Color(0xFF00E5FF),
        onChanged: (v) => _toggleSetting(key, v),
      ),
    );
  }
}
