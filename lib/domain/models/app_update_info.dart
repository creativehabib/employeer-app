import 'dart:convert';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.titleBn,
    required this.releaseNotesBn,
    required this.updateUrl,
    this.isForceUpdate = false,
    this.updatedAt,
  });

  static String currentAppVersion = '1.0.4';
  static int currentAppBuild = 3005;

  static void setInstalledVersion(String version, int build) {
    if (version.trim().isNotEmpty) {
      currentAppVersion = version.trim();
    }
    if (build > 0) {
      currentAppBuild = build;
    }
  }

  final String latestVersion;
  final int latestBuild;
  final String titleBn;
  final String releaseNotesBn;
  final String updateUrl;
  final bool isForceUpdate;
  final DateTime? updatedAt;

  bool get isUpdateAvailable {
    final semverCmp = _compareSemver(latestVersion, currentAppVersion);
    if (semverCmp != 0) return semverCmp > 0;
    return latestBuild > currentAppBuild;
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Map<String, dynamic> toMap() => {
        'latestVersion': latestVersion,
        'latestBuild': latestBuild,
        'titleBn': titleBn,
        'releaseNotesBn': releaseNotesBn,
        'updateUrl': updateUrl,
        'isForceUpdate': isForceUpdate,
        'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
      };

  factory AppUpdateInfo.fromMap(Map<String, dynamic> map) {
    return AppUpdateInfo(
      latestVersion: map['latestVersion'] as String? ?? currentAppVersion,
      latestBuild: (map['latestBuild'] as num?)?.toInt() ?? currentAppBuild,
      titleBn: map['titleBn'] as String? ?? 'নতুন অ্যাপ আপডেট পাওয়া গেছে',
      releaseNotesBn: map['releaseNotesBn'] as String? ?? '',
      updateUrl: map['updateUrl'] as String? ?? '',
      isForceUpdate: map['isForceUpdate'] as bool? ?? false,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AppUpdateInfo.fromJson(String source) =>
      AppUpdateInfo.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
