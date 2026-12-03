import '../../domain/models/clan.dart';
import 'json_reader.dart';

Clan decodeClan(Map<String, dynamic> json) => Clan(
  id: positiveId(json, 'id'),
  name: requiredField<String>(json, 'name'),
  description: optionalText(json, 'description'),
);
