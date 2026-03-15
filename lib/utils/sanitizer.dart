class Sanitizer {
  /// Basic sanitization to remove non-printable characters and trim whitespace.
  static String sanitize(String input) {
    // Remove control characters (including null)
    String result = input.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    
    // Trim whitespace
    result = result.trim();
    
    // Collapse multiple spaces into one
    result = result.replaceAll(RegExp(r'\s+'), ' ');
    
    return result;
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
