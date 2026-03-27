/// Strict ML input schema validator for frontend
/// Ensures only schema-compliant data is sent to backend

class MLInputValidationError {
  final String field;
  final String message;
  MLInputValidationError(this.field, this.message);
}

class MLInputValidator {
  /// Returns a list of validation errors. If empty, input is valid.
  static List<MLInputValidationError> validate({
    required List<String>? skills,
    required List<String>? interests,
    required String? education,
    String? experience,
    Map<String, dynamic>? extraFields,
  }) {
    final errors = <MLInputValidationError>[];

    // Required fields
    if (skills == null) {
      errors.add(MLInputValidationError('skills', 'Missing required field: skills'));
    }
    if (interests == null) {
      errors.add(MLInputValidationError('interests', 'Missing required field: interests'));
    }
    if (education == null) {
      errors.add(MLInputValidationError('education', 'Missing required field: education'));
    }

    // Extra/unknown fields
    if (extraFields != null) {
      final allowed = {'skills', 'interests', 'education', 'experience'};
      for (final key in extraFields.keys) {
        if (!allowed.contains(key)) {
          errors.add(MLInputValidationError(key, 'Unknown field not allowed: $key'));
        }
      }
    }

    return errors;
  }
}
