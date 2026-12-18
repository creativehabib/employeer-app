import 'package:flutter/foundation.dart';
import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._repository});

  final EmployeeRepository _repository;

  EmployeeProfile? _currentUser;
  EmployeeProfile? get currentUser => _currentUser;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isFirebaseReady => _repository.isFirebaseReady;
  bool get isAuthenticated => _currentUser != null;
  bool get needsEmailVerification =>
      _currentUser != null && !_currentUser!.isEmailVerified;

  Future<void> restoreSession() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.getCurrentSession();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.signIn(email: email, password: password);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.messageBn;
      return false;
    } catch (e) {
      _errorMessage = 'লগইন ব্যর্থ হয়েছে: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required EmployeeProfile draftProfile,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.register(
        email: email,
        password: password,
        draftProfile: draftProfile,
      );
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.messageBn;
      return false;
    } catch (e) {
      _errorMessage = 'রেজিস্ট্রেশন ব্যর্থ হয়েছে: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resendVerificationEmail() async {
    _errorMessage = null;
    try {
      await _repository.sendVerificationEmail();
    } catch (e) {
      _errorMessage = 'ভেরিফিকেশন ইমেইল পাঠানো যায়নি: $e';
      notifyListeners();
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    _errorMessage = null;
    try {
      await _repository.sendPasswordResetEmail(email);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.messageBn;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'পাসওয়ার্ড রিসেট ইমেইল পাঠানো যায়নি: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyEmailStatus() async {
    final user = _currentUser;
    if (user == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final refreshed = await _repository.checkAndSyncEmailVerification(user);
      if (refreshed == null) {
        _errorMessage = 'সেশন পাওয়া যায়নি, অনুগ্রহ করে আবার লগইন করুন।';
        return false;
      }
      _currentUser = refreshed;
      if (!refreshed.isEmailVerified) {
        _errorMessage =
            'ইমেইল এখনো ভেরিফাই হয়নি। আপনার ইনবক্স বা স্প্যাম ফোল্ডার চেক করে লিংকে ক্লিক করুন।';
        return false;
      }
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateSessionProfile(
    EmployeeProfile updated, {
    bool persist = true,
  }) async {
    _currentUser = updated;
    if (persist) {
      await _repository.saveProfile(updated);
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
