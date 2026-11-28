import '../models/record.dart';
import 'diary_store.dart';
import 'module_data.dart';

/// Title given to a saved situation that has no text.
const String kUntitledSituation = 'Ситуація без назви';

/// True when the record carries nothing worth keeping.
bool isBlank(Record r) => r.isEmotionOnly
    ? r.emotions.isEmpty
    : r.title.trim().isEmpty && r.emotions.isEmpty && r.modules.isEmpty;

/// Saves [record] or, when it is blank, removes it. Returns true when it was stored.
Future<bool> commitRecord(DiaryStore store, Record record) async {
  record.title = record.title.trim();
  cleanRecordModules(record);
  if (isBlank(record)) {
    await store.delete(record);
    return false;
  }
  if (!record.isEmotionOnly && record.title.isEmpty) record.title = kUntitledSituation;
  await store.save(record);
  return true;
}
