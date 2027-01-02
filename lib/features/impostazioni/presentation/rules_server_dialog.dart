import 'package:flutter/widgets.dart';

import '../../../core/domain/rules/rules_server.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// The answer of [askRulesServer]: a server, or null for the one of the mail.
typedef RulesServerChoice = ({RulesServer? server});

/// Asks where the service for the Regole of an IMAP Account is (#446), [current] filled in; null when the user backs
/// out. There is no choice on the encryption: it is always on.
Future<RulesServerChoice?> askRulesServer(BuildContext context, RulesServer? current) =>
    showPostinoDialog<RulesServerChoice>(
      context,
      title: context.t.regole.serverTitle,
      child: _RulesServerForm(current: current),
    );

class const _RulesServerForm({required final RulesServer? current}) extends StatefulWidget {
  @override
  State<_RulesServerForm> createState() => _RulesServerFormState();
}

class _RulesServerFormState() extends State<_RulesServerForm> {
  late final _host = TextEditingController(text: widget.current?.host);
  late final _port = TextEditingController(text: '${widget.current?.port ?? RulesServer.defaultPort}');
  String? _hostError;
  String? _portError;

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  void _save() {
    final t = context.t.passwordForm;
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    setState(() {
      _hostError = host.isEmpty || host.contains(RegExp(r'[\s/]')) ? t.invalidHost : null;
      _portError = port == null || port < 1 || port > 65535 ? t.invalidPort : null;
    });
    if (_hostError != null || _portError != null) return;
    Navigator.of(context).pop<RulesServerChoice>((server: RulesServer(host: host, port: port!)));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.regole;
    final fields = context.t.passwordForm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PostinoSpacing.s4,
      children: [
        PostinoSelectable(
          child: Text(
            t.serverHelp(port: RulesServer.defaultPort),
            style: PostinoText.preview.copyWith(color: context.pc.inkMuted),
          ),
        ),
        PostinoTextField(
          key: const ValueKey('rules-server-host'),
          label: fields.host,
          controller: _host,
          error: _hostError,
          autofocus: true,
          keyboardType: TextInputType.url,
          onSubmitted: (_) => _save(),
        ),
        PostinoTextField(
          key: const ValueKey('rules-server-port'),
          label: fields.port,
          controller: _port,
          error: _portError,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _save(),
        ),
        PostinoDialogActions(
          children: [
            if (widget.current != null)
              PostinoButton(
                key: const ValueKey('rules-server-reset'),
                label: t.serverReset,
                variant: PostinoButtonVariant.ghost,
                onPressed: () => Navigator.of(context).pop<RulesServerChoice>((server: null)),
              ),
            PostinoButton(
              label: t.cancel,
              variant: PostinoButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            PostinoButton(key: const ValueKey('rules-server-save'), label: t.serverSave, onPressed: _save),
          ],
        ),
      ],
    );
  }
}
