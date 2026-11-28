import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_role.dart';
import '../theme/calm_theme.dart';
import '../theme/calm_motion.dart';
import 'chat/messages_screen.dart';
import 'mood/mood_history_screen.dart';
import 'profile/view_profile_screen.dart';
import 'psychologists/psychologist_catalog_screen.dart';
import 'appointments/agenda_screen.dart';
import 'availability/manage_availability_screen.dart';
import 'patient/patient_agenda_screen.dart';
import 'patient/patient_home_tab.dart';
import 'psychologist/psych_home_tab.dart';
import 'psychologist/psych_profile.dart';
import '../widgets/calm_nav_bar.dart';
import 'mood/mood_faces.dart';
import '../services/chat_service.dart';
import '../widgets/calm_toast.dart';
import '../widgets/calm_ui.dart';

/// Inicio de paciente o de psicólogo. El rol llega ya comprobado desde
/// `main.dart`; aquí no se vuelve a deducir.
class HomeScreen extends StatefulWidget {
  final UserRole role;
  final bool firestoreReady;
  const HomeScreen({
    super.key,
    required this.role,
    this.firestoreReady = true,
  }) : assert(role != UserRole.admin, 'El admin tiene su propio panel.');
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {

  int    _navIndex      = 0;
  /// Cambia al volver al inicio o a mensajes, para recargar el ánimo.
  int    _psychVisits   = 0;
  /// Conversaciones sin leer; se escucha cuando ya se conoce el rol.
  Stream<int>? _unread;
  /// Estado elegido que todavía no se ha registrado.
  int?   _selectedMood;
  String _nombre        = '';
  String _email         = '';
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
          // `name` es el actual; `fullName` quedó en cuentas antiguas.
          _nombre = d['name'] ?? d['fullName'] ?? user.displayName ?? _email;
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
      showCalmToast(
        context,
        'No se pudo guardar tu ánimo',
        message: 'Tu elección sigue marcada para reintentar.',
        kind: CalmToastKind.error,
      );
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

      showCalmToast(
        context,
        '¡Ánimo registrado!',
        message: 'Hoy te sientes: ${MoodData.moods[index].label}'
            '${_todayCount > 1 ? ' · Registro #$_todayCount' : ''}',
        leading: MoodFaceIcon(index, size: 42),
        accent: moodFaces[index].accent,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: CalmColors.background,
        body: CalmLoading(),
      );
    }

    final isPsi = widget.role == UserRole.psychologist;
    final uid   = FirebaseAuth.instance.currentUser?.uid ?? '';

    // ── Tabs para cada rol ──────────────────────────────────────────────────
    final List<Widget> psiTabs = [
      PsychHomeTab(
        uid: uid,
        name: _nombre,
        refreshToken: _psychVisits,
        onOpenSchedule: () => setState(() => _navIndex = 1),
        onOpenAgenda: () => setState(() => _navIndex = 2),
        onOpenMessages: () => setState(() => _navIndex = 3),
        onOpenProfile: () => setState(() => _navIndex = 4),
      ),
      ManageAvailabilityScreen(
        firestoreReady: widget.firestoreReady,
        psychologistId: uid,
      ),
      AgendaScreen(
        onManageSlots: () => setState(() => _navIndex = 1),
      ),
      MessagesScreen(
        isPsychologist: true,
        refreshToken: _psychVisits,
      ),
      PsychProfileView(
        uid: uid,
        onBack: () => setState(() => _navIndex = 0),
        onOpenSchedule: () => setState(() => _navIndex = 1),
      ),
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
      PatientAgendaScreen(
        onSchedule: () => setState(() => _navIndex = 1),
      ),
      MessagesScreen(
        onSchedule: () => setState(() => _navIndex = 1),
      ),
      ViewProfileScreen(uid: uid, isOwnProfile: true),
    ];

    final tabs = isPsi ? psiTabs : pacienteTabs;
    _unread ??=
        ChatService.unreadConversations(uid: uid, isPsychologist: isPsi);

    return PopScope(
      canPop: _navIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _navIndex != 0) {
          setState(() => _navIndex = 0);
        }
      },
      child: Scaffold(
        backgroundColor: CalmColors.background,
        bottomNavigationBar: StreamBuilder<int>(
          stream: _unread,
          builder: (context, snapshot) {
            final unread = snapshot.data ?? 0;
            return CalmNavBar(
              items: isPsi ? CalmNavBar.psychologist : CalmNavBar.patient,
              current: _navIndex,
              unread: unread,
              onTap: (i) => setState(() {
                if (i != _navIndex && (i == 0 || i == 3)) _psychVisits++;
                _navIndex = i;
              }),
            );
          },
        ),
        body: CalmTabStack(index: _navIndex, children: tabs),
      ),
    );
  }
}
