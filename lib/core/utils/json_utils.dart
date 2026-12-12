import 'dart:convert';

Map<String, dynamic>? asJsonMap(dynamic data) {
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  if (data is String) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
  }
  return null;
}

/// Open Trivia DB reports its own status in the body, always with HTTP 200.
int? triviaResponseCode(dynamic data) {
  final code = asJsonMap(data)?['response_code'];
  return code is int ? code : null;
}
