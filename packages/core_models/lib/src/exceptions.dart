/// Thrown when a model is built from invalid data: a missing or mistyped JSON
/// field, an unknown enum value, a malformed ID, or a broken invariant.
///
/// It extends [FormatException], so callers that already catch
/// [FormatException] for JSON errors keep working.
///
/// The message names the model and the field. It never contains the value of
/// a free-text field (names, notes), so it is safe to log (NFR-PRIV-04). IDs
/// are pseudonymous and may appear in the message.
class ModelValidationException extends FormatException {
  /// Creates an exception for [field] of [model].
  ModelValidationException(this.model, this.field, this.reason)
    : super('$model.$field: $reason');

  /// The model (class) that rejected the data, e.g. `ResultEvent`.
  final String model;

  /// The field (JSON key or Dart field) that failed, e.g. `eventId`.
  final String field;

  /// Why the value was rejected.
  final String reason;

  /// Returns a copy whose model and field are prefixed by a parent path,
  /// used when a nested object fails inside a parent object.
  ModelValidationException nestedIn(String parentModel, String parentField) =>
      ModelValidationException(parentModel, '$parentField.$field', reason);
}
