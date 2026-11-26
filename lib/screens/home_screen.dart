import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:calm_space/screens/profile/patient_detail_screen.dart';
import 'mood/mood_history_screen.dart';
import 'profile/view_profile_screen.dart';
import 'psychologists/psychologist_catalog_screen.dart';
import 'appointments/agenda_screen.dart';
import 'availability/manage_availability_screen.dart';
import 'patient/patient_home_tab.dart';
import 'patient/patient_navigation.dart';
import 'mood/mood_faces.dart';

class HomeScreen extends StatefulWidget {
  final bool firestoreReady;
  const HomeScreen({super.key, this.firestoreReady = true});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  static const Color _primary  = Color(0xFF2B5BFF);
  static const Color _bg       = Color(0xFFF4F6FB);

  int    _navIndex      = 0;
  /// Estado elegido que todavía no se ha registrado.
  int?   _selectedMood;
  String _nombre        = '';
  String _email         = '';
  String _role          = 'Paciente';
  bool   _loading       = true;
  bool   _savingMood    = false;
  int    _todayCount    = 0;
  double? _todayAverage;

  // Animación del check de confirmación
  late AnimationController _checkAnimCtrl;
  late Animation<double> _checkAnim;
  bool _showCheck = false;



  @override
  void initState() {
    super.initState();
    _checkAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _checkAnim = CurvedAnimation(parent: _checkAnimCtrl, curve: Curves.elasticOut);
    _loadUser();
    _loadTodayMood();
  }

  @override
  void dispose() {
    _checkAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { setState(() => _loading = false); return; }
    setState(() { _nombre = user.displayName ?? ''; _email = user.email ?? ''; });
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).get();
      if (mounted) {
        final d = doc.exists ? doc.data()! : <String, dynamic>{};
        setState(() {
          _role   = d['role']     ?? 'Paciente';
          // Firestore puede usar 'fullName' (HU-04) o 'name' (registro antiguo)
          _nombre = d['fullName'] ?? d['name'] ?? user.displayName ?? _email;
          _email  = d['email']   ?? _email;
          _loading = false;
        });
      }
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _loadTodayMood() async {
    try {
      final entries = await MoodData.getTodayEntries();
      if (mounted && entries.isNotEmpty) {
        final values = entries.map((e) => e['value'] as int).toList();
        final avg = values.fold(0, (a, b) => a + b) / values.length;
        setState(() {
          _todayCount = entries.length;
          _todayAverage = avg;
        });
      }
    } catch (e) {
      debugPrint('No se pudo leer el ánimo de hoy: $e');
    }
  }

  /// Guarda el estado elegido al pulsar "Registrar mi ánimo".
  Future<void> _registerMood() async {
    final index = _selectedMood;
    if (_savingMood || index == null) return;
    setState(() {
      _savingMood = true;
      _showCheck = false;
    });

    try {
      await MoodData.save(index);
    } catch (e) {
      debugPrint('No se pudo guardar el ánimo: $e');
      if (!mounted) return;
      // La elección se conserva para poder reintentar.
      setState(() => _savingMood = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No se pudo guardar tu ánimo.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    // Ya está guardado: recargar los datos del día.
    var count = _todayCount + 1;
    var avg = ((_todayAverage ?? 0) * _todayCount + index) / count;
    try {
      final entries = await MoodData.getTodayEntries();
      if (entries.isNotEmpty) {
        final values = entries.map((e) => e['value'] as int).toList();
        count = values.length;
        avg = values.fold(0, (a, b) => a + b) / count;
      }
    } catch (e) {
      debugPrint('No se pudo leer el ánimo de hoy: $e');
    }

    if (mounted) {
      setState(() {
        _savingMood = false;
        _showCheck = true;
        _todayCount = count;
        _todayAverage = avg;
        _selectedMood = null;
      });

      _checkAnimCtrl.forward(from: 0);

      // Ocultar el check después de 2 segundos
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showCheck = false);
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          MoodFaceIcon(index, size: 24),
          const SizedBox(width: 10),
          Text(
            '${MoodData.moods[index].label} registrado',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_todayCount > 1) ...[
            const SizedBox(width: 8),
            Text(
              '· Registro #$_todayCount hoy',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ]),
        backgroundColor: MoodData.moods[index].color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(backgroundColor: _bg,
          body: Center(child: CircularProgressIndicator(color: _primary)));
    }

    final isPsi = _role == 'Psicólogo';
    final uid   = FirebaseAuth.instance.currentUser?.uid ?? '';

    // ── Tabs para cada rol ──────────────────────────────────────────────────
    final List<Widget> psiTabs = [
      _PsychologistHomeTab(nombre: _nombre, uid: uid, firestoreReady: widget.firestoreReady),
      ManageAvailabilityScreen(
        firestoreReady: widget.firestoreReady,
        psychologistId: uid,
        onBack: () => setState(() => _navIndex = 0),
      ),
      const AgendaScreen(),
      ViewProfileScreen(uid: uid, isOwnProfile: true),
    ];
    final List<Widget> pacienteTabs = [
      PatientHomeTab(
        name: _nombre,
        todayCount: _todayCount,
        todayAverage: _todayAverage,
        selectedMood: _selectedMood,
        savingMood: _savingMood,
        showCheck: _showCheck,
        checkAnimation: _checkAnim,
        onMoodSelected: (i) => setState(() => _selectedMood = i),
        onRegisterMood: _registerMood,
        onViewAllPsychologists: () => setState(() => _navIndex = 1),
      ),
      const PsychologistCatalogScreen(),
      const AgendaScreen(),
      const PatientMessagesTab(),
      ViewProfileScreen(uid: uid, isOwnProfile: true),
    ];

    final tabs = isPsi ? psiTabs : pacienteTabs;

    return PopScope(
      canPop: _navIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _navIndex != 0) {
          setState(() => _navIndex = 0);
        }
      },
      child: Scaffold(
        backgroundColor: _bg,
        bottomNavigationBar: isPsi
            ? _BottomNav(
                current: _navIndex,
                onTap: (i) => setState(() => _navIndex = i),
              )
            : PatientNavBar(
                current: _navIndex,
                onTap: (i) => setState(() => _navIndex = i),
              ),
        body: IndexedStack(index: _navIndex, children: tabs),
      ),
    );
  }
}

// ── BOTTOM NAV ────────────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  static const Color _p = Color(0xFF2B5BFF);
  static const _psiItems = [
    (Icons.home_rounded,'Home'), (Icons.schedule_rounded,'Horarios'),
    (Icons.calendar_today_rounded,'Citas'), (Icons.person_outline_rounded,'Perfil'),
  ];

  const _BottomNav({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = _psiItems;
    return Container(
    decoration: BoxDecoration(
      color: _p,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [BoxShadow(color: _p.withOpacity(0.4), blurRadius: 20, offset: const Offset(0,-4))]),
    child: SafeArea(top: false,
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (i) {
            final a = current == i;
            return GestureDetector(onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: a ? Colors.white.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[i].$1, color: a ? Colors.white : Colors.white54, size: 24),
                  const SizedBox(height: 4),
                  Text(items[i].$2, style: TextStyle(fontSize: 11,
                    color: a ? Colors.white : Colors.white54,
                    fontWeight: a ? FontWeight.w700 : FontWeight.normal)),
                  if (a) ...[const SizedBox(height:4), Container(width:4,height:4,
                    decoration: const BoxDecoration(color:Colors.white,shape:BoxShape.circle))],
                ]),
              ),
            );
          }),
        ),
      ),
    ),
  );
  }
}

class _ComingSoon extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  static const Color _primary = Color(0xFF2B5BFF);
  static const Color _textSub = Color(0xFF8A94A6);
  const _ComingSoon(this.icon, this.title, this.subtitle);

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 64, color: _primary.withOpacity(0.3)),
      const SizedBox(height: 16),
      Text(title, style: const TextStyle(fontSize: 20,
          fontWeight: FontWeight.bold, color: _textSub)),
      const SizedBox(height: 8),
      Text(subtitle, style: const TextStyle(fontSize: 13, color: _textSub)),
    ]));
}


// ── DASHBOARD DEL PSICÓLOGO ───────────────────────────────────────────────────
class _PsychologistHomeTab extends StatelessWidget {
  final String nombre;
  final String uid;
  final bool firestoreReady;

  static const Color _primary  = Color(0xFF2B5BFF);
  static const Color _bg       = Color(0xFFF4F6FB);
  static const Color _textMain = Color(0xFF0D1B3E);
  static const Color _textSub  = Color(0xFF8A94A6);

  const _PsychologistHomeTab({
    required this.nombre,
    required this.uid,
    required this.firestoreReady,
  });

  @override
  Widget build(BuildContext context) {
    final first = nombre.split(' ').first.isNotEmpty ? nombre.split(' ').first : 'Doctor';
    final inicial = first[0].toUpperCase();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── HEADER ──────────────────────────────────────────────────────────
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('¡Hola, $first!',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900,
                    color: _textMain, letterSpacing: -0.5)),
              const SizedBox(height: 2),
              const Text('Panel del psicólogo',
                style: TextStyle(fontSize: 13, color: _textSub)),
            ]),
            // Avatar
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
              builder: (context, snapshot) {
                String? photoUrl;
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  photoUrl = data['photoUrl'];
                }
                return CircleAvatar(
                  radius: 26,
                  backgroundColor: _primary,
                  backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                      ? (photoUrl.startsWith('http')
                          ? NetworkImage(photoUrl)
                          : MemoryImage(base64Decode(photoUrl.split(',').last)) as ImageProvider)
                      : null,
                  child: (photoUrl == null || photoUrl.isEmpty)
                      ? Text(inicial, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))
                      : null,
                );
              },
            ),
          ]),

          const SizedBox(height: 28),

          // ── TARJETAS RESUMEN ─────────────────────────────────────────────────
          StreamBuilder<QuerySnapshot>(
            stream: firestoreReady
                ? FirebaseFirestore.instance
                    .collection('appointments')
                    .where('psychologistId', isEqualTo: uid)
                    .where('status', isEqualTo: 'scheduled')
                    .snapshots()
                : const Stream.empty(),
            builder: (context, snap) {
              final total = snap.data?.docs.length ?? 0;
              final now = DateTime.now();
              final todayStr = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
              final todayCount = snap.data?.docs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                return data['date'] == todayStr;
              }).length ?? 0;

              return Row(children: [
                Expanded(child: _StatCard(
                  icon: Icons.calendar_month_rounded,
                  label: 'Citas hoy',
                  value: '$todayCount',
                  color: const Color(0xFF2B5BFF),
                  light: const Color(0xFFEEF2FF),
                )),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(
                  icon: Icons.people_rounded,
                  label: 'Total pendientes',
                  value: '$total',
                  color: const Color(0xFF7C3AED),
                  light: const Color(0xFFF5F3FF),
                )),
              ]);
            },
          ),

          const SizedBox(height: 24),

          // ── PRÓXIMAS CITAS DEL PSICÓLOGO ────────────────────────────────────
          const Text('Próximas Citas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 14),

          StreamBuilder<QuerySnapshot>(
            stream: firestoreReady
                ? FirebaseFirestore.instance
                    .collection('appointments')
                    .where('psychologistId', isEqualTo: uid)
                    .where('status', isEqualTo: 'scheduled')
                    .snapshots()
                : const Stream.empty(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: _primary));
              }
              var docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Column(children: [
                    Icon(Icons.event_busy_rounded, color: Color(0xFFCBD5E1), size: 40),
                    SizedBox(height: 10),
                    Text('No tienes citas programadas',
                      style: TextStyle(color: Color(0xFF8A94A6), fontSize: 13, fontWeight: FontWeight.w500)),
                  ]),
                );
              }

              // Ordenar por fecha
              final sorted = List.from(docs)..sort((a, b) {
                final ad = (a.data() as Map<String, dynamic>);
                final bd = (b.data() as Map<String, dynamic>);
                final aStr = '${ad['date']} ${ad['startTime']}:00';
                final bStr = '${bd['date']} ${bd['startTime']}:00';
                final aDt = DateTime.tryParse(aStr) ?? DateTime.now();
                final bDt = DateTime.tryParse(bStr) ?? DateTime.now();
                return aDt.compareTo(bDt);
              });

              return Column(
                children: sorted.take(5).map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  final patientId = d['patientId'] as String? ?? '';
                  final patientName = d['patientName'] as String? ?? 'Paciente';
                  
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(patientId).get(),
                    builder: (context, userSnap) {
                      String resolvedName = patientName;
                      if (userSnap.hasData && userSnap.data!.exists) {
                        final userData = userSnap.data!.data() as Map<String, dynamic>?;
                        if (userData != null) {
                          final realName = userData['name'] as String? ?? '';
                          if (realName.isNotEmpty && (patientName == 'Paciente' || patientName.isEmpty)) {
                            resolvedName = realName;
                          }
                        }
                      }

                      return GestureDetector(
                        onTap: () {
                          if (patientId.isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PatientDetailScreen(
                                  patientId: patientId,
                                  patientName: resolvedName,
                                ),
                              ),
                            );
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
                          ),
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.calendar_month_rounded, color: _primary, size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(resolvedName,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textMain)),
                                const SizedBox(height: 4),
                                Text('${d['date'] ?? ''} · ${d['startTime'] ?? ''} - ${d['endTime'] ?? ''}',
                                  style: const TextStyle(fontSize: 12, color: _textSub)),
                              ],
                            )),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Confirmada',
                            style: TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.w600)),
                        ),
                      ]),
                    ),
                  );
                 },
                );
              }).toList(),
            );
          },
          ),

          const SizedBox(height: 24),

          // ── ACCESOS RÁPIDOS ──────────────────────────────────────────────────
          const Text('Accesos Rápidos',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _QuickAction(
              icon: Icons.schedule_rounded,
              label: 'Gestionar\nHorarios',
              color: const Color(0xFF2B5BFF),
              onTap: () {
                // Navigate to tab 1 (Horarios)
                final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                homeState?.setState(() => homeState._navIndex = 1);
              },
            )),
            const SizedBox(width: 12),
            Expanded(child: _QuickAction(
              icon: Icons.calendar_today_rounded,
              label: 'Ver todas\nlas citas',
              color: const Color(0xFF7C3AED),
              onTap: () {
                final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                homeState?.setState(() => homeState._navIndex = 2);
              },
            )),
            const SizedBox(width: 12),
            Expanded(child: _QuickAction(
              icon: Icons.person_outline_rounded,
              label: 'Mi\nPerfil',
              color: const Color(0xFF0891B2),
              onTap: () {
                final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                homeState?.setState(() => homeState._navIndex = 3);
              },
            )),
          ]),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color, light;
  const _StatCard({required this.icon, required this.label, required this.value, required this.color, required this.light});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: light, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8A94A6), fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0D1B3E)), maxLines: 2),
        ]),
      ),
    );
  }
}