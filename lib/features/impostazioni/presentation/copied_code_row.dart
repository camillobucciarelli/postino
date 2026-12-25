import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/settings_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';

/// Impostazioni del dispositivo › whether copying a Codice di accesso moves its message to the Cestino (#466): on
/// until the user says otherwise.
class const CopiedCodeRow({super.key}) extends StatefulWidget {
  @override
  State<CopiedCodeRow> createState() => _CopiedCodeRowState();
}

class _CopiedCodeRowState() extends State<CopiedCodeRow> {
  final _settings = GetIt.I<SettingsRepository>();

  /// Null while read: the switch waits disabled.
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    unawaited(_settings.deletesCopiedCode().then((v) => mounted ? setState(() => _enabled = v) : null));
  }

  void _set(bool enabled) {
    setState(() => _enabled = enabled);
    unawaited(_settings.setDeletesCopiedCode(enabled: enabled));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.impostazioni;
    return PostinoSwitchRow(
      key: const ValueKey('deletes-copied-code'),
      title: t.deletesCopiedCode,
      description: t.deletesCopiedCodeBody,
      value: _enabled ?? true,
      onChanged: _enabled == null ? null : _set,
    );
  }
}
