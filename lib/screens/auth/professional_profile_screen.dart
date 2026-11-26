import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/user_profile.dart';
import 'widgets/account_form.dart';
import 'widgets/auth_widgets.dart';

const Color _fieldBg = Color(0xFFEEF2F9);
const Color _softBlue = Color(0xFFDCE8FB);
const int _descriptionLimit = 280;

/// Áreas de atención, en el orden en que se muestran y se guardan.
const List<String> _areaOptions = [
  'Ansiedad',
  'Depresión',
  'Estrés',
  'Autoestima',
  'Duelo',
  'Sueño',
  'Relaciones',
  'Bienestar general',
];

/// Datos del paso 2. Pertenecen al paso 1 para conservarse al volver.
class ProfessionalProfileData {
  final license = TextEditingController();
  final description = TextEditingController();
  final Set<String> areas = {};
  String? specialty;

  /// Foto como "data:image/jpeg;base64,…", igual que en Editar perfil.
  String? photoUrl;

  void dispose() {
    license.dispose();
    description.dispose();
  }
}

/// Registro de psicólogo, paso 2 de 2 (diseño "PerfilProfesional").
/// Las medidas salen de una captura del diseño.
/// Aquí se crea la cuenta, en estado "pendiente".
///
/// Si hay que corregir datos del paso 1, se cierra devolviendo el mensaje.
class ProfessionalProfileScreen extends StatefulWidget {
  const ProfessionalProfileScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.profile,
  });

  final String name;
  final String email;

  /// Solo se usa para crear la cuenta; no se guarda en ningún sitio.
  final String password;
  final ProfessionalProfileData profile;

  @override
  State<ProfessionalProfileScreen> createState() =>
      _ProfessionalProfileScreenState();
}

class _ProfessionalProfileScreenState extends State<ProfessionalProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  /// Cuenta ya creada cuyos datos aún no se han podido guardar.
  User? _createdUser;

  ProfessionalProfileData get _data => widget.profile;

  Future<void> _pickPhoto() async {
    try {
      // Mismos límites que Editar perfil para que quepa en el documento.
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 40,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      // Se guarda en el paso 1 aunque esta pantalla ya se haya cerrado.
      _data.photoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) showAuthError(context, 'No se pudo cargar la imagen.');
    }
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      // Al reintentar no se crea otra cuenta: solo se guardan los datos.
      if (_createdUser == null) {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: widget.email,
          password: widget.password,
        );
        _createdUser = cred.user;
      }
      final user = _createdUser!;
      await user.updateDisplayName(widget.name);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': widget.name,
        'email': user.email,
        'role': 'Psicólogo',
        // Se aprueba a mano en Firebase cambiando a 'activo'.
        'status': 'pendiente',
        'specialty': _data.specialty,
        'license': _data.license.text.trim(),
        'description': _data.description.text.trim(),
        'areas': [
          for (final area in _areaOptions)
            if (_data.areas.contains(area)) area,
        ],
        if (_data.photoUrl != null) 'photoUrl': _data.photoUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // La ruta raíz ya muestra "Cuenta en revisión".
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseException catch (e) {
      // Incluye los errores de Authentication y de Firestore.
      if (!mounted) return;
      if (_createdUser == null) {
        final stepOneError = switch (e.code) {
          'email-already-in-use' => 'Ya existe una cuenta con este correo.',
          'invalid-email' => 'El formato del correo no es válido.',
          'weak-password' => 'Contraseña muy débil (mín. 6 caracteres).',
          _ => null,
        };
        if (stepOneError != null) {
          Navigator.pop(context, stepOneError);
          return;
        }
      }
      _fail(e.code == 'network-request-failed'
          ? 'Sin conexión a internet.'
          : null);
    } catch (_) {
      if (mounted) _fail(null);
    }
  }

  void _fail(String? message) {
    setState(() => _isLoading = false);
    showAuthError(
      context,
      _createdUser != null
          ? 'Tu cuenta se creó, pero no se guardaron tus datos. '
              'Intenta de nuevo.'
          : message ?? 'Ocurrió un error inesperado.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // No se puede volver mientras se crea la cuenta, ni cuando ya existe.
    return PopScope(
      canPop: !_isLoading && _createdUser == null,
      child: AuthStepLayout(
        backgroundAsset: 'assets/images/interests/fondo.svg',
        backgroundLeft: 71.04,
        backgroundWidth: 535.53,
        header: const AuthStepHeader(
          stepLabel: 'Paso 2 de 2',
          title: 'Tu perfil profesional',
          titleSize: 23.7,
          designTop: 52.9,
          progressOffset: 22.7,
          badge: ProfessionalBadge(),
          badgeOffset: 40,
          titleOffset: 83,
          height: 142,
          firstBarWidth: 62.8,
          secondBarWidth: 62.8,
          barGap: 8,
          secondBarActive: true,
        ),
        // Sin margen lateral: la fila de áreas llega casi hasta los bordes.
        sheetPadding: const EdgeInsets.only(top: 16, bottom: 24),
        child: Form(
          key: _formKey,
          child: IgnorePointer(
            ignoring: _isLoading,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PhotoPicker(photoUrl: _data.photoUrl, onTap: _pickPhoto),
                const SizedBox(height: 12),
                _inset(_specialtyField()),
                const SizedBox(height: 11),
                _inset(_licenseField()),
                const SizedBox(height: 11),
                _inset(_descriptionField()),
                const SizedBox(height: 8),
                Text(
                  'Áreas de atención',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14.6,
                    fontWeight: FontWeight.w700,
                    color: authDark,
                    height: 1.21,
                  ),
                ),
                const SizedBox(height: 2),
                _areas(),
                const SizedBox(height: 12),
                _inset(const _VerificationNotice()),
                const SizedBox(height: 21),
                _inset(
                  AuthPrimaryButton(
                    label: 'Enviar solicitud',
                    height: 48.5,
                    fontSize: 17,
                    showArrow: false,
                    isLoading: _isLoading,
                    onPressed: _isLoading ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inset(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: child,
      );

  Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
                fontSize: 13, color: authGrey, height: 1.21),
          ),
          const SizedBox(height: 1),
          field,
        ],
      );

  Widget _specialtyField() {
    final style = GoogleFonts.inter(
        fontSize: 14.3, fontWeight: FontWeight.w700, color: authDark);

    return _labeled(
      'Especialidad',
      DropdownButtonFormField<String>(
        initialValue: _data.specialty,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            color: authDark, size: 26),
        style: style,
        dropdownColor: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // Con su propio estilo para que no salga en negrita como el valor.
        hint: Text(
          'Selecciona tu especialidad',
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(fontSize: 14.59, color: authGrey),
        ),
        decoration: authInputDecoration(
          hint: '',
          icon: const Icon(Icons.work_outline_rounded,
              color: authBlue, size: 23),
        ).copyWith(contentPadding: const EdgeInsets.symmetric(vertical: 13)),
        items: [
          for (final specialty in psychologySpecialties)
            DropdownMenuItem(
              value: specialty,
              child: Text(specialty, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => _data.specialty = value,
        validator: (value) =>
            value == null ? 'Selecciona tu especialidad' : null,
      ),
    );
  }

  Widget _licenseField() => _labeled(
        'Número de cédula profesional',
        AuthField(
          controller: _data.license,
          hint: 'Ingresa tu número',
          icon: const Icon(Icons.verified_user_outlined,
              color: Color(0xFF0A2A6B), size: 23),
          keyboardType: TextInputType.number,
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Requerido para verificación' : null,
        ),
      );

  Widget _descriptionField() {
    return _labeled(
      'Descripción breve',
      Container(
        decoration: BoxDecoration(
          color: _fieldBg,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 11, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(Icons.description_outlined,
                  color: authBlue, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _data.description,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(_descriptionLimit),
                    ],
                    style:
                        GoogleFonts.inter(fontSize: 14.3, color: authDark),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      hintText: 'Cuéntanos un poco sobre ti...',
                      hintStyle: GoogleFonts.inter(
                          fontSize: 14.3, color: authGrey),
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 6),
                  const Divider(
                      height: 1, thickness: 1, color: Color(0xFFD8E0EC)),
                  const SizedBox(height: 2),
                  ValueListenableBuilder(
                    valueListenable: _data.description,
                    builder: (context, value, _) => Text(
                      '${value.text.characters.length}/$_descriptionLimit',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.inter(
                          fontSize: 13, color: const Color(0xFF8A97AB)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _areas() {
    // Con ratón también se puede arrastrar la fila (web y escritorio).
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10.6),
        child: Row(
          children: [
            for (final (index, area) in _areaOptions.indexed) ...[
              if (index > 0) const SizedBox(width: 4.7),
              _AreaChip(
                label: area,
                selected: _data.areas.contains(area),
                onTap: () => setState(() {
                  if (!_data.areas.remove(area)) _data.areas.add(area);
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Foto opcional: círculo con borde discontinuo y etiqueta debajo.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.photoUrl, required this.onTap});

  final String? photoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl;

    return Center(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 140,
            height: 117,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                SizedBox.square(
                  dimension: 94,
                  child: CustomPaint(
                    painter: const _DashedCirclePainter(),
                    child: Padding(
                      padding: const EdgeInsets.all(5.2),
                      child: ClipOval(
                        child: photo == null
                            ? const ColoredBox(
                                color: Color(0xFFE9F1FD),
                                child: Icon(Icons.photo_camera_outlined,
                                    color: authBlue, size: 34),
                              )
                            : Image.memory(
                                base64Decode(photo.split(',').last),
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 95,
                  child: Container(
                    height: 22,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: _softBlue,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      photo == null
                          ? 'Añadir foto de perfil'
                          : 'Cambiar foto',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: authBlue,
                        height: 1.21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const dashes = 34;
    const step = 2 * math.pi / dashes;
    final rect = (Offset.zero & size).deflate(0.7);
    final paint = Paint()
      ..color = const Color(0xFFA9C6F5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) => false;
}

class _AreaChip extends StatelessWidget {
  const _AreaChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Margen vertical para ampliar la zona táctil.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            height: 28.5,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFEEF4FF) : _fieldBg,
              borderRadius: BorderRadius.circular(14.25),
              border: Border.all(
                color: selected ? authBlue : Colors.transparent,
                width: 1.14,
              ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? authBlue : authDark,
                    height: 1.21,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  const AuthCheck(size: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VerificationNotice extends StatelessWidget {
  const _VerificationNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 10, 9),
      decoration: BoxDecoration(
        color: _fieldBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: authBlue, size: 32),
          const SizedBox(width: 13),
          const SizedBox(
            width: 1,
            height: 34,
            child: ColoredBox(color: Color(0xFFD8E0EC)),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: GoogleFonts.inter(
                    fontSize: 11.8, color: authGrey, height: 1.3),
                children: [
                  const TextSpan(
                    text: 'Verificaremos tu cédula antes de activar tu '
                        'cuenta. Suele tardar ',
                  ),
                  TextSpan(
                    text: 'de 24 a 48 horas',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700, color: authDark),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
