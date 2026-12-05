import 'package:url_launcher/url_launcher.dart';

/// Opens external map apps. "Imposta la destinazione" (Trova sportello) shows
/// a place in Google Maps; the specific place is not relevant for the demo.
abstract final class MapsService {
  static final Uri _atmSearch = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': 'sportello bancomat',
  });

  /// Opens Google Maps (app if installed, browser otherwise).
  /// Returns false if nothing could handle the link.
  static Future<bool> openAtmSearch() async {
    try {
      return await launchUrl(_atmSearch, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
