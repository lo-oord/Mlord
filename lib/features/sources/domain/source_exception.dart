/// Raised when a source page cannot be read or parsed.
class SourceException implements Exception {
  const SourceException(this.message);

  final String message;

  @override
  String toString() => 'SourceException: $message';
}
