import '../../breeds/data/breed_vet_catalog.dart';
import '../../breeds/models/breed.dart';
import '../../inventory/models/inventory_item.dart';

/// Arma el contexto que acompaña cada pregunta: el inventario del usuario y,
/// si la consulta empezó desde una raza, su ficha veterinaria. Con esto el
/// asistente recomienda primero los insumos que el usuario ya tiene.
String buildAssistantContext({
  required DateTime now,
  List<InventoryItem>? inventory,
  Breed? breed,
}) {
  final buffer = StringBuffer()
    ..writeln('Fecha de hoy: ${_date(now)}.')
    ..writeln();

  if (inventory == null) {
    buffer.writeln('No se pudo leer el inventario del usuario.');
  } else {
    final inStock = inventory.where((i) => i.stock > 0).toList();
    final soldOut = inventory.where((i) => i.stock <= 0).toList();
    if (inStock.isEmpty) {
      buffer.writeln('El usuario no tiene insumos veterinarios en existencia.');
    } else {
      buffer.writeln('Insumos veterinarios en el inventario del usuario:');
      for (final item in inStock) {
        final units = item.stock == 1 ? 'unidad' : 'unidades';
        buffer.writeln(
          '- ${item.name} (${item.category}): ${item.stock} $units',
        );
      }
    }
    if (soldOut.isNotEmpty) {
      buffer.writeln('Agotados: ${soldOut.map((i) => i.name).join(', ')}.');
    }
  }

  if (breed != null) {
    final vet = resolveVetInfo(breed);
    buffer
      ..writeln()
      ..writeln('La consulta es sobre la raza ${breed.name}.')
      ..writeln(
        'Origen: ${breed.origin}. Aptitud: ${breed.purpose}. '
        'Peso aproximado: ${breed.weight}.',
      )
      ..writeln('Descripción veterinaria: ${vet.description}');
    if (vet.care.isNotEmpty) {
      buffer.writeln('Cuidados sugeridos: ${vet.care.join('; ')}.');
    }
    if (vet.diseases.isNotEmpty) {
      buffer.writeln('Enfermedades a vigilar: ${vet.diseases.join('; ')}.');
    }
  }

  return buffer.toString().trim();
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';
