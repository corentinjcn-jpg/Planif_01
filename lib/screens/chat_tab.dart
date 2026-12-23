import '../chat_extras.dart';
import '../thread_dot.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud/cloud.dart';
import '../config.dart';
import '../models.dart';
import '../utils.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';
import 'member_profile.dart';

class ChatTab extends StatefulWidget {
  const ChatTab({super.key, required this.party});
  final Party party;
  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  int _selected = 0;
  final _input = TextEditingController();
  DateTime _typed = DateTime(2000);

  Party get party => widget.party;

  @override
  Widget build(BuildContext context) {
    final threads = party.threads;
    if (_selected >= threads.length) _selected = threads.isEmpty ? 0 : threads.length - 1;
    final thread = threads.isEmpty ? null : threads[_selected];
    final isAdmin = party.isAdmin(appState.me.id);

    return Column(
      children: [
        // --- Fils de discussion ---
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            children: [
              for (var i = 0; i < threads.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: cloud == null
                        ? Text(threads[i].name)
                        : ThreadLabel(
                            key: ValueKey(threads[i].id),
                            name: threads[i].name,
                            seenKey: 'vu_${appState.me.id}_${party.id}_${threads[i].id}',
                            me: appState.me.id,
                            open: i == _selected,
                            stream: () => cloud!.messages(party.id, threads[i].id)),
                    selected: i == _selected,
                    onSelected: (_) => setState(() => _selected = i),
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Nouveau fil'),
                onPressed: () async {
                  final name = await promptText(context, 'Nom du fil', hint: 'ex : Cadeaux');
                  if (name != null && name.isNotEmpty) {
                    final t = appState.addThread(party, name);
                    setState(() => _selected = party.threads.indexOf(t));
                  }
                },
              ),
              if (isAdmin && thread != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Renommer',
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () async {
                    final name = await promptText(context, 'Renommer le fil', initial: thread.name);
                    if (name != null && name.isNotEmpty) appState.renameThread(thread, name);
                  },
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    if (await confirm(context, 'Supprimer le fil « ${thread.name} » ?')) {
                      appState.deleteThread(party, thread);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        // --- Messages ---
        Expanded(
          child: thread == null
              ? const Center(child: Text('Aucun fil. Crée-en un avec « Nouveau fil ».'))
              : _messages(thread),
        ),

        if (thread != null && cloud != null)
          TypingDots(key: ValueKey('t${thread.id}'), pid: party.id, tid: thread.id),

        // --- Saisie ---
        if (thread != null)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
              child: cloud == null
                  ? Row(children: [Expanded(child: _field(thread)), _sendButton(thread)])
                  : VoiceComposer(
                      key: ValueKey('m${thread.id}'),
                      party: party,
                      thread: thread,
                      field: _field(thread),
                      sendButton: _sendButton(thread),
                    ),
            ),
          ),
      ],
    );
  }

  Widget _sendButton(ChatThread thread) =>
      IconButton(onPressed: () => _send(thread), icon: const Icon(Icons.send));

  Widget _field(ChatThread thread) => TextField(
        controller: _input,
        style: const TextStyle(fontSize: 18.4),
        onChanged: (v) {
          final now = DateTime.now();
          if (v.isNotEmpty && now.difference(_typed).inSeconds >= 3) {
            _typed = now;
            cloud?.setTyping(party.id, thread.id, true).catchError((Object e) => debugPrint('$e'));
          }
        },
        maxLength: kMaxMessageChars,
        decoration: InputDecoration(
          counterText: '',
          hintText: 'Message dans « ${thread.name} »',
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onSubmitted: (_) => _send(thread),
      );

  void _send(ChatThread t) {
    appState.sendMessage(party, t, _input.text);
    _typed = DateTime(2000);
    cloud?.setTyping(party.id, t.id, false).catchError((Object e) => debugPrint('$e'));
    _input.clear();
  }

  // Firebase : flux en direct des derniers messages du fil affiché.
  Stream<List<ChatMessage>>? _stream;
  String? _streamKey;

  Stream<List<ChatMessage>> _streamFor(FirebaseCloud c, ChatThread t) {
    final key = '${party.id}/${t.id}';
    if (_streamKey != key) {
      _streamKey = key;
      _stream = c.messages(party.id, t.id);
    }
    return _stream!;
  }

  Widget _messages(ChatThread thread) {
    final c = cloud;
    if (c == null) return _messageList(thread.messages.reversed.toList());
    return StreamBuilder<List<ChatMessage>>(
      stream: _streamFor(c, thread),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Chat indisponible pour le moment.'));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        return _messageList(snap.data!);
      },
    );
  }

  /// [msgs] : du plus récent au plus ancien.
  Widget _messageList(List<ChatMessage> msgs) {
    if (msgs.isEmpty) {
      return const Center(child: Text('Aucun message pour l\'instant. Lance la discussion !'));
    }
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: appState, // surnoms / amis mis à jour en direct
      builder: (context, _) => ListView.builder(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
        itemCount: msgs.length,
        itemBuilder: (_, i) {
          final m = msgs[i];
          final mine = m.authorId == appState.me.id;
          final friend = appState.isFriend(m.authorId);
          final bubbleColor = mine ? Theme.of(context).colorScheme.primary : const Color(0xFF241A27);
          final day = DateUtils.dateOnly(m.at);
          final newDay = i == msgs.length - 1 || DateUtils.dateOnly(msgs[i + 1].at) != day;
          final bubble = Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // photo de profil de l'auteur à côté de sa bulle
                if (!mine) ...[
                  GestureDetector(
                    onTap: () => showMemberProfile(context, party, m.authorId),
                    child: UserAvatar(id: m.authorId, name: party.nameOf(m.authorId), radius: 18.4),
                  ),
                  const SizedBox(width: 9),
                ],
                Flexible(child: Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 7),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
              decoration: BoxDecoration(
                color: bubbleColor,
                border: mine ? null : Border.all(color: AppColors.glassBorder),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(23),
                  topRight: const Radius.circular(23),
                  bottomLeft: Radius.circular(mine ? 23 : 6),
                  bottomRight: Radius.circular(mine ? 6 : 23),
                ),
              ),
              child: IntrinsicWidth(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1) QUI : prénom en couleur, cliquable (+ si pas ami, petite flèche sinon)
                  if (!mine)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showMemberProfile(context, party, m.authorId),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                party.nameOf(m.authorId),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.titleSmall?.copyWith(
                                    fontSize: 17.25,
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(context).colorScheme.tertiary),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              friend ? Icons.chevron_right_rounded : Icons.add_rounded,
                              size: friend ? 17 : 19.5,
                              color: Theme.of(context).colorScheme.tertiary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  // 2) QUOI : le message, gros et bien lisible
                  if (m.text.startsWith(kVoicePrefix))
                    VoiceBubble(key: ValueKey(m.text), pid: party.id, id: m.text.substring(kVoicePrefix.length))
                  else
                    Text(m.text, style: tt.bodyLarge?.copyWith(fontSize: 18.4, height: 1.25, color: Colors.white)),
                  const SizedBox(height: 4),
                  // 3) QUAND : l'heure, petite et discrète, à droite
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(fmtTime(m.at),
                        style: tt.labelSmall?.copyWith(
                            fontSize: 13.2,
                            color: Colors.white.withValues(alpha: mine ? 0.75 : 0.5))),
                  ),
                ],
              )),
            )),
                if (mine) ...[
                  const SizedBox(width: 8),
                  UserAvatar(id: m.authorId, name: appState.me.name, radius: 18.4),
                ],
              ],
            ),
          );
          if (!newDay) return bubble;
          return Column(children: [
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}', style: tt.labelMedium?.copyWith(fontSize: 14))),
            bubble,
          ]);
        },
      ),
    );
  }
}
