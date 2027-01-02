import 'dart:async';
import 'dart:typed_data';

import 'package:postino/core/domain/app_updater.dart';
import 'package:postino/core/domain/attachment_repository.dart';
import 'package:postino/core/domain/device_attachments.dart';
import 'package:postino/core/domain/error_log.dart';
import 'package:postino/core/domain/launch_at_login.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/platform_services.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/screen_guard.dart';

class FakeSecureStore() implements SecureStore {
  final values = <String, String>{};

  /// While set, every read throws it: a locked keychain, access denied.
  Exception? failure;

  /// While set, every read waits for it: a keychain prompt the user has not answered yet.
  Future<void>? readGate;

  /// How many reads were asked for.
  var reads = 0;

  @override
  Future<String?> read(String key) async {
    reads++;
    await readGate;
    if (failure case final f?) throw f;
    return values[key];
  }

  /// The keys written, in order.
  final writes = <String>[];

  /// Writes of these keys fail the way the iOS Keychain plugin can when it changes an item's attribute: the old
  /// item already deleted, the new one not added.
  final failingWrites = <String>{};

  /// Writes of these keys save something else: a read back that differs.
  final corruptWrites = <String>{};

  @override
  Future<void> write(String key, String value) async {
    writes.add(key);
    if (failingWrites.contains(key)) {
      values.remove(key);
      throw Exception('keychain: add failed');
    }
    values[key] = corruptWrites.contains(key) ? '$value!' : value;
  }

  /// While set, every delete throws it.
  Exception? deleteFailure;

  /// The deletes asked for, failed ones included.
  var deletes = 0;

  /// While set, every delete waits for it: a slow keychain.
  Future<void>? deleteGate;

  @override
  Future<void> delete(String key) async {
    deletes++;
    await deleteGate;
    if (deleteFailure case final f?) throw f;
    values.remove(key);
  }
}

/// Time moves only with [advance], which also fires the [every] tickers that came due.
class FakeClock(var DateTime current) implements Clock {
  final _tickers = <(Duration, StreamController<void>, List<Duration>)>[];

  @override
  DateTime now() => current;

  /// How many tickers were asked for: a debounce armed, a poll started.
  var everyCalls = 0;

  @override
  Stream<void> every(Duration period) {
    everyCalls++;
    // ignore: close_sinks, the listener's cancel removes the ticker.
    late final StreamController<void> c;
    final elapsed = [Duration.zero];
    c = StreamController<void>(onCancel: () => _tickers.removeWhere((t) => t.$2 == c));
    _tickers.add((period, c, elapsed));
    return c.stream;
  }

  @override
  Duration Function() stopwatch() {
    final start = current;
    return () => current.difference(start);
  }

  void advance(Duration d) {
    current = current.add(d);
    for (final (period, c, elapsed) in [..._tickers]) {
      elapsed[0] += d;
      while (elapsed[0] >= period) {
        elapsed[0] -= period;
        c.add(null);
      }
    }
  }
}

class FakeConnectivity() implements Connectivity {
  final _changes = StreamController<bool>.broadcast();
  bool _online = true;

  @override
  bool get isOnline => _online;

  set online(bool value) {
    _online = value;
    _changes.add(value);
  }

  @override
  Stream<bool> get onChanged => _changes.stream;

  /// Whether the network is Wi-Fi, for the model downloads.
  bool wifi = true;

  @override
  Future<bool> isOnWifi() async => wifi;
}

/// Records every link Postino asked to open, instead of opening it.
class FakeLinkOpener() implements LinkOpener {
  final opened = <Uri>[];
  @override
  Future<void> open(Uri url) async => opened.add(url);
}

/// Answers the file picker (#416) with [next] instead of showing the dialog; counts the [picks].
class FakeFilePicker() implements FilePicker {
  List<PickedFile> next = const [];
  int picks = 0;

  /// While set, the picker throws it: the dialog itself failing.
  Object? failure;

  /// While set, the picker stays open until it completes.
  Completer<void>? open;

  @override
  Future<List<PickedFile>> pick() async {
    picks++;
    await open?.future;
    if (failure case final f?) throw f;
    return next;
  }

  @override
  Future<PickedFile?> pickOne() async => (await pick()).firstOrNull;
}

/// A picked file named [name] holding [bytes].
PickedFile pickedFile(String name, List<int> bytes) =>
    (name: name, size: bytes.length, read: () async => Uint8List.fromList(bytes));

/// The copies of the files from the device (#416), in memory: [files] by id.
class FakeDeviceAttachments(final Map<String, List<int>> files) implements DeviceAttachments {
  @override
  Future<Result<ForwardedAttachment>> add(PickedFile file) => throw UnimplementedError();

  @override
  Future<Result<Uint8List>> bytes(String id) async => Ok(Uint8List.fromList(files[id]!));

  @override
  Future<void> remove(ForwardedAttachment attachment) async {}

  @override
  void hold(Iterable<ForwardedAttachment> attachments) {}

  @override
  Future<void> release(Iterable<ForwardedAttachment> attachments) async {}

  @override
  void start() {}

  @override
  Future<void> stop() async {}
}

/// Records every Save As instead of showing the dialog.
class FakeFileSaver() implements FileSaver {
  final saved = <(String path, String name)>[];
  @override
  bool available = true;

  /// While set, a save throws it: a full disk, a folder it may not write to.
  Exception? failure;

  /// While set, the dialog stays open until it completes; true saves, false is the user's Annulla.
  Completer<bool>? dialog;
  @override
  Future<void> save(String path, String name) async {
    if (failure case final f?) throw f;
    if (dialog case final d?) {
      if (!await d.future) return;
    }
    saved.add((path, name));
  }

  /// The texts saved, with the name suggested.
  final texts = <(String text, String name)>[];
  @override
  Future<bool> saveText(String text, String name) async {
    if (failure case final f?) throw f;
    if (dialog case final d? when !await d.future) return false;
    texts.add((text, name));
    return true;
  }
}

/// Records every hold and release instead of asking the platform.
class FakeBackgroundSender() implements BackgroundSender {
  final holds = <String>[];
  final releases = <String>[];
  @override
  Future<void> hold(String accountId) async => holds.add(accountId);
  @override
  Future<void> release(String accountId) async => releases.add(accountId);
}

/// The platform's periodic task (#212): like WorkManager's unique work, scheduling it again keeps the one there.
class FakePeriodicSync() implements PeriodicSync {
  bool scheduled = false;

  /// How many times the task was really registered, not kept.
  int registrations = 0;

  /// Every call of [schedule], kept or not.
  int calls = 0;

  @override
  Future<void> schedule() async {
    calls++;
    if (!scheduled) registrations++;
    scheduled = true;
  }

  @override
  Future<void> cancel() async => scheduled = false;
}

/// The OS's login items, in memory: [supported] false like a phone, until a test makes it a desktop.
class FakeLaunchAtLogin() implements LaunchAtLogin {
  @override
  bool supported = false;

  /// Whether the OS would start Postino at login.
  bool enabled = false;

  /// While set, a change throws it: the OS refused.
  Exception? failure;

  /// Every change asked, in order.
  final changes = <bool>[];

  /// While set, reading the state throws it.
  Exception? readFailure;

  @override
  Future<bool> isEnabled() async {
    if (readFailure case final f?) throw f;
    return enabled;
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    changes.add(enabled);
    if (failure case final f?) throw f;
    this.enabled = enabled;
  }

  /// Whether the OS started this run as a login item.
  bool atLogin = false;

  @override
  Future<bool> launchedAtLogin() async => atLogin;
}

/// Counts the checks asked instead of reading a site or showing Sparkle: [supported] false like a development build,
/// until a test turns it on. «Cerca aggiornamenti» answers [answer], and finds [found] when it is available.
class FakeAppUpdater() implements AppUpdater {
  @override
  bool supported = false;

  /// How many times «Cerca aggiornamenti» was asked.
  var checks = 0;

  /// How many daily checks were asked.
  var dailyChecks = 0;

  Result<UpdateCheck> answer = const Ok(UpdateCheck.shown);
  AppUpdate? found;

  /// How many times «Aggiorna» was tapped.
  var downloads = 0;

  final _changes = StreamController<AppUpdate?>.broadcast();

  @override
  AppUpdate? available;

  @override
  Stream<AppUpdate?> get changes => _changes.stream;

  /// Shows [update] as the site would.
  void offer(AppUpdate? update) => _changes.add(available = update);

  @override
  Future<void> checkDaily() async => dailyChecks++;

  @override
  Future<Result<UpdateCheck>> checkForUpdates() async {
    checks++;
    if (answer case Ok(value: UpdateCheck.available)) offer(found);
    return answer;
  }

  @override
  Future<void> dismiss() async => offer(null);

  @override
  Future<void> download() async => downloads++;
}

/// Keeps what it is given in memory: (error, crash).
class FakeErrorLog() implements ErrorLog {
  final entries = <(Object, bool)>[];

  @override
  void record(Object error, {StackTrace? stack, String? context, bool crash = false}) => entries.add((error, crash));

  @override
  Future<String> read() async => [for (final (e, _) in entries) '$e'].join('\n');

  @override
  Future<void> clear() async => entries.clear();

  @override
  Future<bool> takeCrashMark() async => false;
}

/// An attachment cache that only counts how often it is emptied; downloads are not expected.
class FakeAttachments() implements AttachmentRepository {
  var clears = 0;

  @override
  Future<void> clear() async => clears++;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// The screen protection, in memory: whether it is on, and the iOS capture a test turns on and off.
class FakeScreenGuard() implements ScreenGuard {
  /// Whether the protection is on now.
  var protected = false;

  /// Whether the screen is being captured (recorded, mirrored).
  var captured = false;

  final _changes = StreamController<bool>.broadcast();

  /// The screen starts or stops being captured.
  void capture({required bool on}) => _changes.add(captured = on);

  /// While set, the first answer to turning the protection on: a platform that answers late.
  Future<bool>? answer;

  @override
  Future<bool> protect({required bool on}) async {
    protected = on;
    if (on && answer != null) return answer!;
    return captured;
  }

  @override
  Stream<bool> watchCaptured() => _changes.stream;
}
