import 'package:flutter/foundation.dart';

class ShuttleProgress extends ChangeNotifier {
  int _activeRequests = 0;

  bool get isBusy => _activeRequests > 0;

  void start() {
    _activeRequests++;
    notifyListeners();
  }

  void finish() {
    if (_activeRequests == 0) return;
    _activeRequests--;
    notifyListeners();
  }
}
