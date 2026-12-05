import 'private_photo.dart';

class EventMedia {
  const EventMedia(this.id, this.mime, this.size, this.createdAt);
  final int id, size;
  final String mime, createdAt;
}

class EventMediaTicket {
  const EventMediaTicket(this.id, this.version, this.file);
  final int id, version;
  final SignedPrivateFile file;
}
