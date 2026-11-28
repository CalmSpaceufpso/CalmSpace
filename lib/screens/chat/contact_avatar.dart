import 'package:flutter/material.dart';

import '../../services/chat_service.dart';
import '../../widgets/profile_avatar.dart';

/// Foto de la otra persona; se consulta una vez y mientras tanto muestra la
/// inicial.
class ContactAvatar extends StatefulWidget {
  const ContactAvatar({
    super.key,
    required this.uid,
    required this.name,
    required this.size,
  });

  final String uid;
  final String name;
  final double size;

  @override
  State<ContactAvatar> createState() => _ContactAvatarState();
}

class _ContactAvatarState extends State<ContactAvatar> {
  late Future<String?> _photo = ChatService.photoOf(widget.uid);

  @override
  void didUpdateWidget(ContactAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) _photo = ChatService.photoOf(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _photo,
      builder: (context, snapshot) => ProfileAvatar(
        name: widget.name,
        photoUrl: snapshot.data,
        size: widget.size,
      ),
    );
  }
}
