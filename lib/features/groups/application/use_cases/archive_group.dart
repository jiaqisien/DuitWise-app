import '../../domain/repositories/group_repository.dart';

class ArchiveGroup {
  ArchiveGroup(this._repository);

  final GroupRepository _repository;

  Future<void> call({required String groupId, required String ownerId}) async {
    if (groupId.isEmpty) {
      throw ArgumentError('The group is required.');
    }

    if (ownerId.isEmpty) {
      throw ArgumentError('The group owner is required.');
    }

    await _repository.archiveGroup(groupId: groupId, ownerId: ownerId);
  }
}
