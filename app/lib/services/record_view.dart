import '../data/modules.dart';
import '../models/record.dart';
import 'module_data.dart';

/// One answered question of a module, ready to be shown read-only.
class ViewEntry {
  const ViewEntry(this.question, this.answer, {this.hue});

  final String question;
  final String answer;

  /// Colour hue when the answer is an ego state (shown as a chip).
  final double? hue;
}

/// A filled part of a module (or the whole module when it has a single part).
class ViewPart {
  const ViewPart(this.label, this.entries);

  final String? label;
  final List<ViewEntry> entries;
}

/// A filled module with its parts.
class ViewSection {
  const ViewSection(this.module, this.parts);

  final ModuleDef module;
  final List<ViewPart> parts;
}

/// Label of the optional clarification of the situation inside a module.
const String kDetailQuestion = 'Уточнення ситуації';

/// Filled modules of [record] in the order of [allModules]; empty answers are skipped.
List<ViewSection> viewSections(Record record) {
  final out = <ViewSection>[];
  for (final m in allModules) {
    final data = record.modules[m.key];
    if (data == null) continue;
    final parts = <ViewPart>[];
    for (final p in m.parts) {
      final values = data[p.key] ?? const <String, String>{};
      final entries = <ViewEntry>[];
      if (m.showSituation) {
        final detail = (values['detail'] ?? '').trim();
        if (detail.isNotEmpty) entries.add(ViewEntry(kDetailQuestion, detail));
      }
      for (final f in p.fields) {
        final answer = (values[f.key] ?? '').trim();
        if (answer.isEmpty) continue;
        final state = f.type == FieldType.options ? egoStateByName(answer) : null;
        entries.add(ViewEntry(f.question, answer, hue: state?.hue));
      }
      if (entries.isNotEmpty) parts.add(ViewPart(m.parts.length > 1 ? p.label : null, entries));
    }
    if (parts.isNotEmpty) out.add(ViewSection(m, parts));
  }
  return out;
}

/// First custom module (template) that holds an answer in [record]; it gives the record its look.
ModuleDef? customLook(Record record) {
  for (final m in kCustomModules) {
    if (hasAnyData(m, record.modules[m.key])) return m;
  }
  return null;
}

/// Selected attribute values per group of [kAttrGroups], skipping empty groups.
List<(AttrGroup, List<String>)> viewAttrs(Record record) => [
      for (final g in kAttrGroups)
        if ((record.attrs[g.key] ?? const <String>[]).isNotEmpty) (g, record.attrs[g.key]!),
    ];
