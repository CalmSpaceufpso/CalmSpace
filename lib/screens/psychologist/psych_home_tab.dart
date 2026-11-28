// Inicio del psicólogo (según la captura del diseño).
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/chat_service.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/money.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/profile_avatar.dart';
import '../patient/patient_card.dart';
import 'activity_screen.dart';
import 'earnings.dart';
import 'earnings_screen.dart';
import 'patients_screen.dart';
import 'psych_data.dart';
import 'psych_widgets.dart';

class PsychHomeTab extends StatefulWidget {
  const PsychHomeTab({
    super.key,
    required this.uid,
    required this.name,
    required this.refreshToken,
    required this.onOpenSchedule,
    required this.onOpenAgenda,
    required this.onOpenMessages,
    required this.onOpenProfile,
  });

  final String uid;
  final String name;

  /// Al cambiar se vuelve a consultar el ánimo de los pacientes.
  final int refreshToken;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenAgenda;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenProfile;

  @override
  State<PsychHomeTab> createState() => _PsychHomeTabState();
}

class _PsychHomeTabState extends State<PsychHomeTab> {
  late final Stream<List<Visit>> _visits = psychologistVisits(widget.uid);
  late final Stream<int> _unread = ChatService.unreadConversations(
    uid: widget.uid,
    isPsychologist: true,
  );
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _user =
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots();

  /// Actualiza el "en 25 min" de la próxima sesión.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  /// Primer nombre, sin "Dr." ni "Dra.".
  static String _firstName(String name) => name
      .trim()
      .replaceFirst(
          RegExp(r'^dra?(\.\s*|\s+)', caseSensitive: false), '')
      .split(' ')
      .first;

  void _openPatients([PatientFilter filter = PatientFilter.all]) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              PatientsScreen(uid: widget.uid, initialFilter: filter),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return ColoredBox(
      color: patientBackground,
      child: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Visit>>(
          stream: _visits,
          builder: (context, snapshot) => ListView(
            padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
            children: [
              _header(),
              const SizedBox(height: 18),
              ...Reveal.all(_content(snapshot)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final now = DateTime.now();
    final date = '${longWeekdays[now.weekday - 1]} ${now.day} de '
        '${monthNames[now.month - 1]}';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _user,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final name = (data?['name'] ?? widget.name) as String;

        return Row(
          children: [
            Expanded(
              child: PsychTitle(
                eyebrow: date,
                title: 'Hola, ${_firstName(name)}',
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              button: true,
              label: 'Mi perfil',
              child: GestureDetector(
                onTap: widget.onOpenProfile,
                child: ProfileAvatar(
                  name: name,
                  photoUrl: data?['photoUrl'] as String?,
                  size: 60,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _content(AsyncSnapshot<List<Visit>> snapshot) {
    if (snapshot.hasError) {
      debugPrint('No se pudieron cargar las citas: ${snapshot.error}');
      return [
        PatientCard(
          child: Text('No se pudieron cargar tus citas.',
              textAlign: TextAlign.center, style: patientSubtitle()),
        ),
      ];
    }
    final visits = snapshot.data;
    if (visits == null) {
      return const [
        CalmSkeletonList(rows: 4),
      ];
    }

    final now = DateTime.now();
    final next = visits.where((v) => !v.isPast(now)).firstOrNull;
    final today = [
      for (final v in visits)
        if (DateUtils.isSameDay(v.start, now)) v,
    ];
    final patients = patientsFrom(visits);

    return [
      if (next == null)
        _NoSession(onOpenSchedule: widget.onOpenSchedule)
      else
        _NextSession(
          key: ValueKey(next.id),
          visit: next,
          onChat: () => openPatientChat(
            context,
            uid: widget.uid,
            patientId: next.patientId,
          ),
        ),
      const SizedBox(height: patientGap),
      Row(
        children: [
          _Stat(
            icon: const CalmIcon('agenda'),
            value: '${today.length}',
            label: 'Citas hoy',
            onTap: widget.onOpenAgenda,
          ),
          const SizedBox(width: 10),
          _Stat(
            // No hay un icono propio de grupo.
            icon: const Icon(Icons.group_outlined,
                color: CalmColors.primary),
            value: '${patients.length}',
            label: 'Pacientes',
            onTap: _openPatients,
          ),
          const SizedBox(width: 10),
          StreamBuilder<int>(
            stream: _unread,
            builder: (context, unread) => _Stat(
              icon: const CalmIcon('mensajes'),
              value: '${unread.data ?? 0}',
              label: 'Mensajes',
              onTap: widget.onOpenMessages,
            ),
          ),
        ],
      ),
      const SizedBox(height: patientGap),
      MoodSummaries(
        ids: [for (final p in patients) p.id],
        refreshToken: widget.refreshToken,
        builder: (context, moods, loading) => _MoodAttention(
          low: [
            for (final p in patients)
              if (moods[p.id]?.isLow ?? false) p,
          ],
          loading: loading,
          onTap: () => _openPatients(PatientFilter.lowMood),
        ),
      ),
      const SizedBox(height: patientGap),
      _TodayCard(visits: today, onSeeAll: widget.onOpenAgenda),
      const SizedBox(height: patientGap),
      _EarningsLink(
        total: MonthEarnings.of(visits, now, now).total,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EarningsScreen(uid: widget.uid),
          ),
        ),
      ),
      const SizedBox(height: patientGap),
      _ActivityLink(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ActivityScreen(uid: widget.uid),
          ),
        ),
      ),
    ];
  }
}

/// Tarjeta azul con la próxima sesión.
class _NextSession extends StatelessWidget {
  const _NextSession({super.key, required this.visit, required this.onChat});

  final Visit visit;
  final VoidCallback onChat;

  /// "en 25 min", "en curso", "hoy", "mañana" o "Vie 14".
  String _when(DateTime now) {
    final start = visit.start;
    final wait = start.difference(now);
    if (wait.isNegative) return 'en curso';
    if (wait.inMinutes < 60) {
      return 'en ${(wait.inSeconds / 60).ceil()} min';
    }
    if (DateUtils.isSameDay(start, now)) return 'hoy';
    if (DateUtils.isSameDay(
        start, DateTime(now.year, now.month, now.day + 1))) {
      return 'mañana';
    }
    return '${shortWeekdays[start.weekday - 1]} ${start.day}';
  }

  @override
  Widget build(BuildContext context) {
    const soft = CalmColors.onHeroSoft;
    final type = visit.isFirst ? 'Primera sesión' : 'Sesión de seguimiento';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CalmRadius.card),
        gradient: calmCardGradient,
        boxShadow: CalmShadows.button,
      ),
      child: PatientBuilder(
        id: visit.patientId,
        name: visit.patientName,
        builder: (context, name, photoUrl) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: CalmColors.onHeroSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Próxima sesión · ${_when(DateTime.now())}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CalmColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ProfileAvatar(name: name, photoUrl: photoUrl, size: 70),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: patientTitle(size: 17, weight: FontWeight.w700)
                            .copyWith(
                              color: Colors.white,
                            ),
                      ),
                      Text(
                        '$type · ${time12(visit.start)}',
                        style: patientSubtitle(size: 13).copyWith(color: soft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _button(
                  'Ver perfil',
                  background: Colors.white.withValues(alpha: 0.2),
                  foreground: Colors.white,
                  onTap: () => openPatient(context, visit.patientId, name),
                ),
                const SizedBox(width: 12),
                _button(
                  'Iniciar chat',
                  background: Colors.white,
                  foreground: CalmColors.primary,
                  onTap: onChat,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(
    String label, {
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: const StadiumBorder(),
            textStyle:
                GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          child: Text(label),
        ),
      );
}

class _NoSession extends StatelessWidget {
  const _NoSession({required this.onOpenSchedule});

  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          const PatientIconBox(icon: 'agenda', size: 52, duotone: true),
          const SizedBox(height: 12),
          Text('No tienes sesiones próximas',
              textAlign: TextAlign.center, style: patientTitle(size: 16)),
          const SizedBox(height: 12),
          PatientButton(label: 'Revisar horarios', onPressed: onOpenSchedule),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final Widget icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: PatientCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: CalmColors.tint,
                    borderRadius: BorderRadius.circular(CalmRadius.iconBox),
                  ),
                  child: icon,
                ),
                const SizedBox(height: 4),
                CountUp(
                  value,
                  style: patientTitle(size: 22, weight: FontWeight.w700),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: patientSubtitle(size: 13)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoodAttention extends StatelessWidget {
  const _MoodAttention({
    required this.low,
    required this.loading,
    required this.onTap,
  });

  /// Pacientes con ánimo bajo.
  final List<Patient> low;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = low.length;
    final text = loading && count == 0
        ? 'Revisando los registros de la semana…'
        : switch (count) {
            0 => 'Ningún paciente con ánimo bajo esta semana',
            1 => '1 paciente con ánimo bajo esta semana',
            _ => '$count pacientes con ánimo bajo esta semana',
          };

    return GestureDetector(
      onTap: onTap,
      child: PatientCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE7CF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const CalmIcon('corazon_pulso',
                      size: 30, color: Color(0xFFE58A1F)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Atención al ánimo',
                          style: patientTitle(size: 16)),
                      Text(text, style: patientSubtitle(size: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: CalmColors.textFaint),
              ],
            ),
            if (count > 0) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                width: 44 + 30.0 * (count.clamp(1, 3) - 1),
                child: Stack(
                  children: [
                    for (final (index, patient) in low.take(3).indexed)
                      Positioned(
                        left: index * 30,
                        child: PatientBuilder(
                          key: ValueKey(patient.id),
                          id: patient.id,
                          name: patient.name,
                          builder: (_, name, photoUrl) => ProfileAvatar(
                              name: name, photoUrl: photoUrl, size: 44),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.visits, required this.onSeeAll});

  final List<Visit> visits;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return PatientCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            InkWell(
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: patientPadding, vertical: 10),
                child: Row(
                  children: [
                    const CalmIcon('agenda'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Citas de hoy',
                          style: patientTitle(size: 16)),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: CalmColors.textFaint),
                  ],
                ),
              ),
            ),
            if (visits.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Text('No tienes citas hoy.', style: patientSubtitle()),
              )
            else
              for (final (index, visit) in visits.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    indent: patientPadding,
                    endIndent: patientPadding,
                    color: CalmColors.border,
                  ),
                _row(context, visit, now),
              ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Visit visit, DateTime now) {
    return PatientBuilder(
      key: ValueKey(visit.id),
      id: visit.patientId,
      name: visit.patientName,
      builder: (context, name, photoUrl) => InkWell(
        onTap: () => openPatient(context, visit.patientId, name),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: patientPadding, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(time12(visit.start),
                      style: patientTitle(size: 13, weight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 8),
              ProfileAvatar(name: name, photoUrl: photoUrl, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: patientTitle(size: 14),
                ),
              ),
              const SizedBox(width: 8),
              VisitPill(
                  isPast: visit.isPast(now), noShow: visit.noShow),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo ganado en el mes, con acceso al detalle.
class _EarningsLink extends StatelessWidget {
  const _EarningsLink({required this.total, required this.onTap});

  final num total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: CalmHero(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mis ingresos este mes',
                        style: CalmType.body
                            .copyWith(color: CalmColors.onHeroSoft)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatCop(total),
                        style:
                            CalmType.display.copyWith(color: Colors.white),
                      ),
                    ),
                    Text('Estimado por sesiones realizadas',
                        style: CalmType.caption
                            .copyWith(color: CalmColors.onHeroSoft)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

/// Acceso a "Tu actividad".
class _ActivityLink extends StatelessWidget {
  const _ActivityLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(patientRadius),
          child: Padding(
            padding: const EdgeInsets.all(patientPadding),
            child: Row(
              children: [
                const PatientIconBox(icon: 'grafica'),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tu actividad', style: patientTitle(size: 16)),
                      Text('Citas, horas y ánimo de tus pacientes',
                          style: patientSubtitle(size: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: CalmColors.textFaint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
