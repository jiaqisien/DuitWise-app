import '../../domain/entities/group_member.dart';
import '../../domain/repositories/group_repository.dart';

class WatchGroupMembers {
  WatchGroupMembers(this._repository);

  final GroupRepository _repository;

  Stream<List<GroupMember>> call({
    required String groupId,
  }) {
    return _repository.watchGroupMembers(groupId: groupId);
  }
}