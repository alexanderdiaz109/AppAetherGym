import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aether_gym/core/services/notification_service.dart';
import 'package:aether_gym/features/routines/routines_screen.dart';
import 'package:aether_gym/features/workout/workout_session_screen.dart';
import 'package:aether_gym/features/oracle/oracle_screen.dart';
import 'package:aether_gym/features/profile/profile_screen.dart';
import 'package:aether_gym/features/social/bros_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _dashboardMode = 0; // 0 = Modo Hierro, 1 = Modo Guardián

  // --- VARIABLES DE USUARIO ---
  String _fullName = 'Cargando...';
  String _uniqueId = '...';
  int _streakDays = 0;
  bool _isLoadingData = true;
  bool _isGuardianActive = false;

  List<int> _userSchedule = [1, 2, 3, 4, 5];
  List<int> _daysDoneThisWeek = [];
  bool _isWorkoutDoneToday = false;

  // --- VARIABLES DE ENTRENAMIENTO ---
  Map<String, dynamic>? _todaysWorkout;
  List<dynamic> _todaysExercises = [];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchWeeklyProgress();
    _checkIfDoneToday();
    _checkDailyWisdom();
  }

  Future<void> _fetchUserData() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final now = DateTime.now();
      final DateTime trainingDayStart = now.hour >= 1
          ? DateTime(now.year, now.month, now.day, 1, 0, 0)
          : DateTime(now.year, now.month, now.day - 1, 1, 0, 0);
      final DateTime trainingDayEnd = trainingDayStart.add(const Duration(hours: 24));
      final int todayWeekday = trainingDayStart.weekday;

      // 1. Traer datos del perfil (igual que profile_screen)
      final profileData = await Supabase.instance.client
          .from('profiles')
          .select('full_name, unique_social_id, current_streak_days, workout_schedule')
          .eq('id', userId)
          .maybeSingle();

      if (profileData == null) {
        if (mounted) setState(() { _isLoadingData = false; _fullName = 'Guerrero'; });
        return;
      }

      final String fetchedName = profileData['full_name'] ?? 'Guerrero';
      final String fetchedId = profileData['unique_social_id'] ?? 'AETHER';
      final List<int> schedule = profileData['workout_schedule'] != null
          ? List<int>.from(profileData['workout_schedule'])
          : [1, 2, 3, 4, 5];

      if (mounted) {
        setState(() {
          _fullName = fetchedName;
          _uniqueId = fetchedId;
          _userSchedule = schedule;
        });
      }

      // 2. Cargar el resto en paralelo
      final parallel = await Future.wait<dynamic>([
        Supabase.instance.client
            .from('routines')
            .select('id, name, days_per_week')
            .eq('creator_id', userId)
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle(),
        Supabase.instance.client
            .from('workout_logs')
            .select('log_id')
            .eq('user_id', userId)
            .gte('start_time', trainingDayStart.toIso8601String())
            .lte('start_time', trainingDayEnd.toIso8601String())
            .limit(1),
        Supabase.instance.client
            .from('workout_logs')
            .select('start_time')
            .eq('user_id', userId),
      ]);

      final activeRoutine  = parallel[0] as Map<String, dynamic>?;
      final doneTodayList  = parallel[1] as List<dynamic>;
      final allLogsRaw     = parallel[2] as List<dynamic>;

      final List<DateTime> allWorkoutDates = allLogsRaw.map((log) {
        return DateTime.parse(log['start_time']);
      }).toList();

      final int calculatedStreak = _calculateStreak(allWorkoutDates, schedule);

      // 3. Si hay rutina activa, cargar sus días
      Map<String, dynamic>? workoutDataToday;
      List<dynamic> todaysExercises = [];

      if (activeRoutine != null) {
        final daysData = await Supabase.instance.client
            .from('routine_days')
            .select('''
              day_id,
              day_name,
              day_order,
              routine_exercises_mapping(
                exercise_id,
                target_sets,
                target_reps_min,
                exercises(name)
              )
            ''')
            .eq('routine_id', activeRoutine['id'])
            .order('day_order');

        if (daysData.isNotEmpty) {
          final int scheduleIndex = schedule.indexOf(todayWeekday);
          if (scheduleIndex != -1) {
            final int mappedIndex = scheduleIndex % daysData.length;
            final Map<String, dynamic> dayEntry = Map<String, dynamic>.from(daysData[mappedIndex]);
            workoutDataToday = {
              ...dayEntry,
              'routines': activeRoutine,
            };
            todaysExercises = workoutDataToday['routine_exercises_mapping'] ?? [];
          }
        }
      }

      if (calculatedStreak != (profileData['current_streak_days'] ?? 0)) {
        Supabase.instance.client.from('profiles').update({
          'current_streak_days': calculatedStreak,
        }).eq('id', userId).then((_) => debugPrint('✅ Racha: $calculatedStreak días'));
      }

      if (mounted) {
        setState(() {
          _streakDays         = calculatedStreak;
          _isWorkoutDoneToday = doneTodayList.isNotEmpty;
          _todaysWorkout      = workoutDataToday;
          _todaysExercises    = todaysExercises;
          _isLoadingData      = false;
        });
        _checkGuardianAwakened(calculatedStreak);
      }
    } catch (e) {
      debugPrint('Error en _fetchUserData: $e');
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  int _calculateStreak(List<DateTime> workoutDates, List<int> scheduledDays) {
    if (workoutDates.isEmpty) return 0;
    final Set<String> trainedSet = workoutDates.map((d) {
      return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
    }).toSet();

    int streak = 0;
    DateTime checkDate = DateTime.now();
    checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day);
    final DateTime todayNormalized = checkDate;

    int safetyNet = 365;
    while (safetyNet > 0) {
      final String dateKey = '${checkDate.year}-${checkDate.month.toString().padLeft(2,'0')}-${checkDate.day.toString().padLeft(2,'0')}';
      final bool hasTrained = trainedSet.contains(dateKey);
      final bool isRestDay = !scheduledDays.contains(checkDate.weekday);

      if (hasTrained) {
        streak++;
      } else if (isRestDay) {
        // descanso: no rompe
      } else {
        if (checkDate == todayNormalized) {
          // hoy aún puede entrenar
        } else {
          break;
        }
      }
      checkDate = checkDate.subtract(const Duration(days: 1));
      safetyNet--;
    }
    return streak;
  }

  Future<void> _checkGuardianAwakened(int currentStreak) async {
    if (currentStreak >= 4) {
      if (!_isGuardianActive) setState(() => _isGuardianActive = true);
      final prefs = await SharedPreferences.getInstance();
      final hasAwakened = prefs.getBool('guardian_awakened') ?? false;
      if (!hasAwakened) {
        await prefs.setBool('guardian_awakened', true);
        await NotificationService.showWisdomTip('🔥 ¡EL GUARDIÁN HA DESPERTADO!', '¡Tu fuego es imparable!');
      }
    } else {
      if (_isGuardianActive) setState(() => _isGuardianActive = false);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('guardian_awakened', false);
    }
  }

  Future<void> _checkDailyWisdom() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T')[0];
    final lastTip = prefs.getString('last_wisdom_date');
    if (lastTip == today) return;

    final tips = [
      {'t': '🥑 Grasa Saludable', 'b': 'El aguacate apoya la producción hormonal. ¡Añádelo hoy!'},
      {'t': '🍌 Potasio Vital', 'b': 'Un plátano antes de entrenar evita calambres en tus series.'},
      {'t': '🥣 Energía Lenta', 'b': 'La avena te dará combustible constante para toda la rutina.'},
      {'t': '🥚 Proteína Pura', 'b': 'El huevo es el bloque de construcción de tus músculos.'},
      {'t': '💧 Hidratación', 'b': 'Beber agua en ayunas activa el metabolismo y los riñones.'},
      {'t': '🐟 Omega-3', 'b': 'El salmón reduce la inflamación y acelera tu recuperación.'},
    ];

    final tip = (tips..shuffle()).first;
    await NotificationService.showWisdomTip(tip['t']!, tip['b']!);
    await prefs.setString('last_wisdom_date', today);
  }

  Future<void> _fetchWeeklyProgress() async {
    final now = DateTime.now();
    final firstDayOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(firstDayOfWeek.year, firstDayOfWeek.month, firstDayOfWeek.day).toIso8601String();

    final data = await Supabase.instance.client
        .from('workout_logs')
        .select('start_time')
        .gte('start_time', startOfWeek);

    final days = (data as List).map((log) {
      return DateTime.parse(log['start_time']).weekday;
    }).toSet().toList();

    if (mounted) setState(() => _daysDoneThisWeek = days);
  }

  Future<void> _checkIfDoneToday() async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final data = await Supabase.instance.client
        .from('workout_logs')
        .select()
        .gte('start_time', '$today 00:00:00')
        .lte('start_time', '$today 23:59:59')
        .maybeSingle();

    if (mounted) setState(() => _isWorkoutDoneToday = data != null);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      _buildDashboardTab(),
      const RoutinesScreen(),
      const OracleScreen(),
      const BrosScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF090A0F), // Crypto dark background
      appBar: AppBar(
        backgroundColor: const Color(0xFF090A0F), // Header matches background
        elevation: 0,
        title: const Text('AETHER', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, letterSpacing: 2)),
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF13151E), // Crypto card background
        selectedItemColor: const Color(0xFF00E5FF),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.list_alt_rounded), label: 'Plan'),
          BottomNavigationBarItem(icon: Icon(Icons.remove_red_eye_outlined), label: 'Oráculo'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Bros'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET PRINCIPAL: EL DASHBOARD (INICIO)
  // ==========================================
  Widget _buildDashboardTab() {
    return RefreshIndicator(
      color: const Color(0xFF00E5FF),
      backgroundColor: const Color(0xFF13151E),
      onRefresh: () async {
        await Future.wait([
          _fetchUserData(),
          _fetchWeeklyProgress(),
          _checkIfDoneToday(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isLoadingData ? 'Cargando...' : _fullName,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _isLoadingData ? '...' : 'ID: $_uniqueId',
                        style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$_streakDays 🔥', style: const TextStyle(color: Color(0xFF00E676), fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('Días de Racha', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
              decoration: BoxDecoration(color: const Color(0xFF13151E), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFF1E1E2C))),
              child: _buildWeeklyBar(),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFF13151E), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Expanded(child: GestureDetector(onTap: () => setState(() => _dashboardMode = 0), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: _dashboardMode == 0 ? const Color(0xFF1E1E2C) : Colors.transparent, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: Text('Modo Hierro (Hoy)', style: TextStyle(color: _dashboardMode == 0 ? const Color(0xFF00E5FF) : Colors.grey, fontWeight: _dashboardMode == 0 ? FontWeight.bold : FontWeight.normal))))),
                  Expanded(child: GestureDetector(onTap: () => setState(() => _dashboardMode = 1), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: _dashboardMode == 1 ? const Color(0xFF1E1E2C) : Colors.transparent, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: Text('Modo Guardián', style: TextStyle(color: _dashboardMode == 1 ? const Color(0xFF00E5FF) : Colors.grey, fontWeight: _dashboardMode == 1 ? FontWeight.bold : FontWeight.normal))))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_dashboardMode == 0) _buildIronMode() else _buildGuardianMode(),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyBar() {
    final today = DateTime.now().weekday;
    final daysLabels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        int dayNum = index + 1;
        bool isScheduled = _userSchedule.contains(dayNum);
        bool hasTrained = _daysDoneThisWeek.contains(dayNum);

        Color circleColor = Colors.white10;
        BoxBorder? border;

        if (hasTrained) {
          circleColor = const Color(0xFF00E676);
        } else if (!isScheduled) {
          circleColor = Colors.white.withOpacity(0.05);
        } else if (dayNum == today) {
          circleColor = const Color(0xFF00E5FF).withOpacity(0.2);
          border = Border.all(color: const Color(0xFF00E5FF), width: 2);
        } else if (dayNum < today && isScheduled) {
          circleColor = Colors.redAccent.withOpacity(0.5);
        }

        return Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle, border: border),
              child: Center(
                child: Text(daysLabels[index], style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: hasTrained ? Colors.black : Colors.white)),
              ),
            ),
            if (!isScheduled) const Icon(Icons.king_bed, size: 10, color: Colors.white24),
          ],
        );
      }),
    );
  }

  Widget _buildActionButton() {
    final today = DateTime.now().weekday;
    final isRestDay = !_userSchedule.contains(today);

    if (_isWorkoutDoneToday) {
      return _buttonTemplate('RUTINA COMPLETADA ✅', Colors.grey[900]!, null);
    }
    if (isRestDay) {
      return _buttonTemplate('HOY TOCA DESCANSO 😴', const Color(0xFF1A1A1A), () => _showRestDayTip());
    }
    return _buttonTemplate(
      '⚡ INICIAR SESIÓN',
      const Color(0xFFFF3D00),
      () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WorkoutSessionScreen(
              workoutData: _todaysWorkout!,
              exercises: _todaysExercises,
            ),
          ),
        ).then((_) {
          _fetchUserData();
          _fetchWeeklyProgress();
          _checkIfDoneToday();
        });
      },
    );
  }

  Widget _buttonTemplate(String text, Color bgColor, VoidCallback? onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  void _showRestDayTip() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tómate el día para estirar y recuperarte. ¡El músculo crece hoy!')));
  }

  Widget _buildIronMode() {
    if (_todaysWorkout == null) {
      final today = DateTime.now().weekday;
      final isRestDay = !_userSchedule.contains(today);
      return Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: const Color(0xFF13151E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF1E1E2C)),
        ),
        child: Column(
          children: [
            Text(isRestDay ? '🧘' : '⚠️', style: const TextStyle(fontSize: 40)),
            const SizedBox(height: 10),
            Text(isRestDay ? 'HOY TOCA DESCANSO' : 'FALTA RUTINA', style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            Text(
              isRestDay ? 'El músculo crece fuera del gym.' : 'Tienes programado entrenar, pero no hay rutina para hoy.',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF13151E),
        borderRadius: BorderRadius.circular(24),
        border: const Border(left: BorderSide(color: Color(0xFFFF3D00), width: 5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_todaysWorkout!['day_name'].toUpperCase(),
              style: const TextStyle(color: Color(0xFFFF3D00), fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 10),
          Text('Rutina Activa: ${_todaysWorkout!['routines']['name']}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(color: Colors.white10, height: 25),
          ..._todaysExercises.take(3).map((ex) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('• ${ex['exercises']['name']} (${ex['target_sets']}x${ex['target_reps_min']})',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          )),
          const SizedBox(height: 20),
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildGuardianMode() {
    if (!_isGuardianActive) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF13151E),
          borderRadius: BorderRadius.circular(24),
          border: const Border(left: BorderSide(color: Color(0xFFFFD600), width: 5)),
        ),
        child: const Column(children: [
          Text('🛡️🐾', style: TextStyle(fontSize: 40)),
          Text('El Guardián Aether', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFFFD600))),
          SizedBox(height: 5),
          Text('El Guardián duerme. Mantén el fuego por 4 días para que despierte y proteja tu racha.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
        ]),
      );
    }
    return _buildAwakenedGuardianWidget();
  }

  Widget _buildAwakenedGuardianWidget() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: const Color(0xFF090A0F),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.15), blurRadius: 25, spreadRadius: 2),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildNeonIcon(Icons.shield_outlined, 28),
              const SizedBox(width: 12),
              const Text('🐺', style: TextStyle(fontSize: 40, shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 20)])),
              const SizedBox(width: 12),
              _buildNeonIcon(Icons.pets, 22),
            ],
          ),
          const SizedBox(height: 16),
          const Text('EL GUARDIÁN AETHER', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2, shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 10)])),
          const SizedBox(height: 8),
          Text('RACHA DE $_streakDays DÍAS PROTEGIDA', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(
            _streakDays >= 30 ? 'PODER GUARDIÁN: ÉLITE' : _streakDays >= 15 ? 'PODER GUARDIÁN: MÁXIMO' : 'PODER GUARDIÁN: ACTIVO',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, letterSpacing: 1.5),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF00E5FF)),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: _buildNeonIcon(Icons.verified_user_outlined, 16),
            label: const Text('ESCUDO ACTIVO', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 8)])),
          ),
        ],
      ),
    );
  }

  Widget _buildNeonIcon(IconData icon, double size) {
    return Icon(icon, color: const Color(0xFF00E5FF), size: size, shadows: const [Shadow(color: Color(0xFF00E5FF), blurRadius: 15)]);
  }
}
