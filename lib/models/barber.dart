class Barber {
  final String id;
  final String name;
  final String imageUrl;
  final String specialty;
  final List<String> skills;
  final bool isAvailable;
  final double rating;

  const Barber({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.specialty,
    this.skills = const [],
    this.isAvailable = true,
    this.rating = 5.0,
  });

  // Convertir a Map para Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'specialty': specialty,
      'skills': skills,
      'isAvailable': isAvailable,
      'rating': rating,
    };
  }

  // Crear desde Map (Firebase)
  factory Barber.fromMap(Map<String, dynamic> map, String documentId) {
    return Barber(
      id: documentId,
      name: map['name'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      specialty: map['specialty'] ?? '',
      skills: List<String>.from(map['skills'] ?? []),
      isAvailable: map['isAvailable'] ?? true,
      rating: (map['rating'] ?? 5.0).toDouble(),
    );
  }

  // Copiar con modificaciones
  Barber copyWith({
    String? id,
    String? name,
    String? imageUrl,
    String? specialty,
    List<String>? skills,
    bool? isAvailable,
    double? rating,
  }) {
    return Barber(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      specialty: specialty ?? this.specialty,
      skills: skills ?? this.skills,
      isAvailable: isAvailable ?? this.isAvailable,
      rating: rating ?? this.rating,
    );
  }
}