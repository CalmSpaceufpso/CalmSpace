// "Perfil" del paciente (según la captura del diseño).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../mood/mood_history_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../profile/profile_parts.dart';
import 'daily_support_sheet.dart';
import 'patient_card.dart';
import 'patient_daily_support.dart';
import 'patient_progress.dart';

class PatientProfileView extends StatefulWidget {
  const PatientProfileView({super.key, required this.uid});

  final String uid;

  @override
  State<PatientProfileView> createState() => _PatientProfileViewState();
}

class _PatientProfileViewState extends State<PatientProfileView> {
  late final DocumentReference<Map<String, dynamic>> _user =
      FirebaseFirestore.instance.collection('users').doc(widget.uid);

  // En vivo: la pestaña sigue abierta mientras cambian los datos.
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profile =
      _user.snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _moods =
      _user.collection('moods').snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _appointments =
      FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: widget.uid)
          .where('status', isEqualTo: 'scheduled')
          .snapshots();

  bool _savingPhoto = false;

  void _edit() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const EditProfileScreen()),
      );

  Future<void> _changePhoto() async {
    if (_savingPhoto) return;
    setState(() => _savingPhoto = true);
    await changeProfilePhoto(context, _user);
    if (mounted) setState(() => _savingPhoto = false);
  }

  Future<void> _dailySupport(Map<String, dynamic>? data) async {
    final chosen = await showDailySupportSheet(context, dailySupportOf(data));
    if (chosen == null || !mounted) return;
    await saveDailySupport(context, _user, chosen);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: patientBackground,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _profile,
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          final name = (data?['name'] ?? data?['fullName'] ?? '') as String;

          return SingleChildScrollView(
            child: Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 220,
                  child: CustomPaint(painter: ProfileWavePainter()),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(side, 24, side, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: Reveal.all([
                        Center(
                          child: ProfilePhoto(
                            name: name,
                            photoUrl: data?['photoUrl'] as String?,
                            saving: _savingPhoto,
                            onChange: _changePhoto,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: patientTitle(size: 22, weight: FontWeight.w700),
                        ),
                        Text(
                          email,
                          textAlign: TextAlign.center,
                          style: patientSubtitle()
                              .copyWith(color: CalmColors.textFaint),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: PatientButton(
                              label: 'Editar perfil', onPressed: _edit),
                        ),
                        const SizedBox(height: 18),
                        _stats(),
                        const SizedBox(height: patientGap),
                        ProfileMenu(
                          items: [
                            ('perfil', 'Datos personales', _edit),
                            (
                              'campana',
                              'Notificaciones',
                              () => showComingSoon(context),
                            ),
                            (
                              'corazon_pulso',
                              'Apoyo diario',
                              () => _dailySupport(data),
                            ),
                            (
                              'escudo',
                              'Privacidad y seguridad',
                              () => showPrivacyOptions(context),
                            ),
                            (
                              'ayuda',
                              'Ayuda y soporte',
                              () => showComingSoon(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const SignOutButton(),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Registros de ánimo, racha y citas agendadas.
  Widget _stats() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _moods,
      builder: (context, moods) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _appointments,
        builder: (context, appointments) {
          final days = <String, List<MoodEntry>>{};
          var count = 0;
          for (final doc in moods.data?.docs ?? const []) {
            final data = doc.data();
            final value = data['value'];
            if (value is! int) continue;
            count++;
            // Los registros antiguos usan la fecha como ID.
            final date = data['date'] as String? ?? doc.id;
            (days[date] ??= [])
                .add(MoodEntry(value: value, hour: 0, minute: 0));
          }
          final streak = MoodProgress.from(days, DateTime.now()).streak;

          // Mientras carga o si falla, un guion en vez de un cero.
          return PatientCard(
            child: IntrinsicHeight(
              child: Row(
                children: [
                  ProfileStat(
                    value: moods.hasData ? '$count' : '–',
                    label: 'Registros',
                  ),
                  const VerticalDivider(width: 1, color: CalmColors.border),
                  ProfileStat(
                    value: !moods.hasData
                        ? '–'
                        : '$streak ${streak == 1 ? 'día' : 'días'}',
                    label: 'Racha',
                  ),
                  const VerticalDivider(width: 1, color: CalmColors.border),
                  ProfileStat(
                    value: appointments.hasData
                        ? '${appointments.data!.docs.length}'
                        : '–',
                    label: 'Citas',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
