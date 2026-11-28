// "Citas" del psicólogo: semana y línea de tiempo (según la captura del diseño).
// El paciente usa PatientAgendaScreen.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/dashed_box.dart';
import '../../widgets/profile_avatar.dart';
import '../availability/availability_plan.dart';
import '../availability/manage_availability_screen.dart'
    show AvailabilityRepository;
import '../patient/patient_card.dart';
import '../psychologist/psych_data.dart';
import '../psychologist/psych_widgets.dart';
import '../psychologist/session_sheet.dart';
import 'appointment_history_screen.dart';
import '../../widgets/calm_ui.dart';

const double _timeWidth = 58;

/// Algo que ocurre a una hora: una cita o, sin ella, un turno libre.
typedef _Entry = ({DateTime start, Visit? visit});

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key, this.onManageSlots});

  /// Lleva a "Mis horarios".
  final VoidCallback? onManageSlots;

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  late final Stream<List<Visit>> _visits =
      _uid == null ? const Stream.empty() : psychologistVisits(_uid);
  late final Stream<WeekPlan> _plan = _uid == null
      ? const Stream.empty()
      : AvailabilityRepository(psychologistId: _uid).plan();

  DateTime _day = DateUtils.dateOnly(DateTime.now());

  void _select(DateTime day) =>
      setState(() => _day = DateUtils.dateOnly(day));

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 2);
    final last = DateTime(now.year + 2, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null && mounted) _select(picked);
  }

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return ColoredBox(
      color: patientBackground,
      child: SafeArea(
        bottom: false,
        child: _uid == null
            ? const Center(
                child: Text('Debes iniciar sesión para ver tu agenda.'))
            : StreamBuilder<List<Visit>>(
                stream: _visits,
                builder: (context, visits) => StreamBuilder<WeekPlan>(
                  stream: _plan,
                  builder: (context, plan) => ListView(
                    padding:
                        EdgeInsets.fromLTRB(side, patientGap, side, 32),
                    children: [
                      _header(),
                      const SizedBox(height: 18),
                      _WeekStrip(
                        selected: _day,
                        visits: visits.data ?? const [],
                        onSelect: _select,
                      ),
                      const SizedBox(height: 18),
                      ..._timeline(visits, plan.data),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AppointmentHistoryScreen(),
                          ),
                        ),
                        child: const Text('Ver historial de citas'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(child: PsychTitle(eyebrow: 'Agenda', title: 'Citas')),
        Material(
          color: CalmColors.tint,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Elegir fecha',
            icon: const CalmIcon('agenda', size: 22),
            onPressed: _pickDate,
          ),
        ),
      ],
    );
  }

  /// Citas del día y turnos que siguen libres, por hora.
  List<_Entry> _entries(List<Visit> visits, WeekPlan? plan, DateTime now) {
    final booked = [
      for (final v in visits)
        if (DateUtils.isSameDay(v.start, _day)) v,
    ];
    final entries = <_Entry>[
      for (final v in booked) (start: v.start, visit: v),
    ];

    final weekday = availabilityDays[_day.weekday - 1];
    for (final slot in plan?.slots() ?? const <ScheduleSlot>[]) {
      if (slot.day != weekday) continue;
      final from = minutesOf(slot.startTime)!, to = minutesOf(slot.endTime)!;
      final start = DateTime(_day.year, _day.month, _day.day, 0, from);
      final end = DateTime(_day.year, _day.month, _day.day, 0, to);
      // Solo turnos que aún no llegan y que ninguna cita ocupa.
      final taken = booked.any((v) =>
          v.start.isBefore(end) &&
          (v.end ?? v.start.add(const Duration(hours: 1))).isAfter(start));
      if (start.isAfter(now) && !taken) {
        entries.add((start: start, visit: null));
      }
    }
    return entries..sort((a, b) => a.start.compareTo(b.start));
  }

  List<Widget> _timeline(
    AsyncSnapshot<List<Visit>> visits,
    WeekPlan? plan,
  ) {
    if (visits.hasError) {
      debugPrint('No se pudieron cargar las citas: ${visits.error}');
      return const [_Message('Ocurrió un error al cargar las citas.')];
    }
    final data = visits.data;
    if (data == null) {
      return const [
        CalmSkeletonList(rows: 3),
      ];
    }

    final now = DateTime.now();
    final entries = _entries(data, plan, now);
    if (entries.isEmpty) {
      return [
        _Message(
          'No tienes citas ni turnos libres este día.',
          action: widget.onManageSlots == null ? null : 'Revisar horarios',
          onAction: widget.onManageSlots,
        ),
      ];
    }

    final rows = <Widget>[
      for (final entry in entries)
        _TimeRow(
          key: ValueKey(entry.visit?.id ?? entry.start),
          time: entry.start,
          child: entry.visit == null
              ? _FreeSlot(onTap: widget.onManageSlots ?? () {})
              : _VisitCard(visit: entry.visit!),
        ),
    ];

    if (DateUtils.isSameDay(_day, now)) {
      final next = entries.indexWhere((e) => e.start.isAfter(now));
      rows.insert(next < 0 ? rows.length : next, _NowLine(now));
    }
    return rows;
  }
}

/// Semana de lunes a domingo; se cambia deslizando o con el calendario.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.visits,
    required this.onSelect,
  });

  final DateTime selected;
  final List<Visit> visits;
  final ValueChanged<DateTime> onSelect;

  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  DateTime _plus(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  @override
  Widget build(BuildContext context) {
    final monday = _plus(selected, 1 - selected.weekday);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final speed = details.primaryVelocity ?? 0;
        if (speed.abs() < 100) return;
        onSelect(_plus(selected, speed < 0 ? 7 : -7));
      },
      child: Column(
        children: [
          Text(
            '${monthNames[selected.month - 1]} ${selected.year}',
            style: patientSubtitle(size: 13),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _arrow('Semana anterior', Icons.chevron_left_rounded, -7),
              for (var i = 0; i < 7; i++)
                Expanded(child: _dayButton(_plus(monday, i), i)),
              _arrow('Semana siguiente', Icons.chevron_right_rounded, 7),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arrow(String label, IconData icon, int days) => Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: () => onSelect(_plus(selected, days)),
          child: SizedBox(
            width: 22,
            height: 44,
            child: Icon(icon, size: 22, color: CalmColors.iconInactive),
          ),
        ),
      );

  Widget _dayButton(DateTime date, int index) {
    final isSelected = DateUtils.isSameDay(date, selected);
    final hasVisits =
        visits.any((v) => DateUtils.isSameDay(v.start, date));
    final color = isSelected ? Colors.white : CalmColors.textSecondary;
    TextStyle style(double size) => GoogleFonts.inter(
          fontSize: size,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: color,
        );

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(date),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFA9C4F5)
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? CalmColors.primary
                        // El fin de semana va en gris.
                        : index >= 5
                            ? CalmColors.emptyBar
                            : CalmColors.tint,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_letters[index],
                          textScaler: TextScaler.noScaling, style: style(11)),
                      Text('${date.day}',
                          textScaler: TextScaler.noScaling, style: style(12.5)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasVisits ? CalmColors.primary : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hora con su periodo en dos líneas.
class _Clock extends StatelessWidget {
  const _Clock(this.time, {this.color});

  final DateTime time;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = time12(time);
    final space = text.indexOf(' ');

    return SizedBox(
      width: _timeWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text.substring(0, space),
            style: patientTitle(size: 15, weight: FontWeight.w700)
                .copyWith(
                  color: color,
                  height: 1.1,
                ),
          ),
          Text(
            text.substring(space + 1),
            style: patientSubtitle(size: 12).copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({super.key, required this.time, required this.child});

  final DateTime time;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Align(alignment: Alignment.topLeft, child: _Clock(time)),
          ),
          Container(width: 2, color: CalmColors.border),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: patientGap),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Marca de la hora actual.
class _NowLine extends StatelessWidget {
  const _NowLine(this.now);

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: patientGap),
      child: Row(
        children: [
          _Clock(now, color: CalmColors.primary),
          Transform.translate(
            offset: const Offset(-5, 0),
            child: Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                  color: CalmColors.primary, shape: BoxShape.circle),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(-5, 0),
              child: Container(height: 2, color: CalmColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _FreeSlot extends StatelessWidget {
  const _FreeSlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DashedBox(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
                color: CalmColors.tint, shape: BoxShape.circle),
            child: const CalmIcon('mas', size: 18),
          ),
          const SizedBox(width: 10),
          Text('Disponible',
              style: patientTitle(size: 15)
                  .copyWith(color: CalmColors.primary)),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final isPast = visit.isPast(DateTime.now());
    final hasLink = '${visit.data['meetingUrl'] ?? ''}'.isNotEmpty;
    void open(String name) =>
        showSessionSheet(context, visit: visit, name: name);

    return PatientBuilder(
      id: visit.patientId,
      name: visit.patientName,
      builder: (context, name, photoUrl) => PatientCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(patientRadius),
            onTap: () => open(name),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ProfileAvatar(name: name, photoUrl: photoUrl, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: patientTitle(size: 15, weight: FontWeight.w700)),
                        Text(visit.summary,
                            style: patientSubtitle(size: 13)),
                        if (!isPast && !hasLink)
                          Text('Sin link de videollamada',
                              style: patientSubtitle(size: 12)
                                  .copyWith(color: CalmColors.errorText)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            VisitPill(
                                isPast: isPast, noShow: visit.noShow),
                            const Spacer(),
                            PatientButton(
                              label: 'Ver perfil',
                              compact: true,
                              onPressed: () => openPatient(
                                  context, visit.patientId, name),
                            ),
                          ],
                        ),
                      ],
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

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => CalmStateCard(
        icon: 'agenda',
        text: text,
        action: action,
        onAction: onAction,
      );
}
