import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/user_role.dart';
import 'providers/psychologist_provider.dart';
import 'screens/admin/admin_home_screen.dart';
import 'services/mood_reminders.dart';
import 'screens/auth/create_account_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/professional_signup_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile/view_profile_screen.dart';
import 'screens/session/session_screens.dart';
import 'screens/availability/manage_availability_screen.dart';
import 'screens/appointments/appointment_history_screen.dart';
import 'screens/psychologists/psychologist_catalog_screen.dart';
import 'theme/calm_theme.dart';
import 'widgets/calm_logo.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Sin esperar: la presentación inicial cubre la carga.
  calmPreloadFonts();
  bool firestoreReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    firestoreReady = true;
    // Al cerrar sesión no deben quedar recordatorios del paciente.
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        MoodReminders.cancelAll().catchError((Object e) {
          debugPrint('No se pudieron cancelar los recordatorios: $e');
        });
      }
    });
  } catch (_) {}
  runApp(CalmSpaceApp(firestoreReady: firestoreReady));
}

class CalmSpaceApp extends StatelessWidget {
  final bool firestoreReady;
  const CalmSpaceApp({super.key, required this.firestoreReady});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PsychologistProvider()),
      ],
      child: MaterialApp(
        title: 'CalmSpace',
        debugShowCheckedModeBanner: false,
        theme: calmTheme(),
        // Presentación animada del logo al abrir la app.
        builder: (context, child) => CalmSplash(child: child!),
        routes: {
          '/login': (context) => const LoginScreen(),
          // El rol llega desde la pantalla de Bienvenida.
          '/register': (context) {
            final role =
                ModalRoute.of(context)?.settings.arguments as String? ??
                    'Paciente';
            return role == 'Psicólogo'
                ? const ProfessionalSignUpScreen()
                : const CreateAccountScreen();
          },
          // Las rutas con nombre también pasan por el control de rol: en la
          // web se pueden abrir escribiendo la dirección.
          '/psicologos': (context) => const _SessionGate(
                builder: _onlyPatient,
              ),
          '/historial-citas': (context) => const _SessionGate(
                builder: _history,
              ),
          '/disponibilidad': (context) => _SessionGate(
                builder: (role, uid, data) =>
                    role == UserRole.psychologist
                        ? ManageAvailabilityScreen(
                            firestoreReady: firestoreReady,
                            psychologistId: uid,
                          )
                        : const NoAccessScreen(),
              ),
          '/perfil': (context) => const _SessionGate(builder: _profile),
        },
        home: _SessionGate(
          builder: (role, uid, data) => switch (role) {
            UserRole.admin => AdminHomeScreen(
                name: '${data['name'] ?? ''}',
                email: '${data['email'] ?? ''}',
              ),
            // La key rehace el inicio si cambia el rol.
            UserRole.patient || UserRole.psychologist => HomeScreen(
                key: ValueKey(role),
                role: role,
                firestoreReady: firestoreReady,
              ),
          },
        ),
      ),
    );
  }
}

/// Pantalla que corresponde a un rol ya comprobado.
typedef _RoleBuilder = Widget Function(
  UserRole role,
  String uid,
  Map<String, dynamic> data,
);

Widget _onlyPatient(UserRole role, String uid, Map<String, dynamic> data) =>
    role == UserRole.patient
        ? const PsychologistCatalogScreen()
        : const NoAccessScreen();

Widget _history(UserRole role, String uid, Map<String, dynamic> data) =>
    role == UserRole.admin
        ? const NoAccessScreen()
        : const AppointmentHistoryScreen();

Widget _profile(UserRole role, String uid, Map<String, dynamic> data) =>
    role == UserRole.admin
        ? const NoAccessScreen()
        : ViewProfileScreen(uid: uid, isOwnProfile: true);

// ── SESIÓN ─────────────────────────────────────────────────────────────────
/// Sin sesión muestra la Bienvenida; con ella, comprueba la cuenta y el rol
/// antes de construir cualquier pantalla.
class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.builder});

  final _RoleBuilder builder;

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  // Una sola escucha: si se repitiera, el inicio volvería a empezar.
  final Stream<User?> _session = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _session,
      // Fundido entre la carga, la Bienvenida y la cuenta.
      builder: (context, snapshot) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: _screen(snapshot),
      ),
    );
  }

  Widget _screen(AsyncSnapshot<User?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SessionLoadingScreen();
        }

        final user = snapshot.data;
        if (user == null) {
          return const WelcomeScreen();
        }

        return _UserGate(
          key: ValueKey('user_doc_${user.uid}'),
          uid: user.uid,
          builder: widget.builder,
        );
  }
}

// ── USER GATE ──────────────────────────────────────────────────────────────
/// Decide qué ve un usuario con sesión según su documento. Escucha los cambios
/// para que un psicólogo recién registrado vea "Cuenta en revisión" y no el
/// inicio mientras sus datos aún se están guardando.
///
/// Ante la duda (error, cuenta sin datos o rol desconocido) no abre ningún
/// inicio.
class _UserGate extends StatefulWidget {
  const _UserGate({
    super.key,
    required this.uid,
    required this.builder,
  });

  final String uid;
  final _RoleBuilder builder;

  @override
  State<_UserGate> createState() => _UserGateState();
}

class _UserGateState extends State<_UserGate> {
  // Se crea una sola vez para no repetir la consulta en cada rebuild.
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _userDoc = _watch();
  int _attempt = 0;

  Stream<DocumentSnapshot<Map<String, dynamic>>> _watch() =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots();

  void _retry() => setState(() {
        _attempt++;
        _userDoc = _watch();
      });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      // La key descarta el error anterior al reintentar.
      key: ValueKey(_attempt),
      stream: _userDoc,
      builder: (context, userSnap) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: _screen(userSnap),
      ),
    );
  }

  Widget _screen(
      AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> userSnap) {
        // Sin poder leer la cuenta no se sabe si puede entrar al inicio.
        if (userSnap.hasError) {
          return SessionErrorScreen(onRetry: _retry);
        }

        if (!userSnap.hasData) {
          return const SessionLoadingScreen();
        }

        // Sin datos todavía no se sabe el rol: no se muestra el inicio.
        final data = userSnap.data!.data();
        if (data == null) {
          // La caché puede ir por detrás; el servidor confirma que no existe.
          return userSnap.data!.metadata.isFromCache
              ? const SessionLoadingScreen(canSignOut: true)
              : SessionErrorScreen(
                  message: 'No encontramos los datos de tu cuenta.',
                  onRetry: _retry,
                );
        }

        final role = UserRole.from(data['role']);
        if (role == null) {
          final saved = '${data['role'] ?? ''}'.trim();
          return SessionErrorScreen(
            title: 'No reconocemos tu rol',
            message: saved.isEmpty
                ? 'Tu cuenta no tiene un rol asignado.'
                : 'El rol «$saved» no es válido.',
            onRetry: _retry,
          );
        }

        final status = data['status'] ?? 'activo';
        if (role == UserRole.psychologist &&
            (status == 'pendiente' || status == 'rechazado')) {
          return PendingAccountScreen(
            rejected: status == 'rechazado',
            reason: '${data['rejectionReason'] ?? ''}'.trim(),
          );
        }

        return widget.builder(role, widget.uid, data);
  }
}
