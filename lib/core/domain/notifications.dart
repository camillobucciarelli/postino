import 'mail_notification.dart';
import 'notification_action.dart';
import 'notification_target.dart';
import 'send_failures.dart';

/// The OS's notifications (#39): flutter_local_notifications in core/data, a fake in tests. One per message (#238),
/// grouped per Account where the OS groups them.
abstract interface class Notifications() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Prepares the notifications, in `main()` before `runApp`: [channelName] names them in the system settings
  /// (Android), [openLabel] is their default action (Linux), [newMessages] the title of an Account's group summary of
  /// that many messages (Android), [actionLabel] the title of a button (#211), [copyCodeLabel] the one of «Copia» with
  /// its Codice di accesso where the OS allows (#466), [sendFailedTitle] the title of a failed
  /// send's notification (#422). [onAction] runs a button tapped in this isolate: while the app
  /// runs, on every platform; the one that launched the app too. Null where this isolate is not the app's (a
  /// background task, #212): the buttons are not taken here. Returns what the notification that launched the app
  /// opens (cold start), null otherwise.
  Future<NotificationTarget?> start({
    required String channelName,
    required String openLabel,
    required String sendFailedTitle,
    required String Function(int count) newMessages,
    required String Function(NotificationAction action) actionLabel,
    required String Function(String code) copyCodeLabel,
    required void Function(NotificationActionTap tap)? onAction,
  });

  /// Shows [notification], in its Account's group; a tap on it comes back through [taps], or through [start] when it
  /// launches the app.
  Future<void> show(MailNotification notification);

  /// Shows that the send of [failure] failed for good (#422), with its [subject]: the app is not in front to say it.
  /// A tap on it reopens the message as a Bozza ([SentTarget]).
  Future<void> sendFailed(SendFailure failure, {required String subject});

  /// Before [show]ing the notifications of [messageIds], new messages of [accountId] at [accountAddress]: the summary
  /// «N nuovi messaggi» of the Account's group, counting them too (Android, from two on); nothing elsewhere.
  Future<void> summarize(String accountId, String accountAddress, List<String> messageIds);

  /// Removes the notifications of the messages [messageIds] of [accountId] that are shown; the group's summary
  /// follows (Android).
  Future<void> cancel(String accountId, Iterable<String> messageIds);

  /// The taps on a notification while the app runs.
  Stream<NotificationTarget> get taps;

  /// True when the OS should still be asked to allow notifications (iOS, macOS, Android 13+).
  Future<bool> permissionNeeded();

  /// Asks the OS to allow notifications; true when allowed.
  Future<bool> requestPermission();

  /// Opens Postino's notifications in the system settings (iOS, macOS, Android): where a refused permission is
  /// given back, since the OS asks only once.
  Future<void> openSystemSettings();
}
