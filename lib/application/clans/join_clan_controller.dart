import 'package:flutter/foundation.dart';

import '../../domain/models/invitation.dart';
import '../../domain/repositories/invitation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class JoinClanController extends ChangeNotifier {
  JoinClanController(this.repository);

  final InvitationRepository repository;

  List<ClanInvitation> _invitations = const [];
  ClanInvitation? _found;
  bool _loadingInvitations = false;
  bool _busy = false;
  bool _disposed = false;
  String? _listError;
  String? _actionError;
  String? _notice;

  List<ClanInvitation> get invitations => _invitations;
  ClanInvitation? get found => _found;
  bool get loadingInvitations => _loadingInvitations;
  bool get busy => _busy;
  String? get listError => _listError;
  String? get actionError => _actionError;
  String? get notice => _notice;

  Future<void> loadInvitations() async {
    if (_disposed || _loadingInvitations) {
      return;
    }
    _loadingInvitations = true;
    _listError = null;
    _notify();
    try {
      final page = await repository.myInvitations(0);
      _invitations = page.items.where((item) => item.isPending).toList();
    } catch (e) {
      _listError = displayError(e);
    } finally {
      _loadingInvitations = false;
      _notify();
    }
  }

  Future<bool> lookupCode(String code) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _actionError = null;
    _notice = null;
    _found = null;
    _notify();
    try {
      _found = await repository.lookupByCode(code);
      return true;
    } catch (e) {
      _actionError = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<int?> accept(String code) async {
    if (_disposed || _busy) {
      return null;
    }
    _busy = true;
    _actionError = null;
    _notice = null;
    _notify();
    try {
      final accepted = await repository.accept(code);
      _invitations =
          _invitations.where((item) => item.inviteCode != code).toList();
      _found = null;
      _notice = AppStrings.inviteAccepted;
      return accepted.clanId;
    } catch (e) {
      _actionError = displayError(e);
      return null;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> decline(String code) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _actionError = null;
    _notice = null;
    _notify();
    try {
      await repository.decline(code);
      _invitations =
          _invitations.where((item) => item.inviteCode != code).toList();
      if (_found?.inviteCode == code) {
        _found = null;
      }
      _notice = AppStrings.inviteDeclined;
      return true;
    } catch (e) {
      _actionError = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
