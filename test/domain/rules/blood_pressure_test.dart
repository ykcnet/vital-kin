import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/blood_pressure.dart';

void main() {
  group('MAP 與脈壓', () {
    test('MAP = DBP + (SBP-DBP)/3', () {
      expect(
        meanArterialPressure(systolic: 120, diastolic: 80),
        closeTo(93.33, 0.01),
      );
    });

    test('脈壓 = SBP - DBP', () {
      expect(pulsePressure(systolic: 120, diastolic: 80), 40);
    });
  });

  group('台灣居家分級', () {
    test('正常：119/79', () {
      expect(classifyBp(systolic: 119, diastolic: 79), BpLevel.normal);
    });

    test('偏高：120/70 或 110/80', () {
      expect(classifyBp(systolic: 120, diastolic: 70), BpLevel.elevated);
      expect(classifyBp(systolic: 110, diastolic: 80), BpLevel.elevated);
    });

    test('高血壓：130/70 或 120/85', () {
      expect(classifyBp(systolic: 130, diastolic: 70), BpLevel.hypertension);
      expect(classifyBp(systolic: 120, diastolic: 85), BpLevel.hypertension);
    });

    test('邊界 129/84 仍為偏高', () {
      expect(classifyBp(systolic: 129, diastolic: 84), BpLevel.elevated);
    });
  });

  group('診間分級', () {
    test('130/85 在診間標準下不是高血壓', () {
      expect(
        classifyBp(
          systolic: 130,
          diastolic: 85,
          standard: BpStandard.taiwanClinic,
        ),
        BpLevel.elevated,
      );
    });

    test('140/90 為高血壓', () {
      expect(
        classifyBp(
          systolic: 140,
          diastolic: 90,
          standard: BpStandard.taiwanClinic,
        ),
        BpLevel.hypertension,
      );
    });
  });

  group('AHA 2017', () {
    BpLevel aha(int s, int d) =>
        classifyBp(systolic: s, diastolic: d, standard: BpStandard.aha);

    test('正常 119/79', () => expect(aha(119, 79), BpLevel.normal));

    test('偏高 120/79（舒張壓不影響）', () {
      expect(aha(120, 79), BpLevel.elevated);
    });

    test('偏高 119/80 會落到第 1 期', () {
      expect(aha(119, 80), BpLevel.stage1);
    });

    test('第 1 期 130–139 或 80–89', () {
      expect(aha(135, 70), BpLevel.stage1);
      expect(aha(120, 85), BpLevel.stage1);
    });

    test('第 2 期 ≥140 或 ≥90', () {
      expect(aha(140, 70), BpLevel.stage2);
      expect(aha(120, 90), BpLevel.stage2);
    });

    test('危象 >180 或 >120（181/100、150/121）', () {
      expect(aha(181, 100), BpLevel.crisis);
      expect(aha(150, 121), BpLevel.crisis);
      expect(aha(180, 120), BpLevel.stage2);
    });
  });

  group('meetsTarget', () {
    test('嚴格小於目標才算達標', () {
      expect(
        meetsTarget(systolic: 129, diastolic: 79, targetSbp: 130, targetDbp: 80),
        isTrue,
      );
      expect(
        meetsTarget(systolic: 130, diastolic: 79, targetSbp: 130, targetDbp: 80),
        isFalse,
      );
    });
  });
}
