import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../breeds/models/breed.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../data/assistant_context.dart';
import '../data/vet_assistant_api.dart';
import '../models/chat_message.dart';

final vetAssistantApiProvider = Provider<VetAssistantApi>(
  (ref) => VetAssistantApi(
    idToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
  ),
);

class AssistantState {
  const AssistantState({
    this.messages = const [],
    this.sending = false,
    this.breed,
  });

  final List<ChatMessage> messages;
  final bool sending;

  /// Raza desde la que se abrió el asistente; su ficha va en el contexto.
  final Breed? breed;

  AssistantState copyWith({
    List<ChatMessage>? messages,
    bool? sending,
    Breed? Function()? breed,
  }) {
    return AssistantState(
      messages: messages ?? this.messages,
      sending: sending ?? this.sending,
      breed: breed != null ? breed() : this.breed,
    );
  }
}

/// Conversación con el asistente veterinario. Se conserva mientras la app
/// está abierta y se reinicia al cambiar de usuario.
class AssistantController extends Notifier<AssistantState> {
  StreamSubscription<AssistantEvent>? _subscription;

  @override
  AssistantState build() {
    ref.watch(sessionProvider.select((u) => u?.uid));
    ref.onDispose(() => _subscription?.cancel());
    return const AssistantState();
  }

  void focusBreed(Breed? breed) {
    if (state.breed?.id == breed?.id) return;
    state = state.copyWith(breed: () => breed);
  }

  Future<void> send(String text) async {
    final question = text.trim();
    if (question.isEmpty || state.sending) return;

    final messages = [
      ...state.messages,
      ChatMessage(role: ChatRole.user, text: question),
    ];
    final history = buildApiHistory(messages);
    final context = buildAssistantContext(
      now: DateTime.now(),
      inventory: ref.read(inventoryProvider).value,
      breed: state.breed,
    );

    state = state.copyWith(
      sending: true,
      messages: [
        ...messages,
        const ChatMessage(
          role: ChatRole.assistant,
          text: '',
          isStreaming: true,
        ),
      ],
    );

    await _subscription?.cancel();
    _subscription = ref
        .read(vetAssistantApiProvider)
        .ask(history: history, context: context)
        .listen(
          _onEvent,
          onError: (Object error) => _fail(
            error is AssistantException
                ? error.message
                : 'No se pudo obtener la respuesta. Intenta de nuevo.',
          ),
          onDone: _finish,
          cancelOnError: true,
        );
  }

  /// Vuelve a enviar la última pregunta después de un error.
  Future<void> retry() async {
    final messages = [...state.messages];
    if (messages.isEmpty || !messages.last.isError) return;
    messages.removeLast();
    if (messages.isEmpty || !messages.last.isUser) return;
    final question = messages.removeLast().text;
    state = state.copyWith(messages: messages);
    await send(question);
  }

  /// Detiene la respuesta en curso y conserva lo que ya llegó.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    final last = state.messages.isEmpty ? null : state.messages.last;
    if (last != null && last.isStreaming && last.text.trim().isEmpty) {
      _replaceLast(
        last.copyWith(
          text: 'Respuesta detenida.',
          isError: true,
          isStreaming: false,
        ),
      );
    } else {
      _finish();
    }
    state = state.copyWith(sending: false);
  }

  Future<void> clear() async {
    await _subscription?.cancel();
    _subscription = null;
    state = AssistantState(breed: state.breed);
  }

  void _onEvent(AssistantEvent event) {
    final last = state.messages.last;
    switch (event) {
      case AssistantDelta(:final text):
        _replaceLast(last.copyWith(text: last.text + text));
      case AssistantReset():
        _replaceLast(last.copyWith(text: ''));
      case AssistantDone(:final truncated):
        if (truncated) {
          _replaceLast(
            last.copyWith(text: '${last.text}\n\n(Respuesta recortada.)'),
          );
        }
    }
  }

  void _fail(String message) {
    _replaceLast(
      ChatMessage(role: ChatRole.assistant, text: message, isError: true),
    );
    state = state.copyWith(sending: false);
  }

  void _finish() {
    if (state.messages.isEmpty) return;
    final last = state.messages.last;
    if (last.isStreaming) {
      _replaceLast(last.copyWith(isStreaming: false));
    }
    state = state.copyWith(sending: false);
  }

  void _replaceLast(ChatMessage message) {
    state = state.copyWith(
      messages: [
        ...state.messages.sublist(0, state.messages.length - 1),
        message,
      ],
    );
  }
}

final assistantProvider = NotifierProvider<AssistantController, AssistantState>(
  AssistantController.new,
);
