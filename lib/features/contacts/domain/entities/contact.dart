import 'package:equatable/equatable.dart';

enum SyncStatus { synced, pending, failed }

class Contact extends Equatable {
  const Contact({
    required this.localId,
    this.remoteId,
    required this.name,
    this.email = '',
    this.phone = '',
    this.avatar = '',
    this.syncStatus = SyncStatus.synced,
  });

  final String localId;
  final int? remoteId;
  final String name;
  final String email;
  final String phone;
  final String avatar;
  final SyncStatus syncStatus;

  @override
  List<Object?> get props =>
      [localId, remoteId, name, email, phone, avatar, syncStatus];
}