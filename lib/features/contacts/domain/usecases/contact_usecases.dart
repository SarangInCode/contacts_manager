import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class SaveContact {
  const SaveContact(this._repository);
  final ContactRepository _repository;

  Future<void> call({
    Contact? existing,
    required String name,
    required String email,
    required String phone,
  }) {
    if (existing == null) {
      return _repository.create(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
      );
    }
    return _repository.update(Contact(
      localId: existing.localId,
      remoteId: existing.remoteId,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      avatar: existing.avatar,
    ));
  }
}

class DeleteContact {
  const DeleteContact(this._repository);
  final ContactRepository _repository;

  Future<void> call(String localId) => _repository.delete(localId);
}