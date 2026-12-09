import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final/features/assistant/data/assistant_context.dart';
import 'package:proyecto_final/features/assistant/data/vet_assistant_api.dart';
import 'package:proyecto_final/features/assistant/models/chat_message.dart';
import 'package:proyecto_final/features/breeds/models/breed.dart';
import 'package:proyecto_final/features/inventory/models/inventory_item.dart';

ChatMessage user(String t) => ChatMessage(role: ChatRole.user, text: t);
ChatMessage bot(String t, {bool error = false}) =>
    ChatMessage(role: ChatRole.assistant, text: t, isError: error);

InventoryItem item(String name, int purchased, {int used = 0}) => InventoryItem(
  productId: name,
  name: name,
  category: 'Desparasitantes',
  imageUrl: '',
  purchased: purchased,
  adjustment: -used,
  lastPurchase: DateTime(2026, 12, 1),
);

void main() {
  group('parseAssistantLine', () {
    test('lee fragmentos, reinicio y fin', () {
      expect(
        (parseAssistantLine('data: {"t":"Hola"}') as AssistantDelta).text,
        'Hola',
      );
      expect(parseAssistantLine('data: {"reset":true}'), isA<AssistantReset>());
      final done = parseAssistantLine(
        'data: {"done":true,"truncated":true}',
      ) as AssistantDone;
      expect(done.truncated, isTrue);
    });

    test('ignora líneas vacías o inválidas', () {
      expect(parseAssistantLine(''), isNull);
      expect(parseAssistantLine('event: ping'), isNull);
      expect(parseAssistantLine('data: no-es-json'), isNull);
    });

    test('convierte los errores del proxy en excepciones', () {
      expect(
        () => parseAssistantLine('data: {"error":"Sin servicio"}'),
        throwsA(
          isA<AssistantException>().having(
            (e) => e.message,
            'message',
            'Sin servicio',
          ),
        ),
      );
    });
  });

  group('buildApiHistory', () {
    test('alterna usuario y asistente', () {
      final history = buildApiHistory([user('a'), bot('b'), user('c')]);
      expect(history.map((m) => m['role']), ['user', 'assistant', 'user']);
      expect(history.last['content'], 'c');
    });

    test('descarta la pregunta que terminó en error', () {
      final history = buildApiHistory([
        user('a'),
        bot('b'),
        user('falló'),
        bot('Sin conexión', error: true),
        user('otra vez'),
      ]);
      expect(history.map((m) => m['content']), ['a', 'b', 'otra vez']);
    });

    test('se queda con la pregunta más reciente si hay dos seguidas', () {
      final history = buildApiHistory([user('vieja'), user('nueva')]);
      expect(history, [
        {'role': 'user', 'content': 'nueva'},
      ]);
    });
  });

  group('buildAssistantContext', () {
    final now = DateTime(2026, 12, 9);

    test('lista existencias y agotados', () {
      final context = buildAssistantContext(
        now: now,
        inventory: [item('Ivermectina', 3), item('Vitamina AD3E', 2, used: 2)],
      );
      expect(context, contains('09/12/2026'));
      expect(context, contains('- Ivermectina (Desparasitantes): 3 unidades'));
      expect(context, contains('Agotados: Vitamina AD3E.'));
    });

    test('avisa cuando no hay inventario', () {
      expect(
        buildAssistantContext(now: now, inventory: const []),
        contains('no tiene insumos'),
      );
      expect(
        buildAssistantContext(now: now),
        contains('No se pudo leer el inventario'),
      );
    });

    test('incluye la ficha de la raza consultada', () {
      final context = buildAssistantContext(
        now: now,
        inventory: const [],
        breed: Breed.fromMap('brahman', {'name': 'Brahman', 'origin': 'India'}),
      );
      expect(context, contains('raza Brahman'));
      expect(context, contains('Enfermedades a vigilar'));
    });
  });
}
