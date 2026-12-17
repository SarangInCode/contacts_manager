import '../entities/contact.dart';

abstract interface class ContactRepository {
  Stream<List<Contact>> watchContacts({String query = ''});
  Stream<Contact?> watchContact(String localId);
  Future<bool> fetchPage(int skip);
  Future<void> searchRemote(String query);
  Future<void> create({required String name, required String email, required String phone});
  Future<void> update(Contact contact);
  Future<void> delete(String localId);
}