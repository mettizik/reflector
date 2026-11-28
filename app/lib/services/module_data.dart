import '../data/modules.dart';
import '../models/record.dart';

/// Removes empty values; returns an empty map when nothing is filled.
ModuleData cleanModuleData(ModuleDef m, ModuleData draft) {
  final out = <String, Map<String, String>>{};
  for (final p in m.parts) {
    final clean = <String, String>{
      for (final e in (draft[p.key] ?? const <String, String>{}).entries)
        if (e.value.trim().isNotEmpty) e.key: e.value,
    };
    if (clean.isNotEmpty) out[p.key] = clean;
  }
  return out;
}

/// Drops empty values and modules without data from [record].
void cleanRecordModules(Record record) {
  final out = <String, ModuleData>{};
  for (final m in kModules) {
    final data = record.modules[m.key];
    if (data == null) continue;
    final clean = cleanModuleData(m, data);
    if (clean.isNotEmpty) out[m.key] = clean;
  }
  record.modules = out;
}

/// One-line summary of a filled module.
String moduleSummary(ModuleDef m, ModuleData data) {
  final bits = <String>[];
  for (final p in m.parts) {
    final v = data[p.key];
    if (v == null) continue;
    final text = v['state'] ??
        v.entries.firstWhere((e) => e.key != 'detail', orElse: () => const MapEntry('', '')).value;
    if (text.isNotEmpty) bits.add(text);
  }
  return bits.join(' · ');
}
