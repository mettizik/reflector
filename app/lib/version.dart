/// Build identifier passed at build time (`--dart-define=BUILD_ID=...`); "dev" for local runs.
const String kBuildId = String.fromEnvironment('BUILD_ID', defaultValue: 'dev');

/// Build moment passed at build time (`--dart-define=BUILD_TIME=...`); empty for local runs.
const String kBuildTime = String.fromEnvironment('BUILD_TIME');

/// Identifier and time of the running build, as one line.
String buildLabel({String id = kBuildId, String time = kBuildTime}) =>
    time.isEmpty ? id : '$id \u00b7 $time';
