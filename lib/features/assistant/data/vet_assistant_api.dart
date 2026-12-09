import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/ai_config.dart';

/// Evento recibido del proxy mientras se genera la respuesta.
sealed class AssistantEvent {
  const AssistantEvent();
}

class AssistantDelta extends AssistantEvent {
  const AssistantDelta(this.text);
  final String text;
}

/// Descarta el texto recibido: otro modelo vuelve a responder desde cero.
class AssistantReset extends AssistantEvent {
  const AssistantReset();
}

class AssistantDone extends AssistantEvent {
  const AssistantDone({this.truncated = false});
  final bool truncated;
}

class AssistantException implements Exception {
  const AssistantException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Interpreta una línea `data: {...}` del stream. Devuelve null para líneas
/// vacías o desconocidas y lanza [AssistantException] si el proxy reporta
/// un error.
AssistantEvent? parseAssistantLine(String line) {
  if (!line.startsWith('data:')) return null;
  final Object? decoded;
  try {
    decoded = jsonDecode(line.substring(5).trim());
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, dynamic>) return null;

  final error = decoded['error'];
  if (error is String) throw AssistantException(error);
  final text = decoded['t'];
  if (text is String) return AssistantDelta(text);
  if (decoded['reset'] == true) return const AssistantReset();
  if (decoded['done'] == true) {
    return AssistantDone(truncated: decoded['truncated'] == true);
  }
  return null;
}

/// Cliente del proxy del asistente veterinario (ver `ai_proxy/`).
class VetAssistantApi {
  VetAssistantApi({
    required this.idToken,
    http.Client? client,
    this.baseUrl = kAiProxyUrl,
  }) : _client = client ?? http.Client();

  /// Token de sesión de Firebase que el proxy verifica.
  final Future<String?> Function() idToken;
  final String baseUrl;
  final http.Client _client;

  Stream<AssistantEvent> ask({
    required List<Map<String, String>> history,
    String context = '',
  }) async* {
    final token = await idToken();
    if (token == null) {
      throw const AssistantException('Inicia sesión para usar el asistente.');
    }

    final request = http.Request('POST', Uri.parse('$baseUrl/chat'))
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode({'messages': history, 'context': context});

    final http.StreamedResponse response;
    try {
      response = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const AssistantException(
        'El asistente tardó demasiado en responder. Intenta de nuevo.',
      );
    } on http.ClientException {
      throw const AssistantException(
        'No se pudo conectar con el asistente. Revisa tu conexión.',
      );
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw AssistantException(_errorMessage(body));
    }

    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        // Si el proxy deja de enviar datos, no se queda esperando para siempre.
        .timeout(const Duration(seconds: 90));
    try {
      await for (final line in lines) {
        final event = parseAssistantLine(line);
        if (event == null) continue;
        yield event;
        if (event is AssistantDone) return;
      }
    } on TimeoutException {
      throw const AssistantException(
        'Se interrumpió la respuesta. Intenta de nuevo.',
      );
    } on http.ClientException {
      throw const AssistantException(
        'Se perdió la conexión con el asistente. Intenta de nuevo.',
      );
    }
    throw const AssistantException(
      'Se interrumpió la respuesta. Intenta de nuevo.',
    );
  }

  static String _errorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } on FormatException {
      // Respuesta que no es JSON.
    }
    return 'El asistente no está disponible por ahora. Intenta más tarde.';
  }
}
