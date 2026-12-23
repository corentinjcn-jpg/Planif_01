import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cloud/cloud.dart';
import 'announcements.dart';
import 'config.dart';
import 'invite.dart';
import 'package:app_links/app_links.dart';
import 'local_notifications.dart';
import 'notifications.dart';
import 'screens/home_screen.dart';
import 'screens/party_screen.dart';
import 'theme/app_theme.dart';
import 'theme/motion.dart';
import 'widgets.dart';

/// true une fois Firebase démarré.
bool cloudReady = false;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Touche sur la notification d'un message : on ouvre la soirée directement sur le Chat
/// (sans reconstruire l'appli ni la détacher de la soirée en cours).
void _openChatFromNotification(String partyId) {
  final nav = navigatorKey.currentState;
  if (nav == null || appState.openPartyId == partyId) return;
  final matches = appState.parties.where((p) => p.id == partyId);
  if (matches.isEmpty) return;
  nav.push(MaterialPageRoute(
      builder: (_) => PartyScreen(party: matches.first, initialTab: 1)));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appState.loadFriends();
  if (kUseFirebase) {
    try {
      await initFirebase();
      cloudReady = true;
      appState.listenAuth();
    } catch (e) {
      // Pas de réseau / Firebase mal configuré : l'appli démarre quand même en mode local.
      debugPrint('Firebase indisponible : $e');
    }
  }
  // Liens d'invitation : appli ouverte par un lien, ou lien reçu pendant qu'elle tourne.
  try {
    if (kIsWeb) {
      handleInviteUri(Uri.base);
    } else {
      final links = AppLinks();
      final first = await links.getInitialLink();
      if (first != null) handleInviteUri(first);
      links.uriLinkStream.listen(handleInviteUri);
    }
  } catch (e) {
    debugPrint('Liens d\'invitation : $e');
  }
  if (kEnableNotifications) {
    try {
      onChatNotificationTap = _openChatFromNotification;
      notifications = LocalNotificationService();
      await notifications.init();
    } catch (e) {
      debugPrint('Notifications indisponibles : $e');
    }
  }
  runApp(const PlanifApp());
}

class PlanifApp extends StatelessWidget {
  const PlanifApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Planif',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      themeMode: ThemeMode.dark,
      darkTheme: buildAppTheme(),
      builder: (context, child) => AppBackground(child: child ?? const SizedBox()),
      home: const _Gate(),
    );
  }
}

/// Petit écran d'ouverture (logo + nom) puis fondu vers l'accueil.
class _Gate extends StatefulWidget {
  const _Gate();
  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  bool _done = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1700), () async {
      if (!mounted) return;
      setState(() => _done = true);
      // Première ouverture en mode Firebase : on demande le prénom (affiché dans le chat).
      if (appState.needsName) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        final n = await promptText(context, 'Comment t\'appelles-tu ?',
            hint: 'Ton prénom, visible par tes amis');
        if (n != null && n.isNotEmpty) appState.setMyName(n);
      }
      // Bulle d'information (mises à jour, changements, infos) : une fois par annonce.
      if (!mounted) return;
      await maybeShowAnnouncement(context);
      if (mounted && kUseFirebase && cloudReady) _announcements = watchAnnouncements(context);
    });
  }

  StreamSubscription<dynamic>? _announcements;

  @override
  void dispose() {
    _announcements?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeThroughSwitcher(
      stateKey: _done,
      duration: const Duration(milliseconds: 700),
      child: _done ? const HomeScreen() : const _Splash(),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Opacity(
            opacity: v,
            child: Transform.scale(
              scale: 0.85 + 0.15 * v,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 132,
                    height: 132,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.4),
                            blurRadius: 40,
                            spreadRadius: 2),
                      ],
                    ),
                    child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 24),
                  Text('Planif',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
