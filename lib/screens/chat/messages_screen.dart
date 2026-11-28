// "Mensajes": lista de conversaciones (según la captura del diseño). La usan
// paciente y psicólogo.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/chat_service.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_badge.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/calm_icon.dart';
import '../patient/patient_card.dart';
import '../psychologist/psych_data.dart';
import '../psychologist/psych_widgets.dart';
import 'chat_screen.dart';
import 'contact_avatar.dart';
import '../../widgets/calm_ui.dart';

enum _Filter {
  all('Todos'),
  unread('No leídos'),
  priority('Prioritarios');

  const _Filter(this.label);

  final String label;
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    this.isPsychologist = false,
    this.onSchedule,
    this.refreshToken = 0,
  });

  final bool isPsychologist;

  /// Lleva al paciente a buscar psicólogo cuando aún no tiene citas.
  final VoidCallback? onSchedule;

  /// Al cambiar se vuelve a consultar el ánimo de los pacientes.
  final int refreshToken;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  late Stream<List<Conversation>> _conversations = _listen();
  String _query = '';

  /// Filtro del psicólogo.
  _Filter _filter = _Filter.all;

  Stream<List<Conversation>> _listen() => _uid == null
      ? const Stream.empty()
      : ChatService.conversations(
          uid: _uid,
          isPsychologist: widget.isPsychologist,
        );

  /// Sin distinguir mayúsculas ni tildes.
  static String _plain(String text) {
    var result = text.toLowerCase();
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result;
  }

  void _open(Conversation conversation) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(conversation: conversation),
        ),
      );

  /// Hoja para elegir a quién escribir.
  Future<void> _compose(List<Conversation> contacts) async {
    final chosen = await showModalBottomSheet<Conversation>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      builder: (_) => _ContactSheet(contacts: contacts),
    );
    if (chosen != null && mounted) _open(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;

    return ColoredBox(
      color: patientBackground,
      child: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Conversation>>(
          stream: _conversations,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <Conversation>[];
            // El ánimo solo lo consulta el psicólogo.
            return MoodSummaries(
              ids: [
                if (widget.isPsychologist)
                  for (final c in all) c.contactId,
              ],
              refreshToken: widget.refreshToken,
              builder: (context, moods, loadingMoods) => ListView(
                padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
                children: [
                  _Header(
                    eyebrow: widget.isPsychologist
                        ? 'PACIENTES'
                        : 'TUS CONVERSACIONES',
                    onCompose: all.isEmpty ? null : () => _compose(all),
                  ),
                  const SizedBox(height: 18),
                  CalmSearchField(
                    hint: 'Buscar conversación',
                    boxedIcon: widget.isPsychologist,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 18),
                  if (widget.isPsychologist) ...[
                    _filters(all),
                    const SizedBox(height: 16),
                  ],
                  Reveal(
                    child: _content(snapshot, all, moods, loadingMoods),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _filters(List<Conversation> all) {
    final unread = all.where((c) => c.unread > 0).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in _Filter.values) ...[
            if (filter.index > 0) const SizedBox(width: 10),
            CalmFilterChip(
              label: filter.label,
              badge: filter == _Filter.unread ? unread : 0,
              selected: filter == _filter,
              onTap: () => setState(() => _filter = filter),
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(
    AsyncSnapshot<List<Conversation>> snapshot,
    List<Conversation> all,
    Map<String, MoodSummary> moods,
    bool loadingMoods,
  ) {
    if (snapshot.hasError) {
      debugPrint('No se pudieron cargar las conversaciones: ${snapshot.error}');
      return _Empty(
        title: 'No se pudieron cargar tus mensajes',
        text: 'Revisa tu conexión e inténtalo de nuevo.',
        action: 'Reintentar',
        onAction: () => setState(() => _conversations = _listen()),
      );
    }
    if (!snapshot.hasData ||
        (_filter == _Filter.priority && loadingMoods)) {
      return CalmSkeletonList(rows: 4);
    }
    if (all.isEmpty) {
      return widget.isPsychologist
          ? const _Empty(
              title: 'Sin conversaciones',
              text: 'Cuando tengas citas con pacientes podrás escribirles '
                  'aquí.',
            )
          : _Empty(
              title: 'Sin conversaciones',
              text: 'Agenda una cita para poder escribirle a tu psicólogo.',
              action: widget.onSchedule == null ? null : 'Buscar psicólogo',
              onAction: widget.onSchedule,
            );
    }

    final started = [for (final c in all) if (c.hasMessages) c];
    if (started.isEmpty) {
      return _Empty(
        title: 'Aún no hay mensajes',
        text: 'Escribe el primero cuando quieras.',
        action: 'Escribir un mensaje',
        onAction: () => _compose(all),
      );
    }

    final query = _plain(_query.trim());
    bool low(Conversation c) => moods[c.contactId]?.isLow ?? false;
    final shown = [
      for (final c in started)
        if ((query.isEmpty ||
                _plain('${c.contactName} ${c.lastMessage}').contains(query)) &&
            switch (_filter) {
              _Filter.all => true,
              _Filter.unread => c.unread > 0,
              _Filter.priority => low(c),
            })
          c,
    ];
    if (shown.isEmpty) {
      return _Empty(
        title: 'Sin resultados',
        text: query.isNotEmpty
            ? 'No hay conversaciones con ese texto.'
            : _filter == _Filter.unread
                ? 'No tienes mensajes sin leer.'
                : 'Ningún paciente con ánimo bajo te ha escrito.',
      );
    }

    return PatientCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, conversation) in shown.indexed) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  indent: patientPadding,
                  endIndent: patientPadding,
                  color: CalmColors.border,
                ),
              _ConversationTile(
                key: ValueKey(conversation.contactId),
                conversation: conversation,
                isPsychologist: widget.isPsychologist,
                lowMood: low(conversation),
                onTap: () => _open(conversation),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.eyebrow, required this.onCompose});

  final String eyebrow;

  /// Nulo mientras no haya a quién escribir.
  final VoidCallback? onCompose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CalmColors.textFaint,
                ),
              ),
              Text(
                'Mensajes',
                style: patientTitle(size: 28, weight: FontWeight.w700)
                    .copyWith(
                      height: 1.2,
                    ),
              ),
            ],
          ),
        ),
        Material(
          color: CalmColors.tint,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Nuevo mensaje',
            icon: CalmIcon('editar',
                size: 22, active: onCompose != null),
            onPressed: onCompose,
          ),
        ),
      ],
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    super.key,
    required this.conversation,
    required this.isPsychologist,
    required this.lowMood,
    required this.onTap,
  });

  final Conversation conversation;

  /// El psicólogo ve la hora con periodo y hasta dos líneas de mensaje.
  final bool isPsychologist;
  final bool lowMood;
  final VoidCallback onTap;

  String _time(DateTime at) {
    final now = DateTime.now();
    return isPsychologist && DateUtils.isSameDay(at, now)
        ? time12(at)
        : conversationTime(at, now);
  }

  @override
  Widget build(BuildContext context) {
    final at = conversation.lastMessageAt;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: patientPadding, vertical: 12),
        child: Row(
          children: [
            ContactAvatar(
              uid: conversation.contactId,
              name: conversation.contactName,
              size: 56,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: conversation.contactName,
                            children: [
                              if (lowMood)
                                const WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: _LowMoodTag(),
                                ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: patientTitle(size: 15, weight: FontWeight.w700),
                        ),
                      ),
                      if (at != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          _time(at),
                          style: patientSubtitle(size: 12)
                              .copyWith(color: CalmColors.textFaint),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.lastMessage?.replaceAll('\n', ' ') ??
                              '',
                          maxLines: isPsychologist ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: patientSubtitle(
                            size: 13,
                            weight: conversation.unread > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ).copyWith(
                            color: conversation.unread > 0
                                ? CalmColors.text
                                : null,
                          ),
                        ),
                      ),
                      if (conversation.unread > 0) ...[
                        const SizedBox(width: 8),
                        CalmBadge(count: conversation.unread),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LowMoodTag extends StatelessWidget {
  const _LowMoodTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: CalmTone.danger.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Ánimo bajo',
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: CalmTone.danger.foreground,
        ),
      ),
    );
  }
}

class _ContactSheet extends StatelessWidget {
  const _ContactSheet({required this.contacts});

  final List<Conversation> contacts;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Nuevo mensaje', style: patientTitle()),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final contact in contacts)
                  ListTile(
                    leading: ContactAvatar(
                      key: ValueKey(contact.contactId),
                      uid: contact.contactId,
                      name: contact.contactName,
                      size: 44,
                    ),
                    title: Text(contact.contactName,
                        style: patientTitle(size: 15)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(CalmRadius.field),
                    ),
                    onTap: () => Navigator.pop(context, contact),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => CalmStateCard(
        icon: 'mensajes',
        title: title,
        text: text,
        action: action,
        onAction: onAction,
      );
}
