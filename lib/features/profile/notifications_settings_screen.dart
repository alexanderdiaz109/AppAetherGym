import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  // 1. Definimos las llaves para evitar errores de dedo
  static const String _keyHydration = 'hydration_active';
  static const String _keyWisdom = 'wisdom_active';

  bool _hydrationActive = false;
  bool _wisdomActive = false;
  bool _isLoading = true; // Para evitar que los switches "parpadeen" al cargar

  @override
  void initState() {
    super.initState();
    _loadSettings(); // <-- ESTA ES LA CLAVE: Cargar al entrar
  }

  // MÉTODO PARA CARGAR
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _hydrationActive = prefs.getBool(_keyHydration) ?? false;
      _wisdomActive = prefs.getBool(_keyWisdom) ?? false;
      _isLoading = false;
    });
  }

  // MÉTODO PARA GUARDAR HIDRATACIÓN
  Future<void> _toggleHydration(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHydration, val); // Guardar físicamente
    setState(() => _hydrationActive = val);
    
    // Llamamos al servicio para activar/desactivar la alerta real
    NotificationService.scheduleHydrationAlerts(val);
  }

  // MÉTODO PARA GUARDAR SABIDURÍA
  Future<void> _toggleWisdom(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyWisdom, val); // Guardar físicamente
    setState(() => _wisdomActive = val);
    
    // Si se activa, enviamos una de prueba
    if (val) {
      NotificationService.showWisdomTip('🥣 ORÁCULO ACTIVO', 'Recibirás sabiduría nutricional diariamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(backgroundColor: Color(0xFF050505), body: Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF))));

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(title: const Text('ALERTAS DEL ORÁCULO'), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(25),
        children: [
          _buildToggle(
            'Recordatorio de Hidratación', 
            'Aviso cada 2 horas para beber agua.', 
            _hydrationActive, 
            _toggleHydration
          ),
          const SizedBox(height: 10),
          _buildToggle(
            'Sabiduría del Oráculo', 
            'Consejos de nutrición y beneficios.', 
            _wisdomActive, 
            _toggleWisdom
          ),
        ],
      ),
    );
  }

  Widget _buildToggle(String title, String sub, bool val, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      value: val,
      activeColor: const Color(0xFF00E5FF),
      onChanged: onChanged,
    );
  }
}
