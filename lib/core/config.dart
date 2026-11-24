/// Optional build-time settings.
///
/// The app works fully offline and needs no configuration. If you want a support e-mail address
/// to appear in Settings, build with:  --dart-define=SUPPORT_EMAIL=you@example.com
class AppConfig {
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
}
