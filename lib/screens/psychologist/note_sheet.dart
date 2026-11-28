// Editor de una nota privada de sesión.
import 'package:flutter/material.dart';

import '../../services/notes_service.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/calm_ui.dart';
import '../auth/widgets/auth_widgets.dart';

Future<void> showNoteSheet(
  BuildContext context, {
  required String psychId,
  required String patientId,
  SessionNote? note,
  String? appointmentId,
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
      builder: (_) => _NoteForm(
        psychId: psychId,
        patientId: patientId,
        note: note,
        appointmentId: appointmentId,
      ),
    );

class _NoteForm extends StatefulWidget {
  const _NoteForm({
    required this.psychId,
    required this.patientId,
    required this.note,
    required this.appointmentId,
  });

  final String psychId;
  final String patientId;
  final SessionNote? note;
  final String? appointmentId;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  late final TextEditingController _text =
      TextEditingController(text: widget.note?.text ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await NotesService.save(
        psychId: widget.psychId,
        patientId: widget.patientId,
        text: text,
        noteId: widget.note?.id,
        appointmentId: widget.appointmentId,
      );
      if (!mounted) return;
      showCalmToast(context, 'Nota guardada');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('No se pudo guardar la nota: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showCalmToast(context, 'No se pudo guardar la nota',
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
          Text(widget.note == null ? 'Nueva nota' : 'Editar nota',
              style: CalmType.title),
          Text('Solo tú puedes verla.', style: CalmType.body),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: calmMultilineDecoration(
                'Avances, acuerdos y temas para la próxima sesión'),
          ),
          const SizedBox(height: 8),
          AuthPrimaryButton(
            label: 'Guardar nota',
            loadingLabel: 'Guardando',
            showArrow: false,
            isLoading: _saving,
            onPressed: _text.text.trim().isEmpty || _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
