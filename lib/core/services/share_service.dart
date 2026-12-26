import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/helpers.dart';

class ShareService {
  static Future<void> shareText(String text, {String? subject}) async {
    await Share.share(text, subject: subject);
  }

  static Future<bool> openUrl(String rawUrl) async {
    final normalized = UrlUtils.normalizeUrl(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
