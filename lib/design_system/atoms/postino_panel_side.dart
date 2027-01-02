import 'package:flutter/widgets.dart';

import '../tokens/postino_tokens.dart';

/// What the pages show beside a floating panel, as wide as it is now: the docked sidebar and the list, which the user
/// opens and drags. PostinoPanelLayout provides it with [PostinoPanelSideScope] and keeps its panel clear of them.
class PostinoPanelSide() extends ChangeNotifier {
  /// Nessuna misura finché le pagine non la dicono.
  this;

  double? _sidebar;

  /// One for each list in the tree: a page opened over the Posta (the Ricerca) has its own.
  final _lists = <Object, double>{};

  /// The docked sidebar; `sidebar-collapsed-width` until known.
  double get sidebar => _sidebar ?? PostinoSize.sidebarCollapsedWidth;

  /// The widest list; `list-width` until known.
  double get list =>
      _lists.isEmpty ? PostinoSize.listWidth : _lists.values.reduce((widest, width) => width > widest ? width : widest);

  /// Says how wide the sidebar is.
  void showSidebar(double width) => _change(() => _sidebar = width);

  /// Says how wide the list of [owner] is; null: it is gone, or not beside anything.
  void showList(Object owner, double? width) =>
      _change(() => width == null ? _lists.remove(owner) : _lists[owner] = width);

  void _change(VoidCallback change) {
    final before = (sidebar, list);
    change();
    // They say it as they are built: the panel, above them, follows in the next frame.
    if ((sidebar, list) != before) WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }
}

/// Hands a [PostinoPanelSide] to the pages.
class const PostinoPanelSideScope({
  super.key,

  /// Le misure da aggiornare.
  required final PostinoPanelSide side,
  required super.child,
}) extends InheritedWidget {
  /// Fornisce le misure a `child`.
  this;

  /// The measures over [context], null with no panel. Read without depending: who reports keeps it, to take its own
  /// back when it goes.
  static PostinoPanelSide? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PostinoPanelSideScope>()?.side;

  @override
  bool updateShouldNotify(PostinoPanelSideScope old) => old.side != side;
}
