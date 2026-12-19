import 'package:flutter/foundation.dart';

import '../../../models/profile.dart';
import '../repository/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthDataSource _repository;

  bool loading = true;
  String? error;
  Profile? profile;
  bool isAuthenticated = false;

  Future<void> cekSesi() async {
    loading = true;
    error = null;
    profile = null;
    isAuthenticated = false;
    notifyListeners();

    try {
      final session = await _repository.getCurrentSession();
      if (session != null) {
        profile = await _repository.getProfile(session.user.id);
        isAuthenticated = profile != null;
      }
    } on FormatException {
      _clearSession();
    } on StateError {
      error = _sessionCheckError;
    } on Exception {
      error = _sessionCheckError;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  static const _sessionCheckError =
      'Tidak dapat memeriksa sesi. Periksa koneksi internet, lalu coba lagi.';

  void _clearSession() {
    error = null;
    profile = null;
    isAuthenticated = false;
  }
}
