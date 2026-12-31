import 'dart:convert';

import '../../domain/platform_services.dart';
import '../../domain/report_sharer.dart';
import '../../domain/result.dart';
import '../../domain/settings_backend.dart';

/// The name the export suggests: that of the file on Drive (ADR 0016).
const settingsFileName = 'postino-settings.json';

/// The largest file read as Impostazioni: far above any real one, and small enough to hold in memory.
const settingsFileLimitBytes = 5 * 1024 * 1024;

/// The file of the Impostazioni di Postino the user keeps (#143): each [read] and [write] asks for it, through the
/// system's dialogs. Where there is no Save As (Android, iOS) it goes out through the share sheet. Backing out is a
/// [CancelledFailure].
class FileSettingsBackend(final FilePicker _picker, final FileSaver _saver, final ReportSharer _sharer)
    implements SettingsBackend {
  @override
  bool get mayBePlain => true;

  @override
  Future<Result<List<String>>> read() async {
    try {
      final picked = await _picker.pickOne();
      if (picked == null) return const Err(CancelledFailure());
      if (picked.size > settingsFileLimitBytes) return const Err(SizeLimitFailure(settingsFileLimitBytes));
      return Ok([utf8.decode(await picked.read())]);
    } on Object catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<Result<void>> write(String text) async {
    try {
      final done = _saver.available
          ? await _saver.saveText(text, settingsFileName)
          : await _sharer.share(text: text, name: settingsFileName, subject: settingsFileName);
      return done ? const Ok(null) : const Err(CancelledFailure());
    } on Object catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  /// One file is picked at a time: there are never duplicates.
  @override
  Future<Result<void>> dropDuplicates() async => const Ok(null);
}
