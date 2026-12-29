import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import '../models/chat_search.dart';

/// Talks to our Supabase function "chat", which asks Gemini or Groq. The keys
/// of the AI services stay on Supabase and are never in the app.
class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  /// Step 1: the AI turns a message into filters. [earlier] are the filters of
  /// the message before, so "and for 5 people?" works.
  Future<ChatFilters> understand(
    String message, {
    required List<String> areas,
    ChatFilters? earlier,
  }) async {
    final answer = await _ask({
      'step': 'understand',
      'message': message,
      'areas': areas,
      if (earlier != null) 'earlier': earlier.toJson(),
    });
    return ChatFilters.fromJson(answer['filters'] as Map<String, dynamic>);
  }

  /// Step 2: the AI writes a short reply about the facts that we found.
  Future<String> writeReply(String message, Map<String, dynamic> facts) async {
    final answer = await _ask({
      'step': 'reply',
      'message': message,
      'results': facts,
    });
    return answer['reply'] as String;
  }

  Future<Map<String, dynamic>> _ask(Map<String, dynamic> body) async {
    final response = await _client.functions
        .invoke('chat', body: body)
        // A little longer than Gemini and Groq together (4 + 8 seconds)
        .timeout(const Duration(seconds: 15));
    return response.data as Map<String, dynamic>;
  }
}

final chatRepositoryProvider = Provider(
  (ref) => ChatRepository(Supabase.instance.client),
);
