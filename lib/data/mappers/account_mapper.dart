import '../../domain/models/account.dart';
import 'json_reader.dart';

Account decodeAccount(Map<String, dynamic> json) => Account(
  id: positiveId(json, 'id'),
  email: requiredField<String>(json, 'email'),
  fullName: requiredField<String>(json, 'fullName'),
  emailVerified: requiredField<bool>(json, 'emailVerified'),
  phoneVerified: requiredField<bool>(json, 'phoneVerified'),
);
