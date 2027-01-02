import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:routefly/routefly.dart';

import '../../features/posta/domain/inbox_sections.dart';
import '../../main.dart' show routePaths;
import '../route_paths.dart';
import 'composer_panel.dart';
import 'open_composer.dart';

/// What a `/posta` URI shows: the list, and the Conversazione or the Bozza open beside it.
class const PostaRoute._({
  /// The path of the list shown.
  required final String list,

  /// (account, conversation) of the open Conversazione.
  required final (String, String)? open,

  /// (account, Message-ID) of the Bozza open in the composer.
  required final (String, String)? draft,

  /// The Conversazione (of the Bozza's Account) the Bozza was started from: where Invia goes back to.
  required final String? from,

  /// The Account and Etichetta of [list].
  required final String? accountId,
  required final String? labelId,
}) {
  /// Reads [uri]; [isLayout]: the URI is the layout's own, with no child route. [last] is the last list shown.
  factory PostaRoute.parse(Uri uri, {required bool isLayout, String? last}) {
    final seg = isLayout ? const <String>[] : uri.pathSegments;
    // (account, conversation) or (account, Message-ID): `pathSegments` decodes the percent-encoding.
    final open = seg.length > 3 && seg[2] == 'conversazione' ? (seg[1], seg[3]) : null;
    final draft = seg.length > 3 && seg[2] == 'bozza' ? (seg[1], seg[3]) : null;
    final detail = open ?? draft;
    // Opened from the Posta unificata or from a list of its Account; else (deep link) its inbox.
    final list = detail == null
        ? uri.path
        : last != null && (last == routePaths.posta.path || Uri.parse(last).pathSegments[1] == detail.$1)
        ? last
        : accountPath(detail.$1);
    // /posta/<account>[/etichetta/<label>]: the docked drawer reads its selection from the list.
    final ls = Uri.parse(list).pathSegments;
    return PostaRoute._(
      list: list,
      open: open,
      draft: draft,
      from: draft == null ? null : uri.queryParameters['from'],
      accountId: ls.length > 1 ? ls[1] : null,
      labelId: ls.length > 3 ? ls[3] : null,
    );
  }

  /// What opens beside the list: the Conversazione or the Bozza.
  (String, String)? get detail => open ?? draft;
}

/// Opens the composer of a Bozza where [openComposer] says: the panel on desktop, else in the Posta. [from]: the
/// Conversazione of [accountId] it was started from.
void openDraft(String accountId, String messageId, {String? from}) =>
    unawaited(openComposer(null, accountId, messageId, from: from));

/// Opens the composer of a Bozza as a page of the Posta. [from]: the Conversazione of [accountId] it was started from
/// (Rispondi, Inoltra), where Invia goes back to; it travels in the URI, so Annulla invio reopens the Bozza with it
/// too.
void openDraftInPosta(String accountId, String messageId, {String? from}) => Routefly.navigate(
  Uri(path: draftPath(accountId, messageId), queryParameters: from == null ? null : {'from': from}).toString(),
);

/// Opens a Conversazione.
void openConversation(String accountId, String conversationId) =>
    Routefly.navigate(conversationPath(accountId, conversationId));

/// Opens the search over the Posta view (#205), in [accountId] only, or in every Account: back pops to the view.
/// The scope goes as the route's argument: a pushed route does not carry its query string to `Routefly.query`.
/// [labelId] is the Etichetta of the view, passed only for the Cestino: it searches the Cestino alone.
void openSearch({String? accountId, String? labelId}) =>
    unawaited(Routefly.push<void>(routePaths.cerca, arguments: (accountId, labelId)));

/// «Mostra tutti» of [section] of the posta in arrivo (#366), of [accountId] or of the Posta unificata: back pops
/// to the view. The scope goes as the route's argument, as for the search.
void openSection(InboxSection section, {String? accountId}) =>
    unawaited(Routefly.push<void>(routePaths.sezione, arguments: (section, accountId)));

/// «Smista» (#442): a Sessione di smistamento on what is da leggere of [accountId] or of the Posta unificata; back pops
/// to the view. The scope goes as the route's argument, as for the search. The panel of the compositore (#425) leaves
/// its commands free.
void openTriage({String? accountId}) {
  GetIt.I<ComposerPanel>().stepAside();
  unawaited(Routefly.push<void>(routePaths.smistamento, arguments: accountId));
}
