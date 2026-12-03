import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../data/export/csv_service.dart';
import '../../../data/maintenance/data_maintenance.dart';
import '../../blood_pressure/providers/bp_providers.dart';
import '../../profile/providers/profile_providers.dart';
import '../../weight/providers/weight_providers.dart';

final Provider<CsvService> csvServiceProvider = Provider<CsvService>(
  (ref) => CsvService(
    ref.watch(profileRepositoryProvider),
    ref.watch(bpReadingRepositoryProvider),
    ref.watch(weightReadingRepositoryProvider),
  ),
);

final Provider<DataMaintenance> dataMaintenanceProvider =
    Provider<DataMaintenance>(
  (ref) => DataMaintenance(ref.watch(appDatabaseProvider)),
);
