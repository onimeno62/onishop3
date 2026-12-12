// Re-export of the app service scope for feature imports.
//
// Feature files import this single facade instead of reaching into
// app_services.dart internals.
export 'app_services.dart' show AppScope, AppServices, DisplaySettings;
