import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/rules/rules_repository.dart';
import '../../../core/domain/rules/rules_server.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Under the list of an IMAP Account (#446): where the service for its Regole is, and [onChange] to change it.
class const RulesServerSection({super.key, required final String accountId, required final VoidCallback onChange})
    extends StatefulWidget {
  @override
  State<RulesServerSection> createState() => _RulesServerSectionState();
}

class _RulesServerSectionState() extends State<RulesServerSection> {
  late final _server = streamSignal(() => GetIt.I<RulesRepository>().watchServer(widget.accountId));

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final t = context.t.regole;
      return PostinoSettingsSection(
        title: t.serverTitle,
        children: [
          PostinoSettingsItem(
            key: const ValueKey('rules-server'),
            title: t.serverRow,
            subtitle: switch (_server.value.value) {
              RulesServer(:final host, :final port) => t.serverByHand(host: host, port: port),
              null => t.serverAutomatic(port: RulesServer.defaultPort),
            },
            onTap: widget.onChange,
          ),
        ],
      );
    },
  );
}
