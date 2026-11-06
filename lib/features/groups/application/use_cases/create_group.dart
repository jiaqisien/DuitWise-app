import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/repositories/group_repository.dart';

class CreateGroup {
  CreateGroup(this._repository);

  final GroupRepository _repository;

  Future<String> call({
    required ExpenseGroup group,
    required GroupMember ownerMembership,
  }) {
    return _repository.createGroup(
      group: group,
      ownerMembership: ownerMembership,
    );
  }
}
