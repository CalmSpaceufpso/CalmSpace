// Acciones del psicólogo sobre una cita: enlace, asistencia, cancelación y
// nota.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/calm_ui.dart';
import '../auth/widgets/account_form.dart';
import '../auth/widgets/auth_widgets.dart';
import 'note_sheet.dart';
import 'psych_data.dart';
import 'psych_widgets.dart';

Future<void> showSessionSheet(
  BuildContext context, {
  required Visit visit,
  required String name,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      // La hoja usa el contexto de la pantalla para abrir lo siguiente.
      builder: (_) =>
          _SessionSheet(visit: visit, name: name, screen: context),
    );

class _SessionSheet extends StatefulWidget {
  const _SessionSheet({
    required this.visit,
    required this.name,
    required this.screen,
  });

  final Visit visit;
  final String name;
  final BuildContext screen;

  @override
  State<_SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends State<_SessionSheet> {
  late final TextEditingController _link = TextEditingController(
    text: widget.visit.data['meetingUrl'] as String? ?? '',
  );
  late bool _noShow = widget.visit.noShow;
  bool _saving = false;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore
      .instance
      .collection('appointments')
      .doc(widget.visit.id);

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _doc.update({'meetingUrl': _link.text.trim()});
      if (!mounted) return;
      showCalmToast(context, '¡Link guardado!');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('No se pudo guardar el link: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showCalmToast(context, 'No se pudo guardar el link',
          kind: CalmToastKind.error);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link.text.trim()));
    if (mounted) showCalmToast(context, 'Link copiado al portapapeles');
  }

  Future<void> _attendance(bool noShow) async {
    final before = _noShow;
    setState(() => _noShow = noShow);
    try {
      await _doc.update({'attendance': noShow ? 'no_show' : 'attended'});
      if (mounted) {
        showCalmToast(
          context,
          noShow ? 'Marcada como "No asistió"' : 'Marcada como realizada',
        );
      }
    } catch (e) {
      debugPrint('No se pudo marcar la asistencia: $e');
      if (!mounted) return;
      setState(() => _noShow = before);
      showCalmToast(context, 'No se pudo guardar la asistencia',
          kind: CalmToastKind.error);
    }
  }

  Future<void> _cancel() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      builder: (_) => _CancelForm(doc: _doc, uid: _uid, name: widget.name),
    );
    if (done == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final start = visit.start;
    final started = !start.isAfter(DateTime.now());

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 22, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.name, style: CalmType.title),
          Text(
            '${longWeekdays[start.weekday - 1]} ${start.day} de '
            '${monthNames[start.month - 1].toLowerCase()} · ${time12(start)}',
            style: CalmType.body,
          ),
          const SizedBox(height: 16),
          if (started) ...[
            Text('Asistencia', style: CalmType.label.copyWith(fontSize: 14)),
            const SizedBox(height: 8),
            CalmSegmented(
              options: const ['Realizada', 'No asistió'],
              selected: _noShow ? 1 : 0,
              onChanged: (i) => _attendance(i == 1),
            ),
            const SizedBox(height: 6),
            Text('Las inasistencias no suman ingresos.',
                style: CalmType.caption),
          ] else ...[
            Text('Link de videollamada',
                style: CalmType.label.copyWith(fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              autocorrect: false,
              style: GoogleFonts.inter(fontSize: 14, color: CalmColors.text),
              decoration: authInputDecoration(
                hint: 'https://meet.google.com/...',
                icon: const CalmIcon('video', size: 22),
                filled: true,
              ),
            ),
            const SizedBox(height: 14),
            AuthPrimaryButton(
              label: 'Guardar link',
              loadingLabel: 'Guardando',
              showArrow: false,
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _link,
              builder: (context, value, _) => TextButton(
                onPressed: value.text.trim().isEmpty ? null : _copy,
                child: const Text('Copiar link'),
              ),
            ),
          ],
          const Divider(height: 24),
          TextButton(
            onPressed: () => showNoteSheet(
              context,
              psychId: _uid,
              patientId: visit.patientId,
              appointmentId: visit.id,
            ),
            child: const Text('Agregar nota de la sesión'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openPatient(widget.screen, visit.patientId, widget.name);
            },
            child: const Text('Ver perfil del paciente'),
          ),
          if (!started)
            TextButton(
              onPressed: _cancel,
              style: TextButton.styleFrom(
                  foregroundColor: CalmTone.danger.foreground),
              child: const Text('Cancelar cita'),
            ),
        ],
      ),
    );
  }
}

/// Pide el motivo y cancela la cita.
class _CancelForm extends StatefulWidget {
  const _CancelForm({
    required this.doc,
    required this.uid,
    required this.name,
  });

  final DocumentReference<Map<String, dynamic>> doc;
  final String uid;
  final String name;

  @override
  State<_CancelForm> createState() => _CancelFormState();
}

class _CancelFormState extends State<_CancelForm> {
  final _reason = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final reason = _reason.text.trim();
    if (reason.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.doc.update({
        'status': 'cancelled',
        'cancelReason': reason,
        'cancelledBy': widget.uid,
        'cancelledAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      showCalmToast(context, 'Cita cancelada',
          message: 'El horario quedó libre.', kind: CalmToastKind.info);
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('No se pudo cancelar la cita: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showCalmToast(context, 'No se pudo cancelar la cita',
          kind: CalmToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 22, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Cancelar cita', style: CalmType.title),
          Text(
            '${widget.name} verá la cita como cancelada y este motivo en su '
            'historial. No se puede deshacer.',
            style: CalmType.body,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: calmMultilineDecoration('Motivo de la cancelación'),
          ),
          const SizedBox(height: 8),
          AuthPrimaryButton(
            label: 'Cancelar la cita',
            loadingLabel: 'Cancelando',
            showArrow: false,
            isLoading: _saving,
            onPressed:
                _reason.text.trim().isEmpty || _saving ? null : _confirm,
          ),
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }
}
