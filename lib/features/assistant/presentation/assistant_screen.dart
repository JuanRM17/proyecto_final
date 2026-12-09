import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/ai_config.dart';
import '../../../core/utils/responsive.dart';
import '../../breeds/models/breed.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../models/chat_message.dart';
import '../providers/assistant_provider.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.breed});

  /// Raza desde la que se abrió el asistente, si la hay.
  final Breed? breed;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.breed != null) {
      Future.microtask(
        () => ref.read(assistantProvider.notifier).focusBreed(widget.breed),
      );
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send([String? suggestion]) {
    final text = suggestion ?? _input.text;
    if (text.trim().isEmpty) return;
    ref.read(assistantProvider.notifier).send(text);
    _input.clear();
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nueva conversación'),
        content: const Text('Se borrarán los mensajes de esta conversación.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(assistantProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    // Mantiene el inventario cargado para incluirlo en cada pregunta.
    ref.watch(inventoryProvider);
    final state = ref.watch(assistantProvider);
    final controller = ref.read(assistantProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistente veterinario'),
        actions: [
          IconButton(
            tooltip: 'Nueva conversación',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: state.messages.isEmpty ? null : _confirmClear,
          ),
        ],
      ),
      body: !isAiProxyConfigured
          ? const _NotConfigured()
          : ResponsiveCenter(
              maxWidth: 800,
              child: Column(
                children: [
                  if (state.breed != null)
                    _BreedBanner(
                      breed: state.breed!,
                      onClear: () => controller.focusBreed(null),
                    ),
                  Expanded(
                    child: state.messages.isEmpty
                        ? _Welcome(breed: state.breed, onSuggestion: _send)
                        : _MessageList(
                            messages: state.messages,
                            onRetry: controller.retry,
                          ),
                  ),
                  _Composer(
                    controller: _input,
                    sending: state.sending,
                    onSend: _send,
                    onStop: controller.stop,
                  ),
                ],
              ),
            ),
    );
  }
}

class _BreedBanner extends StatelessWidget {
  const _BreedBanner({required this.breed, required this.onClear});

  final Breed breed;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          avatar: const Icon(Icons.menu_book_outlined, size: 18),
          label: Text('Consultando sobre ${breed.name}'),
          onDeleted: onClear,
          deleteButtonTooltipMessage: 'Quitar raza',
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.breed, required this.onSuggestion});

  final Breed? breed;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = breed?.name;
    final suggestions = name != null
        ? [
            '¿Qué vacunas necesita un $name?',
            '¿Qué enfermedades debo vigilar en el $name?',
            '¿Cómo adapto la alimentación de un $name en temporada seca?',
          ]
        : const [
            'Mi becerro tiene diarrea desde ayer, ¿qué hago?',
            '¿Cada cuánto debo desparasitar a mis vacas?',
            '¿Qué insumos de mi inventario sirven para curar heridas?',
            'Arma un calendario de vacunación para ganado de carne',
          ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.support_agent, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          '¿En qué te ayudo con tu ganado?',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Pregunta sobre síntomas, vacunación, desparasitación o el uso de '
          'tus insumos. El asistente conoce tu inventario.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in suggestions)
              ActionChip(label: Text(s), onPressed: () => onSuggestion(s)),
          ],
        ),
      ],
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.messages, required this.onRetry});

  final List<ChatMessage> messages;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Lista invertida: el último mensaje queda abajo y la vista lo sigue
    // mientras crece la respuesta.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: messages.length,
      itemBuilder: (context, i) {
        final message = messages[messages.length - 1 - i];
        final isLast = i == 0;
        return _Bubble(
          message: message,
          onRetry: isLast && message.isError ? onRetry : null,
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onRetry});

  final ChatMessage message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isUser = message.isUser;

    final Color background;
    final Color foreground;
    if (isUser) {
      background = scheme.primary;
      foreground = scheme.onPrimary;
    } else if (message.isError) {
      background = scheme.errorContainer;
      foreground = scheme.onErrorContainer;
    } else {
      background = scheme.surfaceContainerHigh;
      foreground = scheme.onSurface;
    }

    final Widget content;
    if (message.isStreaming && message.text.isEmpty) {
      content = const _Thinking();
    } else if (isUser) {
      content = Text(message.text, style: TextStyle(color: foreground));
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            message.text,
            style: theme.textTheme.bodyLarge?.copyWith(color: foreground),
          ),
          if (onRetry != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ),
        ],
      );
    }

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 18),
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: scheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Analizando tu consulta…',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: sending ? null : (_) => onSend(),
                    decoration: const InputDecoration(
                      hintText: 'Describe el caso de tu animal…',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                sending
                    ? IconButton.filledTonal(
                        tooltip: 'Detener',
                        onPressed: onStop,
                        icon: const Icon(Icons.stop),
                      )
                    : IconButton.filled(
                        tooltip: 'Enviar',
                        onPressed: onSend,
                        icon: const Icon(Icons.send),
                      ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Orientación general con IA; no sustituye la revisión de un '
              'médico veterinario.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'El asistente aún no está configurado',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Publica el proxy de ai_proxy/ y escribe su URL en '
              'lib/core/config/ai_config.dart.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
