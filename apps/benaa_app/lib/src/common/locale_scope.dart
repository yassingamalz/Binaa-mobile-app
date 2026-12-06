import 'package:material_ui/material_ui.dart';

/// Gives every screen (welcome, settings placeholder) access to the app
/// language switch without passing callbacks through constructors.
class BenaaLocaleScope extends InheritedWidget {
  const BenaaLocaleScope({
    super.key,
    required this.onLocaleChanged,
    required super.child,
  });

  /// Changes the app locale (kept in memory only, no persistence yet).
  final ValueChanged<Locale> onLocaleChanged;

  static BenaaLocaleScope of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<BenaaLocaleScope>();
    assert(scope != null, 'No BenaaLocaleScope above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(BenaaLocaleScope oldWidget) =>
      oldWidget.onLocaleChanged != onLocaleChanged;
}
