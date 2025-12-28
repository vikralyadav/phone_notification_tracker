class SensitiveDataFilter {
  // Patterns to detect sensitive information
  static final RegExp otpPattern = RegExp(
    r'\b\d{4,8}\b', // 4-8 digit OTPs
    caseSensitive: false,
  );

  static final RegExp otpKeywordsPattern = RegExp(
    r'\b(otp|one.?time.?password|verification.?code|auth.?code|pin|verification.?pin)\b',
    caseSensitive: false,
  );

  static final RegExp creditCardPattern = RegExp(
    r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b', // Credit card numbers
    caseSensitive: false,
  );

  static final RegExp cvvPattern = RegExp(
    r'\b(cvv|cvc|cid)\s*:?\s*\d{3,4}\b',
    caseSensitive: false,
  );

  static final RegExp accountNumberPattern = RegExp(
    r'\b(account|acc\.?|a\/c)\s*(no|number|num)?\s*:?\s*\d{8,}\b',
    caseSensitive: false,
  );

  static final RegExp ifscPattern = RegExp(
    r'\b[a-z]{4}0[a-z0-9]{6}\b',
    caseSensitive: false,
  );

  static final RegExp passwordPattern = RegExp(
    r'\b(password|pwd|pass)\s*:?\s*[^\s]{6,}\b',
    caseSensitive: false,
  );

  static final RegExp aadhaarPattern = RegExp(
    r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}\b', // Aadhaar number pattern
    caseSensitive: false,
  );

  static final RegExp panPattern = RegExp(
    r'\b[a-z]{5}\d{4}[a-z]{1}\b',
    caseSensitive: false,
  );

  // Common OTP message patterns
  static final List<String> otpMessagePatterns = [
    'your otp is',
    'otp is',
    'verification code',
    'one time password',
    'use this code',
    'enter this code',
    'your code is',
    'verification pin',
    'auth code',
    'login code',
  ];

  /// Checks if the notification contains sensitive data
  /// Returns true if sensitive data is detected
  static bool containsSensitiveData(String title, String body) {
    final combinedText = '${title.toLowerCase()} ${body.toLowerCase()}';

    // Check for OTP keywords with numbers nearby
    if (otpKeywordsPattern.hasMatch(combinedText)) {
      // If OTP keyword is found, check if there are numbers nearby
      final matches = otpKeywordsPattern.allMatches(combinedText);
      for (final match in matches) {
        final start = match.start;
        final end = match.end;
        // Check 50 characters before and after the keyword
        final contextStart = (start - 50).clamp(0, combinedText.length);
        final contextEnd = (end + 50).clamp(0, combinedText.length);
        final context = combinedText.substring(contextStart, contextEnd);

        // Check for number patterns in context
        if (RegExp(r'\b\d{4,8}\b').hasMatch(context)) {
          return true;
        }
      }
    }

    // Check for standalone OTP patterns in messages that look like OTP notifications
    if (_isOtpMessage(combinedText)) {
      final numbers = otpPattern.allMatches(body);
      if (numbers.isNotEmpty) {
        // Check if numbers are likely OTPs (4-8 digits, standalone)
        for (final match in numbers) {
          final number = match.group(0) ?? '';
          if (number.length >= 4 && number.length <= 8) {
            // Check if it's not part of a larger number (like amount)
            final before = match.start > 0 ? body[match.start - 1] : ' ';
            final after = match.end < body.length ? body[match.end] : ' ';
            if (!RegExp(r'[0-9₹$]').hasMatch(before) &&
                !RegExp(r'[0-9₹$]').hasMatch(after)) {
              return true;
            }
          }
        }
      }
    }

    // Check for credit card numbers
    if (creditCardPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for CVV
    if (cvvPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for account numbers
    if (accountNumberPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for IFSC codes
    if (ifscPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for passwords
    if (passwordPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for Aadhaar
    if (aadhaarPattern.hasMatch(combinedText)) {
      return true;
    }

    // Check for PAN
    if (panPattern.hasMatch(combinedText)) {
      return true;
    }

    return false;
  }

  /// Checks if the message looks like an OTP message
  static bool _isOtpMessage(String text) {
    return otpMessagePatterns.any((pattern) => text.contains(pattern));
  }

  /// Sanitizes notification by removing sensitive data
  /// Returns sanitized title and body, or null if too sensitive
  static Map<String, String>? sanitizeNotification(String title, String body) {
    if (containsSensitiveData(title, body)) {
      // If it's an OTP or highly sensitive, return null to block it
      if (_isOtpMessage('${title.toLowerCase()} ${body.toLowerCase()}') ||
          otpKeywordsPattern.hasMatch(
            '${title.toLowerCase()} ${body.toLowerCase()}',
          )) {
        return null; // Block OTP notifications completely
      }

      // For other sensitive data, sanitize it
      String sanitizedTitle = title;
      String sanitizedBody = body;

      // Remove credit card numbers
      sanitizedBody = sanitizedBody.replaceAll(
        creditCardPattern,
        '****-****-****-****',
      );
      sanitizedTitle = sanitizedTitle.replaceAll(
        creditCardPattern,
        '****-****-****-****',
      );

      // Remove CVV
      sanitizedBody = sanitizedBody.replaceAll(cvvPattern, 'CVV: ***');
      sanitizedTitle = sanitizedTitle.replaceAll(cvvPattern, 'CVV: ***');

      // Remove account numbers
      sanitizedBody = sanitizedBody.replaceAll(
        accountNumberPattern,
        'Account: ****',
      );
      sanitizedTitle = sanitizedTitle.replaceAll(
        accountNumberPattern,
        'Account: ****',
      );

      // Remove IFSC
      sanitizedBody = sanitizedBody.replaceAll(ifscPattern, 'IFSC: ****');
      sanitizedTitle = sanitizedTitle.replaceAll(ifscPattern, 'IFSC: ****');

      // Remove passwords
      sanitizedBody = sanitizedBody.replaceAll(
        passwordPattern,
        'Password: ***',
      );
      sanitizedTitle = sanitizedTitle.replaceAll(
        passwordPattern,
        'Password: ***',
      );

      // Remove Aadhaar
      sanitizedBody = sanitizedBody.replaceAll(
        aadhaarPattern,
        '****-****-****',
      );
      sanitizedTitle = sanitizedTitle.replaceAll(
        aadhaarPattern,
        '****-****-****',
      );

      // Remove PAN
      sanitizedBody = sanitizedBody.replaceAll(panPattern, 'PAN: ****');
      sanitizedTitle = sanitizedTitle.replaceAll(panPattern, 'PAN: ****');

      return {'title': sanitizedTitle, 'body': sanitizedBody};
    }

    return {'title': title, 'body': body};
  }
}

