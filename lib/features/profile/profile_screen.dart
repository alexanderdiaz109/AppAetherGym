import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import 'package:aether_gym/features/auth/login_screen.dart';
import 'package:aether_gym/features/profile/edit_profile_screen.dart';
import 'package:aether_gym/features/profile/privacy_screen.dart';
import 'package:aether_gym/features/profile/notification_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _profileData = {};
  String _name = '';
  String _socialId = '';
  String _bio = '';
  int _streak = 0;
  double _weight = 0;
  int _height = 0;
  String _goal = 'Ganar Músculo';
  List<int> _userSchedule = [1, 2, 3, 4, 5];
  Set<String> _workedOutDates = {};  // Format: 'yyyy-MM-dd'
  DateTime _profileCreatedAt = DateTime.now();
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    final data = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('id', user!.id)
        .single();

    // Parse profile creation date to know where calendar starts
    final createdAt = DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now();
    final startDate = DateTime(createdAt.year, createdAt.month, 1).toIso8601String();

    // Load ALL workout logs from signup date onward
    final logs = await Supabase.instance.client
        .from('workout_logs')
        .select('start_time')
        .eq('user_id', user.id)
        .gte('start_time', startDate);

    Set<String> workedDates = {};
    for (var log in logs) {
      final date = DateTime.tryParse(log['start_time'] ?? '');
      if (date != null) {
        workedDates.add('${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}');
      }
    }

    setState(() {
      _profileData = data;
      _name = data['full_name'] ?? 'Guerrero';
      _socialId = data['unique_social_id'] ?? 'AETHER_USER';
      _bio = data['bio'] ?? '';
      _streak = data['current_streak_days'] ?? 0;
      _weight = (data['current_weight'] as num?)?.toDouble() ?? 0;
      _height = (data['height_cm'] as num?)?.toInt() ?? 0;
      _goal = data['fitness_goal'] ?? 'Ganar Músculo';
      if (data['workout_schedule'] != null) {
        _userSchedule = List<int>.from(data['workout_schedule']);
      }
      _avatarUrl = data['avatar_url'];
      _workedOutDates = workedDates;
      _profileCreatedAt = createdAt;
      _isLoading = false;
    });
  }

  Future<void> _uploadAvatar() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result == null || result.files.single.path == null) {
      print("❌ No se seleccionó ninguna imagen");
      return;
    }

    final filepathFromPicker = result.files.single.path!;

    final cropper = ImageCropper();
    final croppedFile = await cropper.cropImage(
      sourcePath: filepathFromPicker,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), 
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'AJUSTAR PERFIL AETHER',
          toolbarColor: Colors.black,
          toolbarWidgetColor: const Color(0xFF00E5FF), 
          activeControlsWidgetColor: const Color(0xFF00E5FF),
          backgroundColor: Colors.black,
          lockAspectRatio: true, 
        ),
        IOSUiSettings(
          title: 'AJUSTAR PERFIL AETHER',
          cancelButtonTitle: 'Cancelar',
          doneButtonTitle: 'Listo',
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (croppedFile == null) {
      print("❌ Recorte cancelado por el usuario");
      return;
    }

    // --- SOLUCIÓN PARA EL ERROR DE BUFFER (MIUI) ---
    await Future.delayed(const Duration(milliseconds: 500));

    setState(() => _isLoading = true);
    print("🚀 Iniciando subida a Supabase...");

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw "Usuario no autenticado";

      final filePathLocal = croppedFile.path;
      final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg'; 

      print("📤 Preparando subida de archivo a la raíz: $fileName");

      final imageFile = File(filePathLocal);
      final fileBytes = await imageFile.readAsBytes();

      await Supabase.instance.client.storage.from('avatars').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: const FileOptions(
          upsert: true,
          contentType: 'image/jpeg',
        ), 
      );

      print("✅ Subida binaria exitosa. Obteniendo URL pública...");

      final imageUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(fileName);

      await Supabase.instance.client
          .from('profiles')
          .update({'avatar_url': imageUrl})
          .eq('id', user.id);

      setState(() {
        _avatarUrl = imageUrl;
        _isLoading = false;
      });
      
      print("🎊 Proceso completado. Foto actualizada y ruteada.");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Perfil actualizado con éxito! 🔥")),
        );
      }

    } catch (e) {
      print("🚨 ERROR CRÍTICO AL SUBIR AVATAR: $e");
      if (mounted) setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  String _getRank() {
    if (_streak >= 30) return 'ELITE AETHER';
    if (_streak >= 15) return 'GUERRERO';
    if (_streak >= 7) return 'INICIADO';
    return 'RECLUTA';
  }

  Future<void> _updateScheduleInSupabase(List<int> schedule) async {
    final userId = Supabase.instance.client.auth.currentUser!.id;
    await Supabase.instance.client.from('profiles').update({
      'workout_schedule': schedule,
    }).eq('id', userId);
    
    if (mounted) {
      setState(() {
        _userSchedule = schedule;
      });
    }
  }

  void _showSelectDaysModal() {
    List<int> temporarySchedule = List.from(_userSchedule);
    final days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("PLANIFICA TU SEMANA", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (index) {
                  int dayNum = index + 1;
                  bool isSelected = temporarySchedule.contains(dayNum);
                  return GestureDetector(
                    onTap: () {
                      setModalState(() {
                        isSelected ? temporarySchedule.remove(dayNum) : temporarySchedule.add(dayNum);
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF00E5FF) : Colors.white10,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(days[index], style: TextStyle(color: isSelected ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), minimumSize: const Size(double.infinity, 50)),
                onPressed: () async {
                  await _updateScheduleInSupabase(temporarySchedule);
                  Navigator.pop(context);
                },
                child: const Text("GUARDAR PLAN", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }

  Color _getRankColor() {
    if (_streak >= 30) return const Color(0xFFD500F9);
    if (_streak >= 15) return const Color(0xFFFF3D00);
    if (_streak >= 7) return const Color(0xFFFFD600);
    return const Color(0xFF00E5FF);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // --- AVATAR Y RANGO ---
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        GestureDetector(
                          onTap: _uploadAvatar,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [_getRankColor(), const Color(0xFFD500F9)]),
                                ),
                                child: CircleAvatar(
                                  radius: 60,
                                  backgroundColor: Colors.black,
                                  backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                                  child: _avatarUrl == null 
                                    ? const Icon(Icons.camera_alt, color: Color(0xFF00E5FF), size: 40) 
                                    : null,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(6),
                                margin: const EdgeInsets.only(bottom: 8, right: 8),
                                decoration: const BoxDecoration(color: Color(0xFF00E5FF), shape: BoxShape.circle),
                                child: const Icon(Icons.edit, size: 16, color: Colors.black),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getRankColor(),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(_getRank(), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text(_name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('@$_socialId', style: const TextStyle(color: Colors.grey, letterSpacing: 1.2)),
                  if (_bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(_bio, style: const TextStyle(color: Colors.white54, fontSize: 13), textAlign: TextAlign.center),
                  ],
                  if (_weight > 0 && _height > 0) ...[
                    const SizedBox(height: 20),
                    _buildPhysicalMetrics(),
                  ],

                  const SizedBox(height: 30),

                  // --- TARJETAS DE ESTADO ---
                  Row(
                    children: [
                      _buildStatMiniCard('RACHA', '$_streak', Icons.local_fire_department, Colors.orange),
                      const SizedBox(width: 15),
                      _buildStatMiniCard('NIVEL', '${(_streak / 5).floor() + 1}', Icons.military_tech, const Color(0xFF00E5FF)),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // --- CALENDARIO DE ACTIVIDAD ---
                  _buildActivityCalendar(),

                  const SizedBox(height: 30),

                  // --- OPCIONES DE CUENTA ---
                  _buildMenuOption(Icons.edit_outlined, 'Editar Perfil', onTap: () async {
                    final refreshed = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(initialData: _profileData),
                      ),
                    );
                    if (refreshed == true) _loadProfile();
                  }),
                  _buildMenuOption(Icons.notifications_none_outlined, 'Notificaciones', onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()));
                  }),
                  _buildMenuOption(Icons.shield_outlined, 'Privacidad', onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen()));
                  }),
                  const Divider(color: Colors.white10, height: 40),
                  _buildMenuOption(Icons.logout, 'Cerrar Sesión', isDestructive: true, isExit: true),
                  const SizedBox(height: 10),
                  _buildMenuOption(Icons.warning_rounded, 'Eliminar Cuenta Permanentemente', isDestructive: true, onTap: () async => _confirmDeleteAccount()),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _buildActivityCalendar() {
    final now = DateTime.now();
    final start = DateTime(_profileCreatedAt.year, _profileCreatedAt.month);
    final monthCount = (now.year - start.year) * 12 + now.month - start.month + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('FLUJO DE DISCIPLINA', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
            Row(
              children: [
                Text('${_workedOutDates.length} ENTRENOS', style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 10, fontWeight: FontWeight.bold)),
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: _showSelectDaysModal,
                  child: const Icon(Icons.edit_calendar, size: 16, color: Colors.white54),
                ),
              ]
            )
          ],
        ),
        const SizedBox(height: 14),
        // Legend
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            _legend(const Color(0xFF00E676), 'Cumplido'),
            _legend(Colors.redAccent, 'Fallaste'),
            _legend(const Color(0xFF1A237E), 'Descanso'),
            _legend(const Color(0xFF00E5FF), 'Hoy'),
          ],
        ),
        const SizedBox(height: 14),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: monthCount,
          itemBuilder: (context, index) {
            final monthDate = DateTime(start.year, start.month + index);
            return _buildMonthGrid(monthDate);
          },
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9)),
      ],
    );
  }

  Widget _buildMonthGrid(DateTime month) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final monthName = _monthName(month.month);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            '$monthName ${month.year}',
            style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
            ),
            itemCount: daysInMonth,
            itemBuilder: (context, index) {
              final day = index + 1;
              final date = DateTime(month.year, month.month, day);
              return _buildCalendarCell(date, now);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarCell(DateTime date, DateTime now) {
    final dateKey = '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
    final today = DateTime(now.year, now.month, now.day);
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    final isPast = date.isBefore(today);
    final isScheduled = _userSchedule.contains(date.weekday);
    final hasTrained = _workedOutDates.contains(dateKey);

    Color bgColor = const Color(0xFF1A1A1A);   // future gray
    Color textColor = Colors.white24;
    Color borderColor = Colors.white10;
    bool showBed = false;

    if (hasTrained) {
      bgColor = const Color(0xFF00E676).withOpacity(0.2);
      textColor = const Color(0xFF00E676);
      borderColor = const Color(0xFF00E676);
    } else if (isToday) {
      bgColor = const Color(0xFF00E5FF).withOpacity(0.1);
      textColor = const Color(0xFF00E5FF);
      borderColor = const Color(0xFF00E5FF);
    } else if (isPast && !isScheduled) {
      // Programmed rest day
      bgColor = const Color(0xFF1A237E).withOpacity(0.5);
      textColor = Colors.white24;
      borderColor = const Color(0xFF1A237E);
      showBed = true;
    } else if (isPast && isScheduled && !hasTrained) {
      // Missed a scheduled workout
      bgColor = Colors.redAccent.withOpacity(0.15);
      textColor = Colors.redAccent;
      borderColor = Colors.redAccent.withOpacity(0.4);
    }

    return GestureDetector(
      onTap: hasTrained ? () => _showDayDetail(date.day) : null,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: borderColor, width: isToday ? 1.5 : 0.5),
        ),
        child: showBed
          ? const Center(child: Icon(Icons.king_bed, size: 8, color: Colors.white24))
          : Center(
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 9,
                  color: textColor,
                  fontWeight: (hasTrained || isToday) ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
      ),
    );
  }

  String _monthName(int month) {
    const names = ['ENE','FEB','MAR','ABR','MAY','JUN','JUL','AGO','SEP','OCT','NOV','DIC'];
    return names[month - 1];
  }

  Map<String, dynamic> _getImcData() {
    if (_height <= 0 || _weight <= 0) {
      return {'value': '--', 'label': 'SIN DATOS', 'color': Colors.grey};
    }
    final heightM = _height / 100;
    final imc = _weight / (heightM * heightM);
    String label;
    Color color;
    if (imc < 18.5) { label = 'BAJO PESO'; color = Colors.yellow; }
    else if (imc < 25.0) { label = 'NORMAL'; color = const Color(0xFF00E676); }
    else if (imc < 30.0) { label = 'SOBREPESO'; color = Colors.orange; }
    else { label = 'OBESIDAD'; color = Colors.redAccent; }
    return {'value': imc.toStringAsFixed(1), 'label': label, 'color': color};
  }

  Widget _buildPhysicalMetrics() {
    final imcData = _getImcData();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statItem('PESO', _weight.toStringAsFixed(1), 'kg'),
              Container(width: 1, height: 40, color: Colors.white10),
              _statItem('ALTURA', '$_height', 'cm'),
              Container(width: 1, height: 40, color: Colors.white10),
              Column(
                children: [
                  Text(imcData['value'], style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: imcData['color'] as Color)),
                  const SizedBox(height: 2),
                  Text('IMC', style: const TextStyle(color: Colors.grey, fontSize: 9, letterSpacing: 1)),
                  Text(imcData['label'], style: TextStyle(fontSize: 9, color: imcData['color'] as Color, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ],
              ),
            ],
          ),
          if (_goal.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 10),
            Text(_goal.toUpperCase(), style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, String unit) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(width: 2),
            Text(unit, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, letterSpacing: 1)),
      ],
    );
  }

  // --- DETALLE DEL DÍA (BOTTOM SHEET) ---
  void _showDayDetail(int day) async {
    final now = DateTime.now();
    final selectedDate = DateTime(now.year, now.month, day);
    final dateString = selectedDate.toIso8601String().split('T')[0];
    final userId = Supabase.instance.client.auth.currentUser!.id;

    try {
      final data = await Supabase.instance.client
          .from('workout_logs')
          .select('''
            start_time, end_time,
            routine_days(day_name),
            workout_sets(
              reps, weight_kg,
              exercises(name)
            )
          ''')
          .eq('user_id', userId)
          .gte('start_time', '${dateString}T00:00:00.000Z')
          .lte('start_time', '${dateString}T23:59:59.999Z')
          .maybeSingle();

      if (data == null || !mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) {
        final sets = (data['workout_sets'] as List?) ?? [];
        final dayName = (data['routine_days']?['day_name'] ?? 'Entrenamiento').toString().toUpperCase();

        // Calcular duración
        final startDt = DateTime.tryParse(data['start_time'] ?? '')?.toLocal();
        final endDt = DateTime.tryParse(data['end_time'] ?? '')?.toLocal();
        final duration = (startDt != null && endDt != null) ? endDt.difference(startDt).inMinutes : 0;

        String timeRange = '--:-- - --:--';
        if (startDt != null && endDt != null) {
          final s = '${startDt.hour.toString().padLeft(2, '0')}:${startDt.minute.toString().padLeft(2, '0')}';
          final e = '${endDt.hour.toString().padLeft(2, '0')}:${endDt.minute.toString().padLeft(2, '0')}';
          timeRange = '$s - $e';
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => SingleChildScrollView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 20),

                // Nombre de la rutina
                Text(dayName, style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
                const SizedBox(height: 12),

                // Fila duración + rango horario
                Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: Colors.grey, size: 14),
                    const SizedBox(width: 5),
                    Text('$duration min', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(width: 16),
                    const Icon(Icons.schedule, color: Colors.grey, size: 14),
                    const SizedBox(width: 5),
                    Text(timeRange, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),

                const Divider(color: Colors.white10, height: 30),

                const Text('LOG DE HIERRO', style: TextStyle(fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                const SizedBox(height: 16),

                if (sets.isEmpty)
                  const Text('No se registraron series este día.', style: TextStyle(color: Colors.white38))
                else
                  ...sets.map((set) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.fitness_center, size: 13, color: Colors.white38),
                            const SizedBox(width: 8),
                            Text(set['exercises']?['name'] ?? '?', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.3)),
                          ),
                          child: Text(
                            '${set['weight_kg']} kg × ${set['reps']}',
                            style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )),
              ],
            ),
          ),
        );
      },
    );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Sin datos de este día o error: $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  Widget _buildStatMiniCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  // --- ELIMINAR CUENTA ---
  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF13151E),
        title: const Text('⚠️ DESTRUIR CUENTA', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: const Text(
            '¿Estás absolutamente seguro?\n\n'
            'Esta acción eliminará tu perfil, historial de entrenamiento, rachas y rutinas creadas.\n\n'
            'Si encuentras un error al intentar eliminarla, pide al creador de Aether Gym que habilite la función SQL de borrado de usuario en Supabase.',
            style: TextStyle(color: Colors.white70, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Me arrepentí', style: TextStyle(color: Colors.white))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context);
              await _deleteAccountNow();
            },
            child: const Text('DESTRUIR TODO', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccountNow() async {
    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      // 1. Intentamos usar la funcion RPC si el usuario la configuro
      await supabase.rpc('delete_user_account');
      
      // Si la RPC funcionó, la sesion podría cerrarse
      await supabase.auth.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: Configura la función SQL `delete_user_account` en Supabase.\nDetalle: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        ));
      }
    }
  }

  Widget _buildMenuOption(IconData icon, String title, {bool isDestructive = false, bool isExit = false, Future<void> Function()? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: const Color(0xFF111111),
        leading: Icon(icon, color: isDestructive ? Colors.redAccent : Colors.white70),
        title: Text(title, style: TextStyle(color: isDestructive ? Colors.redAccent : Colors.white)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white24),
        onTap: () async {
          if (isExit) {
            await Supabase.instance.client.auth.signOut();
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            }
          } else if (onTap != null) {
            await onTap();
          }
        },
      ),
    );
  }
}
