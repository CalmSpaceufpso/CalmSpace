import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/user_profile.dart';
import '../../theme/calm_theme.dart';
import '../../utils/password_reset.dart';
import '../patient/patient_edit_profile.dart';
import '../psychologist/psych_edit_profile.dart';
import '../../widgets/calm_toast.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = true;
  /// Sin datos cargados no se puede guardar: se pisaría el perfil.
  bool _loadFailed = false;
  /// Valor por sesión del psicólogo.
  final _priceCtrl = TextEditingController();
  /// Cédula y áreas de atención del psicólogo.
  String _license = '';
  final Set<String> _areas = {};
  bool _isSaving = false;
  String _role = 'Paciente';
  String? _photoUrl;

  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _birthCtrl;
  late TextEditingController _genderCtrl;
  late TextEditingController _reasonCtrl;
  late TextEditingController _specialtyCtrl;
  late TextEditingController _yearsCtrl;
  late TextEditingController _modalityCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _contactPhoneCtrl;

  String? _emailFromAuth;

  @override
  void initState() {
    super.initState();
    _nameCtrl        = TextEditingController();
    _phoneCtrl       = TextEditingController();
    _birthCtrl       = TextEditingController();
    _genderCtrl      = TextEditingController();
    _reasonCtrl      = TextEditingController();
    _specialtyCtrl   = TextEditingController();
    _yearsCtrl       = TextEditingController();
    _modalityCtrl    = TextEditingController();
    _descCtrl        = TextEditingController();
    _contactPhoneCtrl = TextEditingController();
    _emailFromAuth   = FirebaseAuth.instance.currentUser?.email;
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _birthCtrl.dispose();
    _genderCtrl.dispose(); _reasonCtrl.dispose(); _specialtyCtrl.dispose();
    _yearsCtrl.dispose(); _modalityCtrl.dispose(); _descCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) throw StateError('El usuario no tiene datos.');
      final p = UserProfile.fromMap(uid, data);
      final areas = data['areas'];
      if (!mounted) return;
      setState(() {
        _license = '${data['license'] ?? ''}';
        _priceCtrl.text =
            (data['pricePerSession'] as num?)?.round().toString() ?? '';
        _areas
          ..clear()
          ..addAll(areas is List ? areas.whereType<String>() : const []);
        _role = p.role;
        _photoUrl = p.photoUrl;
        _nameCtrl.text        = p.fullName;
        _phoneCtrl.text       = p.phone ?? '';
        _birthCtrl.text       = p.birthDate ?? '';
        _genderCtrl.text      = p.gender ?? '';
        _reasonCtrl.text      = p.supportReason ?? '';
        _specialtyCtrl.text   = p.specialty ?? '';
        _yearsCtrl.text       = p.experienceYears?.toString() ?? '';
        _modalityCtrl.text    = p.modality ?? '';
        _descCtrl.text        = p.description ?? '';
        _contactPhoneCtrl.text = p.contactPhone ?? '';
      });
    } catch (e) {
      debugPrint('No se pudo cargar el perfil: $e');
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// El texto del campo, o nulo si está vacío.
  static String? _filled(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final isPsi = _role == 'Psicólogo';
      final profile = UserProfile(
        uid: uid,
        fullName: _nameCtrl.text.trim(),
        role: _role,
        photoUrl: _photoUrl,
        phone: isPsi ? null : _phoneCtrl.text.trim(),
        birthDate: isPsi ? null : _birthCtrl.text.trim(),
        gender: isPsi ? null : _filled(_genderCtrl),
        supportReason: isPsi ? null : _filled(_reasonCtrl),
        specialty: isPsi ? _specialtyCtrl.text.trim() : null,
        experienceYears: isPsi ? int.tryParse(_yearsCtrl.text.trim()) : null,
        modality: isPsi ? _filled(_modalityCtrl) : null,
        description: isPsi ? _descCtrl.text.trim() : null,
        contactPhone: isPsi ? _filled(_contactPhoneCtrl) : null,
      );
      // Editar el perfil nunca cambia el estado de la cuenta.
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        ...profile.toMap()..remove('status'),
        // Vacío o cero: sin precio.
        if (isPsi)
          'pricePerSession': (int.tryParse(_priceCtrl.text.trim()) ?? 0) > 0
              ? int.parse(_priceCtrl.text.trim())
              : FieldValue.delete(),
        // En el orden de la lista, como en el registro.
        if (isPsi)
          'areas': [
            for (final area in psychologyAreas)
              if (_areas.contains(area)) area,
          ],
      }, SetOptions(merge: true));
      if (!mounted) return;
      showCalmToast(
        context,
        '¡Información guardada!',
        message: 'Tus datos se actualizaron.',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      debugPrint('No se pudo guardar el perfil: $e');
      showCalmToast(
        context,
        'No se pudo guardar tu información',
        message: 'Inténtalo de nuevo.',
        kind: CalmToastKind.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 40,
      );

      if (image != null) {
        final Uint8List imageBytes = await image.readAsBytes();
        final String base64String = base64Encode(imageBytes);
        if (!mounted) return;
        
        setState(() {
          _photoUrl = 'data:image/jpeg;base64,$base64String';
        });
      }
    } catch (e) {
      if (mounted) {
        debugPrint('No se pudo elegir la imagen: $e');
        showCalmToast(
          context,
          'No se pudo cargar la imagen',
          kind: CalmToastKind.error,
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 10),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: CalmColors.primary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _birthCtrl.text =
          '${picked.day.toString().padLeft(2, '0')} / ${picked.month.toString().padLeft(2, '0')} / ${picked.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _loadFailed) {
      return Scaffold(
        backgroundColor: CalmColors.background,
        appBar: AppBar(backgroundColor: CalmColors.background),
        body: Center(
          child: _isLoading
              ? const CircularProgressIndicator(color: CalmColors.primary)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No se pudieron cargar tus datos.'),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _loadFailed = false;
                          _isLoading = true;
                        });
                        _loadProfile();
                      },
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
        ),
      );
    }

    if (_role == 'Psicólogo') {
      return PsychEditProfileView(
        formKey: _formKey,
        name: _nameCtrl,
        email: _emailFromAuth ?? '',
        license: _license,
        specialty: _specialtyCtrl.text,
        years: _yearsCtrl,
        price: _priceCtrl,
        description: _descCtrl,
        areas: _areas,
        photoUrl: _photoUrl,
        saving: _isSaving,
        onSpecialty: (value) => setState(() => _specialtyCtrl.text = value),
        onToggleArea: (area) => setState(() {
          if (!_areas.remove(area)) _areas.add(area);
        }),
        onPickImage: _pickImage,
        onChangePassword: () => sendPasswordReset(context),
        onSave: _save,
      );
    }

    return PatientEditProfileView(
      formKey: _formKey,
      name: _nameCtrl,
      email: _emailFromAuth ?? '',
      phone: _phoneCtrl,
      birthDate: _birthCtrl,
      photoUrl: _photoUrl,
      saving: _isSaving,
      onPickImage: _pickImage,
      onPickDate: _pickDate,
      onChangePassword: () => sendPasswordReset(context),
      onSave: _save,
    );
  }
}
