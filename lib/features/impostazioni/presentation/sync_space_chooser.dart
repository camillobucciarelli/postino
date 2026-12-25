import 'package:flutter/widgets.dart';

import '../../../core/domain/sync_space.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// What the chooser answers: the service, or null for «Nessuno». Dismissing it answers nothing.
typedef SyncSpaceChoice = ({SyncService? service});

/// «Sincronizza su…»: «Nessuno» and one row per service that can keep the file (ADR 0026), the [current] one ticked.
/// Picking a row, the ticked one too, closes it with the choice; Esc or «Annulla» close it with nothing. The ticked row
/// has the focus when it opens.
Future<SyncSpaceChoice?> showSyncSpaceChooser(BuildContext context, SyncService? current) =>
    showPostinoDialog<SyncSpaceChoice>(
      context,
      title: context.t.impostazioni.syncChooserTitle,
      child: _Chooser(current: current),
    );

/// The name the user knows [service] by.
String syncServiceName(BuildContext context, SyncService service) => switch (service) {
  SyncService.drive => context.t.impostazioni.syncDrive,
};

class const _Chooser({required final SyncService? current}) extends StatefulWidget {
  @override
  State<_Chooser> createState() => _ChooserState();
}

class _ChooserState() extends State<_Chooser> {
  /// The ticked row: the keyboard lands on it.
  final _first = FocusNode(debugLabel: 'Sincronizza su');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _first.requestFocus());
  }

  @override
  void dispose() {
    _first.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.impostazioni;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PostinoSpacing.s4,
      children: [
        Column(
          children: [
            for (final service in [null, ...SyncService.values])
              PostinoCheckboxTile(
                key: ValueKey('sync-${service?.name ?? 'none'}'),
                label: service == null ? t.syncNone : syncServiceName(context, service),
                value: service == widget.current,
                focusNode: service == widget.current ? _first : null,
                exclusive: true,
                onChanged: (_) => Navigator.of(context).pop<SyncSpaceChoice>((service: service)),
              ),
          ],
        ),
        PostinoDialogActions(
          children: [
            PostinoButton(
              label: t.syncCancel,
              variant: PostinoButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ],
    );
  }
}
