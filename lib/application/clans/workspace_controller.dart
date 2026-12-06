import 'package:flutter/foundation.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

enum WorkspaceTab { home, genealogy, events, profile }

/// One controller per clan route; disposed on account or clan navigation.
class WorkspaceController extends ChangeNotifier {
  WorkspaceController(
    this.clanId,
    this._clans,
    FamilyTreeRepository trees,
    EventRepository events, {
    Future<void> Function(Clan clan)? onVerified,
    Future<bool> Function()? canRestore,
    WorkspaceTab initialTab = WorkspaceTab.home,
  })  : _onVerified = onVerified,
        _tab = initialTab,
        _canRestore = canRestore,
        trees =
            PagedController<FamilyTree>((page) => trees.trees(clanId, page)),
        events =
            PagedController<ClanEvent>((page) => events.events(clanId, page));

  final int clanId;
  final ClanRepository _clans;
  final Future<void> Function(Clan clan)? _onVerified;
  final Future<bool> Function()? _canRestore;
  Future<bool>? _restorationAccess;
  Future<bool>? get restorationAccess =>
      _restorationAccess ??= _canRestore?.call();
  final PagedController<FamilyTree> trees;
  final PagedController<ClanEvent> events;
  Clan? _clan;
  bool _loading = false;
  bool _disposed = false;
  String? _error;
  WorkspaceTab _tab;

  Clan? get clan => _clan;
  bool get loading => _loading;
  String? get error => _error;
  WorkspaceTab get tab => _tab;

  Future<void> open() async {
    if (_disposed || _loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final clan = await _clans.clan(clanId);
      if (!_disposed) {
        _clan = clan;
        _restorationAccess = null;
        try {
          await _onVerified?.call(clan);
        } catch (_) {
          // A local preference write must not block an authorized workspace.
        }
      }
    } catch (error) {
      if (!_disposed) _error = displayError(error);
    } finally {
      if (!_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void selectTab(WorkspaceTab tab) {
    if (_disposed || _clan == null) return;
    _tab = tab;
    notifyListeners();
    if (tab == WorkspaceTab.genealogy) trees.start();
    // EventsScreen owns its month-scoped controller and loads only when visible.
  }

  @override
  void dispose() {
    _disposed = true;
    trees.dispose();
    events.dispose();
    super.dispose();
  }
}
