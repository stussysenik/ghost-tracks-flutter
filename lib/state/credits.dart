/// Billing seam for the UI — license key, balance, two intents.
/// The server decides every credit; this controller is only a view over it.

import 'package:flutter/foundation.dart';

import '../services/contracts.dart';

class CreditsController extends ChangeNotifier {
  CreditsController({
    required BackendService backend,
    required IdentityService identity,
  })  : _backend = backend,
        _identity = identity {
    _init();
  }

  final BackendService _backend;
  final IdentityService _identity;

  String? _licenseKey;
  int _remaining = 0;
  bool _licensed = false;
  bool _isLoading = true;

  String? get licenseKey => _licenseKey;
  int get remaining => _remaining;
  bool get licensed => _licensed;
  bool get isLoading => _isLoading;

  Future<void> _init() async {
    final key = await _identity.getLicenseKey();
    _licenseKey = key;
    await refresh();
  }

  Future<void> refresh() async {
    final key = _licenseKey;
    if (key == null) return;
    final status = await _backend.billingStatus(key);
    _remaining = status.remaining;
    _licensed = status.licensed;
    _isLoading = false;
    notifyListeners();
  }

  /// Consume one credit (before a GPX export). true == export allowed.
  Future<bool> consume() async {
    final key = _licenseKey;
    if (key == null) return false;
    final res = await _backend.consumeCredit(key);
    _remaining = res.remaining;
    _licensed = res.licensed;
    notifyListeners();
    return res.licensed;
  }

  /// Returns a checkout URL (empty in demo mode).
  Future<String> buyCredits({int credits = 5}) async {
    final key = _licenseKey;
    if (key == null) return '';
    final res = await _backend.checkoutCredits(key, credits: credits);
    return res.sessionUrl;
  }
}
