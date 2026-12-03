/// 血壓相關計算與分級（規劃文件 §6.1、§6.2）。
///
/// 三種標準並存：台灣居家（預設）、診間、AHA 2017。UI 只負責挑選標準與顯示，
/// 判斷邏輯集中在這裡，確保只有一處可改。
library;

enum BpStandard {
  taiwanHome('台灣居家'),
  taiwanClinic('台灣診間'),
  aha('AHA 2017');

  const BpStandard(this.label);

  final String label;
}

enum BpLevel {
  normal('正常'),
  elevated('偏高'),
  hypertension('高血壓'),
  stage1('第 1 期高血壓'),
  stage2('第 2 期高血壓'),
  crisis('高血壓危象');

  const BpLevel(this.label);

  final String label;
}

/// MAP（平均動脈壓）= DBP + (SBP − DBP) / 3。
double meanArterialPressure({required int systolic, required int diastolic}) {
  return diastolic + (systolic - diastolic) / 3;
}

/// 脈壓 = SBP − DBP。
int pulsePressure({required int systolic, required int diastolic}) {
  return systolic - diastolic;
}

/// 依標準分級。任一指標達門檻即算較高等級（取最嚴重者）。
BpLevel classifyBp({
  required int systolic,
  required int diastolic,
  BpStandard standard = BpStandard.taiwanHome,
}) {
  return switch (standard) {
    BpStandard.taiwanHome => _classify(
        systolic: systolic,
        diastolic: diastolic,
        elevatedSys: 120,
        elevatedDia: 80,
        highSys: 130,
        highDia: 85,
      ),
    BpStandard.taiwanClinic => _classify(
        systolic: systolic,
        diastolic: diastolic,
        elevatedSys: 120,
        elevatedDia: 80,
        highSys: 140,
        highDia: 90,
      ),
    BpStandard.aha => _classifyAha(systolic, diastolic),
  };
}

BpLevel _classify({
  required int systolic,
  required int diastolic,
  required int elevatedSys,
  required int elevatedDia,
  required int highSys,
  required int highDia,
}) {
  if (systolic >= highSys || diastolic >= highDia) return BpLevel.hypertension;
  if (systolic >= elevatedSys || diastolic >= elevatedDia) return BpLevel.elevated;
  return BpLevel.normal;
}

BpLevel _classifyAha(int systolic, int diastolic) {
  if (systolic > 180 || diastolic > 120) return BpLevel.crisis;
  if (systolic >= 140 || diastolic >= 90) return BpLevel.stage2;
  if (systolic >= 130 || diastolic >= 80) return BpLevel.stage1;
  if (systolic >= 120) return BpLevel.elevated;
  return BpLevel.normal;
}

/// 達到個人目標：SBP 與 DBP 都必須**小於**目標值（§6.3）。
bool meetsTarget({
  required int systolic,
  required int diastolic,
  required int targetSbp,
  required int targetDbp,
}) {
  return systolic < targetSbp && diastolic < targetDbp;
}
