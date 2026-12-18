import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../domain/models/app_update_info.dart';
import '../../domain/models/deduction_item.dart';
import '../../domain/models/employee_profile.dart';
import '../../domain/models/leave_record.dart';
import '../../domain/models/loan_item.dart';
import '../../domain/models/reminder_item.dart';
import '../services/local_storage_service.dart';

class AuthException implements Exception {
  AuthException(this.messageBn);
  final String messageBn;

  @override
  String toString() => messageBn;
}

class UserWorkspaceData {
  const UserWorkspaceData({
    required this.profile,
    required this.deductions,
    required this.loans,
    required this.leaves,
    required this.customReminders,
  });

  final EmployeeProfile profile;
  final List<DeductionItem> deductions;
  final List<LoanItem> loans;
  final List<LeaveRecord> leaves;
  final List<ReminderItem> customReminders;
}

class EmployeeRepository {
  EmployeeRepository({
    required LocalStorageService localStorage,
    required this._firebaseReady,
  }) : _local = localStorage;

  final LocalStorageService _local;
  final bool _firebaseReady;

  bool get isFirebaseReady => _firebaseReady;
  String? lastDirectoryError;
  String? lastProfileSyncError;

  static const _currentUidKey = 'current_uid';
  static const _usersKey = 'local_users_map';
  static const _passwordsKey = 'local_passwords_map';
  static const _appUpdateKey = 'cached_app_update_info';

  /// Attempts native Firebase initialization (works when google-services.json /
  /// GoogleService-Info.plist is present; falls back cleanly to local mode otherwise).
  static Future<bool> tryInitFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Registers a new user with Email Verification required.
  Future<EmployeeProfile> register({
    required String email,
    required String password,
    required EmployeeProfile draftProfile,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_firebaseReady) {
      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final user = cred.user;
        if (user == null) {
          throw AuthException('অ্যাকাউন্ট তৈরি করা যায়নি।');
        }
        await user.sendEmailVerification();
        final profile = draftProfile.copyWith(
          id: user.uid,
          email: normalizedEmail,
          isEmailVerified: user.emailVerified,
          role: UserRole.employee,
          isActive: true,
          createdAt: DateTime.now(),
        );
        await _saveLocalUser(profile, password: password);
        await _local.setString(_currentUidKey, user.uid);
        return profile;
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      }
    }

    // Local/Offline mode with simulated Email Verification flow
    final users = _loadAllLocalUsers();
    if (users.values.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      throw AuthException('এই ইমেইল দিয়ে ইতিমধ্যেই অ্যাকাউন্ট খোলা আছে।');
    }
    final uid = 'emp_${DateTime.now().millisecondsSinceEpoch}';
    final profile = draftProfile.copyWith(
      id: uid,
      email: normalizedEmail,
      isEmailVerified: false,
      role: UserRole.employee,
      isActive: true,
      createdAt: DateTime.now(),
    );
    await _saveLocalUser(profile, password: password);
    await _seedDefaultDeductions(uid, profile.organizationType);
    await _local.setString(_currentUidKey, uid);
    return profile;
  }

  AuthException _inactiveAccountException() {
    return AuthException(
      'Your account is inactive. Please contact Admin.\n'
      'আপনার অ্যাকাউন্টটি নিষ্ক্রিয় (Inactive) রয়েছে। অনুগ্রহ করে অ্যাডমিনের সাথে যোগাযোগ করুন।',
    );
  }

  /// Signs in an existing user with email and password.
  Future<EmployeeProfile> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_firebaseReady) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final user = cred.user;
        if (user == null) {
          throw AuthException('লগইন করা যায়নি।');
        }
        await user.reload();
        final refreshed = FirebaseAuth.instance.currentUser!;
        if (refreshed.emailVerified) {
          await refreshed.getIdToken(true);
        }
        await _local.setString(_currentUidKey, refreshed.uid);

        if (refreshed.emailVerified) {
          final remote = await _fetchFirestoreProfile(refreshed.uid);
          if (remote != null) {
            final synced = remote.copyWith(isEmailVerified: true);
            await _saveLocalUser(synced);
            if (!synced.isActive) {
              await FirebaseAuth.instance.signOut();
              await _local.remove(_currentUidKey);
              throw _inactiveAccountException();
            }
            return synced;
          }
        }
        final local = _loadLocalUserById(refreshed.uid);
        if (local != null) {
          final updated = local.copyWith(
            isEmailVerified: refreshed.emailVerified,
          );
          await _saveLocalUser(updated);
          if (!updated.isActive) {
            await FirebaseAuth.instance.signOut();
            await _local.remove(_currentUidKey);
            throw _inactiveAccountException();
          }
          if (refreshed.emailVerified) {
            await _upsertFirestoreProfile(updated);
          }
          return updated;
        }
        final fallback = _defaultProfileTemplate(
          uid: refreshed.uid,
          email: normalizedEmail,
          verified: refreshed.emailVerified,
        );
        await _saveLocalUser(fallback);
        if (refreshed.emailVerified) {
          await _upsertFirestoreProfile(fallback);
        }
        return fallback;
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      }
    }

    // Local/Offline mode
    await _ensureDemoAccountsSeeded();
    final users = _loadAllLocalUsers();
    final passwords = _loadPasswords();
    final matched = users.values.where(
      (u) => u.email.toLowerCase() == normalizedEmail,
    );
    if (matched.isEmpty) {
      throw AuthException('এই ইমেইলে কোনো অ্যাকাউন্ট পাওয়া যায়নি।');
    }
    final profile = matched.first;
    if (passwords[profile.id] != password) {
      throw AuthException('পাসওয়ার্ড সঠিক নয়।');
    }
    if (!profile.isActive) {
      throw _inactiveAccountException();
    }
    await _local.setString(_currentUidKey, profile.id);
    return profile;
  }

  /// Sends or resends verification email.
  Future<void> sendVerificationEmail() async {
    if (_firebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    }
  }

  /// Sends a password reset email via FirebaseAuth.
  Future<void> sendPasswordResetEmail(String email) async {
    if (!_firebaseReady) {
      throw AuthException(
        'লোকাল প্রিভিউ মোডে পাসওয়ার্ড রিসেট সক্রিয় নয়; ডেমো অ্যাকাউন্ট ব্যবহার করুন।',
      );
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    }
  }

  /// Checks whether email verification is completed and syncs profile to Firestore.
  Future<EmployeeProfile?> checkAndSyncEmailVerification(
    EmployeeProfile current,
  ) async {
    if (_firebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      if (refreshed == null) return null;
      if (refreshed.emailVerified) {
        await refreshed.getIdToken(true);
        final updated = current.copyWith(isEmailVerified: true);
        await _saveLocalUser(updated);
        await _upsertFirestoreProfile(updated);
        await _seedDefaultDeductions(updated.id, updated.organizationType);
        return updated;
      }
      return current.copyWith(isEmailVerified: false);
    }

    // Local preview verification confirmation
    final updated = current.copyWith(isEmailVerified: true);
    await _saveLocalUser(updated);
    return updated;
  }

  /// Loads currently signed-in session if available.
  Future<EmployeeProfile?> getCurrentSession() async {
    await _ensureDemoAccountsSeeded();
    if (_firebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      if (refreshed == null) return null;
      if (refreshed.emailVerified) {
        await refreshed.getIdToken(true);
        final remote = await _fetchFirestoreProfile(refreshed.uid);
        if (remote != null) {
          final synced = remote.copyWith(isEmailVerified: true);
          await _saveLocalUser(synced);
          return synced;
        }
        final local = _loadLocalUserById(refreshed.uid);
        if (local != null) {
          final synced = local.copyWith(isEmailVerified: true);
          await _saveLocalUser(synced);
          await _upsertFirestoreProfile(synced);
          await _seedDefaultDeductions(synced.id, synced.organizationType);
          return synced;
        }
      }
      final local = _loadLocalUserById(refreshed.uid);
      return local?.copyWith(isEmailVerified: refreshed.emailVerified);
    }

    final uid = _local.getString(_currentUidKey);
    if (uid == null) return null;
    return _loadLocalUserById(uid);
  }

  Future<void> signOut() async {
    if (_firebaseReady) {
      await FirebaseAuth.instance.signOut();
    }
    await _local.remove(_currentUidKey);
  }

  Future<({bool syncedToCloud, String? cloudError})> saveProfile(
    EmployeeProfile profile,
  ) async {
    await _saveLocalUser(profile);
    if (!_firebaseReady || !profile.isEmailVerified) {
      return (syncedToCloud: false, cloudError: null);
    }
    final err = await _upsertFirestoreProfile(profile);
    return (syncedToCloud: err == null, cloudError: err);
  }

  Future<UserWorkspaceData> loadWorkspace(EmployeeProfile profile) async {
    if (_firebaseReady && profile.isEmailVerified) {
      try {
        final db = FirebaseFirestore.instance;
        final empDoc = db.collection('employees').doc(profile.id);
        final remoteProfile = await _fetchFirestoreProfile(profile.id);
        final activeProfile = remoteProfile != null
            ? remoteProfile.copyWith(isEmailVerified: true)
            : profile;
        if (remoteProfile != null) {
          await _saveLocalUser(activeProfile);
        } else {
          // Backfill remote Firestore profile if a verified account was never created there.
          await _upsertFirestoreProfile(activeProfile);
        }
        final dedSnap = await empDoc.collection('deductions').get();
        final loanSnap = await empDoc.collection('loans').get();
        final leaveSnap = await empDoc.collection('leaves').get();
        final remSnap = await empDoc.collection('reminders').get();

        return UserWorkspaceData(
          profile: activeProfile,
          deductions: dedSnap.docs
              .map((d) => DeductionItem.fromMap({...d.data(), 'id': d.id}))
              .toList(),
          loans: loanSnap.docs
              .map((d) => LoanItem.fromMap({...d.data(), 'id': d.id}))
              .toList(),
          leaves: leaveSnap.docs
              .map((d) => LeaveRecord.fromMap({...d.data(), 'id': d.id}))
              .toList(),
          customReminders: remSnap.docs
              .map((d) => ReminderItem.fromMap({...d.data(), 'id': d.id}))
              .toList(),
        );
      } catch (_) {
        // Fallback to local cache if network/offline
      }
    }

    return UserWorkspaceData(
      profile: profile,
      deductions: _local
          .getMapList('deductions_${profile.id}')
          .map(DeductionItem.fromMap)
          .toList(),
      loans: _local
          .getMapList('loans_${profile.id}')
          .map(LoanItem.fromMap)
          .toList(),
      leaves: _local
          .getMapList('leaves_${profile.id}')
          .map(LeaveRecord.fromMap)
          .toList(),
      customReminders: _local
          .getMapList('reminders_${profile.id}')
          .map(ReminderItem.fromMap)
          .toList(),
    );
  }

  Future<void> saveDeductions(String uid, List<DeductionItem> items) async {
    await _local.setMapList(
      'deductions_$uid',
      items.map((e) => e.toMap()).toList(),
    );
    await _syncCollectionToFirestore(
      uid: uid,
      subcollection: 'deductions',
      items: items.map((e) => (e.id, e.toMap())).toList(),
    );
  }

  Future<void> saveLoans(String uid, List<LoanItem> items) async {
    await _local.setMapList('loans_$uid', items.map((e) => e.toMap()).toList());
    await _syncCollectionToFirestore(
      uid: uid,
      subcollection: 'loans',
      items: items.map((e) => (e.id, e.toMap())).toList(),
    );
  }

  Future<void> saveLeaves(String uid, List<LeaveRecord> items) async {
    await _local.setMapList(
      'leaves_$uid',
      items.map((e) => e.toMap()).toList(),
    );
    await _syncCollectionToFirestore(
      uid: uid,
      subcollection: 'leaves',
      items: items.map((e) => (e.id, e.toMap())).toList(),
    );
  }

  Future<void> saveCustomReminders(String uid, List<ReminderItem> items) async {
    await _local.setMapList(
      'reminders_$uid',
      items.map((e) => e.toMap()).toList(),
    );
    await _syncCollectionToFirestore(
      uid: uid,
      subcollection: 'reminders',
      items: items.map((e) => (e.id, e.toMap())).toList(),
    );
  }

  String formatDirectoryError(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Firestore অনুমতি মেলেনি (permission-denied): অ্যাডমিন অ্যাকাউন্টের ইমেইল ভেরিফাইড, Firestore-এ আপনার /employees/{uid} ডকুমেন্টে role: "admin" এবং প্রকাশিত firestore.rules আছে কি না যাচাই করুন।';
    }
    if (error is FirebaseException) {
      return 'Firestore ডিরেক্টরি ত্রুটি (${error.code}): ${error.message ?? ''}';
    }
    return error.toString();
  }

  /// Admin Panel: lists all employees (Firestore server-first when online, else local store).
  Future<List<EmployeeProfile>> fetchAllEmployees() async {
    await _ensureDemoAccountsSeeded();
    lastDirectoryError = null;
    if (_firebaseReady) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await user.reload();
          if (FirebaseAuth.instance.currentUser?.emailVerified == true) {
            await FirebaseAuth.instance.currentUser?.getIdToken(true);
          }
        }
        QuerySnapshot<Map<String, dynamic>> snap;
        try {
          snap = await FirebaseFirestore.instance
              .collection('employees')
              .get(const GetOptions(source: Source.server));
        } on FirebaseException catch (serverErr) {
          if (serverErr.code == 'permission-denied' ||
              serverErr.code == 'unauthenticated') {
            rethrow;
          }
          snap = await FirebaseFirestore.instance.collection('employees').get();
        }
        return snap.docs
            .map(
              (d) => EmployeeProfile.fromMap(
                _normalizeFirestoreMap(d.data(), d.id),
              ),
            )
            .toList();
      } catch (e) {
        lastDirectoryError = formatDirectoryError(e);
      }
    }
    return _loadAllLocalUsers().values.toList();
  }

  /// Admin Panel: real-time stream of all registered employees in Firestore.
  Stream<List<EmployeeProfile>> watchAllEmployees() {
    if (!_firebaseReady) return const Stream.empty();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) return const Stream.empty();
    return FirebaseFirestore.instance.collection('employees').snapshots().map((
      snap,
    ) {
      lastDirectoryError = null;
      return snap.docs
          .map(
            (d) =>
                EmployeeProfile.fromMap(_normalizeFirestoreMap(d.data(), d.id)),
          )
          .toList();
    });
  }

  /// Admin Panel: toggles active status or updates an employee's record.
  Future<void> adminUpdateEmployee(EmployeeProfile updated) async {
    await _saveLocalUser(updated);
    if (_firebaseReady) {
      await _upsertFirestoreProfile(updated, includeAdminFields: true);
    }
  }

  /// Real-time stream of `/app_config/version` updates pushed from Admin/Firebase.
  Stream<AppUpdateInfo?> watchAppUpdateInfo() {
    if (!_firebaseReady) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('app_config')
        .doc('version')
        .snapshots()
        .map((doc) {
          if (!doc.exists || doc.data() == null) return null;
          final info = AppUpdateInfo.fromMap(doc.data()!);
          _local.setString(_appUpdateKey, info.toJson());
          return info;
        });
  }

  /// Fetches latest app update configuration from Firestore `/app_config/version`
  /// (server-first to avoid stale cache) with local cache fallback.
  Future<AppUpdateInfo?> fetchAppUpdateInfo() async {
    if (_firebaseReady) {
      try {
        final ref = FirebaseFirestore.instance
            .collection('app_config')
            .doc('version');
        DocumentSnapshot<Map<String, dynamic>> doc;
        try {
          doc = await ref.get(const GetOptions(source: Source.server));
        } catch (_) {
          doc = await ref.get();
        }
        if (doc.exists && doc.data() != null) {
          final info = AppUpdateInfo.fromMap(doc.data()!);
          await _local.setString(_appUpdateKey, info.toJson());
          return info;
        }
      } catch (_) {}
    }
    final raw = _local.getString(_appUpdateKey);
    if (raw == null || raw.isEmpty) return null;
    return AppUpdateInfo.fromJson(raw);
  }

  /// Admin Panel: publishes a new app update notification to Firestore `/app_config/version`.
  /// Always saves locally first so UI state updates immediately even if Firestore
  /// rejects the write (for example when rules haven't been published yet).
  Future<({bool syncedToCloud, String? cloudError})> publishAppUpdate(
    AppUpdateInfo info,
  ) async {
    await _local.setString(_appUpdateKey, info.toJson());
    if (!_firebaseReady) {
      return (syncedToCloud: false, cloudError: null);
    }
    try {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('version')
          .set(info.toMap(), SetOptions(merge: true));
      return (syncedToCloud: true, cloudError: null);
    } on FirebaseException catch (e) {
      return (
        syncedToCloud: false,
        cloudError: e.code == 'permission-denied'
            ? 'Firestore permission denied. Publish updated firestore.rules & ensure role is admin.'
            : (e.message ?? e.code),
      );
    } catch (e) {
      return (syncedToCloud: false, cloudError: e.toString());
    }
  }

  Future<void> _syncCollectionToFirestore({
    required String uid,
    required String subcollection,
    required List<(String, Map<String, dynamic>)> items,
  }) async {
    if (!_firebaseReady) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('employees')
          .doc(uid)
          .collection(subcollection);
      final existing = await col.get();
      final incomingIds = items.map((e) => e.$1).toSet();
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in existing.docs) {
        if (!incomingIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }
      for (final (id, map) in items) {
        batch.set(col.doc(id), map);
      }
      await batch.commit();
    } catch (_) {}
  }

  Map<String, dynamic> _normalizeFirestoreMap(
    Map<String, dynamic> raw,
    String docId,
  ) {
    final normalized = <String, dynamic>{...raw, 'id': docId};
    for (final key in [
      'dateOfBirth',
      'joiningDate',
      'lastRecreationLeaveDate',
      'createdAt',
    ]) {
      final val = normalized[key];
      if (val is Timestamp) {
        normalized[key] = val.toDate().toIso8601String();
      }
    }
    return normalized;
  }

  /// Real-time stream of `/employees/{uid}` so profile edits & photos sync across devices live.
  Stream<EmployeeProfile?> watchEmployeeProfile(String uid) {
    if (!_firebaseReady) return const Stream.empty();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('employees')
        .doc(uid)
        .snapshots()
        .map((doc) {
          if (!doc.exists || doc.data() == null) return null;
          final profile = EmployeeProfile.fromMap(
            _normalizeFirestoreMap(doc.data()!, doc.id),
          );
          _saveLocalUser(profile);
          return profile;
        });
  }

  Future<EmployeeProfile?> _fetchFirestoreProfile(String uid) async {
    try {
      final ref = FirebaseFirestore.instance.collection('employees').doc(uid);
      final doc = await ref.get(const GetOptions(source: Source.server));
      if (!doc.exists || doc.data() == null) return null;
      return EmployeeProfile.fromMap(
        _normalizeFirestoreMap(doc.data()!, doc.id),
      );
    } catch (_) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('employees')
            .doc(uid)
            .get();
        if (!doc.exists || doc.data() == null) return null;
        return EmployeeProfile.fromMap(
          _normalizeFirestoreMap(doc.data()!, doc.id),
        );
      } catch (_) {
        return null;
      }
    }
  }

  Future<String?> retryProfileSync(EmployeeProfile profile) async {
    if (!_firebaseReady || !profile.isEmailVerified) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.reload();
      if (FirebaseAuth.instance.currentUser?.emailVerified == true) {
        await FirebaseAuth.instance.currentUser?.getIdToken(true);
      }
    }
    return _upsertFirestoreProfile(profile);
  }

  Future<String?> _upsertFirestoreProfile(
    EmployeeProfile profile, {
    bool includeAdminFields = false,
  }) async {
    final docRef = FirebaseFirestore.instance
        .collection('employees')
        .doc(profile.id);
    final sanitized = profile.fullName.trim().isEmpty
        ? profile.copyWith(fullName: 'নতুন চাকরিজীবী')
        : profile;
    final fullMap = sanitized.toMap();
    final mutableMap = Map<String, dynamic>.from(fullMap)
      ..remove('id')
      ..remove('createdAt');
    if (!includeAdminFields) {
      mutableMap
        ..remove('role')
        ..remove('isActive');
    }

    var exists = false;
    try {
      final serverDoc = await docRef.get(
        const GetOptions(source: Source.server),
      );
      exists = serverDoc.exists;
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied' && e.code != 'unauthenticated') {
        try {
          final cachedDoc = await docRef.get();
          exists = cachedDoc.exists;
        } catch (_) {}
      }
    } catch (_) {}

    try {
      if (!exists) {
        await docRef.set(fullMap);
      } else {
        await docRef.update(mutableMap);
      }
      if (!includeAdminFields) {
        lastProfileSyncError = null;
      }
      return null;
    } on FirebaseException catch (e) {
      final msg = e.code == 'permission-denied'
          ? 'Firestore permission denied. Publish updated firestore.rules.'
          : (e.message ?? e.code);
      if (!includeAdminFields) {
        lastProfileSyncError = msg;
      }
      return msg;
    } catch (e) {
      final msg = e.toString();
      if (!includeAdminFields) {
        lastProfileSyncError = msg;
      }
      return msg;
    }
  }

  Map<String, EmployeeProfile> _loadAllLocalUsers() {
    final raw = _local.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) =>
          MapEntry(key, EmployeeProfile.fromMap(value as Map<String, dynamic>)),
    );
  }

  EmployeeProfile? _loadLocalUserById(String uid) => _loadAllLocalUsers()[uid];

  Map<String, String> _loadPasswords() {
    final raw = _local.getString(_passwordsKey);
    if (raw == null || raw.isEmpty) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String),
    );
  }

  Future<void> _saveLocalUser(
    EmployeeProfile profile, {
    String? password,
  }) async {
    final users = _loadAllLocalUsers();
    users[profile.id] = profile;
    await _local.setString(
      _usersKey,
      jsonEncode(users.map((k, v) => MapEntry(k, v.toMap()))),
    );
    if (password != null) {
      final passwords = _loadPasswords();
      passwords[profile.id] = password;
      await _local.setString(_passwordsKey, jsonEncode(passwords));
    }
  }

  Future<void> _seedDefaultDeductions(
    String uid,
    OrganizationType orgType,
  ) async {
    final existing = _local.getMapList('deductions_$uid');
    if (existing.isNotEmpty) return;
    final defaults = orgType == OrganizationType.private
        ? [
            const DeductionItem(
              id: 'ded_pf',
              title: 'প্রভিডেন্ট ফান্ড (PF)',
              value: 8,
              valueType: DeductionValueType.percentOfBasic,
            ),
            const DeductionItem(
              id: 'ded_tax',
              title: 'আয়কর (TDS)',
              value: 500,
              valueType: DeductionValueType.fixed,
            ),
          ]
        : [
            const DeductionItem(
              id: 'ded_gpf',
              title: 'জিপিএফ (GPF) চাঁদা',
              value: 10,
              valueType: DeductionValueType.percentOfBasic,
            ),
            const DeductionItem(
              id: 'ded_welfare',
              title: 'কল্যাণ তহবিল',
              value: 150,
              valueType: DeductionValueType.fixed,
            ),
            const DeductionItem(
              id: 'ded_insurance',
              title: 'যৌথ বীমা',
              value: 100,
              valueType: DeductionValueType.fixed,
            ),
          ];
    await saveDeductions(uid, defaults);
  }

  Future<void> _ensureDemoAccountsSeeded() async {
    final users = _loadAllLocalUsers();
    if (users.isNotEmpty) return;

    final demoEmployee = EmployeeProfile(
      id: 'demo_emp_1',
      fullName: 'মোঃ রাশেদুল ইসলাম',
      email: 'employee@demo.com',
      phone: '01700000001',
      designation: 'সহকারী প্রোগ্রামার',
      organizationName: 'তথ্য ও যোগাযোগ প্রযুক্তি অধিদপ্তর',
      organizationType: OrganizationType.government,
      dateOfBirth: DateTime(1992, 5, 14),
      joiningDate: DateTime(2019, 1, 15),
      role: UserRole.employee,
      isEmailVerified: true,
      isActive: true,
      retirementAge: 59,
      payGrade: 9,
      basicSalary: 26760,
      houseRentPercent: 45,
      medicalAllowance: 1500,
      otherAllowance: 1000,
      salaryDayOfMonth: 1,
      casualLeaveLimit: 20,
      earnedLeaveBalanceDays: 145,
      createdAt: DateTime.now(),
    );

    final demoAdmin = EmployeeProfile(
      id: 'demo_admin_1',
      fullName: 'সিস্টেম অ্যাডমিন',
      email: 'admin@demo.com',
      phone: '01700000000',
      designation: 'সিস্টেম অ্যাডমিনিস্ট্রেটর',
      organizationName: 'অ্যাডমিনিস্ট্রেশন বিভাগ',
      organizationType: OrganizationType.government,
      dateOfBirth: DateTime(1985, 8, 10),
      joiningDate: DateTime(2012, 3, 1),
      role: UserRole.admin,
      isEmailVerified: true,
      isActive: true,
      retirementAge: 59,
      payGrade: 6,
      basicSalary: 44450,
      houseRentPercent: 50,
      medicalAllowance: 1500,
      otherAllowance: 2000,
      salaryDayOfMonth: 1,
      casualLeaveLimit: 20,
      earnedLeaveBalanceDays: 240,
      createdAt: DateTime.now(),
    );

    await _saveLocalUser(demoEmployee, password: 'password123');
    await _saveLocalUser(demoAdmin, password: 'admin123');
    await _seedDefaultDeductions(
      demoEmployee.id,
      demoEmployee.organizationType,
    );
    await _seedDefaultDeductions(demoAdmin.id, demoAdmin.organizationType);
    await saveLoans(demoEmployee.id, [
      const LoanItem(
        id: 'loan_1',
        title: 'কম্পিউটার ঋণ',
        totalAmount: 100000,
        monthlyInstallment: 2500,
        totalInstallments: 40,
        paidInstallments: 18,
      ),
    ]);
    await saveLeaves(demoEmployee.id, [
      LeaveRecord(
        id: 'leave_1',
        type: LeaveType.casual,
        startDate: DateTime(DateTime.now().year, 2, 10),
        days: 3,
        reason: 'পারিবারিক জরুরি কাজ',
      ),
    ]);
  }

  EmployeeProfile _defaultProfileTemplate({
    required String uid,
    required String email,
    required bool verified,
  }) {
    return EmployeeProfile(
      id: uid,
      fullName: 'নতুন চাকরিজীবী',
      email: email,
      designation: 'কর্মকর্তা',
      organizationName: 'প্রতিষ্ঠান',
      organizationType: OrganizationType.government,
      dateOfBirth: DateTime(1993, 1, 1),
      joiningDate: DateTime(2020, 1, 1),
      isEmailVerified: verified,
      basicSalary: 22000,
    );
  }

  Map<String, dynamic> getLocalMeta(String uid, String section) {
    final raw = _local.getString('meta_${section}_$uid');
    if (raw == null || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> saveLocalMeta(
    String uid,
    String section,
    Map<String, dynamic> data,
  ) async {
    await _local.setString('meta_${section}_$uid', jsonEncode(data));
  }

  List<Map<String, dynamic>> getLocalMetaList(String uid, String section) =>
      _local.getMapList('list_${section}_$uid');

  Future<void> saveLocalMetaList(
    String uid,
    String section,
    List<Map<String, dynamic>> list,
  ) async {
    await _local.setMapList('list_${section}_$uid', list);
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'email-already-in-use' => 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট তৈরি করা হয়েছে।',
      'invalid-email' => 'সঠিক ইমেইল ঠিকানা দিন।',
      'weak-password' => 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'ইমেইল বা পাসওয়ার্ড সঠিক নয়।',
      'too-many-requests' =>
        'অনেকবার চেষ্টা করা হয়েছে, একটু পর আবার চেষ্টা করুন।',
      _ => e.message ?? 'অথেনটিকেশনে সমস্যা হয়েছে।',
    };
  }
}
