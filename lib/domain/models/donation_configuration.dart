import 'donation.dart';
import 'event_calendar.dart';

class FundAccount {
  const FundAccount(
      {required this.id,
      required this.clanId,
      required this.version,
      required this.snapshotId,
      required this.enabled,
      required this.bankSource,
      required this.accountNumber,
      required this.holderName});
  final int id, clanId, version, snapshotId;
  final bool enabled;
  final String bankSource, accountNumber, holderName;
}

bool validConfigText(String? value, int limit, {bool required = false}) {
  if (value == null || value.isEmpty) return !required;
  return value.trim().isNotEmpty &&
      value.length <= limit &&
      !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(value);
}

class FundAccountInput {
  const FundAccountInput(
      {required this.bankSource,
      required this.accountNumber,
      required this.holderName,
      required this.enabled});
  final String bankSource, accountNumber, holderName;
  final bool enabled;

  bool valid({bool editing = false}) =>
      validConfigText(holderName, 255, required: true) &&
      (editing ||
          (validConfigText(bankSource, 64, required: true) &&
              bankSource == bankSource.trim() &&
              validConfigText(accountNumber, 64, required: true) &&
              accountNumber == accountNumber.trim()));
}

class CampaignInput {
  const CampaignInput(
      {required this.name,
      this.purpose,
      this.cancellationRules,
      this.supportContact,
      this.targetAmount,
      this.opensAt,
      this.closesAt,
      this.eventId,
      this.fund,
      this.changeEvent = false,
      this.changeFund = false});
  final String name;
  final String? purpose, cancellationRules, supportContact, opensAt, closesAt;
  final int? targetAmount, eventId;
  final FundAccount? fund;
  final bool changeEvent, changeFund;

  bool valid({DonationCampaign? original}) {
    if (original?.status == 'CANCELLED') return false;
    if (original != null && original.status != 'DRAFT') {
      return validConfigText(supportContact, 500, required: true);
    }
    final start = EventCalendar.parse(opensAt);
    final end = EventCalendar.parse(closesAt);
    return validConfigText(name, 255, required: true) &&
        validConfigText(purpose, 2000) &&
        validConfigText(cancellationRules, 2000) &&
        validConfigText(supportContact, 500) &&
        (targetAmount == null ||
            (targetAmount! > 0 && targetAmount! <= DonationInput.maxAmount)) &&
        (opensAt == null ||
            (start != null && EventCalendar.wire(start) == opensAt)) &&
        (closesAt == null ||
            (start != null &&
                end != null &&
                EventCalendar.wire(end) == closesAt &&
                end.isAfter(start))) &&
        (eventId == null || eventId! > 0);
  }
}
