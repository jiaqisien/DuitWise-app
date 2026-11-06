import 'group_enums.dart';

class ExpenseGroup {
  ExpenseGroup({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.defaultCurrency,
    required this.status,
    this.createdAt,
    this.updatedAt,
  }) : assert(ownerId != ''),
       assert(name.trim().isNotEmpty),
       assert(defaultCurrency != '');

  final String id;
  final String ownerId;
  final String name;
  final String defaultCurrency;
  final GroupStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
