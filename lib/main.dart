import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/psychologist_provider.dart';
import 'services/mood_reminders.dart';
import 'screens/auth/create_account_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/professional_signup_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile/view_profile_screen.dart';
import 'screens/availability/manage_availability_screen.dart';
import 'screens/appointments/appointment_history_screen.dart';
import 'screens/psychologists/psychologist_catalog_screen.dart';
import 'theme/calm_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
          '/psicologos': (context) => const PsychologistCatalogScreen(),
          '/historial-citas': (context) => const AppointmentHistoryScreen(),
          '/disponibilidad': (context) =>
              ManageAvailabilityScreen(firestoreReady: firestoreReady),
          '/perfil': (context) {
            final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
            return ViewProfileScreen(uid: uid, isOwnProfile: true);
          },
        },
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Color(0xFFF4F6FB),
                body: Center(
                  child: CircularProgressIndicator(color: Color(0xFF1D35B4)),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data == null) {
              return const WelcomeScreen();
            }

            final uid = snapshot.data!.uid;

            return _UserGate(
              key: ValueKey('user_doc_$uid'),
              uid: uid,
              firestoreReady: firestoreReady,
            );
          },
        ),
      ),
    );
  }
}

// ── USER GATE ──────────────────────────────────────────────────────────────
/// Decide qué ve un usuario con sesión según su documento. Escucha los cambios
/// para que un psicólogo recién registrado vea "Cuenta en revisión" y no el
/// inicio mientras sus datos aún se están guardando.
class _UserGate extends StatefulWidget {
  const _UserGate({
    super.key,
    required this.uid,
    required this.firestoreReady,
  });

  final String uid;
  final bool firestoreReady;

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
      builder: (context, userSnap) {
        // Sin poder leer la cuenta no se sabe si puede entrar al inicio.
        if (userSnap.hasError) {
          return _ErrorScreen(onRetry: _retry);
        }

        if (!userSnap.hasData) {
          return const _LoadingScreen();
        }

        // Sin datos todavía no se sabe el rol: no se muestra el inicio.
        final data = userSnap.data!.data();
        if (data == null) {
          return const _LoadingScreen(canSignOut: true);
        }

        final role = data['role'] ?? 'Paciente';
        final status = data['status'] ?? 'activo';

        if (role == 'Psicólogo' &&
            (status == 'pendiente' || status == 'rechazado')) {
          return _PendingScreen();
        }

        return HomeScreen(firestoreReady: widget.firestoreReady);
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({this.canSignOut = false});

  /// Permite salir si los datos de la cuenta no llegan.
  final bool canSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF1D35B4)),
            if (canSignOut) ...[
              const SizedBox(height: 24),
              const Text(
                'Cargando los datos de tu cuenta…',
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 64,
                color: Color(0xFF1D35B4),
              ),
              const SizedBox(height: 20),
              const Text(
                'No pudimos cargar tu cuenta',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Revisa tu conexión e intenta de nuevo.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Reintentar'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── PENDING SCREEN ─────────────────────────────────────────────────────────
class _PendingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                size: 64,
                color: Color(0xFF1D35B4),
              ),
              const SizedBox(height: 20),
              const Text(
                'Cuenta en revisión',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Tu cuenta de psicólogo está siendo verificada.\nTe notificaremos cuando sea aprobada.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 32),
              OutlinedButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
