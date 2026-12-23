import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'app_state.dart';
import 'cloud/cloud.dart';
import 'models.dart';

const kVoicePrefix = '🎤 Vocal#';

/// Barre de saisie avec vocaux : 1) le micro démarre, 2) « stop » arrête,
/// 3) « envoyer » envoie (ou la corbeille annule). 60 s au maximum.
class VoiceComposer extends StatefulWidget {
  const VoiceComposer(
      {super.key,
      required this.party,
      required this.thread,
      required this.field,
      required this.sendButton});
  final Party party;
  final ChatThread thread;
  final Widget field;
  final Widget sendButton;
  @override
  State<VoiceComposer> createState() => _VoiceComposerState();
}

enum _Voice { idle, recording, ready }

class _VoiceComposerState extends State<VoiceComposer> with SingleTickerProviderStateMixin {
  final _rec = AudioRecorder();
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  Timer? _tick;
  _Voice _state = _Voice.idle;
  int _seconds = 0;
  String? _path;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } catch (e) {
      debugPrint('vocal : $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Le vocal n\'a pas fonctionné.')));
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _start() => _run(() async {
        if (!await _rec.hasPermission()) return;
        final path = kIsWeb ? '' : '${(await getTemporaryDirectory()).path}/vocal.m4a';
        await _rec.start(
            const RecordConfig(
                encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
                bitRate: 32000,
                numChannels: 1),
            path: path);
        if (!mounted) return;
        setState(() {
          _state = _Voice.recording;
          _seconds = 0;
        });
        _anim.repeat();
        _tick = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          setState(() => _seconds++);
          if (_seconds >= 60) _stop();
        });
      });

  Future<void> _stop() => _run(() async {
        _tick?.cancel();
        _anim.stop();
        _path = await _rec.stop();
        if (mounted) setState(() => _state = _path == null ? _Voice.idle : _Voice.ready);
      });

  Future<void> _send() => _run(() async {
        final path = _path;
        if (path == null) return;
        final party = widget.party, thread = widget.thread;
        final bytes = kIsWeb
            ? (await http.get(Uri.parse(path))).bodyBytes
            : await File(path).readAsBytes();
        final id = await cloud!.addVoice(party.id, bytes);
        appState.sendMessage(party, thread, '$kVoicePrefix$id');
        if (mounted) setState(() => _state = _Voice.idle);
      });

  void _discard() => setState(() {
        _path = null;
        _state = _Voice.idle;
      });

  @override
  void dispose() {
    _tick?.cancel();
    _anim.dispose();
    _rec.dispose();
    super.dispose();
  }

  String get _time => '0:${_seconds.toString().padLeft(2, '0')}';

  /// Barres qui bougent pendant l'enregistrement.
  Widget _wave() => AnimatedBuilder(
        animation: _anim,
        builder: (_, _) => Row(children: [
          Opacity(
            opacity: _anim.value < 0.5 ? 1 : 0.3,
            child: const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
          ),
          const SizedBox(width: 8),
          Text(_time),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 28,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (var i = 0; i < 18; i++)
                  Container(
                    width: 3,
                    height: 6 + 20 * (((_anim.value * 2 + i * 0.17) % 1) - 0.5).abs() * 2,
                    decoration: BoxDecoration(
                        color: Colors.white70, borderRadius: BorderRadius.circular(2)),
                  ),
              ]),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (_state == _Voice.idle) {
      return Row(children: [
        Expanded(child: widget.field),
        IconButton(
            tooltip: 'Enregistrer un vocal', onPressed: _start, icon: const Icon(Icons.mic)),
        widget.sendButton,
      ]);
    }
    final recording = _state == _Voice.recording;
    return SizedBox(
      height: 56,
      child: Row(children: [
        if (!recording)
          IconButton(
              tooltip: 'Supprimer le vocal',
              onPressed: _discard,
              icon: const Icon(Icons.delete_outline)),
        Expanded(child: recording ? _wave() : Text('Vocal prêt · $_time')),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: recording ? 'Arrêter' : 'Envoyer le vocal',
          onPressed: recording ? _stop : _send,
          icon: Icon(recording ? Icons.stop_rounded : Icons.send),
        ),
      ]),
    );
  }
}

class VoiceBubble extends StatefulWidget {
  const VoiceBubble({super.key, required this.pid, required this.id});
  final String pid, id;
  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.stop();
      } else {
        final bytes = await cloud!.voice(widget.pid, widget.id);
        if (bytes == null) return;
        if (kIsWeb) {
          await _player.play(UrlSource(Uri.dataFromBytes(bytes, mimeType: 'audio/webm').toString()));
        } else {
          final f = File('${(await getTemporaryDirectory()).path}/${widget.id}.m4a');
          await f.writeAsBytes(bytes);
          await _player.play(DeviceFileSource(f.path));
        }
      }
      if (mounted) setState(() => _playing = !_playing);
    } catch (e) {
      debugPrint('vocal : $e');
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: _toggle,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_playing ? Icons.stop_circle : Icons.play_circle_fill, color: Colors.white, size: 34.5),
          const SizedBox(width: 8),
          const Text('Message vocal', style: TextStyle(color: Colors.white, fontSize: 16.5)),
        ]),
      );
}

/// Trois points qui montent et descendent quand quelqu'un d'autre écrit.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key, required this.pid, required this.tid});
  final String pid, tid;
  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  StreamSubscription<List<String>>? _sub;
  Timer? _hide;
  List<String> _who = const [];

  @override
  void initState() {
    super.initState();
    _sub = cloud!.typing(widget.pid, widget.tid).listen((w) {
      _hide?.cancel();
      _hide = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _who = const []);
      });
      if (mounted) setState(() => _who = w);
    }, onError: (Object e) => debugPrint('saisie : $e'));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _hide?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_who.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: AnimatedBuilder(
          animation: _anim,
          builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 3; i++)
              Transform.translate(
                offset: Offset(0, ((_anim.value * 3 - i).abs() < 0.5) ? -5 : 0),
                child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: CircleAvatar(radius: 4, backgroundColor: Colors.white70)),
              ),
          ]),
        ),
      ),
    );
  }
}
