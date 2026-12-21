import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';

/// Vrai si on peut afficher une page web DANS l'appli (téléphone). Sur Windows / web on
/// ouvre le navigateur de l'ordinateur à la place.
bool get canShowInAppWeb =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Ouvre [link] sur le site web (jamais dans l'appli Deezer / Spotify).
///
/// Téléphone : page web intégrée à l'appli (WebView). Contrairement à un lien ouvert depuis
/// l'extérieur, une WebView n'est jamais captée par l'appli Deezer, donc on reste sur
/// deezer.com en ligne. Ordinateur : navigateur par défaut.
/// Retourne false si rien n'a pu s'ouvrir.
Future<bool> openWebLink(BuildContext context, String link, {String title = 'Export'}) async {
  if (canShowInAppWeb) {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => WebViewScreen(url: link, title: title)));
    return true;
  }
  try {
    return await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key, required this.url, this.title = ''});
  final String url;
  final String title;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _c;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // Deezer / Soundiiz refusent parfois les « WebView » : on se présente comme Chrome mobile.
      ..setUserAgent(
          'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) '
          'Chrome/124.0.0.0 Mobile Safari/537.36')
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        // on bloque les adresses « deezer:// », « intent:// »… qui ouvriraient l'appli
        onNavigationRequest: (r) {
          final s = Uri.tryParse(r.url)?.scheme ?? '';
          return (s == 'http' || s == 'https' || s == 'about')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Copier le lien',
            icon: const Icon(Icons.link_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.url));
              snack(context, 'Lien copié');
            },
          ),
          IconButton(
            tooltip: 'Ouvrir dans le navigateur',
            icon: const Icon(Icons.open_in_browser_rounded),
            onPressed: () =>
                launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication),
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                    value: _progress / 100, color: AppColors.accent, minHeight: 3),
              )
            : null,
      ),
      body: WebViewWidget(controller: _c),
    );
  }
}
