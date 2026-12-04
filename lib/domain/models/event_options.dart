class EventOption {
  const EventOption(this.id, this.name, {this.subtitle});
  final int id;
  final String name;
  final String? subtitle;
}

class EventMember extends EventOption {
  const EventMember(super.id, super.name,
      {required this.lifeStatus,
      required this.treeId,
      required this.archived,
      this.visibility,
      this.generationLevel,
      this.dateOfBirth,
      this.dateOfDeath,
      super.subtitle});
  final String lifeStatus;
  final int treeId;
  final bool archived;
  final String? visibility, dateOfBirth, dateOfDeath;
  final int? generationLevel;
}

class EventPlace extends EventOption {
  const EventPlace(super.id, super.name,
      {required this.clanId,
      required this.visibility,
      this.address,
      this.latitude,
      this.longitude,
      this.type = 'OTHER',
      this.streetAddress,
      this.commune,
      this.district,
      this.province,
      this.description,
      super.subtitle});
  final int clanId;
  final String visibility, type;
  final String? address,
      streetAddress,
      commune,
      district,
      province,
      description;
  final double? latitude, longitude;
}

class PlaceSuggestion {
  const PlaceSuggestion(this.id, this.label);
  final String id, label;
}

class PlaceDraft {
  const PlaceDraft(
      {required this.name,
      this.address,
      this.commune,
      this.district,
      this.province,
      this.latitude,
      this.longitude,
      this.description,
      this.type = 'OTHER',
      this.visibility = 'MEMBERS_ONLY'});
  final String name, type, visibility;
  final String? address, commune, district, province, description;
  final double? latitude, longitude;
}

class AnniversaryPreview {
  const AnniversaryPreview(
      {required this.memberId,
      required this.year,
      required this.treeVersion,
      required this.memberVersion,
      required this.status,
      required this.dates});
  final int memberId, year, treeVersion, memberVersion;
  final String status;
  final List<String> dates;
}
