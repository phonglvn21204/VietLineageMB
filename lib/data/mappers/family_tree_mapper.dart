import '../../domain/models/family_tree.dart';
import 'json_reader.dart';

FamilyTree decodeTree(Map<String, dynamic> json) => FamilyTree(
      id: positiveId(json, 'id'),
      clanId: positiveId(json, 'clanId'),
      name: requiredField<String>(json, 'name'),
      description: optionalText(json, 'description'),
      kinshipVocabulary: optionalText(json, 'kinshipVocabulary'),
      kinshipJuniorAddress: optionalText(json, 'kinshipJuniorAddress'),
    );
