import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Nom d'un fil avec un point rouge s'il contient des messages non lus.
class ThreadLabel extends StatefulWidget {
  const ThreadLabel({super.key, required this.name, required this.seenKey, required this.stream, required this.open, required this.me});
  final String name, seenKey, me;
  final Stream<List<ChatMessage>> Function() stream;
  final bool open;
  @override
  State<ThreadLabel> createState() => _ThreadLabelState();
}

class _ThreadLabelState extends State<ThreadLabel> {
  late final Stream<List<ChatMessage>> _stream = widget.stream();
  SharedPreferences? _sp;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((s) {
      if (mounted) setState(() => _sp = s);
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ChatMessage>>(
        stream: _stream,
        builder: (_, snap) {
          final msgs = snap.data ?? const <ChatMessage>[];
          final last = msgs.isEmpty ? 0 : msgs.first.at.millisecondsSinceEpoch;
          final seen = _sp?.getInt(widget.seenKey) ?? 0;
          if (widget.open && last > seen) _sp?.setInt(widget.seenKey, last);
          final dot = _sp != null && !widget.open && last > seen && msgs.first.authorId != widget.me;
          return Badge(isLabelVisible: dot, smallSize: 8, backgroundColor: Colors.red, child: Text(widget.name));
        },
      );
}
