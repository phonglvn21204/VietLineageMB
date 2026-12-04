import 'package:flutter/foundation.dart';
import '../../shared_ui/constants/app_strings.dart';

abstract class EventState extends ChangeNotifier {
  bool _disposed = false;
  bool busy = false;
  String? error;
  bool get active => !_disposed;

  void changed() {
    if (active) notifyListeners();
  }

  Future<void> run(Future<void> Function() action) async {
    if (!active || busy) return;
    busy = true;
    error = null;
    changed();
    try {
      await action();
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      if (active) {
        busy = false;
        changed();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
