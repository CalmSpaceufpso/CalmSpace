import 'user_profile.dart';

class PsychologistModel {
  final String id;
  final String name;
  final String specialty;
  final String? photoUrl;
  final String? modalidad;
  final double rating;
  final int reviewCount;
  final int yearsOfExperience;
  final double? pricePerSession;
  final bool isAvailable;
  final List<String> areas;

  const PsychologistModel({
    required this.id,
    required this.name,
    required this.specialty,
    this.photoUrl,
    this.modalidad,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.yearsOfExperience = 0,
    this.pricePerSession,
    this.isAvailable = true,
    this.areas = const [],
  });

  /// Temas del psicólogo: sus áreas guardadas y los que nombra su
  /// especialidad (por ejemplo, "Ansiedad y Depresión").
  List<String> get topics {
    final text = _fold(specialty);
    return [
      for (final topic in psychologyAreas)
        if (areas.contains(topic) || text.contains(_fold(topic))) topic,
    ];
  }

  /// Minúsculas y sin tildes, para comparar textos.
  static String _fold(String value) {
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    return value
        .toLowerCase()
        .split('')
        .map((c) => accents[c] ?? c)
        .join();
  }

  static String? _firstText(Object? first, Object? second) {
    for (final value in [first, second]) {
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  factory PsychologistModel.fromFirestore(Map<String, dynamic> data, String id) {
    return PsychologistModel(
      id: id,
      name: data['name'] ?? data['fullName'] ?? '',
      specialty: data['specialty'] ?? '',
      photoUrl: data['photoUrl'] as String?,
      // Un valor vacío cuenta como sin modalidad.
      modalidad: _firstText(data['modality'], data['modalidad']),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as int?) ?? 0,
      yearsOfExperience: (data['experienceYears'] as int?) ?? 0,
      pricePerSession: (data['pricePerSession'] as num?)?.toDouble(),
      isAvailable: data['isAvailable'] as bool? ?? true,
      areas: data['areas'] is List
          ? (data['areas'] as List).whereType<String>().toList()
          : const [],
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'specialty': specialty,
    'photoUrl': photoUrl,
    'modalidad': modalidad,
    'rating': rating,
    'reviewCount': reviewCount,
    'yearsOfExperience': yearsOfExperience,
    'pricePerSession': pricePerSession,
    'isAvailable': isAvailable,
    'areas': areas,
  };
}