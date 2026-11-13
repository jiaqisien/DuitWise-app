import 'group_enums.dart';

class ExpenseGroup {
  ExpenseGroup({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.defaultCurrency,
    required this.status,
    required this.memberCount,
    required this.maximumMembers,
    this.createdAt,
    this.updatedAt,
  }) : assert(ownerId.isNotEmpty),
       assert(name.trim().isNotEmpty),
       assert(defaultCurrency.isNotEmpty),
       assert(memberCount >= 1),
       assert(maximumMembers >= 1),
       assert(memberCount <= maximumMembers);

  final String id;
  final String ownerId;
  final String name;
  final String defaultCurrency;
  final GroupStatus status;
  final int memberCount;
  final int maximumMembers;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isFull {
    return memberCount >= maximumMembers;
  }

  int get remainingMemberSpaces {
    return (maximumMembers - memberCount).clamp(0, maximumMembers);
  }
}
