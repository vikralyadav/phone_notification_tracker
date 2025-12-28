class NotificationCategorizer {
  // Keywords for expense category
  static final List<String> expenseKeywords = [
    'debit',
    'spent',
    'payment',
    'paid',
    'purchase',
    'transaction',
    'upi',
    'bank',
    'wallet',
    'cashback',
    'refund',
    'money',
    'rs.',
    '₹',
    'rupee',
    'amount',
    'charged',
    'billed',
    'swiggy',
    'zomato',
    'amazon',
    'flipkart',
    'paytm',
    'phonepe',
    'gpay',
    'razorpay',
    'stripe',
    'paypal',
  ];

  // Keywords for recharge category
  static final List<String> rechargeKeywords = [
    'recharge',
    'top-up',
    'topup',
    'balance',
    'prepaid',
    'postpaid',
    'mobile',
    'data',
    'talktime',
    'validity',
    'plan',
    'pack',
    'jio',
    'airtel',
    'vi',
    'vodafone',
    'idea',
    'bsnl',
    'recharged',
    'activated',
    'successful',
  ];

  // Keywords for subscription category
  static final List<String> subscriptionKeywords = [
    'subscription',
    'renewal',
    'renewed',
    'auto-renew',
    'membership',
    'netflix',
    'spotify',
    'youtube premium',
    'prime',
    'amazon prime',
    'disney',
    'hotstar',
    'zee5',
    'sonyliv',
    'voot',
    'jio cinema',
    'expiring',
    'expires',
    'expired',
    'cancelled',
    'cancellation',
  ];

  // Keywords for important events
  static final List<String> importantEventKeywords = [
    'appointment',
    'meeting',
    'reminder',
    'deadline',
    'due date',
    'birthday',
    'anniversary',
    'event',
    'calendar',
    'schedule',
    'alarm',
    'alert',
    'important',
    'urgent',
    'critical',
    'booking',
    'reservation',
    'confirmed',
    'cancelled',
  ];

  // Keywords for offers and deals
  static final List<String> offersDealsKeywords = [
    'offer',
    'deal',
    'discount',
    'sale',
    'coupon',
    'promo',
    'cashback',
    'reward',
    'bonus',
    'free',
    'save',
    'save up to',
    'flat',
    'off',
    '%',
    'percent',
    'special',
    'limited time',
    'flash sale',
    'big billion',
    'great indian',
    'festival',
  ];

  static String categorize(String title, String body) {
    final combinedText = '${title.toLowerCase()} ${body.toLowerCase()}';

    // Check for expense
    if (_containsAny(combinedText, expenseKeywords) &&
        !_containsAny(combinedText, rechargeKeywords) &&
        !_containsAny(combinedText, subscriptionKeywords)) {
      // Additional check: if it contains amount/currency, likely expense
      if (_containsAmount(combinedText)) {
        return 'expense';
      }
    }

    // Check for recharge
    if (_containsAny(combinedText, rechargeKeywords)) {
      return 'recharge';
    }

    // Check for subscription
    if (_containsAny(combinedText, subscriptionKeywords)) {
      return 'subscription';
    }

    // Check for important events
    if (_containsAny(combinedText, importantEventKeywords)) {
      return 'important_event';
    }

    // Check for offers and deals
    if (_containsAny(combinedText, offersDealsKeywords)) {
      return 'offers_deals';
    }

    // Default: check if it's an expense based on amount presence
    if (_containsAmount(combinedText)) {
      return 'expense';
    }

    // Default category
    return 'other';
  }

  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any((keyword) => text.contains(keyword));
  }

  static bool _containsAmount(String text) {
    // Check for currency symbols or number patterns that suggest money
    final amountPattern = RegExp(
      r'[₹$€£]|rs\.?\s*\d+|rupees?\s*\d+|\d+\s*rs',
      caseSensitive: false,
    );
    return amountPattern.hasMatch(text);
  }
}

