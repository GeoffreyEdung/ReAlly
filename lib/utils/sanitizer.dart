class Sanitizer {
  /// Basic sanitization to remove non-printable characters and trim whitespace.
  static String sanitize(String input) {
    // Remove characters that might be used for basic injection or control characters
    // This is a simple starting point for mobile inputs.
    return input.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
  }

  /// Sanitizes all string values in a map (useful for Firestore data).
  static Map<String, dynamic> sanitizeMap(Map<String, dynamic> data) {
    Map<String, dynamic> sanitizedData = {};
    data.forEach((key, value) {
      if (value is String) {
        sanitizedData[key] = sanitize(value);
      } else if (value is Map<String, dynamic>) {
        sanitizedData[key] = sanitizeMap(value);
      } else {
        sanitizedData[key] = value;
      }
    });
    return sanitizedData;
  }
}
