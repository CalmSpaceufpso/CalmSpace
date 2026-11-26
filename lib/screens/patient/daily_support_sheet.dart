// Hoja inferior de "Apoyo diario" (según la captura del diseño).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/mood_reminders.dart';
import '../../services/support_messages.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/calm_icon.dart';
import '../auth/widgets/auth_widgets.dart';
import 'patient_card.dart';

/// Abre la hoja; devuelve las preferencias al pulsar "Guardar".
Future<DailySupport?> showDailySupportSheet(
  BuildContext context,
  DailySupport initial,
) =>
    showModalBottomSheet<DailySupport>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      builder: (_) => _DailySupportSheet(initial: initial),
    );

/// Interruptor de la guía: 64 x 36.
class CalmSwitch extends StatelessWidget {
  const CalmSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 36,
      child: FittedBox(
        child: Semantics(
          label: label,
          child: Switch(
            value: value,
            activeTrackColor: CalmColors.primary,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

// Iconos de Flutter: no hay equivalentes propios para estos temas.
const Map<String, IconData> _topicIcons = {
  'Ansiedad': Icons.waves_rounded,
  'Depresión': Icons.sentiment_neutral_rounded,
  'Estrés': Icons.bolt_outlined,
  'Autoestima': Icons.favorite_border_rounded,
  'Duelo': Icons.heart_broken_outlined,
  'General': Icons.more_horiz_rounded,
};

class _DailySupportSheet extends StatefulWidget {
  const _DailySupportSheet({required this.initial});

  final DailySupport initial;

  @override
  State<_DailySupportSheet> createState() => _DailySupportSheetState();
}

class _DailySupportSheetState extends State<_DailySupportSheet> {
  late DailySupport _value = widget.initial;

  void _update(DailySupport value) => setState(() => _value = value);

  @override
  Widget build(BuildContext context) {
    // Activado necesita al menos un momento.
    final canSave = !_value.enabled || _value.count > 0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          21, 10, 21, 20 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD5DDEA),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Apoyo diario',
              style: patientTitle(size: 21)
                  .copyWith(fontWeight: FontWeight.w700)),
          Text('Recibe mensajes cortos para cuidarte durante el día',
              style: patientSubtitle(size: 13)),
          if (!MoodReminders.isSupported) ...[
            const SizedBox(height: 6),
            Text(
              'En este dispositivo se guarda tu elección; las notificaciones '
              'llegan en la app del móvil.',
              style: patientSubtitle(size: 12)
                  .copyWith(color: CalmColors.textFaint),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              const PatientIconBox(icon: 'campana', size: 52),
              const SizedBox(width: 16),
              Expanded(
                child: Text('Recibir mensajes',
                    style: GoogleFonts.inter(
                        fontSize: 15, color: CalmColors.text)),
              ),
              const SizedBox(width: 8),
              CalmSwitch(
                label: 'Recibir mensajes',
                value: _value.enabled,
                onChanged: (on) => _update(_value.copyWith(enabled: on)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: CalmColors.border),
          const SizedBox(height: 16),
          Text('¿Qué necesitas hoy?', style: patientTitle(size: 17)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final topic in supportTopics)
                CalmFilterChip(
                  label: topic,
                  icon: _topicIcons[topic],
                  selected: _value.topic == topic,
                  onTap: () => _update(_value.copyWith(topic: topic)),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text('¿Cuándo?', style: patientTitle(size: 17)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MomentTile(
                  icon: 'sol',
                  label: 'Mañana',
                  hint: '8:00 a. m.',
                  selected: _value.morning,
                  onTap: () => _update(
                      _value.copyWith(morning: !_value.morning)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _MomentTile(
                  icon: 'atardecer',
                  label: 'Tarde',
                  hint: '4:00 p. m.',
                  selected: _value.afternoon,
                  onTap: () => _update(
                      _value.copyWith(afternoon: !_value.afternoon)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _MomentTile(
                  icon: 'luna',
                  label: 'Noche',
                  hint: '8:00 p. m.',
                  selected: _value.night,
                  onTap: () =>
                      _update(_value.copyWith(night: !_value.night)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Summary(value: _value),
          const SizedBox(height: 16),
          AuthPrimaryButton(
            label: 'Guardar',
            showArrow: false,
            onPressed: canSave ? () => Navigator.pop(context, _value) : null,
          ),
        ],
      ),
    );
  }
}

class _MomentTile extends StatelessWidget {
  const _MomentTile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;

  /// Hora, para lectores de pantalla y al mantener pulsado.
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CalmRadius.field);

    return Semantics(
      button: true,
      selected: selected,
      hint: hint,
      child: Tooltip(
        message: hint,
        child: Material(
          color: selected ? CalmColors.tint : CalmColors.fill2,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? CalmColors.primary : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: SizedBox(
              height: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CalmIcon(icon, size: 28, active: selected),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: CalmColors.text),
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

class _Summary extends StatelessWidget {
  const _Summary({required this.value});

  final DailySupport value;

  @override
  Widget build(BuildContext context) {
    final count = value.count;
    final text = !value.enabled
        ? 'No recibirás mensajes'
        : count == 0
            ? 'Elige al menos un momento'
            : 'Recibirás $count ${count == 1 ? 'mensaje' : 'mensajes'} al día';

    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: CalmColors.fill2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CalmIcon('campana', size: 19),
          const SizedBox(width: 8),
          Flexible(child: Text(text, style: patientSubtitle(size: 13))),
        ],
      ),
    );
  }
}
