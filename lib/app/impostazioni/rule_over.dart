import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../core/domain/result.dart';
import '../../core/domain/rules/rule_content.dart';
import '../../design_system/design_system.dart' show PostinoPageBound, PostinoPanelScope;
import '../../features/impostazioni/presentation/rule_page_view.dart';
import '../../features/impostazioni/presentation/rule_write.dart';
import '../../features/impostazioni/presentation/rule_writes.dart';

/// Opens the form of a new Regola as a page over the current one (the Sessione di smistamento, #447), filled in with
/// [content]; [waiting] says how many cards a Regola would take, [onSaving] hears of each save as it starts.
/// Completes when the form is closed and its save is over: what was saved, or why it was not; null when it was closed without a save.
Future<Result<RuleContent>?> openRuleOver(
  BuildContext context,
  String accountId,
  RuleContent content, {
  required int Function(RuleContent rule) waiting,
  required void Function(RuleContent rule) onSaving,
}) async {
  // Over the sheet of the Sessione it opens from, wherever that is.
  final navigator = Navigator.of(context, rootNavigator: PostinoPanelScope.floats(context));
  final writes = GetIt.I<RuleWrites>();
  final earlier = writes.of(accountId);
  final page = PostinoPageBound.pageOf(context);
  late final Route<RuleWrite> route;
  route = PageRouteBuilder<RuleWrite>(
    pageBuilder: (_, _, _) => PostinoPageBound(
      page: page,
      child: HeroMode(
        enabled: false,
        child: RulePageView(
          accountId: accountId,
          prefilled: content,
          waiting: waiting,
          onSaving: onSaving,
          // The save may outlast the form: only this very page goes, not one opened over it.
          onClose: ([write]) {
            if (route.isCurrent) {
              navigator.pop(write);
            } else if (route.isActive) {
              navigator.removeRoute(route, write);
            }
          },
        ),
      ),
    ),
  );
  var write = await navigator.push(route);
  // Taken away with the pages under it, as by a notification: a save it had started goes on.
  if (writes.of(accountId) case final started? when write == null && !identical(started, earlier)) write = started;
  if (write == null) return null;
  final result = await write.result;
  // Gone meanwhile: the list of the Regole says how it went.
  if (context.mounted) writes.said(accountId);
  return switch (result) {
    Ok() => Ok(write.content ?? content),
    Err(:final failure) => Err(failure),
  };
}
