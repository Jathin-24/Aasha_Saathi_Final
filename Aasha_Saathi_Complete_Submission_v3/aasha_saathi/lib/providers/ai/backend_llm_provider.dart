import 'dart:convert';

import 'package:aasha_saathi/core/config.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';
import 'package:http/http.dart' as http;

/// Cloud LLM through the project's backend, which holds the API key.
class BackendLlmProvider implements LlmProvider {
  BackendLlmProvider([http.Client? client]) : _client = client ?? http.Client();
  final http.Client _client;

  @override
  Future<String> complete({
    required String utterance,
    required AppLanguage language,
    required List<Map<String, String>> history,
  }) async {
    final response = await _client.post(
      AppConfig.endpoint('/v1/converse'),
      headers: {...AppConfig.headers, 'Content-Type': 'application/json'},
      body: jsonEncode({'utterance': utterance, 'language': language.name, 'history': history}),
    );
    if (response.statusCode != 200) {
      throw http.ClientException('backend ${response.statusCode}');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return body['raw'] as String;
  }
}
