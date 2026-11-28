// Conversación con una persona (según la captura del diseño).
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/chat_service.dart';
import '../../theme/calm_theme.dart';
import '../../utils/open_meeting.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/profile_avatar.dart';
import '../auth/widgets/account_form.dart';
import '../patient/patient_card.dart';
import '../../widgets/calm_toast.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversation});

  final Conversation conversation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();

  late final Stream<List<ChatMessage>> _messages = ChatService.messages(
    widget.conversation.appointmentIds,
    contactId: widget.conversation.contactId,
  ).map((messages) {
    _latest = messages;
    _markRead();
    return messages;
  });
  late final Future<String?> _photo =
      ChatService.photoOf(widget.conversation.contactId);

  List<ChatMessage> _latest = const [];

  /// Hora del último mensaje recibido que ya se marcó como leído.
  DateTime? _readUpTo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _markRead();

  /// Marca como leído lo recibido, solo mientras el chat está a la vista.
  void _markRead() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null &&
        state != AppLifecycleState.resumed &&
        state != AppLifecycleState.inactive) {
      return;
    }
    final previous = _readUpTo;
    final fresh = [
      for (final m in _latest)
        if (m.senderId != _uid &&
            (previous == null || m.sentAt.isAfter(previous)))
          m,
    ];
    if (fresh.isEmpty) return;
    _readUpTo = fresh.last.sentAt;
    ChatService.markRead(
      roomIds: {for (final m in fresh) m.roomId},
      uid: _uid,
    ).catchError((Object e) {
      debugPrint('No se pudo marcar como leído: $e');
      _readUpTo = previous;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _focus.requestFocus();

    // El mensaje aparece al momento; no se espera al servidor.
    ChatService.send(
      roomId: widget.conversation.roomId,
      senderId: _uid,
      senderName: widget.conversation.ownName,
      recipientId: widget.conversation.contactId,
      text: text,
    ).catchError((Object e) {
      debugPrint('No se pudo enviar el mensaje: $e');
      if (!mounted) return;
      // Se devuelve el texto para poder reintentar.
      if (_input.text.isEmpty) _input.text = text;
      showAuthError(context, 'No se pudo enviar el mensaje.');
    });
  }

  void _call() {
    final session = widget.conversation.nextSession;
    if (session == null) {
      showCalmToast(
        context,
        'No hay una sesión próxima con esta persona.',
        kind: CalmToastKind.info,
      );
      return;
    }
    openMeeting(context, session['meetingUrl'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;
    final name = widget.conversation.contactName;

    return Scaffold(
      backgroundColor: patientBackground,
      body: FutureBuilder<String?>(
        future: _photo,
        builder: (context, photo) => Column(
          children: [
            _Header(
              name: name,
              photoUrl: photo.data,
              side: side,
              onCall: _call,
            ),
            Expanded(child: _list(name, photo.data, side)),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 8, side, 12),
                child: _Composer(
                  controller: _input,
                  focusNode: _focus,
                  onSend: _send,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(String name, String? photoUrl, double side) {
    return StreamBuilder<List<ChatMessage>>(
      stream: _messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('No se pudo cargar la conversación: ${snapshot.error}');
          return const _Notice('No se pudo cargar la conversación.');
        }
        final messages = snapshot.data;
        if (messages == null) {
          return const Center(
              child: CircularProgressIndicator(color: CalmColors.primary));
        }
        if (messages.isEmpty) {
          return _Notice('Escribe el primer mensaje a $name.');
        }

        final now = DateTime.now();
        return ListView.builder(
          // Invertida para empezar por el último mensaje.
          reverse: true,
          padding: EdgeInsets.fromLTRB(side, 8, side, 8),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final position = messages.length - 1 - index;
            final message = messages[position];
            final newDay = position == 0 ||
                !DateUtils.isSameDay(
                    messages[position - 1].sentAt, message.sentAt);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (newDay) _DayPill(chatDay(message.sentAt, now)),
                _Bubble(
                  message: message,
                  isMine: message.senderId == _uid,
                  name: name,
                  photoUrl: photoUrl,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.photoUrl,
    required this.side,
    required this.onCall,
  });

  final String name;
  final String? photoUrl;
  final double side;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    Widget circle(String tooltip, String icon, VoidCallback onTap) => Material(
          color: CalmColors.tint,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: tooltip,
            icon: CalmIcon(icon, size: 22),
            onPressed: onTap,
          ),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: CalmShadows.soft,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(side, 10, side, 10),
          child: Row(
            children: [
              circle('Volver', 'atras', () => Navigator.maybePop(context)),
              const SizedBox(width: 10),
              ProfileAvatar(name: name, photoUrl: photoUrl, size: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: patientTitle(size: 16, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              circle('Videollamada', 'video', onCall),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: patientTitle(size: 13, weight: FontWeight.w700)),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.isMine,
    required this.name,
    required this.photoUrl,
  });

  final ChatMessage message;
  final bool isMine;
  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: isMine ? null : Colors.white,
        gradient: isMine ? calmPrimaryGradient : null,
        borderRadius: BorderRadius.circular(18),
        boxShadow: CalmShadows.soft,
      ),
      child: Text(
        message.text,
        style: GoogleFonts.inter(
          fontSize: 14,
          height: 1.35,
          color: isMine ? Colors.white : CalmColors.text,
        ),
      ),
    );

    final time = Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            time12(message.sentAt),
            style: patientSubtitle(size: 11)
                .copyWith(color: CalmColors.textFaint),
          ),
          if (isMine) ...[
            const SizedBox(width: 5),
            _Ticks(message),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final content = ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: constraints.maxWidth * 0.74),
            child: Column(
              crossAxisAlignment:
                  isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [bubble, time],
            ),
          );

          return Row(
            mainAxisAlignment:
                isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMine) ...[
                ProfileAvatar(name: name, photoUrl: photoUrl, size: 34),
                const SizedBox(width: 8),
              ],
              content,
            ],
          );
        },
      ),
    );
  }
}

/// Reloj mientras se envía; dos chulitos grises al enviarse y azules cuando la
/// otra persona lo lee.
class _Ticks extends StatelessWidget {
  const _Ticks(this.message);

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.isPending) {
      return const CalmIcon('reloj',
          size: 14, active: false, semanticLabel: 'Enviando');
    }
    final check = CalmIcon('check', size: 15, active: message.isRead);
    // No hay icono propio de doble chulito: se superponen dos.
    return Semantics(
      label: message.isRead ? 'Leído' : 'Enviado',
      child: SizedBox(
        width: 21,
        height: 15,
        child: Stack(
          children: [
            Positioned(left: 0, child: check),
            Positioned(left: 6, child: check),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: CalmShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: 1,
              maxLines: 4,
              // Enter envía, también en el navegador.
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              onEditingComplete: onSend,
              style: GoogleFonts.inter(fontSize: 15, color: CalmColors.text),
              decoration: InputDecoration(
                hintText: 'Escribe un mensaje...',
                hintStyle: GoogleFonts.inter(
                    fontSize: 14, color: CalmColors.textFaint),
                filled: false,
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final canSend = value.text.trim().isNotEmpty;
              return Material(
                color: canSend ? CalmColors.primary : CalmColors.primaryDisabled,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Enviar',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const CalmIcon('enviar',
                      size: 22, color: Colors.white),
                  onPressed: canSend ? onSend : null,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CalmIcon('mensajes', size: 48, active: false),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center, style: patientSubtitle()),
          ],
        ),
      ),
    );
  }
}
