  // lib/utils/validators.dart

  class Validators {
    static String? validateName(String? value) {
      if (value == null || value.isEmpty) {
        return 'Name is required.';
      }
      if (!RegExp(r'^[A-Z][a-zA-Z\s]*$').hasMatch(value)) {
        return 'First letter must be capital.';
      }
      return null;
    }

    static String? validateOrganizer(String? value) {
      if (value == null || value.isEmpty) {
        return 'Organizer is required.';
      }
      if (!RegExp(r'^[A-Z][a-zA-Z\s]*$').hasMatch(value)) {
        return 'Name must be in Title Case.';
      }
      return null;
    }

    // --- THIS FUNCTION IS UPDATED ---
    static String? validateIndianPhoneNumber(String? value) {
      if (value == null || value.isEmpty) {
        return 'Phone number is required.';
      }

      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
        return 'Enter a valid 10-digit mobile number.';
      }
      return null;
    }

    static String? validateGeneric(String? value, String fieldName) {
      if (value == null || value.isEmpty) {
        return '$fieldName is required.';
      }
      return null;
    }

    static String? validateCoordinates(String? value, String fieldName) {
      if (value == null || value.isEmpty) {
        return '$fieldName is required.';
      }
      if (double.tryParse(value) == null) {
        return 'Must be a valid number.';
      }
      return null;
    }
  }
