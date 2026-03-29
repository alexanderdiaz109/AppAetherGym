import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  String _selectedGender = 'M';
  String _selectedShift = 'morning';
  String _selectedUnit = 'kg';
  DateTime? _birthDate;

  bool _isLoading = false;

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00E5FF),
              onPrimary: Colors.black,
              surface: Color(0xFF1E1E1E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _birthDate) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _createAetherDNA() async {
    if (_birthDate == null ||
        _weightController.text.isEmpty ||
        _heightController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor completa todos los datos biométricos',
                style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Crear el usuario
      final AuthResponse res = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {'full_name': _nameController.text.trim()},
      );

      if (res.user != null) {
        // 2. Guardar datos biométricos
        await Supabase.instance.client.from('profiles').update({
          'birth_date': _birthDate!.toIso8601String(),
          'gender': _selectedGender,
          'initial_weight': double.parse(_weightController.text.trim()),
          'current_weight': double.parse(_weightController.text.trim()),
          'height_cm': int.parse(_heightController.text.trim()),
          'gym_shift_preference': _selectedShift,
          'weight_unit_preference': _selectedUnit,
        }).eq('id', res.user!.id);

        // 3. Forzamos el cierre de la "sesión automática" que abre Supabase
        await Supabase.instance.client.auth.signOut();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('✅ ADN Forjado. Ahora inicia sesión con tus datos.'),
                backgroundColor: Color(0xFF00E676)),
          );
          // 4. Regresamos a la pantalla de Login
          Navigator.of(context).pop();
        }
      }
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error al crear el perfil'),
          backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Forjando tu ADN',
            style: TextStyle(color: Color(0xFF00E5FF))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Credenciales de Acceso',
                style:
                    TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildTextField(_emailController, 'Correo Electrónico',
                Icons.email_outlined, TextInputType.emailAddress),
            const SizedBox(height: 10),
            _buildTextField(
                _passwordController,
                'Contraseña (Min 6 caracteres)',
                Icons.lock_outline,
                TextInputType.visiblePassword,
                isPassword: true),
            const SizedBox(height: 10),
            _buildTextField(_nameController, 'Nombre Completo',
                Icons.person_outline, TextInputType.name),

            const SizedBox(height: 30),
            const Text('Datos Fisiológicos',
                style:
                    TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            // Fila: Fecha y Sexo
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 15, horizontal: 10),
                      decoration: BoxDecoration(
                          color: const Color(0xFF2C2C2C),
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        _birthDate == null
                            ? 'Fecha Nacimiento'
                            : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                        style: TextStyle(
                            color: _birthDate == null
                                ? Colors.white30
                                : Colors.white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2C),
                        borderRadius: BorderRadius.circular(12)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedGender,
                        dropdownColor: const Color(0xFF1E1E1E),
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'M', child: Text('Hombre')),
                          DropdownMenuItem(value: 'F', child: Text('Mujer')),
                        ],
                        onChanged: (v) => setState(() => _selectedGender = v!),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Fila: Peso y Altura
            Row(
              children: [
                Expanded(
                    child: _buildTextField(_weightController, 'Peso Inicial',
                        Icons.scale, TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(
                    child: _buildTextField(_heightController, 'Altura (cm)',
                        Icons.height, TextInputType.number)),
              ],
            ),

            const SizedBox(height: 30),
            const Text('Ajustes del Sistema',
                style:
                    TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            // Fila: Turno y Unidades
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '¿En qué turno prefieres entrenar?',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                            color: const Color(0xFF2C2C2C),
                            borderRadius: BorderRadius.circular(12)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedShift,
                            dropdownColor: const Color(0xFF1E1E1E),
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(
                                  value: 'morning', child: Text('Turno Mañana')),
                              DropdownMenuItem(
                                  value: 'afternoon', child: Text('Turno Tarde')),
                              DropdownMenuItem(
                                  value: 'night', child: Text('Turno Noche')),
                            ],
                            onChanged: (v) => setState(() => _selectedShift = v!),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '¿Qué pesos maneja tu gym?',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                            color: const Color(0xFF2C2C2C),
                            borderRadius: BorderRadius.circular(12)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedUnit,
                            dropdownColor: const Color(0xFF1E1E1E),
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: 'kg', child: Text('KG')),
                              DropdownMenuItem(value: 'lb', child: Text('LB')),
                            ],
                            onChanged: (v) => setState(() => _selectedUnit = v!),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // Botón Generar ADN
            ElevatedButton(
              onPressed: _isLoading ? null : _createAetherDNA,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text('GENERAR ADN ',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // Widget de ayuda para no repetir código en los TextFields
  Widget _buildTextField(TextEditingController controller, String hint,
      IconData icon, TextInputType type,
      {bool isPassword = false}) {
    return TextField(
      controller: controller,
      keyboardType: type,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
        filled: true,
        fillColor: const Color(0xFF2C2C2C),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF00E5FF))),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20),
      ),
    );
  }
}
