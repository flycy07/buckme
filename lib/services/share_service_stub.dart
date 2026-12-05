/// Off the web there is no system share sheet wired up: the caller falls back
/// to copying the link.
Future<bool> shareLink({required String title, required String text}) async => false;
