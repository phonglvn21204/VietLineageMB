import '../../domain/models/clan_event.dart';
import 'json_reader.dart';

ClanEvent decodeEvent(Map<String, dynamic> json) => ClanEvent(
  id: positiveId(json, 'id'),
  clanId: positiveId(json, 'clanId'),
  name: requiredField<String>(json, 'name'),
  status: requiredField<String>(json, 'status'),
  startTime: optionalText(json, 'startTime'),
);
