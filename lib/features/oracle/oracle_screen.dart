import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aether_gym/features/oracle/nutrition_wisdom_screen.dart';

class OracleScreen extends StatefulWidget {
  const OracleScreen({super.key});

  @override
  State<OracleScreen> createState() => _OracleScreenState();
}

class _OracleScreenState extends State<OracleScreen> {
  bool _isLoading = true;
  List<BarChartGroupData> _chartGroups = [];
  List<PieChartSectionData> _muscleSections = [];
  double _totalVolumeWeek = 0;
  double _peakPowerWeight = 0;
  String _peakPowerExercise = '';
  String _dominantMuscle = '';
  int _dominantMuscleSets = 0;

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    final supabase = Supabase.instance.client;
    final userId = supabase.auth.currentUser!.id;

    try {
      // Traemos las series completadas incluyendo el músculo del ejercicio
      // Filtramos por user_id a través de workout_logs
      final data = await supabase.from('workout_sets').select('''
        weight_kg,
        reps,
        exercises(name, muscle_group),
        workout_logs!inner(user_id, start_time)
      ''').eq('is_completed', true).eq('workout_logs.user_id', userId);

      // --- PROCESAMIENTO ---
      Map<int, double> volumeByDay = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};
      Map<String, int> muscleCounts = {};
      double totalWeek = 0;
      double maxWeight = 0;
      String maxExercise = 'N/A';

      for (var row in data as List) {
        // Cálculo de Volumen (Gráfica de Barras)
        DateTime date;
        if (row['workout_logs'] != null && row['workout_logs']['start_time'] != null) {
          date = DateTime.parse(row['workout_logs']['start_time']).toLocal();
        } else {
          date = DateTime.now();
        }
        
        double volume = (row['weight_kg'] as num).toDouble() * (row['reps'] as int);
        volumeByDay[date.weekday] = (volumeByDay[date.weekday] ?? 0) + volume;
        totalWeek += volume;

        // Pico de Poder
        double weight = (row['weight_kg'] as num).toDouble();
        if (weight > maxWeight) {
          maxWeight = weight;
          maxExercise = row['exercises']?['name'] ?? 'Ejercicio';
        }

        // Conteo por Músculo (Gráfica Circular)
        String muscle = row['exercises']?['muscle_group'] ?? 'Otros';
        muscleCounts[muscle] = (muscleCounts[muscle] ?? 0) + 1;
      }

      // Buscar músculo dominante
      String domMuscle = 'Ninguno';
      int domSets = 0;
      muscleCounts.forEach((muscle, count) {
        if (count > domSets) {
          domSets = count;
          domMuscle = muscle;
        }
      });

      // --- PREPARAR SECCIONES CIRCULARES / BARRAS ---
      final colors = [
        const Color(0xFF8A2BE2), // Purple
        const Color(0xFF00E676), // Green
        const Color(0xFFFF3D00), // Red/Orange
        const Color(0xFF00E5FF), // Cyan
        const Color(0xFFFFD600), // Yellow
        const Color(0xFFFF4081), // Pink
      ];
      int colorIndex = 0;
      int totalSets = data.length;

      List<PieChartSectionData> sections = [];
      muscleCounts.forEach((muscle, count) {
        final pct = totalSets > 0 ? ((count / totalSets) * 100).toInt() : 0;
        sections.add(PieChartSectionData(
          value: count.toDouble(),
          title: '$muscle\n$pct%',
          color: colors[colorIndex % colors.length],
          radius: 55,
          titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
        ));
        colorIndex++;
      });

      // --- PREPARAR GRUPOS DE BARRAS ---
      double maxVol = volumeByDay.values.fold(0, (prev, v) => v > prev ? v : prev);
      if (maxVol == 0) maxVol = 1000;

      List<BarChartGroupData> groups = volumeByDay.entries.map((e) =>
        BarChartGroupData(
          x: e.key,
          barRods: [
            BarChartRodData(
              toY: e.value,
              gradient: const LinearGradient(
                colors: [Color(0xFF8A2BE2), Color(0xFF00E5FF)], // Purple to Cyan like crypto
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
              width: 18,
              borderRadius: BorderRadius.circular(5),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxVol,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ).toList();

      if (mounted) {
        setState(() {
          _chartGroups = groups;
          _muscleSections = sections;
          _totalVolumeWeek = totalWeek;
          _peakPowerWeight = maxWeight;
          _peakPowerExercise = maxExercise;
          _dominantMuscle = domMuscle;
          _dominantMuscleSets = domSets;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error en El Oráculo: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF8A2BE2)))
        : Container(
            color: const Color(0xFF090A0F), // Fondo súper oscuro tipo Crypto App
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- HEADER (CURRENT BALANCE) ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 20,
                            backgroundImage: AssetImage('assets/images/logo.jpg'), // El logo del usuario
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Oráculo Aether', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFF00E676).withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                    child: const Text('Verified', style: TextStyle(color: Color(0xFF00E676), fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFFFFD600).withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                    child: const Text('PRO', style: TextStyle(color: Color(0xFFFFD600), fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFF1E1E2C), shape: BoxShape.circle),
                        child: const Icon(Icons.notifications_none, color: Colors.white, size: 20),
                      )
                    ],
                  ),
                  const SizedBox(height: 35),
                  
                  const Text('Tonelaje Actual', style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Icon(Icons.fitness_center, color: Colors.white, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        (_totalVolumeWeek / 1000).toStringAsFixed(2),
                        style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -1),
                      ),
                      const SizedBox(width: 8),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('TONS', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0xFF00E676), borderRadius: BorderRadius.circular(20)),
                        child: const Row(
                          children: [
                            Icon(Icons.arrow_drop_up, color: Colors.black, size: 16),
                            Text('2.89%', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text('Últimos 7 días', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  
                  const SizedBox(height: 40),

                  // --- INVESTMENT PERIOD -> MUSCLE DISTRIBUTION ---
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13151E),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _buildMuscleDistributionBar(),
                  ),

                  const SizedBox(height: 30),

                  // --- TOP ASSETS -> HITOS DE PODER ---
                  const Text('Top Hitos', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: _buildCryptoCard(
                          icon: Icons.bolt,
                          iconColor: const Color(0xFF8A2BE2), // Purple
                          title: 'Poder Máximo',
                          assetName: _peakPowerExercise.isEmpty ? 'N/A' : _peakPowerExercise,
                          value: '${_peakPowerWeight.toInt()} KG',
                          trend: '+3.89%',
                          trendColor: const Color(0xFF00E676), // Green
                          chartPoints: [2, 4, 3, 7, 5, 8],
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildCryptoCard(
                          icon: Icons.track_changes,
                          iconColor: const Color(0xFF00E676), // Green
                          title: 'Músculo Dominante',
                          assetName: _dominantMuscle.isEmpty ? 'N/A' : _dominantMuscle,
                          value: '$_dominantMuscleSets Sets',
                          trend: '+17.3%',
                          trendColor: const Color(0xFF00E676),
                          chartPoints: [1, 2, 4, 3, 6, 7],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // --- LATEST PRICE -> VOLUME CHART ---
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13151E),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Volumen de Trabajo', style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${_totalVolumeWeek.toInt()} KG', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                            const Text('~32.45%', style: TextStyle(color: Color(0xFF8A2BE2), fontSize: 13, fontWeight: FontWeight.bold)), // Purple crypto style
                          ],
                        ),
                        const SizedBox(height: 25),
                        SizedBox(
                          height: 180,
                          child: _chartGroups.isEmpty
                              ? const Center(child: Text('Completa sesiones para ver datos', style: TextStyle(color: Colors.grey)))
                              : BarChart(
                                  BarChartData(
                                    barGroups: _chartGroups,
                                    borderData: FlBorderData(show: false),
                                    gridData: const FlGridData(show: false),
                                    titlesData: FlTitlesData(
                                      bottomTitles: AxisTitles(sideTitles: _getBottomTitles()),
                                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    ),
                                    barTouchData: BarTouchData(
                                      touchTooltipData: BarTouchTooltipData(
                                        getTooltipItem: (group, gIdx, rod, rIdx) => BarTooltipItem(
                                          '${rod.toY.toInt()} kg',
                                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  // --- BOTONES INFERIORES TIPO CRYPTO (BUY/SELL -> NUTRITION/ROUTINES) ---
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E1E2C),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('Biblioteca', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NutritionWisdomScreen())),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8A2BE2),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('Nutrición', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
  }

  Widget _buildMuscleDistributionBar() {
    if (_muscleSections.isEmpty) {
      return const Center(child: Text('Sin datos musculares aún', style: TextStyle(color: Colors.grey)));
    }
    
    double total = _muscleSections.fold(0, (sum, item) => sum + item.value);
    if (total == 0) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Frecuencia Muscular', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            Container(
               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
               decoration: BoxDecoration(color: const Color(0xFF1E1E2C), borderRadius: BorderRadius.circular(12)),
               child: const Row(
                 children: [
                   Text('Semana', style: TextStyle(color: Colors.white70, fontSize: 12)),
                   Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 16),
                 ],
               ),
            )
          ],
        ),
        const SizedBox(height: 20),
        // Barra horizontal tipo Investment Period
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: _muscleSections.map((sec) {
              double widthPct = sec.value / total;
              return Expanded(
                flex: (widthPct * 1000).toInt(),
                child: Container(
                  height: 12, 
                  decoration: BoxDecoration(
                    color: sec.color,
                    border: Border(right: BorderSide(color: const Color(0xFF13151E), width: 2)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        // Leyendas de la barra (top 3)
        Wrap(
          spacing: 15,
          runSpacing: 10,
          children: _muscleSections.take(3).map((sec) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: sec.color)),
                const SizedBox(width: 8),
                Text(sec.title.split('\n')[0], style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            );
          }).toList(),
        )
      ],
    );
  }

  Widget _buildCryptoCard({required IconData icon, required Color iconColor, required String title, required String assetName, required String value, required String trend, required Color trendColor, required List<double> chartPoints}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF13151E),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: iconColor.withOpacity(0.2), shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                    Text(assetName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 20),
          const Text('Max Hit', style: TextStyle(color: Colors.grey, fontSize: 10)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.arrow_drop_up, color: trendColor, size: 16),
              Text(trend, style: TextStyle(color: trendColor, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  SideTitles _getBottomTitles() {
    return SideTitles(
      showTitles: true,
      getTitlesWidget: (value, meta) {
        const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
        final idx = value.toInt() - 1;
        if (idx < 0 || idx >= days.length) return const SizedBox();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(days[idx], style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
        );
      },
    );
  }
}
