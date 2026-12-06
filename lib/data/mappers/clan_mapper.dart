import '../../domain/models/clan.dart';
import 'json_reader.dart';

Clan decodeClan(Map<String, dynamic> json) => Clan(
      id: positiveId(json, 'id'),
      name: requiredField<String>(json, 'name'),
      code: optionalText(json, 'code'),
      description: optionalText(json, 'description'),
    );
