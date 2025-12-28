/// ML-based notification categorizer using feature extraction and scoring
/// This can be replaced with a TensorFlow Lite model for better accuracy
class MLCategorizer {
  // Feature weights for different categories
  static const Map<String, Map<String, double>> categoryFeatures = {
    'expense': {
      'payment': 0.25,
      'paid': 0.20,
      'transaction': 0.20,
      'debit': 0.15,
      'upi': 0.15,
      'wallet': 0.10,
      'bank': 0.10,
      'amount': 0.15,
      'currency': 0.20,
      'merchant': 0.10,
    },
    'recharge': {
      'recharge': 0.30,
      'top-up': 0.25,
      'balance': 0.20,
      'prepaid': 0.15,
      'data': 0.15,
      'validity': 0.15,
      'plan': 0.10,
      'operator': 0.10,
    },
    'subscription': {
      'subscription': 0.30,
      'renewal': 0.25,
      'membership': 0.20,
      'auto-renew': 0.15,
      'expiring': 0.15,
      'expires': 0.15,
      'streaming': 0.10,
      'service': 0.10,
    },
    'important_event': {
      'appointment': 0.25,
      'meeting': 0.20,
      'reminder': 0.20,
      'deadline': 0.15,
      'calendar': 0.15,
      'schedule': 0.15,
      'urgent': 0.10,
      'important': 0.10,
    },
    'offers_deals': {
      'offer': 0.25,
      'deal': 0.20,
      'discount': 0.20,
      'sale': 0.15,
      'coupon': 0.15,
      'cashback': 0.15,
      'save': 0.10,
      'promo': 0.10,
    },
  };

  // Merchant/service names with category mapping
  static const Map<String, String> merchantCategories = {
    // Expense merchants
    'swiggy': 'expense',
    'zomato': 'expense',
    'uber': 'expense',
    'ola': 'expense',
    'amazon': 'expense',
    'flipkart': 'expense',
    'paytm': 'expense',
    'phonepe': 'expense',
    'gpay': 'expense',
    'razorpay': 'expense',
    // Recharge operators
    'jio': 'recharge',
    'airtel': 'recharge',
    'vi': 'recharge',
    'vodafone': 'recharge',
    'idea': 'recharge',
    'bsnl': 'recharge',
    // Subscription services
    'netflix': 'subscription',
    'spotify': 'subscription',
    'youtube': 'subscription',
    'prime': 'subscription',
    'disney': 'subscription',
    'hotstar': 'subscription',
    'zee5': 'subscription',
    'sonyliv': 'subscription',
    'voot': 'subscription',
  };

  /// Categorizes notification using ML-based feature extraction
  static String categorize(String title, String body, {String? appName}) {
    final combinedText = '${title.toLowerCase()} ${body.toLowerCase()}';
    final appNameLower = appName?.toLowerCase() ?? '';

    // Check merchant/service name first (strong signal)
    for (final entry in merchantCategories.entries) {
      if (combinedText.contains(entry.key) || appNameLower.contains(entry.key)) {
        // Additional validation for expense vs subscription
        if (entry.value == 'expense' && _hasAmount(combinedText)) {
          return entry.value;
        } else if (entry.value == 'subscription') {
          return entry.value;
        } else if (entry.value == 'recharge') {
          return entry.value;
        }
      }
    }

    // Calculate scores for each category
    final scores = <String, double>{};

    for (final category in categoryFeatures.keys) {
      scores[category] = _calculateCategoryScore(combinedText, category);
    }

    // Find category with highest score
    String bestCategory = 'other';
    double bestScore = 0.0;

    scores.forEach((category, score) {
      if (score > bestScore) {
        bestScore = score;
        bestCategory = category;
      }
    });

    // Threshold: if best score is too low, return 'other'
    if (bestScore < 0.15) {
      return 'other';
    }

    // Additional validation for expense (must have amount)
    if (bestCategory == 'expense' && !_hasAmount(combinedText)) {
      // Check if it's really an expense or something else
      final expenseScore = scores['expense'] ?? 0.0;
      final secondBest = scores.entries
          .where((e) => e.key != 'expense')
          .fold<MapEntry<String, double>>(
            MapEntry('other', 0.0),
            (a, b) => b.value > a.value ? b : a,
          );
      
      if (secondBest.value > expenseScore * 0.8) {
        return secondBest.key;
      }
    }

    return bestCategory;
  }

  /// Calculates score for a category based on feature matching
  static double _calculateCategoryScore(String text, String category) {
    final features = categoryFeatures[category] ?? {};
    double score = 0.0;

    features.forEach((feature, weight) {
      if (text.contains(feature)) {
        score += weight;
      }
    });

    // Normalize score
    return score / features.length;
  }

  /// Checks if text contains amount/currency indicators
  static bool _hasAmount(String text) {
    final amountPattern = RegExp(
      r'[₹$€£]|rs\.?\s*\d+|rupees?\s*\d+|\d+\s*rs|amount|paid|charged|billed',
      caseSensitive: false,
    );
    return amountPattern.hasMatch(text);
  }

  /// Extracts features from text for ML processing
  static Map<String, double> extractFeatures(String text) {
    final features = <String, double>{};
    final lowerText = text.toLowerCase();

    // Word frequency features
    final words = lowerText.split(RegExp(r'\s+'));
    final wordFreq = <String, int>{};
    for (final word in words) {
      wordFreq[word] = (wordFreq[word] ?? 0) + 1;
    }

    // Normalize frequencies
    final totalWords = words.length;
    wordFreq.forEach((word, count) {
      features[word] = count / totalWords;
    });

    // Structural features
    features['has_amount'] = _hasAmount(text) ? 1.0 : 0.0;
    features['has_number'] = RegExp(r'\d+').hasMatch(text) ? 1.0 : 0.0;
    features['has_currency'] = RegExp(r'[₹$€£]').hasMatch(text) ? 1.0 : 0.0;
    features['length'] = text.length / 1000.0; // Normalized length

    return features;
  }
}

