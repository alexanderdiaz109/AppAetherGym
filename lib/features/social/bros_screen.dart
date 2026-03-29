import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BrosScreen extends StatefulWidget {
  const BrosScreen({super.key});

  @override
  State<BrosScreen> createState() => _BrosScreenState();
}

class _BrosScreenState extends State<BrosScreen> {
  bool _isLoading = true;
  bool _isSearching = false;
  List<Map<String, dynamic>> _myBros = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchMyBros();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchMyBros() async {
    setState(() => _isLoading = true);
    try {
      final myId = Supabase.instance.client.auth.currentUser!.id;

      // 1. Obtener la lista de bro_ids que he agregado
      final brosResponse = await Supabase.instance.client
          .from('gym_bros')
          .select('bro_id')
          .eq('user_id', myId);

      if (brosResponse.isEmpty) {
        if (mounted) setState(() {
          _myBros = [];
          _isLoading = false;
        });
        return;
      }

      final List<dynamic> broIds = brosResponse.map((b) => b['bro_id']).toList();

      // 2. Obtener los perfiles de esos bros
      final profilesData = await Supabase.instance.client
          .from('profiles')
          .select('id, full_name, unique_social_id, current_streak_days')
          .filter('id', 'in', broIds)
          .order('current_streak_days', ascending: false);

      if (mounted) {
        setState(() {
          _myBros = List<Map<String, dynamic>>.from(profilesData);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading bros: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _searchAndAddBro() async {
    final queryId = _searchController.text.trim();
    if (queryId.isEmpty) return;

    setState(() => _isSearching = true);
    FocusScope.of(context).unfocus(); // Cerrar teclado

    try {
      final myId = Supabase.instance.client.auth.currentUser!.id;

      // Buscar perfil por unique_social_id
      final profileResponse = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('unique_social_id', queryId)
          .maybeSingle();

      if (profileResponse == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guerrero no encontrado. Verifica el ID.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red));
        setState(() => _isSearching = false);
        return;
      }

      final friendId = profileResponse['id'];

      if (friendId == myId) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No puedes agregarte a ti mismo.', style: TextStyle(color: Colors.black)), backgroundColor: Colors.orange));
        setState(() => _isSearching = false);
        return;
      }

      // Verificar si ya es amigo
      final isAlreadyBro = _myBros.any((bro) => bro['id'] == friendId);
      if (isAlreadyBro) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Este guerrero ya está en tu Hermandad.', style: TextStyle(color: Colors.black)), backgroundColor: Colors.orange));
        setState(() => _isSearching = false);
        return;
      }

      // Mostrar diálogo para confirmar anexión
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF13151E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: const Color(0xFF00E5FF).withOpacity(0.3))),
            title: const Text('NUEVO HERMANO', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: const Color(0xFF1E1E2C), shape: BoxShape.circle),
                  child: const Icon(Icons.person, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 20),
                Text(profileResponse['full_name'] ?? 'Desconocido', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text('@${profileResponse['unique_social_id']}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 15),
                Text('Racha actual: ${profileResponse['current_streak_days'] ?? 0} días', style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.white))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black),
                onPressed: () async {
                  Navigator.pop(context);
                  await _addBroToDb(friendId);
                },
                child: const Text('AÑADIR', style: TextStyle(fontWeight: FontWeight.bold)),
              )
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _addBroToDb(String friendId) async {
    try {
      final myId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client.from('gym_bros').insert({
        'user_id': myId,
        'bro_id': friendId,
      });
      _searchController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Hermano añadido a tu lista!', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)), backgroundColor: Color(0xFF00E676)));
        _fetchMyBros(); // Recargar lista
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al añadir: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red));
    }
  }

  void _confirmRemoveBro(String broId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF13151E),
        title: const Text('REMOVER HERMANO', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text('¿Deseas eliminar a $name de tu hermandad privada?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.white))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context);
              await _removeBroFromDb(broId);
            },
            child: const Text('REMOVER', style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      )
    );
  }

  Future<void> _removeBroFromDb(String broId) async {
    try {
      final myId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client
          .from('gym_bros')
          .delete()
          .eq('user_id', myId)
          .eq('bro_id', broId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Eliminado de tu lista.'), backgroundColor: Colors.redAccent));
        _fetchMyBros(); // Recargar lista
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al remover: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF090A0F),
      child: SafeArea(
        child: Column(
          children: [
            // --- HEADER Y BUSCADOR ---
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('LA HERMANDAD', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                      Icon(Icons.shield, color: Color(0xFF00E5FF), size: 30),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Tu círculo cerrado. Añade guerreros por su ID de Aether para comparar disciplina.', style: TextStyle(color: Colors.grey[500], fontSize: 13, height: 1.4)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF13151E),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Ej: titan_123',
                              hintStyle: TextStyle(color: Colors.white24),
                              prefixIcon: Icon(Icons.search, color: Color(0xFF00E5FF)),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 15),
                            ),
                            onSubmitted: (_) => _searchAndAddBro(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: _isSearching ? null : _searchAndAddBro,
                        child: Container(
                          height: 52,
                          width: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.3), blurRadius: 10)],
                          ),
                          child: _isSearching 
                            ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)))
                            : const Icon(Icons.person_add, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const Divider(color: Colors.white10, height: 30, thickness: 1),

            // --- LISTA PRIVADA ---
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
                  : _myBros.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.group_off, size: 60, color: Colors.white10),
                              const SizedBox(height: 15),
                              const Text('Tu salón está vacío.', style: TextStyle(color: Colors.white38, fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          itemCount: _myBros.length,
                          itemBuilder: (context, index) {
                            final bro = _myBros[index];
                            // Ranking interno: ya vienen ordenados por current_streak_days desde SQL
                            final isTop = index == 0; 
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF13151E),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: isTop ? const Color(0xFFFFD600).withOpacity(0.3) : Colors.transparent),
                              ),
                              child: Row(
                                children: [
                                  Text('#${index + 1}', style: TextStyle(color: isTop ? const Color(0xFFFFD600) : Colors.white24, fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 15),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isTop ? const Color(0xFFFFD600).withOpacity(0.1) : const Color(0xFF1E1E2C),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isTop ? const Color(0xFFFFD600).withOpacity(0.3) : Colors.transparent),
                                    ),
                                    child: Icon(Icons.person, color: isTop ? const Color(0xFFFFD600) : Colors.white, size: 24),
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(bro['full_name'] ?? 'Guerrero', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text('@${bro['unique_social_id'] ?? '---'}', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        children: [
                                          Text('${bro['current_streak_days'] ?? 0}', style: const TextStyle(color: Color(0xFF00E676), fontSize: 22, fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.local_fire_department, color: Color(0xFF00E676), size: 20),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 15),
                                  // Botón Delete circular separado
                                  GestureDetector(
                                    onTap: () => _confirmRemoveBro(bro['id'], bro['full_name']),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, color: Colors.redAccent, size: 16),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
