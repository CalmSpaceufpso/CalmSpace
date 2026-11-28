// Hojas de "Mis horarios": editar una franja y copiar a otros días.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/patient_card.dart';
import 'availability_plan.dart';

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: child,
      ),
    );

/// Pide el inicio y el fin de una franja que no se cruce con [others].
Future<TimeRange?> showRangeSheet(
  BuildContext context, {
  required TimeRange? initial,
  required List<TimeRange> others,
  required int sessionMinutes,
}) =>
    _sheet<TimeRange>(
      context,
      _RangeForm(
        initial: initial,
        others: others,
        sessionMinutes: sessionMinutes,
      ),
    );

/// Pide a qué días copiar; devuelve sus posiciones.
Future<Set<int>?> showCopySheet(
  BuildContext context, {
  required String from,
  required Map<int, String> days,
}) =>
    _sheet<Set<int>>(context, _CopyForm(from: from, days: days));

class _RangeForm extends StatefulWidget {
  const _RangeForm({
    required this.initial,
    required this.others,
    required this.sessionMinutes,
  });

  final TimeRange? initial;
  final List<TimeRange> others;
  final int sessionMinutes;

  @override
  State<_RangeForm> createState() => _RangeFormState();
}

class _RangeFormState extends State<_RangeForm> {
  late int _start = widget.initial?.start ?? 9 * 60;
  late int _end = widget.initial?.end ?? 12 * 60;
  String? _error;

  void _accept() {
    final range = TimeRange(_start, _end);
    final error = _end <= _start
        ? 'La hora final debe ser posterior a la inicial.'
        : _end - _start < widget.sessionMinutes
            ? 'La franja debe durar al menos ${widget.sessionMinutes} minutos.'
            : widget.others.any(range.overlaps)
                ? 'Se cruza con otra franja de este día.'
                : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, range);
  }

  /// Cada media hora de 06:00 a 23:00, más el valor actual si es otro.
  List<int> _options(int current) => {
        for (var m = 6 * 60; m <= 23 * 60; m += 30) m,
        current,
      }.toList()
        ..sort();

  Widget _picker(String label, int value, ValueChanged<int> onChanged) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: patientTitle(size: 13)
                  .copyWith(color: CalmColors.textSecondary)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: CalmColors.fill,
              borderRadius: BorderRadius.circular(CalmRadius.field),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: value,
                isExpanded: true,
                menuMaxHeight: 320,
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(CalmRadius.field),
                style:
                    GoogleFonts.inter(fontSize: 15, color: CalmColors.text),
                items: [
                  for (final m in _options(value))
                    DropdownMenuItem(value: m, child: Text(clockOf(m))),
                ],
                onChanged: (m) {
                  if (m == null) return;
                  setState(() {
                    _error = null;
                    onChanged(m);
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.initial == null ? 'Nueva franja' : 'Editar franja',
            style: patientTitle()),
        const SizedBox(height: 14),
        Row(
          children: [
            _picker('Desde', _start, (m) => _start = m),
            const SizedBox(width: 12),
            _picker('Hasta', _end, (m) => _end = m),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!,
              style:
                  patientSubtitle(size: 13).copyWith(color: CalmColors.errorText)),
        ],
        const SizedBox(height: 18),
        AuthPrimaryButton(
          label: 'Listo',
          showArrow: false,
          onPressed: _accept,
        ),
      ],
    );
  }
}

class _CopyForm extends StatefulWidget {
  const _CopyForm({required this.from, required this.days});

  final String from;
  final Map<int, String> days;

  @override
  State<_CopyForm> createState() => _CopyFormState();
}

class _CopyFormState extends State<_CopyForm> {
  final Set<int> _chosen = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Copiar el horario del ${widget.from.toLowerCase()}',
            style: patientTitle()),
        Text('Reemplaza las franjas de los días que marques.',
            style: patientSubtitle(size: 13)),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final day in widget.days.entries)
                CheckboxListTile(
                  value: _chosen.contains(day.key),
                  activeColor: CalmColors.primary,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(day.value, style: patientTitle(size: 15)),
                  onChanged: (on) => setState(() {
                    on == true
                        ? _chosen.add(day.key)
                        : _chosen.remove(day.key);
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AuthPrimaryButton(
          label: 'Copiar',
          showArrow: false,
          onPressed:
              _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen),
        ),
      ],
    );
  }
}
