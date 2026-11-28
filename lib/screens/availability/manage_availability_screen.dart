// "Mis horarios" del psicólogo (según la captura del diseño).
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/dashed_box.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/daily_support_sheet.dart' show CalmSwitch;
import '../patient/patient_card.dart';
import '../psychologist/psych_widgets.dart';
import 'availability_plan.dart';
import 'availability_sheets.dart';
import '../../widgets/calm_ui.dart';

export 'availability_plan.dart' show ScheduleSlot;

// ── REPOSITORY ───────────────────────────────────────────────────────────────

class AvailabilityRepository {
  AvailabilityRepository({
    required String psychologistId,
    FirebaseFirestore? firestore,
  })  : _psychologistId = psychologistId,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final String _psychologistId;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _availabilityDoc => _firestore
      .collection('psychologists')
      .doc(_psychologistId)
      .collection('settings')
      .doc('availability');

  Stream<WeekPlan> plan() => _availabilityDoc
      .snapshots()
      .map((snapshot) => WeekPlan.fromData(snapshot.data()));

  Future<void> savePlan(WeekPlan plan) {
    return _availabilityDoc.set({
      'psychologistId': _psychologistId,
      'slots': plan.slots().map((slot) => slot.toMap()).toList(),
      'ranges': plan.rangeMaps(),
      'sessionMinutes': plan.sessionMinutes,
      'breakMinutes': plan.breakMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

// ── SCREEN ───────────────────────────────────────────────────────────────────

class ManageAvailabilityScreen extends StatefulWidget {
  const ManageAvailabilityScreen({
    super.key,
    required this.firestoreReady,
    this.psychologistId = 'psicologo-demo',
  });

  static const routeName = '/availability';

  final bool firestoreReady;
  final String psychologistId;

  @override
  State<ManageAvailabilityScreen> createState() =>
      _ManageAvailabilityScreenState();
}

class _ManageAvailabilityScreenState extends State<ManageAvailabilityScreen> {
  static const _titles = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
  ];
  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  AvailabilityRepository? _repository;
  StreamSubscription<WeekPlan>? _subscription;

  /// Nulo mientras carga: así no se puede guardar encima de lo que hay.
  WeekPlan? _plan;
  bool _loadFailed = false;
  bool _isSaving = false;
  String? _errorMessage;
  int _day = 0;

  /// Franjas de los días apagados, para recuperarlas al encenderlos.
  final Map<String, List<TimeRange>> _switchedOff = {};

  @override
  void initState() {
    super.initState();
    if (widget.firestoreReady) {
      _repository =
          AvailabilityRepository(psychologistId: widget.psychologistId);
      _load();
    } else {
      _plan = WeekPlan();
    }
  }

  void _load() {
    _subscription?.cancel();
    _subscription = _repository!.plan().listen(
      (plan) {
        // Solo la primera vez, para no pisar cambios sin guardar.
        if (mounted && _plan == null) setState(() => _plan = plan);
      },
      onError: (Object e) {
        debugPrint('No se pudo cargar la disponibilidad: $e');
        if (mounted) setState(() => _loadFailed = true);
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // ── ACTIONS ───────────────────────────────────────────────────────────────

  String get _key => availabilityDays[_day];

  List<TimeRange> get _ranges => _plan?.ranges[_key] ?? const [];

  void _change(VoidCallback change) => setState(() {
        _errorMessage = null;
        change();
      });

  void _setRanges(String day, List<TimeRange> ranges) {
    if (ranges.isEmpty) {
      _plan!.ranges.remove(day);
    } else {
      _plan!.ranges[day] = ranges..sort((a, b) => a.start.compareTo(b.start));
    }
  }

  void _toggleDay(bool on) => _change(() {
        if (on) {
          _setRanges(
            _key,
            [...?_switchedOff[_key]].isEmpty
                ? [const TimeRange(9 * 60, 12 * 60)]
                : [..._switchedOff[_key]!],
          );
        } else {
          _switchedOff[_key] = [..._ranges];
          _setRanges(_key, []);
        }
      });

  /// Añade una franja o cambia la de la posición [index].
  Future<void> _editRange([int? index]) async {
    final day = _key;
    final others = [
      for (final (i, range) in _ranges.indexed)
        if (i != index) range,
    ];
    final range = await showRangeSheet(
      context,
      initial: index == null ? null : _ranges[index],
      others: others,
      sessionMinutes: _plan!.sessionMinutes,
    );
    if (range != null && mounted) {
      _change(() => _setRanges(day, [...others, range]));
    }
  }

  void _removeRange(int index) => _change(() {
        _setRanges(_key, [..._ranges]..removeAt(index));
      });

  Future<void> _copy() async {
    if (_ranges.isEmpty) {
      showCalmToast(
        context,
        'Primero añade una franja a este día.',
        kind: CalmToastKind.info,
      );
      return;
    }
    final source = _day;
    final targets = await showCopySheet(
      context,
      from: _titles[source],
      days: {
        for (var i = 0; i < 7; i++)
          if (i != source) i: _titles[i],
      },
    );
    if (targets == null || targets.isEmpty || !mounted) return;
    _change(() {
      final ranges = [..._plan!.ranges[availabilityDays[source]]!];
      for (final i in targets) {
        _setRanges(availabilityDays[i], [...ranges]);
      }
    });
    showCalmToast(
      context,
      'Horario copiado',
      message: 'Pulsa "Guardar horarios" para conservarlo.',
    );
  }

  Future<void> _save() async {
    final plan = _plan;
    if (plan == null || _isSaving) return;
    final slots = plan.slots();

    if (slots.isEmpty) {
      setState(
          () => _errorMessage = 'Selecciona al menos un horario disponible.');
      return;
    }

    if (!widget.firestoreReady || _repository == null) {
      setState(() => _errorMessage = 'Firebase no está configurado.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await _repository!.savePlan(plan);
      if (!mounted) return;
      showCalmToast(
        context,
        '¡Horarios guardados!',
        message: slots.length == 1
            ? '1 turno disponible a la semana.'
            : '${slots.length} turnos disponibles a la semana.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(
          () => _errorMessage = 'No se pudieron guardar. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);
    final plan = _plan;

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              const SizedBox(height: 18),
              if (plan == null)
                _loading()
              else ...[
                _daySelector(plan),
                const SizedBox(height: 16),
                _dayCard(plan),
                const SizedBox(height: patientGap),
                _sessionCard(plan),
                const SizedBox(height: patientGap),
                _copyCard(),
                if (_errorMessage != null) ...[
                  const SizedBox(height: patientGap),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: patientSubtitle(size: 13)
                        .copyWith(color: CalmColors.errorText),
                  ),
                ],
                const SizedBox(height: 18),
                AuthPrimaryButton(
                  label: 'Guardar horarios',
                  loadingLabel: 'Guardando',
                  showArrow: false,
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _save,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    const title =
        PsychTitle(eyebrow: 'Disponibilidad', title: 'Mis horarios');
    // Solo hay botón de volver cuando la pantalla se abrió encima de otra.
    if (!(ModalRoute.of(context)?.canPop ?? false)) return title;
    return Row(
      children: [
        const CalmBackButton(),
        const SizedBox(width: 12),
        const Expanded(child: title),
      ],
    );
  }

  Widget _loading() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: _loadFailed
            ? Column(
                children: [
                  Text('No se pudieron cargar tus horarios.',
                      textAlign: TextAlign.center, style: patientSubtitle()),
                  const SizedBox(height: 12),
                  PatientButton(
                    label: 'Reintentar',
                    onPressed: () {
                      setState(() => _loadFailed = false);
                      _load();
                    },
                  ),
                ],
              )
            : const CircularProgressIndicator(color: CalmColors.primary),
      ),
    );
  }

  /// Siete círculos: azules los días con franjas y con anillo el elegido.
  Widget _daySelector(WeekPlan plan) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == _day,
              label: _titles[i],
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _change(() => _day = i),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _dayCircle(
                      _letters[i],
                      active: plan.ranges.containsKey(availabilityDays[i]),
                      selected: i == _day,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dayCircle(String letter,
      {required bool active, required bool selected}) {
    return Container(
      width: 46,
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? const Color(0xFFA9C4F5) : Colors.transparent,
          width: 2,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? CalmColors.primary : CalmColors.emptyBar,
        ),
        child: Center(
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: patientTitle(size: 15, weight: FontWeight.w700)
                .copyWith(
                  color: active ? Colors.white : CalmColors.textFaint,
                ),
          ),
        ),
      ),
    );
  }

  Widget _dayCard(WeekPlan plan) {
    final active = _ranges.isNotEmpty;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _titles[_day],
                    style: patientTitle(size: 19, weight: FontWeight.w700),
                  ),
                ),
              ),
              Text('Día disponible', style: patientSubtitle(size: 13)),
              const SizedBox(width: 8),
              CalmSwitch(
                label: 'Día disponible',
                value: active,
                onChanged: _toggleDay,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!active)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Sin horarios este día.', style: patientSubtitle()),
            ),
          for (final (index, range) in _ranges.indexed) ...[
            _rangeRow(index, range, plan.sessionMinutes),
            const SizedBox(height: 8),
          ],
          DashedBox(
            radius: CalmRadius.field,
            padding: const EdgeInsets.all(12),
            onTap: _editRange,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CalmIcon('mas', size: 20),
                const SizedBox(width: 6),
                Text('Añadir franja',
                    style: patientTitle(size: 14)
                        .copyWith(color: CalmColors.primary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rangeRow(int index, TimeRange range, int session) {
    final tooShort = range.end - range.start < session;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 2, 8),
      decoration: BoxDecoration(
        color: CalmColors.fill,
        borderRadius: BorderRadius.circular(CalmRadius.field),
      ),
      child: Row(
        children: [
          const PatientIconBox(icon: 'reloj'),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(range.label,
                    style: patientTitle(size: 15, weight: FontWeight.w700)),
                if (tooShort)
                  Text('No cabe ninguna sesión',
                      style: patientSubtitle(size: 12)
                          .copyWith(color: CalmColors.errorText)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar franja',
            icon: const CalmIcon('editar', size: 20),
            onPressed: () => _editRange(index),
          ),
          IconButton(
            tooltip: 'Eliminar franja',
            icon: const CalmIcon('papelera', size: 20, color: CalmColors.coral),
            onPressed: () => _removeRange(index),
          ),
        ],
      ),
    );
  }

  Widget _sessionCard(WeekPlan plan) {
    Widget step(String tooltip, IconData icon, int? value) => IconButton(
          tooltip: tooltip,
          style: IconButton.styleFrom(
            backgroundColor: CalmColors.fill2,
            foregroundColor: CalmColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CalmRadius.iconBox),
            ),
          ),
          icon: Icon(icon, size: 20),
          onPressed: value == null
              ? null
              : () => _change(() => plan.breakMinutes = value),
        );
    final pause = plan.breakMinutes;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Duración de la sesión', style: patientTitle(size: 16)),
          const SizedBox(height: 10),
          CalmSegmented(
            options: [for (final m in sessionOptions) '$m min'],
            selected: sessionOptions.indexOf(plan.sessionMinutes),
            onChanged: (i) =>
                _change(() => plan.sessionMinutes = sessionOptions[i]),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('Descanso entre sesiones',
                    style: patientTitle(size: 14)),
              ),
              // No hay un icono propio de restar.
              step('Menos descanso', Icons.remove_rounded,
                  pause <= 0 ? null : (pause - 5).clamp(0, 60)),
              SizedBox(
                width: 62,
                child: Text('$pause min',
                    textAlign: TextAlign.center, style: patientSubtitle()),
              ),
              step('Más descanso', Icons.add_rounded,
                  pause >= 60 ? null : (pause + 5).clamp(0, 60)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _copyCard() {
    return PatientCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _copy,
          borderRadius: BorderRadius.circular(patientRadius),
          child: Padding(
            padding: const EdgeInsets.all(patientPadding),
            child: Row(
              children: [
                // No hay un icono propio de copiar.
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: CalmColors.tint,
                    borderRadius: BorderRadius.circular(CalmRadius.iconBox),
                  ),
                  child: const Icon(Icons.copy_rounded,
                      size: 20, color: CalmColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Copiar este horario a otros días',
                      style: patientTitle(size: 14)),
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
