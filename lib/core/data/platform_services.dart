import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart' as plus;
import 'package:file/local.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workmanager/workmanager.dart';

import '../domain/error_log.dart';
import '../domain/message.dart';
import '../domain/platform_services.dart';
import 'attachment_cache.dart';
import 'device_only_key.dart';
import 'postino_database.dart';
import 'sync/outbox_sender.dart' show sendWindow;

/// Keychain (iOS/macOS), Keystore (Android), Credential Manager (Windows), libsecret (Linux).
// ponytail: first_unlock so the background isolate can read with the device locked.
@Singleton(as: SecureStore, env: [Environment.prod])
class KeychainStore implements SecureStore {
  KeychainStore()
    : _storage = const FlutterSecureStorage(
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
        mOptions: MacOsOptions(usesDataProtectionKeychain: false),
      );

  /// The database key's (#263): the same unlock level, this device only, so it leaves no backup and no other device
  /// can open a restored database. On macOS the login keychain ignores the attribute: [KeychainStore.dataProtection] (#270).
  KeychainStore.deviceOnly()
    : _storage = const FlutterSecureStorage(
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
        mOptions: MacOsOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
          usesDataProtectionKeychain: false,
        ),
      );

  /// The database key's on macOS (#270): the Data Protection keychain applies "this device only", so the key stays
  /// out of Time Machine and of Migration Assistant. It needs the app's keychain access group, which only a build
  /// signed with a provisioning profile has. Its own service: in an app with that group, a query without the Data
  /// Protection flag (the legacy store's) targets both keychains, so with the same names a delete from the legacy one
  /// would delete the moved key too.
  KeychainStore.dataProtection()
    : _storage = const FlutterSecureStorage(
        mOptions: MacOsOptions(
          accountName: dataProtectionService,
          accessibility: KeychainAccessibility.first_unlock_this_device,
          // The plugin's default, spelled out: the whole point.
          // ignore: avoid_redundant_argument_values
          usesDataProtectionKeychain: true,
        ),
      );

  /// The `kSecAttrService` of [KeychainStore.dataProtection], never the legacy store's.
  static const dataProtectionService = 'postino_data_protection';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

@Singleton(as: Clock, env: [Environment.prod])
class SystemClock() implements Clock {
  @override
  DateTime now() => DateTime.now();

  @override
  Stream<void> every(Duration period) => Stream<void>.periodic(period);

  @override
  Duration Function() stopwatch() {
    final s = Stopwatch()..start();
    return () => s.elapsed;
  }
}

/// Network state from the OS (connectivity_plus).
// ponytail: "has a network interface", not "reaches the Provider"; a captive portal reads as online, and the sync's OfflineFailure covers it.
@Singleton(as: Connectivity, env: [Environment.prod])
class SystemConnectivity() implements Connectivity {
  this {
    unawaited(_plus.checkConnectivity().then(_update, onError: (_) {}));
  }

  final _plus = plus.Connectivity();
  bool _online = true;

  bool _update(List<plus.ConnectivityResult> r) => _online = r.any((c) => c != plus.ConnectivityResult.none);

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get onChanged => _plus.onConnectivityChanged.map(_update).distinct();

  // ponytail: Wi-Fi as connectivity_plus sees it, so a phone's hotspot counts as Wi-Fi; Android's
  // isActiveNetworkMetered if a metered Wi-Fi ever surprises a user.
  @override
  Future<bool> isOnWifi() async {
    try {
      return (await _plus.checkConnectivity()).contains(plus.ConnectivityResult.wifi);
    } on Exception {
      return false;
    }
  }
}

@Singleton(as: LinkOpener, env: [Environment.prod])
class SystemLinkOpener implements LinkOpener {
  SystemLinkOpener() : _launch = _launchExternal, _openFile = _openFilex, _platform = null;

  /// `platform` stands for [defaultTargetPlatform]; `openFile` for open_filex.
  @visibleForTesting
  SystemLinkOpener.test({required this._launch, required this._openFile, required TargetPlatform this._platform});

  /// Android's runner answers `open(path)` here (FileOpener.kt).
  static const fileChannel = MethodChannel('it.postino/file_opener');

  final Future<void> Function(Uri url) _launch;
  final Future<void> Function(String path) _openFile;
  final TargetPlatform? _platform;

  /// A local file (an attachment) opens in the system's app: url_launcher does it on desktop, iOS needs
  /// open_filex (Quick Look and "Open in"), Android the runner's [fileChannel] through a FileProvider.
  /// Not open_filex on Android: its plugin drops its channel when an Activity goes and never takes it back, so
  /// on the engine the Notifiche immediate keep running (#214) a reopened Postino opened no attachment.
  @override
  Future<void> open(Uri url) async {
    // Defence in depth (#75): the Conversazione never asks, but an executable is never launched from here.
    if (url.isScheme('file') && url.pathSegments.isNotEmpty && isExecutableName(url.pathSegments.last)) {
      return;
    }
    final file = url.isScheme('file') && !kIsWeb;
    // ponytail: a link or file nothing can open does nothing; a Snackbar if users ever ask why.
    try {
      await switch (_platform ?? defaultTargetPlatform) {
        TargetPlatform.android when file => fileChannel.invokeMethod<void>('open', url.toFilePath()),
        TargetPlatform.iOS when file => _openFile(url.toFilePath()),
        _ => _launch(url),
      };
    } on Object catch (_) {}
  }

  static Future<void> _launchExternal(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

  static Future<void> _openFilex(String path) => OpenFilex.open(path);
}

/// The system Save As dialog (file_selector), on desktop only.
@Singleton(as: FileSaver, env: [Environment.prod])
class SystemFileSaver() implements FileSaver {
  @override
  bool get available =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
        _ => false,
      };

  @override
  Future<void> save(String path, String name) async {
    final to = await getSaveLocation(suggestedName: name);
    if (to != null) await const LocalFileSystem().file(path).copy(to.path);
  }

  @override
  Future<bool> saveText(String text, String name) async {
    final to = await getSaveLocation(suggestedName: name);
    if (to == null) return false;
    await const LocalFileSystem().file(to.path).writeAsString(text, flush: true);
    return true;
  }
}

/// The system file picker (file_selector, #416): on Android the Storage Access Framework, so no permission is asked.
@Singleton(as: FilePicker, env: [Environment.prod])
class SystemFilePicker() implements FilePicker {
  @override
  Future<List<PickedFile>> pick() async => [for (final f in await openFiles()) await pickedFileOf(f)];

  @override
  Future<PickedFile?> pickOne() async => switch (await openFile()) {
    final f? => await pickedFileOf(f),
    null => null,
  };
}

/// [f] as picked. One whose size cannot be read stays in the list and fails at its read, so the others are kept and
/// the banner names it.
@visibleForTesting
Future<PickedFile> pickedFileOf(XFile f) async {
  try {
    return (name: f.name, size: await f.length(), read: f.readAsBytes);
  } on Object catch (e) {
    return (name: f.name, size: 0, read: () => Future<Uint8List>.error(e));
  }
}

@module
abstract class AttachmentModule() {
  /// The cache and the files added to the Bozze (#416) in the app's support folder (out of the OS's cache purges, so
  /// offline holds), the copies in its temporary one. After the [db]: the files its Bozze name are kept.
  @preResolve
  @Singleton(env: [Environment.prod])
  Future<AttachmentStorage> attachmentStorage(PostinoDatabase db) async {
    const fs = LocalFileSystem();
    final support = (await getApplicationSupportDirectory()).path;
    return AttachmentStorage.open(
      fs.directory('$support/attachments'),
      fs.directory('${(await getTemporaryDirectory()).path}/postino-attachments'),
      fs.directory('$support/draft-attachments'),
      keep: await db.draftsDao.deviceAttachmentIds(),
    );
  }
}

/// The database key's keychain (#263). A macOS release, signed with a provisioning profile, keeps it in the Data
/// Protection keychain, moving it from the legacy one older versions saved it in (#270). Debug and Profile builds cannot
/// have the profile and stay on the legacy one; the other platforms' keychains apply the attribute already.
@visibleForTesting
SecureStore deviceOnlyKeychainFor(TargetPlatform platform, {required bool release}) =>
    release && !kIsWeb && platform == TargetPlatform.macOS
    ? MovingKeychain(KeychainStore.dataProtection(), KeychainStore.deviceOnly())
    : KeychainStore.deviceOnly();

@module
abstract class DatabaseModule() {
  @Named(deviceOnlyKeychainName)
  @Singleton(env: [Environment.prod])
  SecureStore deviceOnlyKeychain() => deviceOnlyKeychainFor(defaultTargetPlatform, release: kReleaseMode);

  @preResolve
  @Singleton(env: [Environment.prod])
  /// After the [log]: a database that does not open is recorded (#116).
  Future<PostinoDatabase> database(@Named(deviceOnlyKeychainName) SecureStore keychain, ErrorLog log) async {
    final dir = await getApplicationSupportDirectory();
    return PostinoDatabase.open(PostinoDatabase.fileIn(dir.path), keychain, log: log);
  }
}

@module
abstract class HttpModule() {
  @Singleton(env: [Environment.prod])
  http.Client client() => http.Client();
}

/// iOS: a `beginBackgroundTask` per Account, begun at Invia while still in foreground (it only matters once
/// backgrounded) and ended when the outbox empties or at expiration. Android: a WorkManager one-shot after
/// [sendWindow] whose isolate flushes the outbox (see background_send.dart). Desktop: the process lives.
@LazySingleton(as: BackgroundSender, env: [Environment.prod])
class SystemBackgroundSender() implements BackgroundSender {
  static const channel = MethodChannel('it.postino/background');

  /// Name of the WorkManager task; [workName] is unique per Account.
  static const task = 'postino.send';
  static String workName(String accountId) => '$task.$accountId';

  /// iOS task identifiers, one per Account; a second hold replaces the open one, which may have expired.
  final _tasks = <String, int>{};

  /// The iOS task held for the Account, if any.
  @visibleForTesting
  int? taskId(String accountId) => _tasks[accountId];

  static TargetPlatform? get _mobile => kIsWeb
      ? null
      : switch (defaultTargetPlatform) {
          TargetPlatform.iOS || TargetPlatform.android => defaultTargetPlatform,
          _ => null,
        };

  @override
  Future<void> hold(String accountId) async {
    switch (_mobile) {
      case TargetPlatform.iOS:
        // iOS may have expired the open task already (its 30 s are gone): ended (harmless if so) and begun anew.
        if (_tasks.remove(accountId) case final old?) {
          try {
            await channel.invokeMethod<void>('endBackgroundTask', old);
          } on PlatformException catch (e) {
            debugPrint('[background] end of task $old failed, $e');
          }
        }
        final id = await channel.invokeMethod<int>('beginBackgroundTask');
        if (id != null && id != 0) _tasks[accountId] = id;
      case TargetPlatform.android:
        await Workmanager().registerOneOffTask(
          workName(accountId),
          task,
          inputData: {'accountId': accountId},
          initialDelay: sendWindow,
          constraints: Constraints(networkType: NetworkType.connected),
          // Maps to APPEND_OR_REPLACE: keeps a worker that is sending right now (replace would cancel it, its row
          // staying claimed with no retry) and starts a fresh chain after a cancelled or failed one (plain APPEND
          // would cancel the new work too).
          existingWorkPolicy: ExistingWorkPolicy.update,
        );
      default:
    }
  }

  @override
  Future<void> release(String accountId) async {
    switch (_mobile) {
      case TargetPlatform.iOS:
        if (_tasks.remove(accountId) case final id?) {
          await channel.invokeMethod<void>('endBackgroundTask', id);
        }
      case TargetPlatform.android:
        await Workmanager().cancelByUniqueName(workName(accountId));
      default:
    }
  }
}

/// Android: a WorkManager periodic task every [every] (its minimum; the OS shifts it as it likes), only with a network,
/// whose isolate runs the background sync (see background_sync.dart). Elsewhere nothing (iOS: #213).
@LazySingleton(as: PeriodicSync, env: [Environment.prod])
class SystemPeriodicSync() implements PeriodicSync {
  /// Name of the WorkManager task, unique too.
  static const task = 'postino.sync';
  static const every = Duration(minutes: 15);

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// iOS (#213): a BGAppRefreshTask, best effort: the system decides when, usually later than [every], never after a
  /// force-quit. Its identifier is [task]; AppDelegate registers it.
  static bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<void> schedule() async {
    if (!_android && !_ios) return;
    await Workmanager().registerPeriodicTask(
      task,
      task,
      frequency: every,
      // iOS has no period: the earliest start of the next request, which the plugin renews after each run.
      initialDelay: _ios ? every : null,
      constraints: Constraints(networkType: NetworkType.connected),
      // One task whatever the app starts: the one scheduled keeps its timing.
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  @override
  Future<void> cancel() async {
    if (_android || _ios) await Workmanager().cancelByUniqueName(task);
  }
}
