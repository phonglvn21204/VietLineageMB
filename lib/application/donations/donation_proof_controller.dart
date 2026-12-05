import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_proof.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

/// Keep the exact ticket and bytes for explicit retries. Never reserve again
/// after an unknown reserve outcome in this dialog.
class DonationProofController extends ChangeNotifier {
  DonationProofController(this.repository, this.donation, this.purpose,
      {this.refundId});
  final DonationRepository repository;
  final Donation donation;
  final DonationProofPurpose purpose;
  final int? refundId;
  PrivatePhoto? photo;
  DonationProofTicket? ticket;
  DonationProof? proof;
  bool busy = false,
      uploaded = false,
      reserveAttempted = false,
      _disposed = false;
  String? error;
  bool get active => !_disposed && repository.sessionActive;
  bool get canChoose => active && !busy && !reserveAttempted;
  bool get canSend =>
      active &&
      !busy &&
      photo != null &&
      proof == null &&
      (!reserveAttempted || ticket != null);

  void _notify() {
    if (active) notifyListeners();
  }

  void choose(Uint8List bytes) {
    if (!canChoose) return;
    photo = PrivatePhoto.parse(bytes, maxBytes: 5242880);
    error = photo == null ? AppStrings.proofInvalidImage : null;
    _notify();
  }

  Future<void> send() async {
    if (!canSend) return;
    final image = photo!;
    busy = true;
    error = null;
    _notify();
    try {
      if (ticket == null) {
        reserveAttempted = true;
        ticket = await repository.reserveProof(donation, purpose, image,
            refundId: refundId);
      }
      if (!active) return;
      if (!uploaded) {
        await repository.uploadProof(ticket!, image);
        uploaded = true;
      }
      if (!active) return;
      proof = await repository.finalizeProof(ticket!, image);
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<Uri?> download() async {
    if (!active || busy || proof == null) return null;
    busy = true;
    _notify();
    try {
      final value = await repository.downloadProof(proof!);
      return active && value.fresh ? value.url : null;
    } catch (cause) {
      if (active) error = displayError(cause);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    photo = null;
    ticket = null;
    super.dispose();
  }
}
