/// 一筆血壓量測（純 Dart）。
///
/// 時間一律以 UTC 儲存，UI 顯示時再轉本地（§5.2）；`measuredAtLocal` 僅在本機保存，
/// 供「晨間／夜間」判斷避免跨時區換算誤差，Phase 1 先不開放填寫。
class BpReading {
  const BpReading({
    required this.id,
    required this.profileId,
    required this.measuredAt,
    required this.systolic,
    required this.diastolic,
    this.pulse,
    this.arm,
    this.posture,
    this.medicationTaken,
    this.note,
    this.source = ReadingSource.manual,
    this.isOutlier = false,
    this.isBackfilled = false,
    this.enteredByAccountId,
  });

  final String id;
  final String profileId;

  /// UTC。
  final DateTime measuredAt;

  final int systolic;
  final int diastolic;
  final int? pulse;
  final String? arm;
  final String? posture;
  final bool? medicationTaken;
  final String? note;
  final ReadingSource source;
  final bool isOutlier;
  final bool isBackfilled;
  final String? enteredByAccountId;

  BpReading copyWith({
    int? systolic,
    int? diastolic,
    int? pulse,
    DateTime? measuredAt,
    String? note,
    bool? isOutlier,
  }) {
    return BpReading(
      id: id,
      profileId: profileId,
      measuredAt: measuredAt ?? this.measuredAt,
      systolic: systolic ?? this.systolic,
      diastolic: diastolic ?? this.diastolic,
      pulse: pulse ?? this.pulse,
      arm: arm,
      posture: posture,
      medicationTaken: medicationTaken,
      note: note ?? this.note,
      source: source,
      isOutlier: isOutlier ?? this.isOutlier,
      isBackfilled: isBackfilled,
      enteredByAccountId: enteredByAccountId,
    );
  }
}

enum ReadingSource {
  manual('手動'),
  ocr('拍照辨識'),
  import('匯入'),
  device('裝置');

  const ReadingSource(this.label);

  final String label;

  static ReadingSource fromStorage(String value) {
    return ReadingSource.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ReadingSource.manual,
    );
  }
}
