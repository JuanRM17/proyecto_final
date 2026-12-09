enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.isError = false,
    this.isStreaming = false,
  });

  final ChatRole role;
  final String text;

  /// Respuesta que falló; se muestra con opción de reintentar y no se envía
  /// como parte del historial.
  final bool isError;

  /// Respuesta que todavía se está recibiendo.
  final bool isStreaming;

  bool get isUser => role == ChatRole.user;

  ChatMessage copyWith({String? text, bool? isError, bool? isStreaming}) {
    return ChatMessage(
      role: role,
      text: text ?? this.text,
      isError: isError ?? this.isError,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

/// Convierte la conversación visible en el historial que espera el proxy:
/// alterna usuario/asistente y termina en el usuario. Descarta las
/// respuestas con error junto con la pregunta que las originó, y las
/// respuestas vacías.
List<Map<String, String>> buildApiHistory(List<ChatMessage> messages) {
  final history = <Map<String, String>>[];
  for (final m in messages) {
    final text = m.text.trim();
    if (m.isUser) {
      if (text.isEmpty) continue;
      if (history.isNotEmpty && history.last['role'] == 'user') {
        // Dos preguntas seguidas (la anterior no tuvo respuesta): se queda
        // la más reciente.
        history.removeLast();
      }
      history.add({'role': 'user', 'content': text});
    } else {
      if (history.isEmpty || history.last['role'] != 'user') continue;
      if (m.isError || text.isEmpty) {
        history.removeLast();
        continue;
      }
      history.add({'role': 'assistant', 'content': text});
    }
  }
  return history;
}
