class Breed {
  const Breed({
    required this.id,
    required this.name,
    required this.origin,
    required this.purpose,
    required this.weight,
    required this.description,
    required this.traits,
    required this.imageUrl,
    this.vetDescription = '',
    this.care = const [],
    this.diseases = const [],
  });

  final String id;
  final String name;
  final String origin;
  final String purpose;
  final String weight;
  final String description;
  final List<String> traits;
  final String imageUrl;

  /// Campos veterinarios opcionales en Firebase (`vetDescription`, `care`,
  /// `diseases`). Si faltan, la ficha usa el catálogo local.
  final String vetDescription;
  final List<String> care;
  final List<String> diseases;

  factory Breed.fromMap(String id, Map<String, dynamic> map) {
    return Breed(
      id: id,
      name: map['name'] as String? ?? id,
      origin: map['origin'] as String? ?? '',
      purpose: map['purpose'] as String? ?? '',
      weight: map['weight'] as String? ?? '',
      description: map['description'] as String? ?? '',
      traits: _stringList(map['traits']),
      imageUrl: map['imageUrl'] as String? ?? '',
      vetDescription: map['vetDescription'] as String? ?? '',
      care: _stringList(map['care']),
      diseases: _stringList(map['diseases']),
    );
  }

  /// Realtime Database puede devolver las listas como List o como Map.
  static List<String> _stringList(Object? raw) {
    if (raw is List) {
      return raw.whereType<Object>().map((e) => e.toString()).toList();
    }
    if (raw is Map) return raw.values.map((e) => e.toString()).toList();
    return const [];
  }
}
