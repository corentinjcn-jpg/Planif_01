import 'package:flutter/material.dart';
import '../announcements.dart';
import '../widgets.dart';
import '../theme/app_theme.dart';

/// Profil › Admin : envoyer un pop-up à tous les utilisateurs.
class AdminCard extends StatefulWidget {
  const AdminCard({super.key});
  @override
  State<AdminCard> createState() => _AdminCardState();
}

class _AdminCardState extends State<AdminCard> {
  final _title = TextEditingController(text: 'Information');
  final _body = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) snack(context, done);
    } catch (e) {
      debugPrint('admin : $e');
      if (mounted) snack(context, 'Refusé : publie les nouvelles règles Firestore.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _send() async {
    final title = _title.text.trim(), body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) {
      snack(context, 'Écris un titre et un message.');
      return;
    }
    if (!await confirm(context, 'Envoyer ce pop-up à tout le monde ?')) return;
    await _run(() => sendAnnouncement(title, body), 'Pop-up envoyé.');
  }

  @override
  Widget build(BuildContext context) => Glass(
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Admin', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            TextField(
                controller: _title,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Titre')),
            TextField(
                controller: _body,
                maxLength: 500,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Message')),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              FilledButton.icon(
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.campaign_outlined, size: 18),
                label: const Text('Envoyer le pop-up'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _run(removeAnnouncement, 'Pop-up retiré.'),
                child: const Text('Retirer le pop-up'),
              ),
            ]),
          ]),
        ),
      );
}
