/// Represents a grade in the Bangladesh National Pay Scale or a custom scale.
class PayScaleGrade {
  const PayScaleGrade({
    required this.grade,
    required this.titleBn,
    required this.startBasic,
    required this.maxBasic,
    required this.incrementRate,
    required this.totalStages,
  });

  /// Grade number from 1 to 20 (or 0 for custom/private pay scale).
  final int grade;
  final String titleBn;
  final double startBasic;
  final double maxBasic;

  String title(bool isBn) {
    if (isBn) return titleBn;
    if (grade == 0) return 'Custom / Private Scale';
    if (grade == 1) return 'Grade 1 (Fixed)';
    return 'Grade $grade';
  }

  /// Annual increment rate as a fraction (e.g., 0.05 for 5%).
  final double incrementRate;
  final int totalStages;

  /// Generates all basic salary stages in 10-Taka rounded steps.
  List<double> get stages {
    if (grade == 1 || incrementRate <= 0 || totalStages <= 1) {
      return [startBasic];
    }
    final list = <double>[startBasic];
    var current = startBasic;
    for (var i = 1; i < totalStages; i++) {
      final next = ((current * (1 + incrementRate)) / 10).round() * 10.0;
      current = next > maxBasic ? maxBasic : next;
      list.add(current);
    }
    return list;
  }

  /// Returns the next basic salary stage after [currentBasic], or [currentBasic]
  /// if already at or above the ceiling.
  double nextBasicAfter(double currentBasic) {
    if (grade == 0) {
      return ((currentBasic * (1 + incrementRate)) / 10).round() * 10.0;
    }
    final stageList = stages;
    for (final stage in stageList) {
      if (stage > currentBasic + 1) {
        return stage;
      }
    }
    return stageList.last;
  }

  /// Finds the 1-based stage index closest to [currentBasic].
  int stageIndexFor(double currentBasic) {
    final stageList = stages;
    var bestIndex = 0;
    var bestDiff = (stageList.first - currentBasic).abs();
    for (var i = 1; i < stageList.length; i++) {
      final diff = (stageList[i] - currentBasic).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIndex = i;
      }
    }
    return bestIndex + 1;
  }
}
