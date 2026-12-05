import 'dart:js_interop';

extension type _ShareData._(JSObject _) implements JSObject {
  external factory _ShareData({String title, String text});
}

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> share(_ShareData data);
}

/// Opens the phone's share sheet (WhatsApp, Messaggi, Mail…) with the link.
/// Returns false when the browser has no share sheet or the user cancels.
Future<bool> shareLink({required String title, required String text}) async {
  try {
    await _navigator.share(_ShareData(title: title, text: text)).toDart;
    return true;
  } catch (_) {
    return false;
  }
}
