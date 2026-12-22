/// Text size of the adult area (UX U13).
///
/// The screens drawn from references (child area, adult gate, welcome,
/// picker, splash) keep their proportions: `app.dart` limits the system
/// text size there (D58). Adult pages scroll and follow the phone's text
/// size up to [binaaAdultMaxTextScale]. [AdultTextScale] is the one place
/// that decides it: `AdultPage` and [showAdultDialog] use it.
library;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Largest text scale of adult pages (200 %).
const double binaaAdultMaxTextScale = 2;

/// Tablets are read from further away: adult text is a little larger there.
const double _tabletTextFactor = 1.15;

/// The text size set on the phone, before the limit of the fixed screens.
class PhoneTextScale extends InheritedWidget {
  const PhoneTextScale({super.key, required this.scaler, required super.child});

  final TextScaler scaler;

  static TextScaler of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PhoneTextScale>()?.scaler ??
      MediaQuery.textScalerOf(context);

  @override
  bool updateShouldNotify(PhoneTextScale oldWidget) =>
      oldWidget.scaler != scaler;
}

/// Gives [child] the text size of the adult area.
class AdultTextScale extends StatelessWidget {
  const AdultTextScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    var scaler = PhoneTextScale.of(context);
    if (MediaQuery.sizeOf(context).shortestSide >= BinaaBreakpoints.medium) {
      scaler = TextScaler.linear(scaler.scale(1) * _tabletTextFactor);
    }
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: scaler.clamp(maxScaleFactor: binaaAdultMaxTextScale),
      ),
      child: child,
    );
  }
}

/// [showDialog] for a dialog of the adult area, with its text size.
Future<T?> showAdultDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  builder: (context) => AdultTextScale(child: Builder(builder: builder)),
);
