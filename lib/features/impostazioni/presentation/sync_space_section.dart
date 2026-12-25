import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/domain/settings_repository.dart';
import '../../../core/domain/settings_sync_control.dart';
import '../../../core/domain/sync_space.dart';
import '../../../core/domain/sync_space_repository.dart';
import '../../../core/presentation/sync_space_name.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'pairing_code_view.dart';
import 'sync_space_chooser.dart';
import 'sync_space_connect.dart';
import 'sync_space_outcome.dart';
import 'sync_space_progress.dart';

/// The «Sincronizza su…» group (ADR 0026): the entry with the active Spazio di sincronizzazione, what it does, and the
/// progress or the error of connecting it, else the last cycle's outcome (#317): when it went through, the request to
/// connect the space again when the service refuses its token, or why it failed with «Riprova». With a space, the
/// Abbinamento (ADR 0019): «Abbina un altro dispositivo» on a device that reads the file, the request to pair this one
/// with «Inserisci il codice» when it does not (Non abbinato, Chiave non più valida), and «Rigenera la chiave» after a
/// confirmation.
class const SyncSpaceSection({super.key}) extends StatefulWidget {
  @override
  State<SyncSpaceSection> createState() => _SyncSpaceSectionState();
}

class _SyncSpaceSectionState() extends State<SyncSpaceSection> {
  late final _current = streamSignal(() => GetIt.I<SettingsRepository>().watchSyncSpace());
  late final _outcome = streamSignal(() => GetIt.I<SettingsSyncControl>().watchStatus());
  var _busy = false;

  /// Why connecting the space failed, or disconnecting it.
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _outcome.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    final choice = await showSyncSpaceChooser(context, _current.value.value?.service);
    if (choice == null || !mounted) return;
    await switch (choice.service) {
      SyncService.drive => _connect(),
      null => _disconnect(),
    };
  }

  /// The active space picked again too: it connects it again, or moves to another account of it.
  Future<void> _connect() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await GetIt.I<SyncSpaceRepository>().connectDrive(confirmChange: _confirmChange);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = switch (result) {
        // Backing out of Google's page, or of the change, is not an error.
        Err(failure: CancelledFailure()) || Ok() => null,
        Err(:final failure) => spaceConnectError(context, failure),
      };
    });
    // Connecting the same space again changes no setting, so no cycle would start.
    if (result is Ok) unawaited(GetIt.I<SettingsSyncControl>().syncNow());
  }

  Future<void> _disconnect() async {
    final result = await GetIt.I<SyncSpaceRepository>().disconnect();
    if (!mounted) return;
    setState(() => _error = result is Err ? context.t.impostazioni.syncDisconnectFailed : null);
  }

  Future<bool> _confirmChange(SyncSpace from, SyncSpace to) async {
    // The section gone while the user was on Google's page: nobody can answer.
    if (!mounted) return false;
    // Google has answered: while the dialog asks, nothing is in progress behind it.
    setState(() => _busy = false);
    final confirmed = await confirmSpaceChange(context, from, to);
    if (confirmed && mounted) setState(() => _busy = true);
    return confirmed;
  }

  Future<void> _regenerate() async {
    final t = context.t.impostazioni;
    final confirmed = await showPostinoConfirmDialog(
      context,
      title: t.syncRegenerateTitle,
      message: t.syncRegenerateMessage,
      note: t.syncRegenerateNote,
      confirmLabel: t.syncRegenerateConfirm,
      cancelLabel: t.syncRegenerateCancel,
    );
    if (!confirmed) return;
    // Its outcome goes on the board as a cycle's; offline it never starts one, so it is said here.
    final result = await GetIt.I<SettingsSyncControl>().regenerateKey();
    if (!mounted) return;
    if (result case Err(failure: OfflineFailure())) setState(() => _error = context.t.impostazioni.syncOffline);
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final t = context.t.impostazioni;
      final space = _current.value.value;
      final status = space == null ? null : _outcome.value.value?[space.id];
      final locked = needsPairing(status);
      return PostinoSettingsSection(
        title: t.syncSection,
        children: [
          PostinoSettingsItem(
            key: const ValueKey('settings-sync-space'),
            title: t.syncTitle,
            subtitle: space == null ? t.syncNone : syncSpaceName(context, space),
            onTap: () => unawaited(_open()),
          ),
          if (space != null && !locked)
            PostinoSettingsItem(
              key: const ValueKey('settings-sync-pair-other'),
              title: t.syncPairOther,
              subtitle: t.syncPairOtherSubtitle,
              onTap: () => unawaited(showPairingCode(context)),
            ),
          if (space != null)
            PostinoSettingsItem(
              key: const ValueKey('settings-sync-regenerate'),
              title: t.syncRegenerate,
              subtitle: t.syncRegenerateSubtitle,
              onTap: () => unawaited(_regenerate()),
            ),
          // The banner (in progress, or why it failed) opens and closes under the text, its gap inside (#283).
          // The note in line with the rows' text (#312).
          Padding(
            padding: const EdgeInsets.fromLTRB(PostinoSpacing.s4, PostinoSpacing.s2, PostinoSpacing.s4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PostinoSelectable(
                  child: Text(t.syncBody, style: PostinoText.caption.copyWith(color: context.pc.inkMuted)),
                ),
                SyncSpaceProgress(
                  progress: _busy ? t.syncBusy : null,
                  error: _error,
                  padding: const EdgeInsets.only(top: PostinoSpacing.s2),
                ),
                // Under the consent's banner, never hidden by it: the active space still syncs (#317).
                SyncSpaceOutcome(status: status, onReconnect: () => unawaited(_connect())),
              ],
            ),
          ),
        ],
      );
    },
  );
}
