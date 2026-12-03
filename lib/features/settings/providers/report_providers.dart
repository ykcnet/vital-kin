import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/report/report_service.dart';
import '../../blood_pressure/providers/bp_providers.dart';
import '../../profile/providers/profile_providers.dart';
import '../../weight/providers/weight_providers.dart';

final Provider<ReportService> reportServiceProvider = Provider<ReportService>(
  (ref) => ReportService(
    ref.watch(profileRepositoryProvider),
    ref.watch(bpReadingRepositoryProvider),
    ref.watch(weightReadingRepositoryProvider),
  ),
);
