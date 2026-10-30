class UserNotification {
  UserNotification({
    required this.id,
    required this.ownerId,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.referenceType,
    this.referenceId,
    this.readAt,
  }) : assert(id.isNotEmpty),
       assert(ownerId.isNotEmpty),
       assert(type.isNotEmpty),
       assert(title.isNotEmpty),
       assert(message.isNotEmpty);

  final String id;
  final String ownerId;
  final String type;
  final String title;
  final String message;
  final String? referenceType;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;
}
