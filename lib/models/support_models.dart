/// Backend support ticket (`SupportTicket`) and its chat thread.
class TicketMessage {
  final String id;
  final bool fromUser;
  final String senderName;
  final String text;
  final List<String> imageKeys; // S3 keys
  final DateTime? createdAt;

  const TicketMessage({
    required this.id,
    required this.fromUser,
    this.senderName = '',
    this.text = '',
    this.imageKeys = const [],
    this.createdAt,
  });

  factory TicketMessage.fromJson(Map<String, dynamic> j) => TicketMessage(
    id: '${j['_id'] ?? ''}',
    fromUser: '${j['sender']}' != 'admin',
    senderName: '${j['senderName'] ?? ''}',
    text: '${j['text'] ?? ''}',
    imageKeys: [
      for (final k in (j['imageKeys'] is List ? j['imageKeys'] as List : []))
        '$k',
    ],
    createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}')?.toLocal(),
  );
}

/// Topics the backend accepts for `relatedTo`.
const List<(String, String)> kSupportTopics = [
  ('orders', 'Orders'),
  ('payments', 'Payments'),
  ('account', 'Account'),
  ('others', 'Other'),
];

class SupportTicket {
  final String id;
  final String ticketNo;
  final String relatedTo;
  final String? orderId;
  final String description;
  final String status; // open | pending | resolved | closed
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Opening message + replies (`thread`), present once the thread is loaded.
  final List<TicketMessage> thread;

  const SupportTicket({
    required this.id,
    required this.ticketNo,
    required this.relatedTo,
    this.orderId,
    this.description = '',
    this.status = 'open',
    this.createdAt,
    this.updatedAt,
    this.thread = const [],
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) => SupportTicket(
    id: '${j['_id'] ?? ''}',
    ticketNo: '${j['ticket_no'] ?? ''}',
    relatedTo: '${j['relatedTo'] ?? 'others'}',
    orderId: '${j['orderId'] ?? ''}'.isEmpty ? null : '${j['orderId']}',
    description: '${j['description'] ?? ''}',
    status: '${j['status'] ?? 'open'}',
    createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}')?.toLocal(),
    updatedAt: DateTime.tryParse('${j['updatedAt'] ?? ''}')?.toLocal(),
    thread: [
      for (final m in (j['thread'] is List ? j['thread'] as List : const []))
        if (m is Map) TicketMessage.fromJson(Map<String, dynamic>.from(m)),
    ],
  );

  String get topicLabel => kSupportTopics
      .firstWhere((t) => t.$1 == relatedTo, orElse: () => kSupportTopics.last)
      .$2;

  String get statusLabel => switch (status) {
    'open' => 'Open',
    'pending' => 'In progress',
    'resolved' => 'Resolved',
    'closed' => 'Closed',
    _ => status,
  };

  bool get isFinished => status == 'resolved' || status == 'closed';

  SupportTicket withThread(List<TicketMessage> t, {String? newStatus}) =>
      SupportTicket(
        id: id,
        ticketNo: ticketNo,
        relatedTo: relatedTo,
        orderId: orderId,
        description: description,
        status: newStatus ?? status,
        createdAt: createdAt,
        updatedAt: updatedAt,
        thread: t,
      );
}
