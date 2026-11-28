// "Perfil" del psicólogo (según la captura del diseño).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../availability/manage_availability_screen.dart';
import '../patient/patient_card.dart';
import '../profile/edit_profile_screen.dart';
import '../profile/profile_parts.dart';
import 'activity_screen.dart';
import 'earnings_screen.dart';
import 'psych_data.dart';
import 'psych_widgets.dart';
import '../../widgets/calm_ui.dart';

class PsychProfileView extends StatefulWidget {
  const PsychProfileView({
    super.key,
    required this.uid,
    this.onBack,
    this.onOpenSchedule,
  });

  final String uid;

  /// Volver cuando el perfil es una pestaña.
  final VoidCallback? onBack;

  /// Lleva a la pestaña de horarios; sin él se abre encima.
  final VoidCallback? onOpenSchedule;

  @override
  State<PsychProfileView> createState() => _PsychProfileViewState();
}

class _PsychProfileViewState extends State<PsychProfileView> {
  late final DocumentReference<Map<String, dynamic>> _user =
      FirebaseFirestore.instance.collection('users').doc(widget.uid);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profile =
      _user.snapshots();
  late final Stream<List<Visit>> _visits = psychologistVisits(widget.uid);

  bool _savingPhoto = false;

  void _push(Widget screen) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );

  void _edit() => _push(const EditProfileScreen());

  void _schedule() {
    final open = widget.onOpenSchedule;
    if (open != null) {
      open();
    } else {
      _push(ManageAvailabilityScreen(
        firestoreReady: true,
        psychologistId: widget.uid,
      ));
    }
  }

  Future<void> _changePhoto() async {
    if (_savingPhoto) return;
    setState(() => _savingPhoto = true);
    await changeProfilePhoto(context, _user);
    if (mounted) setState(() => _savingPhoto = false);
  }

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final back = widget.onBack ??
        (canPop ? () => Navigator.maybePop(context) : null);

    return Scaffold(
      backgroundColor: patientBackground,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _profile,
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? const <String, dynamic>{};
          final name = (data['name'] ?? data['fullName'] ?? '') as String;
          final specialty = data['specialty'] as String? ?? '';

          return SingleChildScrollView(
            child: Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 300,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFD6E4FB), patientBackground],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(side, 40, side, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: Reveal.all([
                        Center(
                          child: ProfilePhoto(
                            name: name,
                            photoUrl: data['photoUrl'] as String?,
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
                        if (specialty.isNotEmpty)
                          Text(
                            specialty,
                            textAlign: TextAlign.center,
                            style: patientSubtitle()
                                .copyWith(color: CalmColors.textFaint),
                          ),
                        ..._verified(data),
                        const SizedBox(height: 10),
                        Center(
                          child: SizedBox(
                            width: 200,
                            child: PatientButton(
                                label: 'Editar perfil', onPressed: _edit),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _stats(data),
                        const SizedBox(height: patientGap),
                        _About(data: data, onEdit: _edit),
                        const SizedBox(height: patientGap),
                        ProfileMenu(
                          items: [
                            ('perfil', 'Datos personales', _edit),
                            ('agenda', 'Mis horarios', _schedule),
                            (
                              'grafica',
                              'Mis ingresos',
                              () => _push(EarningsScreen(uid: widget.uid)),
                            ),
                            (
                              'campana',
                              'Notificaciones',
                              () => showComingSoon(context),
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
                if (back != null)
                  Positioned(
                    left: side,
                    top: MediaQuery.paddingOf(context).top + 14,
                    child: CalmBackButton(color: Colors.white, onPressed: back),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Solo con la cuenta aprobada y una cédula registrada.
  List<Widget> _verified(Map<String, dynamic> data) {
    final license = '${data['license'] ?? ''}'.trim();
    if (data['status'] != 'activo' || license.isEmpty) return const [];

    return [
      const SizedBox(height: 8),
      Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFD5F1EC),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CalmIcon('escudo',
                  size: 18, color: CalmColors.successText),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Perfil verificado · Cédula $license',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: CalmColors.successText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  /// Calificación guardada, sesiones realizadas y experiencia. Al tocarlas se
  /// abre "Tu actividad".
  Widget _stats(Map<String, dynamic> data) {
    final rating = (data['rating'] as num?)?.toDouble() ?? 0;
    final years = (data['experienceYears'] as num?)?.toInt();

    return StreamBuilder<List<Visit>>(
      stream: _visits,
      builder: (context, visits) {
        final now = DateTime.now();
        final sessions = visits.data
            ?.where((v) => v.isDone(now) && !v.noShow)
            .length;

        return Semantics(
          button: true,
          hint: 'Ver tu actividad',
          child: GestureDetector(
            onTap: () => _push(ActivityScreen(uid: widget.uid)),
            child: PatientCard(
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    ProfileStat(
                      value: rating > 0 ? rating.toStringAsFixed(1) : '–',
                      label: rating > 0 ? 'Calificación' : 'Sin calificar',
                    ),
                    const VerticalDivider(width: 1, color: CalmColors.border),
                    ProfileStat(
                      value: sessions == null ? '–' : '$sessions',
                      label: 'Sesiones',
                    ),
                    const VerticalDivider(width: 1, color: CalmColors.border),
                    ProfileStat(
                      value: years == null
                          ? '–'
                          : '$years ${years == 1 ? 'año' : 'años'}',
                      label: 'Experiencia',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.data, required this.onEdit});

  final Map<String, dynamic> data;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final description = '${data['description'] ?? ''}'.trim();
    final saved = data['areas'];
    final areas =
        saved is List ? saved.whereType<String>().toList() : <String>[];

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sobre mí', style: patientTitle(size: 16)),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Aún no has escrito una descripción.'
                : description,
            style: patientSubtitle(size: 13),
          ),
          const SizedBox(height: 10),
          if (areas.isNotEmpty)
            TagWrap(areas)
          else
            Align(
              alignment: Alignment.centerLeft,
              child: PatientButton(
                label: 'Añadir áreas de atención',
                compact: true,
                onPressed: onEdit,
              ),
            ),
        ],
      ),
    );
  }
}
