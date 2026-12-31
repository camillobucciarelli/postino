import 'package:flutter/widgets.dart';

import '../../../core/domain/sync_space.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import 'sync_service_row.dart';

/// What the chooser answers: the service, or null for «Nessuno». Dismissing it answers nothing.
typedef SyncSpaceChoice = ({SyncService? service});

/// «Sincronizza su…»: one row per service of [services], then «Nessuno» (ADR 0026), the one of the [active] space
/// ticked. Picking a row, the ticked one too, closes it with the choice; Esc or «Annulla» close it with nothing. The
/// ticked row has the focus when it opens.
Future<SyncSpaceChoice?> showSyncSpaceChooser(
  BuildContext context, {
  required List<SyncService> services,
  required SyncSpace? active,
}) => showPostinoDialog<SyncSpaceChoice>(
  context,
  title: context.t.impostazioni.syncChooserTitle,
  edgeToEdge: true,
  child: _Chooser(services: services, active: active),
);

class const _Chooser({required final List<SyncService> services, required final SyncSpace? active})
    extends StatefulWidget {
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

  void _pick(SyncService? service) => Navigator.of(context).pop<SyncSpaceChoice>((service: service));

  @override
  Widget build(BuildContext context) {
    final t = context.t.impostazioni;
    final active = widget.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PostinoSpacing.s4,
      children: [
        PostinoSyncSpacePicker(
          services: [
            for (final service in widget.services)
              syncServiceRow(
                context,
                service,
                active: active,
                exclusive: true,
                focusNode: service == active?.service ? _first : null,
                onTap: () => _pick(service),
              ),
          ],
          none: PostinoServiceRow(
            key: const ValueKey('sync-none'),
            name: t.syncNone,
            details: [t.syncNoneWhere],
            initial: null,
            selected: active == null,
            focusNode: active == null ? _first : null,
            onTap: () => _pick(null),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s6),
          child: PostinoDialogActions(
            children: [
              PostinoButton(
                label: t.syncCancel,
                variant: PostinoButtonVariant.ghost,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
