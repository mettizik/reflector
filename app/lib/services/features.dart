import 'package:shared_preferences/shared_preferences.dart';

import '../data/modules.dart';

/// The two screens whose content can be configured.
enum FeatureScreen {
  situation('Запис ситуації'),
  work('Опрацювання');

  const FeatureScreen(this.title);

  final String title;
}

/// Parts of the app the user can switch on and off, each on one screen.
enum Feature {
  emotions('feat_emotions', FeatureScreen.situation, 'Емоції', 'Вибір емоцій.'),
  details('feat_details', FeatureScreen.situation, 'Деталі', 'Час, активність, люди й місце.'),
  egoSituation(
    'feat_ego_situation',
    FeatureScreen.situation,
    'Его-стан',
    'Про себе й про іншу людину.',
    moduleKey: 'ego',
  ),
  cbtSituation(
    'feat_cbt_situation',
    FeatureScreen.situation,
    'Ланцюжок КПТ',
    'Ситуація, думки, емоція й поведінка.',
    moduleKey: 'cbt',
    defaultOn: false,
  ),
  egoWork(
    'feat_ego_work',
    FeatureScreen.work,
    'Бажаний его-стан',
    'У якому стані хотілося б бути.',
    moduleKey: 'ego',
  ),
  cbtWork(
    'feat_cbt_work',
    FeatureScreen.work,
    'Ланцюжок КПТ',
    'Ситуація, думки, емоція й поведінка.',
    moduleKey: 'cbt',
    defaultOn: false,
  );

  const Feature(
    this.prefsKey,
    this.screen,
    this.title,
    this.description, {
    this.moduleKey,
    this.defaultOn = true,
  });

  final String prefsKey;
  final FeatureScreen screen;
  final String title;
  final String description;

  /// Key of the built-in module this feature controls, if any.
  final String? moduleKey;

  /// State of the switch until the user changes it.
  final bool defaultOn;

  /// Features shown on [screen], in declaration order.
  static List<Feature> on(FeatureScreen screen) => [
        for (final f in values)
          if (f.screen == screen) f,
      ];
}

/// Steps of the situation flow, in order.
enum FlowStep { situation, hub, details }

/// Switches of optional features; each starts in its [Feature.defaultOn] state.
class Features {
  Features([Iterable<Feature>? enabled])
      : _on = {...(enabled ?? Feature.values.where((f) => f.defaultOn))};

  final Set<Feature> _on;

  bool has(Feature f) => _on.contains(f);

  void set(Feature f, bool on) => on ? _on.add(f) : _on.remove(f);

  /// True when the built-in module [key] is not switched off on [screen].
  /// Custom modules have no switch: their placement is part of the template.
  bool moduleOn(String key, FeatureScreen screen) {
    for (final f in Feature.values) {
      if (f.moduleKey == key && f.screen == screen) return has(f);
    }
    return true;
  }

  /// Modules filled in the situation: enabled ones with situation parts.
  List<ModuleDef> get situationModules => [
        for (final m in allModules)
          if (m.situationParts.isNotEmpty && moduleOn(m.key, FeatureScreen.situation)) m,
      ];

  /// Modules offered on the work screen: enabled ones with work parts.
  List<ModuleDef> get workModules => [
        for (final m in allModules)
          if (m.workParts.isNotEmpty && moduleOn(m.key, FeatureScreen.work)) m,
      ];

  /// Modules that have their own button on the main screen.
  List<ModuleDef> get homeModules => [
        for (final m in allModules)
          if (m.home) m,
      ];

  /// Steps of a new situation: the text is always there, the rest follows the switches.
  List<FlowStep> get steps => [
        FlowStep.situation,
        if (has(Feature.emotions) || situationModules.isNotEmpty) FlowStep.hub,
        if (has(Feature.details)) FlowStep.details,
      ];

  static Features load(SharedPreferences prefs) => Features([
        for (final f in Feature.values)
          if (prefs.getBool(f.prefsKey) ?? f.defaultOn) f,
      ]);

  Future<void> save(SharedPreferences prefs) async {
    for (final f in Feature.values) {
      await prefs.setBool(f.prefsKey, has(f));
    }
  }
}
