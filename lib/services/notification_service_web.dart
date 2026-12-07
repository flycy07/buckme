import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// Notifications on iPhone come from a Home Screen web app: Safari has no
// notifications in a normal tab, and iOS shows them once the app has the
// permission. No push server is needed, the app draws them itself through a
// small service worker of its own (/notify/sw.js).

@JS('navigator.serviceWorker')
external JSObject get _serviceWorker;

@JS('Notification.permission')
external JSString get _permission;

@JS('Notification.requestPermission')
external JSPromise<JSString> _requestPermission();

JSObject? _registration;

Future<JSObject?> _ensureWorker() async {
  final cached = _registration;
  if (cached != null) return cached;
  try {
    final promise = _serviceWorker.callMethod<JSPromise<JSObject>>(
      'register'.toJS,
      '/notify/sw.js'.toJS,
      {'scope': '/notify/'}.jsify(),
    );
    final registration = await promise.toDart;
    _registration = registration;
    return registration;
  } catch (_) {
    return null;
  }
}

/// 'granted', 'denied', 'default' or 'unsupported' when the phone cannot show
/// notifications at all (Safari tab, computer without permissions…).
Future<String> notificationPermission() async {
  try {
    return _permission.toDart;
  } catch (_) {
    return 'unsupported';
  }
}

/// Asks the permission; it must be called straight from a tap.
Future<bool> requestNotifications() async {
  try {
    final result = await _requestPermission().toDart;
    if (result.toDart != 'granted') return false;
    await _ensureWorker();
    return true;
  } catch (_) {
    return false;
  }
}

/// iOS refuses to draw from a worker that is not active yet: wait briefly.
Future<JSObject> _activated(JSObject registration) async {
  for (var i = 0; i < 30; i++) {
    if (registration.getProperty<JSAny?>('active'.toJS) != null) break;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return registration;
}

/// Last text drawn: the same balance and the same loans must not buzz the
/// phone again, otherwise every refresh piles up a new notification.
String? _lastShown;

/// Draws (or replaces, same [tag]) the notification with the balance and the
/// money still to give back. Pass [force] to draw it even if it did not change.
Future<void> showBalanceNotification({
  required String title,
  required String body,
  String tag = 'buckme-saldo',
  bool force = false,
}) async {
  final key = '$tag|$title|$body';
  if (!force && key == _lastShown) return;
  final registration = await _ensureWorker();
  if (registration == null) return;
  await _activated(registration);
  final options = {
    'body': body,
    'icon': '/icons/Icon-192.png',
    'badge': '/icons/Icon-192.png',
    'image': '/assets/assets/images/logo_full.png',
    'tag': tag,
    'data': {'url': '/'},
    'timestamp': DateTime.now().millisecondsSinceEpoch,
  }.jsify();
  try {
    await registration
        .callMethod<JSPromise<JSAny?>>('showNotification'.toJS, title.toJS, options)
        .toDart;
    _lastShown = key;
  } catch (_) {
    // Without permission the phone refuses: the app keeps working.
  }
}
