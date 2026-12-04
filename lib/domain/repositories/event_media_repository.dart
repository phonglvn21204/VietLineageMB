import '../models/event_media.dart';
import '../models/page_data.dart';
import '../models/private_photo.dart';

abstract interface class EventMediaRepository {
  bool get sessionActive;
  Future<PageData<EventMedia>> list(int page);
  Future<EventMediaTicket> reserve(int version, PrivatePhoto photo);
  Future<void> upload(EventMediaTicket ticket, PrivatePhoto photo);
  Future<EventMedia> finalize(EventMediaTicket ticket);
  Future<void> detach(int id, int version);
  Future<void> attach(int id, int version);
  Future<Uri> download(int id);
}
