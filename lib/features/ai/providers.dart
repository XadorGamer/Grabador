import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/settings.dart';

/// Descripción de un proveedor de IA para la UI y los avisos de privacidad.
class AiProviderInfo {
  const AiProviderInfo({
    required this.id,
    required this.name,
    required this.local,
    required this.mayCost,
    required this.needsKey,
    required this.defaultModel,
    this.defaultBaseUrl = '',
    this.suggestedModels = const [],
  });

  final String id;
  final String name;

  /// true si los datos no salen del dispositivo/red local.
  final bool local;
  final bool mayCost;
  final bool needsKey;
  final String defaultModel;
  final String defaultBaseUrl;
  final List<String> suggestedModels;
}

const aiProviders = <AiProviderInfo>[
  AiProviderInfo(
    id: 'extractive',
    name: 'Local sin modelo (extractivo)',
    local: true,
    mayCost: false,
    needsKey: false,
    defaultModel: 'reglas',
  ),
  AiProviderInfo(
    id: 'ollama',
    name: 'Ollama (local / red local)',
    local: true,
    mayCost: false,
    needsKey: false,
    defaultModel: 'qwen3:8b',
    defaultBaseUrl: 'http://localhost:11434',
    suggestedModels: ['qwen3:8b', 'qwen3:4b', 'llama3.2:3b', 'gemma3:4b', 'mistral-small3.2'],
  ),
  AiProviderInfo(
    id: 'openai_compatible',
    name: 'Servidor compatible OpenAI (llama.cpp, LM Studio)',
    local: true,
    mayCost: false,
    needsKey: false,
    defaultModel: 'local-model',
    defaultBaseUrl: 'http://localhost:8080/v1',
  ),
  AiProviderInfo(
    id: 'gemini',
    name: 'Google Gemini API',
    local: false,
    mayCost: true,
    needsKey: true,
    defaultModel: 'gemini-2.5-flash',
    defaultBaseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    suggestedModels: ['gemini-2.5-flash', 'gemini-2.5-pro'],
  ),
  AiProviderInfo(
    id: 'openai',
    name: 'OpenAI API',
    local: false,
    mayCost: true,
    needsKey: true,
    defaultModel: 'gpt-4.1-mini',
    defaultBaseUrl: 'https://api.openai.com/v1',
  ),
  AiProviderInfo(
    id: 'anthropic',
    name: 'Anthropic Claude API',
    local: false,
    mayCost: true,
    needsKey: true,
    defaultModel: 'claude-opus-5-5',
    defaultBaseUrl: 'https://api.anthropic.com',
    suggestedModels: ['claude-opus-5-5', 'claude-sonnet-5-5', 'claude-haiku-5-5'],
  ),
];

AiProviderInfo aiProviderById(String id) =>
    aiProviders.firstWhere((p) => p.id == id, orElse: () => aiProviders.first);

class AiException implements Exception {
  AiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Interfaz común de los modelos de lenguaje.
abstract class LlmClient {
  AiProviderInfo get info;
  String get model;
  Future<String> complete({
    required String system,
    required String user,
    bool json = false,
    int maxTokens = 8000,
  });
}

Future<LlmClient?> buildLlmClient(Settings s, SecretStore secrets) async {
  final info = aiProviderById(s.aiProvider);
  final model = s.aiModel.isEmpty ? info.defaultModel : s.aiModel;
  final base = s.aiBaseUrl.isEmpty ? info.defaultBaseUrl : s.aiBaseUrl;
  switch (info.id) {
    case 'ollama':
      return OllamaClient(info, model, base);
    case 'openai_compatible':
      return OpenAiClient(info, model, base, await secrets.apiKey(info.id));
    case 'openai':
      final key = await secrets.apiKey(info.id);
      if (key == null) throw AiException('missing_key');
      return OpenAiClient(info, model, base, key);
    case 'gemini':
      final key = await secrets.apiKey(info.id);
      if (key == null) throw AiException('missing_key');
      return GeminiClient(info, model, base, key);
    case 'anthropic':
      final key = await secrets.apiKey(info.id);
      if (key == null) throw AiException('missing_key');
      return AnthropicClient(info, model, base, key);
    default:
      return null; // extractivo: sin LLM
  }
}

const _timeout = Duration(minutes: 10);

Map<String, dynamic> _decode(http.Response r) {
  final body = utf8.decode(r.bodyBytes);
  if (r.statusCode < 200 || r.statusCode >= 300) {
    var msg = body;
    try {
      final j = jsonDecode(body);
      msg = (j['error'] is Map ? j['error']['message'] : j['error'])?.toString() ?? body;
    } catch (_) {}
    throw AiException('HTTP ${r.statusCode}: $msg');
  }
  return jsonDecode(body) as Map<String, dynamic>;
}

class OllamaClient implements LlmClient {
  OllamaClient(this.info, this.model, this.baseUrl);
  @override
  final AiProviderInfo info;
  @override
  final String model;
  final String baseUrl;

  @override
  Future<String> complete(
      {required String system,
      required String user,
      bool json = false,
      int maxTokens = 8000}) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/chat'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'stream': false,
              if (json) 'format': 'json',
              'options': {'num_ctx': 16384, 'num_predict': maxTokens},
              'messages': [
                {'role': 'system', 'content': system},
                {'role': 'user', 'content': user},
              ],
            }))
        .timeout(_timeout);
    final j = _decode(r);
    return (j['message']?['content'] ?? '').toString();
  }
}

class OpenAiClient implements LlmClient {
  OpenAiClient(this.info, this.model, this.baseUrl, this.apiKey);
  @override
  final AiProviderInfo info;
  @override
  final String model;
  final String baseUrl;
  final String? apiKey;

  @override
  Future<String> complete(
      {required String system,
      required String user,
      bool json = false,
      int maxTokens = 8000}) async {
    final r = await http
        .post(Uri.parse('$baseUrl/chat/completions'),
            headers: {
              'content-type': 'application/json',
              if (apiKey != null) 'authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': maxTokens,
              if (json) 'response_format': {'type': 'json_object'},
              'messages': [
                {'role': 'system', 'content': system},
                {'role': 'user', 'content': user},
              ],
            }))
        .timeout(_timeout);
    final j = _decode(r);
    return (j['choices']?[0]?['message']?['content'] ?? '').toString();
  }
}

class GeminiClient implements LlmClient {
  GeminiClient(this.info, this.model, this.baseUrl, this.apiKey);
  @override
  final AiProviderInfo info;
  @override
  final String model;
  final String baseUrl;
  final String apiKey;

  @override
  Future<String> complete(
      {required String system,
      required String user,
      bool json = false,
      int maxTokens = 8000}) async {
    final r = await http
        .post(Uri.parse('$baseUrl/models/$model:generateContent'),
            headers: {
              'content-type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': system}
                ]
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': user}
                  ]
                }
              ],
              'generationConfig': {
                'maxOutputTokens': maxTokens,
                if (json) 'responseMimeType': 'application/json',
              },
            }))
        .timeout(_timeout);
    final j = _decode(r);
    final parts = j['candidates']?[0]?['content']?['parts'] as List? ?? [];
    return parts.map((p) => p['text'] ?? '').join();
  }
}

/// Claude mediante la API Messages (HTTP directo: no hay SDK oficial para
/// Dart). Requiere una clave de API de Anthropic (consola de Claude), que es
/// distinta de una suscripción a Claude o Claude Code.
class AnthropicClient implements LlmClient {
  AnthropicClient(this.info, this.model, this.baseUrl, this.apiKey);
  @override
  final AiProviderInfo info;
  @override
  final String model;
  final String baseUrl;
  final String apiKey;

  @override
  Future<String> complete(
      {required String system,
      required String user,
      bool json = false,
      int maxTokens = 8000}) async {
    final r = await http
        .post(Uri.parse('$baseUrl/v1/messages'),
            headers: {
              'content-type': 'application/json',
              'x-api-key': apiKey,
              'anthropic-version': '2026-10-21',
              // Reintento automático con otro modelo si hay un rechazo.
              'anthropic-beta': 'server-side-fallback-2026-07-01',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': maxTokens,
              'fallbacks': 'default',
              'system': system,
              'messages': [
                {'role': 'user', 'content': user},
              ],
            }))
        .timeout(_timeout);
    final j = _decode(r);
    if (j['stop_reason'] == 'refusal') {
      throw AiException('El modelo rechazó la solicitud.');
    }
    final content = j['content'] as List? ?? [];
    return content
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] ?? '')
        .join();
  }
}

/// Extrae el primer objeto JSON de una respuesta (tolera ```json ... ```).
Map<String, dynamic> parseJsonObject(String text) {
  var t = text.trim();
  final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(t);
  if (fence != null) t = fence.group(1)!.trim();
  final start = t.indexOf('{');
  final end = t.lastIndexOf('}');
  if (start < 0 || end <= start) throw AiException('Respuesta sin JSON');
  return jsonDecode(t.substring(start, end + 1)) as Map<String, dynamic>;
}

final llmClientProvider = FutureProvider<LlmClient?>((ref) async {
  final s = ref.watch(settingsProvider);
  return buildLlmClient(s, ref.read(secretStoreProvider));
});
