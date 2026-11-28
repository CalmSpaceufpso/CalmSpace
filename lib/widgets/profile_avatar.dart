import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../screens/patient/patient_card.dart';

/// Foto de perfil en círculo. Admite direcciones web y las fotos guardadas
/// como "data:image/...;base64,…" (registro y Editar perfil). Sin foto, o si
/// falla, muestra la inicial.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.size,
  });

  final String name;
  final String? photoUrl;
  final double size;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  ImageProvider? _image;

  @override
  void initState() {
    super.initState();
    _image = _resolve(widget.photoUrl);
  }

  @override
  void didUpdateWidget(ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Se decodifica una sola vez por foto.
    if (oldWidget.photoUrl != widget.photoUrl) {
      _image = _resolve(widget.photoUrl);
    }
  }

  static ImageProvider? _resolve(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http')) return NetworkImage(url);
    try {
      final Uint8List bytes = base64Decode(url.split(',').last);
      return MemoryImage(bytes);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = InitialAvatar(name: widget.name, size: widget.size);
    final image = _image;
    if (image == null) return initial;

    return Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x1F001A66), blurRadius: 8)],
      ),
      child: ClipOval(
        child: Image(
          image: image,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => FittedBox(child: initial),
        ),
      ),
    );
  }
}
