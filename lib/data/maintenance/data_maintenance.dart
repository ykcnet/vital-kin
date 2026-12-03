import '../local/app_database.dart';

/// F-12：刪除本機全部健康資料（個人資料、血壓、體重、提醒）。
class DataMaintenance {
  DataMaintenance(this._db);

  final AppDatabase _db;

  Future<void> deleteAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.bpReadings).go();
      await _db.delete(_db.weightReadings).go();
      await _db.delete(_db.reminders).go();
      await _db.delete(_db.profiles).go();
      await _db.delete(_db.syncOutbox).go();
      await _db.delete(_db.syncState).go();
    });
  }
}
