// Inicio del paciente (diseño tomado de una captura de 393 px de ancho).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/widgets/auth_widgets.dart';
import '../mood/mood_history_screen.dart';
import 'patient_appointments.dart';
import 'patient_card.dart';
import '../../widgets/profile_avatar.dart';
import '../../theme/calm_motion.dart';
import 'patient_daily_support.dart';
import 'patient_progress.dart';
import 'patient_psychologists.dart';
import '../../widgets/calm_icon.dart';
import '../../theme/calm_theme.dart';
import '../mood/mood_faces.dart';

class PatientHomeTab extends StatelessWidget {
  const PatientHomeTab({
    super.key,
    required this.name,
    required this.todayCount,
    required this.todayAverage,
    required this.selectedMood,
    required this.savingMood,
    required this.showCheck,
    required this.checkAnimation,
    required this.onMoodSelected,
    required this.onRegisterMood,
    required this.onViewAllPsychologists,
  });

  final String name;

  /// Registros de ánimo de hoy y su promedio.
  final int todayCount;
  final double? todayAverage;

  /// Cara tocada que todavía no se ha registrado.
  final int? selectedMood;
  final bool savingMood;
  final bool showCheck;
  final Animation<double> checkAnimation;
  final ValueChanged<int> onMoodSelected;
  final VoidCallback onRegisterMood;
  /// Abre la pestaña "Buscar".
  final VoidCallback onViewAllPsychologists;

  @override
  Widget build(BuildContext context) {
    final firstName = name.trim().split(RegExp(r'\s+')).first;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8FAFD), patientBackground],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          // Espacio final para que la sombra de la última tarjeta no quede
          // pegada a la barra de navegación.
          padding: const EdgeInsets.fromLTRB(
              patientMargin, patientGap, patientMargin, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: Reveal.all([
                  _LiveHeader(fallback: firstName),
                  const SizedBox(height: patientGap),
                  _MoodCard(tab: this),
                  const SizedBox(height: patientGap),
                  // Se recalculan cuando se guarda un ánimo nuevo.
                  WeekAndStreakCards(refreshToken: todayCount),
                  const SizedBox(height: patientGap),
                  NextAppointmentCard(onSchedule: onViewAllPsychologists),
                  const SizedBox(height: patientGap),
                  const DailySupportCard(),
                  const SizedBox(height: patientGap),
                  AvailablePsychologists(onViewAll: onViewAllPsychologists),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cabecera con el nombre y la foto actuales del usuario.
class _LiveHeader extends StatefulWidget {
  const _LiveHeader({required this.fallback});

  /// Nombre mientras llegan los datos.
  final String fallback;

  @override
  State<_LiveHeader> createState() => _LiveHeaderState();
}

class _LiveHeaderState extends State<_LiveHeader> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>>? _user = _watch();

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _watch() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _user,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final saved = '${data?['name'] ?? data?['fullName'] ?? ''}'.trim();
        final name = saved.isEmpty
            ? widget.fallback
            : saved.split(RegExp(r'\s+')).first;
        return _Header(
          name: name.isEmpty ? 'Usuario' : name,
          photoUrl: data?['photoUrl'] as String?,
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, this.photoUrl});

  final String name;
  final String? photoUrl;

  static const _weekdays = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
  ];
  static const _months = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', //
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${_weekdays[now.weekday - 1]} ${now.day} de '
        '${_months[now.month - 1]}';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: patientMuted,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Hola, $name',
                  style: calmHeadingFont(
                    size: 32,
                    color: authDark,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: const Color(0xFFE5EEFD),
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Notificaciones',
            icon: const CalmIcon('campana', size: 23),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              backgroundColor: Colors.white,
              builder: (_) => const _NoNotifications(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ProfileAvatar(name: name, photoUrl: photoUrl, size: 44),
      ],
    );
  }
}

class _NoNotifications extends StatelessWidget {
  const _NoNotifications();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CalmIcon('campana', size: 40, active: false),
            const SizedBox(height: 12),
            Text('No tienes notificaciones',
                style: patientSubtitle(size: 15)),
          ],
        ),
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({required this.tab});

  final PatientHomeTab tab;

  @override
  Widget build(BuildContext context) {
    final average = tab.todayAverage?.round().clamp(0, 4);
    final highlighted = tab.selectedMood ?? average;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ESTADO DE ÁNIMO',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: patientMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('¿Cómo te sientes hoy?', style: patientTitle()),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MoodHistoryScreen()),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: CalmColors.tint,
                  foregroundColor: authBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.standard,
                ),
                icon: const CalmIcon('grafica', size: 17),
                label: Text(
                  'Historial',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < MoodData.moods.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _MoodTile(
                    mood: MoodData.moods[i],
                    selected: highlighted == i,
                    onTap:
                        tab.savingMood ? null : () => tab.onMoodSelected(i),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          _status(average),
          const SizedBox(height: 12),
          AuthPrimaryButton(
            label: 'Registrar mi ánimo',
            showArrow: false,
            isLoading: tab.savingMood,
            loadingLabel: 'Guardando tu estado',
            onPressed: tab.selectedMood == null || tab.savingMood
                ? null
                : tab.onRegisterMood,
          ),
        ],
      ),
    );
  }

  /// Resumen real del día.
  Widget _status(int? average) {
    final selected = tab.selectedMood;
    final String text;
    // La carita del estado del que habla el texto.
    final face = selected ?? average;
    var registered = false;

    if (selected != null) {
      text = 'Elegiste: ${MoodData.moods[selected].label}';
    } else if (average == null || tab.todayCount == 0) {
      text = 'Aún no has registrado tu ánimo hoy';
    } else if (tab.showCheck) {
      text = '¡Registrado!';
      registered = true;
    } else if (tab.todayCount == 1) {
      text = 'Tu estado de hoy: ${MoodData.moods[average].label}';
    } else {
      text = 'Promedio de hoy: ${MoodData.moods[average].label} · '
          '${tab.todayCount} registros';
    }

    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (registered)
          const AuthCheck(size: 20)
        else if (face != null && (selected != null || tab.todayCount > 0))
          MoodFaceIcon(face, size: 22)
        else
          const CalmIcon('corazon_pulso', size: 20),
        const SizedBox(width: 7),
        Flexible(
          child: Text(text,
              textAlign: TextAlign.center, style: patientSubtitle(size: 13.8)),
        ),
      ],
    );

    return tab.showCheck && selected == null
        ? ScaleTransition(scale: tab.checkAnimation, child: row)
        : row;
  }
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final MoodInfo mood;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final face = moodFaces[mood.value];
    Color shade(double amount) =>
        Color.lerp(face.background, face.accent, amount)!;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // La ficha elegida es más alta; se estrecha en pantallas pequeñas.
        child: SizedBox(
          height: 102,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 66),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: selected ? 100 : 90,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: selected
                            ? [shade(0.14), shade(0.38)]
                            : [face.background, face.background],
                      ),
                      borderRadius:
                          BorderRadius.circular(CalmRadius.card),
                      // Elegida: borde oscuro del color del estado.
                      border: Border.all(
                        color: selected ? face.accent : shade(0.16),
                        width: selected ? 2.2 : 1.2,
                      ),
                      boxShadow: [
                        if (selected)
                          BoxShadow(
                            color: face.accent.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x1A1E468C),
                                  blurRadius: 5,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: MoodFaceIcon(
                              mood.value,
                              size: 42,
                              style: selected
                                  ? MoodFaceStyle.filled
                                  : MoodFaceStyle.onWhite,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Una sola línea, reducida si la ficha es estrecha.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            mood.label,
                            textScaler: TextScaler.noScaling,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: authDark,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: -7,
                      right: -5,
                      child: Container(
                        width: 21,
                        height: 21,
                        decoration: BoxDecoration(
                          color: face.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                        child: const CalmIcon('check',
                            color: Colors.white, size: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
