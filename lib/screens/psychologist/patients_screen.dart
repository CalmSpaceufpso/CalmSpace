// "Mis pacientes" (según la captura del diseño). Son las personas con alguna
// cita agendada con el psicólogo.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/profile_avatar.dart';
import '../mood/mood_faces.dart';
import '../patient/patient_card.dart';
import 'psych_data.dart';
import 'psych_widgets.dart';
import '../../widgets/calm_ui.dart';

enum PatientFilter {
  all('Todos'),
  lowMood('Ánimo bajo'),
  noVisit('Sin cita próxima'),
  fresh('Nuevos');

  const PatientFilter(this.label);

  final String label;
}

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({
    super.key,
    required this.uid,
    this.initialFilter = PatientFilter.all,
  });

  final String uid;
  final PatientFilter initialFilter;

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  late final Stream<List<Visit>> _visits = psychologistVisits(widget.uid);
  late PatientFilter _filter = widget.initialFilter;
  String _query = '';

  /// Sin distinguir mayúsculas ni tildes.
  static String _plain(String text) {
    var result = text.toLowerCase();
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Visit>>(
          stream: _visits,
          builder: (context, snapshot) {
            final patients = patientsFrom(snapshot.data ?? const []);
            return MoodSummaries(
              ids: [for (final p in patients) p.id],
              builder: (context, moods, loadingMoods) => ListView(
                padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
                children: [
                  _header(snapshot.hasData ? patients.length : null),
                  const SizedBox(height: 16),
                  CalmSearchField(
                    hint: 'Buscar paciente',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 14),
                  _filters(),
                  const SizedBox(height: 16),
                  Reveal(
                    child: _content(
                        snapshot, patients, moods, loadingMoods),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(int? count) {
    return Row(
      children: [
        const CalmBackButton(),
        const SizedBox(width: 14),
        const Flexible(
          child: PsychTitle(eyebrow: 'Tu consulta', title: 'Mis pacientes'),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: CalmColors.tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CalmColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _filters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in PatientFilter.values) ...[
            if (filter.index > 0) const SizedBox(width: 10),
            CalmFilterChip(
              label: filter.label,
              selected: filter == _filter,
              onTap: () => setState(() => _filter = filter),
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(
    AsyncSnapshot<List<Visit>> snapshot,
    List<Patient> patients,
    Map<String, MoodSummary> moods,
    bool loadingMoods,
  ) {
    if (snapshot.hasError) {
      debugPrint('No se pudieron cargar los pacientes: ${snapshot.error}');
      return const _Message('No se pudieron cargar tus pacientes.');
    }
    if (!snapshot.hasData ||
        (_filter == PatientFilter.lowMood && loadingMoods)) {
      return CalmSkeletonList(rows: 5);
    }
    if (patients.isEmpty) {
      return const _Message(
          'Cuando un paciente agende una cita contigo aparecerá aquí.');
    }

    final now = DateTime.now();
    final query = _plain(_query.trim());
    final shown = [
      for (final p in patients)
        if ((query.isEmpty || _plain(p.name).contains(query)) &&
            switch (_filter) {
              PatientFilter.all => true,
              PatientFilter.lowMood => moods[p.id]?.isLow ?? false,
              PatientFilter.noVisit => p.nextVisit(now) == null,
              PatientFilter.fresh => p.isNew(now),
            })
          p,
    ];
    if (shown.isEmpty) {
      return const _Message('Ningún paciente coincide.');
    }

    return PatientCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, patient) in shown.indexed) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  indent: patientPadding * 2 + 52,
                  endIndent: patientPadding,
                  color: CalmColors.border,
                ),
              _PatientRow(
                key: ValueKey(patient.id),
                patient: patient,
                mood: moods[patient.id],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PatientRow extends StatelessWidget {
  const _PatientRow({super.key, required this.patient, required this.mood});

  final Patient patient;
  final MoodSummary? mood;

  /// "Próxima cita: Mié 12", con el mes si no es el actual.
  String _next(DateTime now) {
    final start = patient.nextVisit(now)?.start;
    if (start == null) return 'Sin cita próxima';
    final month = start.month == now.month && start.year == now.year
        ? ''
        : ' ${shortMonths[start.month - 1].toLowerCase()}';
    return 'Próxima cita: ${shortWeekdays[start.weekday - 1]} '
        '${start.day}$month';
  }

  @override
  Widget build(BuildContext context) {
    return PatientBuilder(
      id: patient.id,
      name: patient.name,
      builder: (context, name, photoUrl) => InkWell(
        onTap: () => openPatient(context, patient.id, name),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: patientPadding, vertical: 11),
          child: Row(
            children: [
              ProfileAvatar(name: name, photoUrl: photoUrl, size: 52),
              const SizedBox(width: patientPadding),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: patientTitle(size: 15, weight: FontWeight.w700),
                          ),
                        ),
                        if (mood?.isLow ?? false) ...[
                          const SizedBox(width: 8),
                          Semantics(
                            label: 'Ánimo bajo',
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: CalmColors.coral,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(_next(DateTime.now()),
                        style: patientSubtitle(size: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _MoodTile(mood?.last),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded,
                  color: CalmColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carita del último registro de la semana; un guion si no hay.
class _MoodTile extends StatelessWidget {
  const _MoodTile(this.value);

  final int? value;

  @override
  Widget build(BuildContext context) {
    final index = value;
    final valid = index != null && index >= 0 && index < moodFaces.length;

    return Semantics(
      label: valid ? 'Último ánimo' : 'Sin registros esta semana',
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: valid ? moodFaces[index].background : CalmColors.fill2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: valid
            ? MoodFaceIcon(index, size: 40)
            : Text('–',
                style: patientSubtitle()
                    .copyWith(color: CalmColors.textFaint)),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      CalmStateCard(icon: 'perfil', text: text);
}
