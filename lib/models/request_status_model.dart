/// Whether the customer wants a replacement or a refund.
enum RequestType { exchange, returnItem }

extension RequestTypeX on RequestType {
  String get label => this == RequestType.exchange ? 'Exchange' : 'Return';

  String get description => this == RequestType.exchange
      ? 'Get a different size or product'
      : 'Get a refund to your original payment method';

  static RequestType fromKey(String key) => RequestType.values.firstWhere(
    (t) => t.name == key,
    orElse: () => RequestType.exchange,
  );
}

/// Lifecycle of an exchange / return request.
enum RequestStatus {
  submitted,
  pickupScheduled,
  pickedUp,
  underReview,
  exchangeCompleted,
  refunded,
  cancelled,
}

/// Visual grouping used for status colours.
enum RequestTone { completed, processing, cancelled, pending }

extension RequestStatusX on RequestStatus {
  String get label {
    switch (this) {
      case RequestStatus.submitted:
        return 'Request Submitted';
      case RequestStatus.pickupScheduled:
        return 'Pickup Scheduled';
      case RequestStatus.pickedUp:
        return 'Item Picked Up';
      case RequestStatus.underReview:
        return 'Under Review';
      case RequestStatus.exchangeCompleted:
        return 'Exchange Completed';
      case RequestStatus.refunded:
        return 'Return Refunded';
      case RequestStatus.cancelled:
        return 'Request Cancelled';
    }
  }

  /// Heading used on request cards, e.g. "Return Under Review".
  String headingFor(RequestType type) {
    switch (this) {
      case RequestStatus.exchangeCompleted:
        return 'Exchange Completed';
      case RequestStatus.refunded:
        return 'Return Refunded';
      case RequestStatus.cancelled:
        return '${type.label} Cancelled';
      case RequestStatus.underReview:
        return '${type.label} Under Review';
      case RequestStatus.submitted:
        return '${type.label} Requested';
      case RequestStatus.pickupScheduled:
        return 'Pickup Scheduled';
      case RequestStatus.pickedUp:
        return 'Item Picked Up';
    }
  }

  RequestTone get tone {
    switch (this) {
      case RequestStatus.exchangeCompleted:
      case RequestStatus.refunded:
        return RequestTone.completed;
      case RequestStatus.cancelled:
        return RequestTone.cancelled;
      case RequestStatus.submitted:
        return RequestTone.pending;
      case RequestStatus.pickupScheduled:
      case RequestStatus.pickedUp:
      case RequestStatus.underReview:
        return RequestTone.processing;
    }
  }

  bool get isFinal =>
      this == RequestStatus.exchangeCompleted ||
      this == RequestStatus.refunded ||
      this == RequestStatus.cancelled;

  /// Index on the 4-stage horizontal timeline:
  /// Requested (0) · Pickup (1) · Under Review (2) · Completed (3).
  int get stageIndex {
    switch (this) {
      case RequestStatus.submitted:
      case RequestStatus.cancelled:
        return 0;
      case RequestStatus.pickupScheduled:
      case RequestStatus.pickedUp:
        return 1;
      case RequestStatus.underReview:
        return 2;
      case RequestStatus.exchangeCompleted:
      case RequestStatus.refunded:
        return 3;
    }
  }

  static RequestStatus fromKey(String key) => RequestStatus.values.firstWhere(
    (s) => s.name == key,
    orElse: () => RequestStatus.submitted,
  );
}

/// Reasons a customer can pick for each item.
enum ReturnReason {
  sizeTooSmall,
  sizeTooLarge,
  poorFit,
  wrongItem,
  qualityIssue,
  damaged,
  differsFromImage,
  changedMind,
  other,
}

extension ReturnReasonX on ReturnReason {
  String get label {
    switch (this) {
      case ReturnReason.sizeTooSmall:
        return 'Size too small';
      case ReturnReason.sizeTooLarge:
        return 'Size too large';
      case ReturnReason.poorFit:
        return "Doesn't fit well";
      case ReturnReason.wrongItem:
        return 'Received wrong item';
      case ReturnReason.qualityIssue:
        return 'Product quality issue';
      case ReturnReason.damaged:
        return 'Damaged product';
      case ReturnReason.differsFromImage:
        return 'Colour or product differs from image';
      case ReturnReason.changedMind:
        return 'Changed my mind';
      case ReturnReason.other:
        return 'Other reason';
    }
  }

  static ReturnReason fromKey(String key) => ReturnReason.values.firstWhere(
    (r) => r.name == key,
    orElse: () => ReturnReason.other,
  );
}

/// Configurable mock exchange / return policy.
class ReturnPolicy {
  ReturnPolicy._();

  /// Requests are allowed this many days after delivery.
  static const int windowDays = 7;

  static DateTime windowEnd(DateTime deliveredAt) =>
      deliveredAt.add(const Duration(days: windowDays));

  static bool isWithinWindow(DateTime deliveredAt, [DateTime? now]) =>
      !(now ?? DateTime.now()).isAfter(windowEnd(deliveredAt));

  // Photo attachment rules.
  static const int maxPhotos = 5;
  static const int maxPhotoBytes = 5 * 1024 * 1024;
  static const Set<String> photoExtensions = {'jpg', 'jpeg', 'png'};
  static const int maxDetailsLength = 250;
}
