import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/features/breeds/data/breed_vet_catalog.dart';
import 'package:proyecto_final/features/breeds/models/breed.dart';

Breed _breed(String name, [Map<String, dynamic> extra = const {}]) =>
    Breed.fromMap(name.toLowerCase(), {'name': name, ...extra});

void main() {
  test('reconoce razas por nombre, sin importar acentos ni mayúsculas', () {
    expect(resolveVetInfo(_breed('Holstein Friesian')).diseases,
        contains(startsWith('Mastitis')));
    expect(resolveVetInfo(_breed('Charolés')).isGeneric, isFalse);
    expect(resolveVetInfo(_breed('Red Angus')).isGeneric, isFalse);
  });

  test('Brangus no se confunde con Angus', () {
    final brangus = resolveVetInfo(_breed('Brangus'));
    final angus = resolveVetInfo(_breed('Angus'));
    expect(brangus.description, isNot(angus.description));
  });

  test('raza desconocida usa recomendaciones generales', () {
    expect(resolveVetInfo(_breed('Wagyu')).isGeneric, isTrue);
  });

  test('los datos de Firebase tienen prioridad', () {
    final info = resolveVetInfo(_breed('Wagyu', {
      'vetDescription': 'Desde Firebase',
      'diseases': {'a': 'Enfermedad X'},
    }));
    expect(info.description, 'Desde Firebase');
    expect(info.diseases, ['Enfermedad X']);
    expect(info.care, isNotEmpty);
    expect(info.isGeneric, isFalse);
  });
}
