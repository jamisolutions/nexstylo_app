import 'package:flutter/material.dart';
import '../models/request_status_model.dart';

/// A selectable reason with an icon and a short description.
@immutable
class FlowReason {
  final String title;
  final String description;
  final IconData icon;

  /// Needs the "Tell us more" note before it can be submitted.
  final bool needsNote;

  const FlowReason(
    this.title,
    this.description,
    this.icon, {
    this.needsNote = false,
  });
}

/// Cancel Order reasons (reference 27.png). The title is stored on the order.
const List<FlowReason> kCancelReasons = [
  FlowReason(
    'Changed my mind',
    'I no longer want this product.',
    Icons.psychology_outlined,
  ),
  FlowReason(
    'Found a better price',
    'I found a lower price elsewhere.',
    Icons.sell_outlined,
  ),
  FlowReason(
    'Delivery is taking too long',
    'I need it sooner.',
    Icons.local_shipping_outlined,
  ),
  FlowReason(
    'Ordered by mistake',
    'It was an accidental order.',
    Icons.inventory_2_outlined,
  ),
  FlowReason(
    'Payment issues',
    'I faced an issue while making the payment.',
    Icons.credit_card_outlined,
  ),
  FlowReason(
    'Product no longer needed',
    "I don't need it anymore.",
    Icons.unarchive_outlined,
  ),
  FlowReason(
    'Other reason',
    'Please specify the reason.',
    Icons.more_horiz_rounded,
    needsNote: true,
  ),
];

/// "Help us improve" options on Order Cancelled (reference 25.png).
const List<String> kCancelFeedbackOptions = [
  'Changed my mind',
  'Found a better price',
  'Delivery was too slow',
  'Ordered by mistake',
  'Other reason',
];

/// Feedback option matching the reason picked on Cancel Order.
String cancelFeedbackFor(String? reason) => switch (reason) {
  'Changed my mind' => 'Changed my mind',
  'Found a better price' => 'Found a better price',
  'Delivery is taking too long' => 'Delivery was too slow',
  'Ordered by mistake' => 'Ordered by mistake',
  _ => 'Other reason',
};

/// Return Request reasons (reference 28.png), mapped onto the shared
/// exchange / return [ReturnReason] values.
const List<(FlowReason, ReturnReason)> kReturnReasons = [
  (
    FlowReason(
      "Size doesn't fit",
      "The product doesn't fit as expected.",
      Icons.checkroom_outlined,
    ),
    ReturnReason.poorFit,
  ),
  (
    FlowReason(
      'Received a wrong item',
      'I received a different product.',
      Icons.inventory_2_outlined,
    ),
    ReturnReason.wrongItem,
  ),
  (
    FlowReason(
      'Product is damaged',
      'The product arrived in poor condition.',
      Icons.unarchive_outlined,
    ),
    ReturnReason.damaged,
  ),
  (
    FlowReason(
      'Different from description',
      'The product is not as shown.',
      Icons.image_outlined,
    ),
    ReturnReason.differsFromImage,
  ),
  (
    FlowReason(
      'Quality is not satisfactory',
      "The product quality didn't meet my expectations.",
      Icons.sentiment_dissatisfied_outlined,
    ),
    ReturnReason.qualityIssue,
  ),
  (
    FlowReason(
      'Other reason',
      'Please specify the reason.',
      Icons.more_horiz_rounded,
      needsNote: true,
    ),
    ReturnReason.other,
  ),
];
