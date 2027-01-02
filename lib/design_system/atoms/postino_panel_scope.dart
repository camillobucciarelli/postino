import 'package:flutter/widgets.dart';

/// Above the pages a PostinoPanelLayout floats its panel over. The pages keep their own Navigator, under the panel:
/// what must show over both (a dialog, a popover, a menu) goes to the outer one, asking [floats].
class const PostinoPanelScope({
  super.key,

  /// How much of the bottom of the pages the panel, or its bar, covers: a scrolling page leaves it under its end.
  required final double bottom,

  /// How much «Scrivi» goes up to stay over the panel; 0 when there is room beside it.
  required final double fabLift,

  /// A dialog or a popover is open over the pages and the panel, in the outer Navigator.
  required final bool covered,

  /// The panel hides the pages: enlarged, or in a window it fills.
  required final bool hidden,
  required super.child,
}) extends InheritedWidget {
  /// Descrive il pannello a `child`.
  this;

  /// Whether a panel can float over [context]: what opens from here goes to the root Navigator and Overlay. Read
  /// without depending, also from a callback.
  static bool floats(BuildContext context) => context.getInheritedWidgetOfExactType<PostinoPanelScope>() != null;

  /// The [bottom] over [context], 0 with no panel.
  static double bottomOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PostinoPanelScope>()?.bottom ?? 0;

  /// The [fabLift] over [context], 0 with no panel.
  static double fabLiftOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PostinoPanelScope>()?.fabLift ?? 0;

  /// Whether the route of [context] is the one in front, dialogs over the panel included.
  static bool inFront(BuildContext context) {
    final covered = context.dependOnInheritedWidgetOfExactType<PostinoPanelScope>()?.covered ?? false;
    return (ModalRoute.isCurrentOf(context) ?? true) && !covered;
  }

  /// Whether the panel hides the pages: what is in [context] is not on screen.
  static bool hiddenOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PostinoPanelScope>()?.hidden ?? false;

  @override
  bool updateShouldNotify(PostinoPanelScope old) =>
      old.bottom != bottom || old.fabLift != fabLift || old.covered != covered || old.hidden != hidden;
}
