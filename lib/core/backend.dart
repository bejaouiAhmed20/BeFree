import '../data/store.dart';
import 'util.dart';

/// Turns any error into a short, translated message for the user.
String localizedError(Tr t, Object e) {
  if (e is AppError) return t(e.key);
  return t('err_generic');
}
