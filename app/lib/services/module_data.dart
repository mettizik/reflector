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

bool _answered(List<PartDef> parts, ModuleData? data) =>
    data != null &&
    parts.any((p) => (data[p.key] ?? const <String, String>{}).values.any((v) => v.trim().isNotEmpty));

/// True when the situation parts (or, with [work], the work parts) of [m] hold an answer.
bool hasData(ModuleDef m, ModuleData? data, {required bool work}) =>
    _answered(work ? m.workParts : m.situationParts, data);

/// True when any part of [m] holds an answer.
bool hasAnyData(ModuleDef m, ModuleData? data) => _answered(m.parts, data);

/// Drops empty values and modules without data from [record].
/// Data of modules that no longer exist (a deleted template) is kept untouched.
void cleanRecordModules(Record record) {
  final known = {for (final m in allModules) m.key};
  final out = <String, ModuleData>{
    for (final e in record.modules.entries)
      if (!known.contains(e.key)) e.key: e.value,
  };
  for (final m in allModules) {
    final data = record.modules[m.key];
    if (data == null) continue;
    final clean = cleanModuleData(m, data);
    if (clean.isNotEmpty) out[m.key] = clean;
  }
  record.modules = out;
}

/// One-line summary of the situation parts of a filled module (all parts with [all]).
String moduleSummary(ModuleDef m, ModuleData data, {bool all = false}) {
  final bits = <String>[];
  for (final p in all ? m.parts : m.situationParts) {
    final v = data[p.key];
    if (v == null) continue;
    final text = v['state'] ??
        v.entries.firstWhere((e) => e.key != 'detail', orElse: () => const MapEntry('', '')).value;
    if (text.isNotEmpty) bits.add(text);
  }
  return bits.join(' · ');
}
