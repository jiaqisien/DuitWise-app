import '../../domain/entities/expense_group.dart';
import '../../domain/repositories/group_repository.dart';

class WatchUserGroups {
  WatchUserGroups(this._repository);

  final GroupRepository _repository;

  Stream<List<ExpenseGroup>> call({
    required String userId,
  }) {
    return _repository.watchUserGroups(userId: userId);
  }
}