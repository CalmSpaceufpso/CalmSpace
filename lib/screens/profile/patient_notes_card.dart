// Notas privadas sobre un paciente: la última o todas.
import 'package:flutter/material.dart';

import '../../services/notes_service.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_dialog.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_ui.dart';
import '../patient/patient_card.dart';
import '../psychologist/note_sheet.dart';

class NotesCard extends StatefulWidget {
  const NotesCard({
    super.key,
    required this.psychId,
    required this.patientId,
    this.onSeeAll,
  });

  final String psychId;
  final String patientId;

  /// Con él se muestra solo la última nota; sin él, todas.
  final VoidCallback? onSeeAll;

  @override
  State<NotesCard> createState() => _NotesCardState();
}

class _NotesCardState extends State<NotesCard> {
  late Stream<List<SessionNote>> _notes = _watch();

  Stream<List<SessionNote>> _watch() =>
      NotesService.watch(widget.psychId, widget.patientId);

  void _edit([SessionNote? note]) => showNoteSheet(
        context,
        psychId: widget.psychId,
        patientId: widget.patientId,
        note: note,
      );

  Future<void> _delete(SessionNote note) => showCalmDialog(
        context,
        icon: const CalmIcon('papelera', size: 30, color: CalmColors.coral),
        ask: const CalmDialogText(
            'Eliminar nota', 'No se podrá recuperar.'),
        confirmLabel: 'Eliminar',
        loadingLabel: 'Eliminando',
        onConfirm: () => NotesService.delete(widget.psychId, note.id),
        failure: (_) => const CalmDialogText(
            'No se pudo eliminar', 'Inténtalo de nuevo.'),
      );

  @override
  Widget build(BuildContext context) {
    final preview = widget.onSeeAll != null;

    return PatientCard(
      child: StreamBuilder<List<SessionNote>>(
        stream: _notes,
        builder: (context, snapshot) {
          final notes = snapshot.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const PatientIconBox(icon: 'editar'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      preview ? 'Notas de sesión' : 'Todas las notas',
                      style: patientTitle(size: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Nueva nota',
                    icon: const CalmIcon('mas', size: 20),
                    onPressed: _edit,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (snapshot.hasError) ...[
                Text(
                  'No se pudieron cargar las notas. Revisa que las reglas '
                  'permitan leerlas.',
                  style: patientSubtitle(size: 13),
                ),
                TextButton(
                  onPressed: () => setState(() => _notes = _watch()),
                  child: const Text('Reintentar'),
                ),
              ] else if (notes == null)
                const CalmSkeletonList(rows: 1, framed: false)
              else if (notes.isEmpty)
                Text('Aún no has escrito notas. Solo tú podrás verlas.',
                    style: patientSubtitle(size: 13))
              else ...[
                for (final (index, note)
                    in notes.take(preview ? 1 : notes.length).indexed) ...[
                  if (index > 0) const Divider(height: 18),
                  _note(note, preview),
                ],
                if (preview && notes.length > 1)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: widget.onSeeAll,
                      child: Text('Ver todas (${notes.length})'),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _note(SessionNote note, bool preview) {
    final date = note.createdAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          note.text,
          maxLines: preview ? 3 : null,
          overflow: preview ? TextOverflow.ellipsis : null,
          style: patientSubtitle(size: 14).copyWith(color: CalmColors.text),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '${shortWeekdays[date.weekday - 1]} ${date.day} '
                '${shortMonths[date.month - 1].toLowerCase()} ${date.year}',
                style: CalmType.caption,
              ),
            ),
            IconButton(
              tooltip: 'Editar nota',
              icon: const CalmIcon('editar', size: 18),
              onPressed: () => _edit(note),
            ),
            IconButton(
              tooltip: 'Eliminar nota',
              icon: const CalmIcon('papelera',
                  size: 18, color: CalmColors.coral),
              onPressed: () => _delete(note),
            ),
          ],
        ),
      ],
    );
  }
}
