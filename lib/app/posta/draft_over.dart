import 'dart:async';

import 'package:flutter/material.dart' show Scaffold; // ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../core/domain/platform_services.dart' show Clock;
import '../../design_system/design_system.dart';
import '../../i18n/strings.g.dart';
import 'posta_views.dart';

/// Opens the composer of a Bozza as a page over the current one (the search, a Sezione) instead of replacing it
/// (#422): Invia pops back to the page it started from, with its Conversazione still open. Annulla invio reopens
/// it the same way.
Future<void> openDraftOver(BuildContext context, String accountId, String messageId) =>
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => HeroMode(
          enabled: false,
          child: Scaffold(
            body: SafeArea(
              child: postaComposerView(
                accountId,
                messageId,
                onClose: () => Navigator.of(context).pop(),
                onQueued: (accountId, messageId, until) {
                  Navigator.of(context).pop();
                  showQueued(
                    context,
                    until,
                    onUndo: () => unawaited(
                      reopenAsDraft(accountId, messageId, open: (a, id) => unawaited(openDraftOver(context, a, id))),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

/// The Snackbar of Annulla invio, under the app's messenger: it outlives the composer going away.
void showQueued(BuildContext context, DateTime until, {required VoidCallback onUndo}) => PostinoSnackbar.show(
  context,
  message: context.t.composizione.queued,
  actionLabel: context.t.composizione.undo,
  until: until,
  now: GetIt.I<Clock>().now,
  onAction: onUndo,
);
