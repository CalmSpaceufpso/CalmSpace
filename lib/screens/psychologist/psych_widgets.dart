// Piezas comunes de las pantallas del psicólogo.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/chat_service.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_toast.dart';
import '../chat/chat_screen.dart';
import '../patient/patient_card.dart';
import '../profile/patient_detail_screen.dart';
import 'psych_data.dart';
import '../../widgets/calm_ui.dart';

/// Margen lateral con ancho máximo de 560.
double psychSide(BuildContext context) => calmSide(context);

void openPatient(BuildContext context, String id, String name) {
  if (id.isEmpty) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => PatientDetailScreen(patientId: id, patientName: name),
    ),
  );
}

/// Antetítulo en gris y título grande.
class PsychTitle extends StatelessWidget {
  const PsychTitle({super.key, required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CalmColors.textFaint,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            style: patientTitle(size: 28, weight: FontWeight.w700)
                .copyWith(
                  height: 1.2,
                ),
          ),
        ),
      ],
    );
  }
}

/// Estado de una cita agendada.
class VisitPill extends StatelessWidget {
  const VisitPill({super.key, required this.isPast, this.noShow = false});

  final bool isPast;
  final bool noShow;

  @override
  Widget build(BuildContext context) => noShow
      ? const CalmPill('No asistió', tone: CalmTone.danger)
      : CalmPill(
          isPast ? 'Finalizada' : 'Confirmada',
          tone: isPast ? CalmTone.neutral : CalmTone.success,
        );
}

/// Etiquetas azules (intereses y áreas).
class TagWrap extends StatelessWidget {
  const TagWrap(this.tags, {super.key});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: CalmColors.tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              tag,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: CalmColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Abre el chat con un paciente; solo existe si tiene una cita agendada.
Future<void> openPatientChat(
  BuildContext context, {
  required String uid,
  required String patientId,
}) async {
  try {
    final conversations = await ChatService.conversations(
      uid: uid,
      isPsychologist: true,
    ).first;
    if (!context.mounted) return;
    final found = conversations.where((c) => c.contactId == patientId);
    if (found.isEmpty) {
      showCalmToast(
        context,
        'Solo puedes escribir a pacientes con una cita agendada.',
        kind: CalmToastKind.info,
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(conversation: found.first),
      ),
    );
  } catch (e) {
    debugPrint('No se pudo abrir el chat: $e');
    if (context.mounted) {
      showCalmToast(context, 'No se pudo abrir el chat',
          kind: CalmToastKind.error);
    }
  }
}

/// Nombre y foto actuales del paciente, tomados de su usuario. Mientras tanto,
/// o si no se puede leer, usa el nombre guardado en la cita.
class PatientBuilder extends StatefulWidget {
  const PatientBuilder({
    super.key,
    required this.id,
    required this.name,
    required this.builder,
  });

  final String id;
  final String name;
  final Widget Function(BuildContext context, String name, String? photoUrl)
      builder;

  @override
  State<PatientBuilder> createState() => _PatientBuilderState();
}

class _PatientBuilderState extends State<PatientBuilder> {
  late Future<Map<String, dynamic>?> _user = _load();

  Future<Map<String, dynamic>?> _load() async {
    if (widget.id.isEmpty) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.id)
          .get();
      return doc.data();
    } catch (_) {
      return null;
    }
  }

  @override
  void didUpdateWidget(PatientBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) _user = _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _user,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final real = data?['name'] as String? ?? '';
        final generic = widget.name.isEmpty || widget.name == 'Paciente';
        return widget.builder(
          context,
          generic && real.isNotEmpty ? real : widget.name,
          data?['photoUrl'] as String?,
        );
      },
    );
  }
}

/// Carga el resumen de ánimo de varios pacientes y lo repite al cambiar
/// [refreshToken].
class MoodSummaries extends StatefulWidget {
  const MoodSummaries({
    super.key,
    required this.ids,
    required this.builder,
    this.refreshToken = 0,
  });

  final List<String> ids;
  final int refreshToken;

  /// [loading] es verdadero mientras falte algún paciente.
  final Widget Function(
    BuildContext context,
    Map<String, MoodSummary> moods,
    bool loading,
  ) builder;

  @override
  State<MoodSummaries> createState() => _MoodSummariesState();
}

class _MoodSummariesState extends State<MoodSummaries> {
  final Map<String, MoodSummary> _moods = {};
  final Set<String> _requested = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MoodSummaries oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _requested.clear();
    _load();
  }

  void _load() {
    for (final id in widget.ids) {
      if (!_requested.add(id)) continue;
      MoodSummary.load(id)
          .catchError((Object _) => const MoodSummary())
          .then((summary) {
        if (mounted) setState(() => _moods[id] = summary);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(
        context,
        _moods,
        widget.ids.any((id) => !_moods.containsKey(id)),
      );
}
