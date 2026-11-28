import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/psychologist_model.dart';
import '../../models/appointment_model.dart';
import '../../repositories/appointment_repository.dart';
import '../availability/manage_availability_screen.dart' show ScheduleSlot;
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_toast.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/patient_card.dart';

class ScheduleAppointmentScreen extends StatefulWidget {
  final PsychologistModel psychologist;

  const ScheduleAppointmentScreen({super.key, required this.psychologist});

  @override
  State<ScheduleAppointmentScreen> createState() => _ScheduleAppointmentScreenState();
}

class _ScheduleAppointmentScreenState extends State<ScheduleAppointmentScreen> {
  final AppointmentRepository _repo = AppointmentRepository();
  
  List<ScheduleSlot> _allSlots = [];
  Set<String> _occupiedSlots = {};
  
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1)); // start tomorrow
  ScheduleSlot? _selectedSlot;
  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;

  late List<DateTime> _availableDates;

  @override
  void initState() {
    super.initState();
    _generateDates();
    _loadData();
  }

  void _generateDates() {
    final now = DateTime.now();
    _availableDates =
        List.generate(30, (i) => now.add(Duration(days: i + 1)));
    if (_availableDates.isNotEmpty) {
      _selectedDate = _availableDates.first;
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      _allSlots = await _repo.getPsychologistSlots(widget.psychologist.id);
    } catch (e) {
      debugPrint('No se pudieron cargar los horarios: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
      return;
    }
    if (mounted) await _loadOccupiedSlots();
  }

  Future<void> _loadOccupiedSlots() async {
    final date = _selectedDate;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final occupied = await _repo.getOccupiedSlots(widget.psychologist.id,
          DateFormat('yyyy-MM-dd').format(date), _allSlots);
      // Si mientras tanto se eligió otro día, esta respuesta ya no sirve.
      if (!mounted || date != _selectedDate) return;
      setState(() {
        _occupiedSlots = occupied;
        _loading = false;
      });
    } catch (e) {
      debugPrint('No se pudieron consultar los turnos: $e');
      if (!mounted || date != _selectedDate) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  String _getWeekdayName(int weekday) {
    switch (weekday) {
      case 1: return 'Lunes';
      case 2: return 'Martes';
      case 3: return 'Miercoles';
      case 4: return 'Jueves';
      case 5: return 'Viernes';
      case 6: return 'Sabado';
      case 7: return 'Domingo';
      default: return '';
    }
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
      // La hora elegida era del otro día.
      _selectedSlot = null;
    });
    _loadOccupiedSlots();
  }

  /// "Viernes 28 de noviembre · 10:00 a. m.".
  static String _summary(String date, String startTime) {
    final start = appointmentTime({'date': date, 'startTime': startTime});
    if (start == null) return '$date · $startTime';
    return '${longWeekdays[start.weekday - 1]} ${start.day} de '
        '${monthNames[start.month - 1].toLowerCase()} · ${time12(start)}';
  }

  Future<void> _confirmAppointment() async {
    final slot = _selectedSlot;
    if (slot == null || _saving) return;
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showCalmToast(
        context,
        'Debes iniciar sesión para agendar',
        kind: CalmToastKind.error,
      );
      return;
    }

    setState(() => _saving = true);

    try {
      // Get patient name
      String patientName = 'Paciente';
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        patientName = userDoc.data()?['name'] ?? 'Paciente';
      }

      // El precio vigente, para que cambiarlo no altere citas ya hechas.
      final psychologist = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.psychologist.id)
          .get();
      final price = psychologist.data()?['pricePerSession'] as num?;

      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

      // Se comprueba otra vez: alguien pudo reservar el turno entretanto.
      final occupied = await _repo.getOccupiedSlots(
          widget.psychologist.id, dateStr, _allSlots);
      if (occupied.contains(slot.id)) {
        if (!mounted) return;
        setState(() {
          _occupiedSlots = occupied;
          _selectedSlot = null;
        });
        showCalmToast(
          context,
          'Ese horario ya fue reservado',
          message: 'Elige otro, por favor.',
          kind: CalmToastKind.error,
        );
        return;
      }

      final appointment = AppointmentModel(
        id: '', // Firestore will auto-generate
        psychologistId: widget.psychologist.id,
        psychologistName: widget.psychologist.name,
        patientId: user.uid,
        patientName: patientName,
        slotId: slot.id,
        date: dateStr,
        startTime: slot.startTime,
        endTime: slot.endTime,
        status: 'scheduled',
        createdAt: DateTime.now(),
        // El enlace lo pone el psicólogo desde Citas.
        price: price,
      );

      await _repo.createAppointment(appointment);

      if (mounted) {
        showCalmToast(
          context,
          '¡Cita agendada!',
          message: _summary(dateStr, appointment.startTime),
        );
        Navigator.pop(context); // Go back to detail
      }
    } catch (e) {
      if (mounted) {
        debugPrint('No se pudo agendar: $e');
        showCalmToast(
          context,
          'No se pudo agendar la cita',
          message: 'Inténtalo de nuevo.',
          kind: CalmToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayName = _getWeekdayName(_selectedDate.weekday);
    final daySlots = _allSlots.where((s) => s.day.toLowerCase() == dayName.toLowerCase()).toList();
    daySlots.sort((a, b) => a.startTime.compareTo(b.startTime));
    final side = calmSide(context);

    return Scaffold(
      backgroundColor: CalmColors.background,
      // El botón queda siempre a la vista.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(side, CalmSpace.sm, side, CalmSpace.md),
          child: AuthPrimaryButton(
            label: 'Confirmar cita',
            loadingLabel: 'Agendando',
            showArrow: false,
            isLoading: _saving,
            onPressed: (_selectedSlot == null || _saving)
                ? null
                : _confirmAppointment,
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, CalmSpace.md, side, CalmSpace.lg),
          children: [
            const CalmHeader(eyebrow: 'Reserva', title: 'Agendar cita'),
            const SizedBox(height: CalmSpace.lg),
            _psychologistCard(),
            const SizedBox(height: CalmSpace.lg),
            Text('Selecciona una fecha', style: CalmType.heading),
            const SizedBox(height: CalmSpace.md),
            _dates(),
            const SizedBox(height: CalmSpace.lg),
            Text('Selecciona una hora', style: CalmType.heading),
            const SizedBox(height: CalmSpace.md),
            if (_loading)
              const CalmSkeletonList(rows: 2)
            else if (_loadFailed)
              CalmStateCard(
                icon: 'reloj',
                text: 'No se pudieron cargar los horarios.',
                action: 'Reintentar',
                onAction: _loadData,
              )
            else if (daySlots.isEmpty)
              const CalmStateCard(
                icon: 'reloj',
                text: 'El psicólogo no tiene horarios este día.',
              )
            else
              _times(daySlots),
          ],
        ),
      ),
    );
  }

  Widget _psychologistCard() {
    final psychologist = widget.psychologist;
    final price = psychologist.pricePerSession;

    return PatientCard(
      child: Row(
        children: [
          ProfileAvatar(
            name: psychologist.name,
            photoUrl: psychologist.photoUrl,
            size: 56,
          ),
          const SizedBox(width: CalmSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(psychologist.name, style: CalmType.heading),
                Text(psychologist.specialty, style: CalmType.body),
              ],
            ),
          ),
          if (price != null)
            CalmPill('\$${price.toInt()}', tone: CalmTone.scheduled),
        ],
      ),
    );
  }

  Widget _dates() {
    return SizedBox(
      height: 92,
      // Con ratón también se puede arrastrar (web y escritorio).
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _availableDates.length,
          separatorBuilder: (_, __) => const SizedBox(width: CalmSpace.sm),
          itemBuilder: (context, index) {
            final date = _availableDates[index];
            final isSelected = date.day == _selectedDate.day &&
                date.month == _selectedDate.month;
            final color = isSelected ? Colors.white : CalmColors.text;
            final soft =
                isSelected ? CalmColors.onHeroSoft : CalmColors.textFaint;

            return Semantics(
              button: true,
              selected: isSelected,
              child: Pressable(
                scale: 0.95,
                child: GestureDetector(
                  onTap: () => _onDateSelected(date),
                  child: AnimatedContainer(
                    duration: CalmMotion.quick,
                    curve: CalmMotion.ease,
                    width: 62,
                    decoration: BoxDecoration(
                      color: isSelected ? null : Colors.white,
                      gradient: isSelected ? calmPrimaryGradient : null,
                      borderRadius:
                          BorderRadius.circular(CalmRadius.moodTile),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : CalmColors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(shortWeekdays[date.weekday - 1],
                            textScaler: TextScaler.noScaling,
                            style: CalmType.caption.copyWith(color: soft)),
                        Text('${date.day}',
                            textScaler: TextScaler.noScaling,
                            style: CalmType.title.copyWith(
                              fontSize: 22,
                              color: color,
                            )),
                        Text(shortMonths[date.month - 1],
                            textScaler: TextScaler.noScaling,
                            style: CalmType.caption.copyWith(color: soft)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _times(List<ScheduleSlot> daySlots) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Tres por fila; dos en pantallas muy angostas.
        final columns = constraints.maxWidth < 300 ? 2 : 3;
        final width =
            (constraints.maxWidth - CalmSpace.sm * (columns - 1)) / columns;

        return Wrap(
          spacing: CalmSpace.sm,
          runSpacing: CalmSpace.sm,
          children: [
            for (final slot in daySlots) _time(slot, width),
          ],
        );
      },
    );
  }

  Widget _time(ScheduleSlot slot, double width) {
    final isOccupied = _occupiedSlots.contains(slot.id);
    final isSelected = _selectedSlot?.id == slot.id;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: !isOccupied,
      child: Pressable(
        scale: isOccupied ? 1 : 0.95,
        child: GestureDetector(
          onTap: isOccupied
              ? null
              : () => setState(() => _selectedSlot = slot),
          child: AnimatedContainer(
            duration: CalmMotion.quick,
            curve: CalmMotion.ease,
            width: width,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isOccupied
                  ? const Color(0xFFEDF1F8)
                  : isSelected
                      ? null
                      : Colors.white,
              gradient:
                  isSelected && !isOccupied ? calmPrimaryGradient : null,
              borderRadius: BorderRadius.circular(CalmRadius.field),
              border: Border.all(
                color: isSelected || isOccupied
                    ? Colors.transparent
                    : CalmColors.border,
              ),
            ),
            child: Text(
              slot.startTime,
              style: CalmType.label.copyWith(
                fontSize: 14,
                color: isOccupied
                    ? const Color(0xFFB9C4D6)
                    : isSelected
                        ? Colors.white
                        : CalmColors.primary,
                decoration: isOccupied ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
