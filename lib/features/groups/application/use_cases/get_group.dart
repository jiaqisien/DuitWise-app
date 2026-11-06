import '../../domain/entities/expense_group.dart';
import '../../domain/repositories/group_repository.dart';

class GetGroup {
  GetGroup(this._repository);

  final GroupRepository _repository;

  Future<ExpenseGroup?> call({
    required String groupId,
  }) {
    return _repository.getGroup(groupId: groupId);
  }
}