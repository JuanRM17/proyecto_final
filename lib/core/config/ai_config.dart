/// URL del proxy del asistente veterinario (Cloudflare Worker de `ai_proxy/`).
///
/// La clave de la API de Gemini vive en el Worker, nunca en la app. Después
/// de `npx wrangler deploy`, pega aquí la URL que imprime, o pásala al
/// compilar: `flutter run --dart-define=AI_PROXY_URL=https://...`.
const kAiProxyUrl = String.fromEnvironment(
  'AI_PROXY_URL',
  defaultValue: 'https://ganaderiapp-ai.ganaderiapp-juampa.workers.dev',
);

bool get isAiProxyConfigured =>
    kAiProxyUrl.startsWith('https://') && !kAiProxyUrl.contains('REEMPLAZA');
                                                