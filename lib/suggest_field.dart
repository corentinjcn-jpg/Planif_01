import 'dart:async';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'theme/app_theme.dart';

class Suggestion {
  const Suggestion(this.label, {this.leading, this.icon, this.subtitle, this.data});
  final String label;
  final String? leading; // emoji
  final IconData? icon;
  final String? subtitle;
  final Object? data;
}

/// Champ texte avec propositions qui s'affichent juste dessous pendant la frappe.
class SuggestField extends StatefulWidget {
  const SuggestField({
    super.key,
    required this.controller,
    required this.suggest,
    required this.onPicked,
    this.focusNode,
    this.label,
    this.hint,
    this.icon,
    this.errorText,
    this.onSubmitted,
    this.clearOnPick = false,
    this.unfocusOnPick = true,
    this.pickSuffix = '',
    this.autofocus = false,
    this.debounce = Duration.zero,
    this.capitalization = TextCapitalization.sentences,
    this.maxSuggestions = 5,
  });

  final TextEditingController controller;
  final FutureOr<List<Suggestion>> Function(String query) suggest;
  final void Function(Suggestion s) onPicked;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final IconData? icon;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  /// Vide le champ après le choix (pour ajouter plusieurs éléments à la suite).
  final bool clearOnPick;
  final bool unfocusOnPick;

  /// Texte ajouté après le choix (ex. une espace pour continuer à écrire).
  final String pickSuffix;
  final bool autofocus;
  final Duration debounce;
  final TextCapitalization capitalization;
  final int maxSuggestions;

  @override
  State<SuggestField> createState() => _SuggestFieldState();
}

class _SuggestFieldState extends State<SuggestField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  List<Suggestion> _items = const [];
  Timer? _timer;
  int _token = 0;
  String _last = '';
  bool _silent = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onText);
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      _timer?.cancel();
      _last = widget.controller.text;
      _run(_last);
    }
    if (mounted) setState(() {});
  }

  void _onText() {
    if (_silent) return;
    if (mounted) setState(() {});
    if (!_focus.hasFocus) return;
    final q = widget.controller.text;
    if (q == _last) return;
    _last = q;
    _timer?.cancel();
    if (q.trim().isEmpty || widget.debounce == Duration.zero) {
      _run(q);
    } else {
      _timer = Timer(widget.debounce, () => _run(q));
    }
  }

  Future<void> _run(String q) async {
    final t = ++_token;
    List<Suggestion> r;
    try {
      r = await Future.sync(() => widget.suggest(q));
    } catch (_) {
      r = const [];
    }
    if (!mounted || t != _token) return;
    setState(() => _items = r.take(widget.maxSuggestions).toList());
    if (r.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted || !_focus.hasFocus) return;
        Scrollable.ensureVisible(context,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      });
    }
  }

  void _pick(Suggestion s) {
    _timer?.cancel();
    _token++;
    final text = widget.clearOnPick ? '' : '${s.label}${widget.pickSuffix}';
    _silent = true;
    widget.controller.value =
        TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    _silent = false;
    _last = text;
    setState(() => _items = const []);
    widget.onPicked(s);
    if (widget.unfocusOnPick && !widget.clearOnPick) {
      _focus.unfocus();
    } else {
      _run(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final show = _focus.hasFocus && _items.isNotEmpty;
    final showClear = _focus.hasFocus && widget.controller.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          autofocus: widget.autofocus,
          textCapitalization: widget.capitalization,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            errorText: widget.errorText,
            prefixIcon: widget.icon == null ? null : Icon(widget.icon),
            suffixIcon: showClear
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: widget.controller.clear,
                  )
                : null,
          ),
          onSubmitted: widget.onSubmitted,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: show
              ? TextFieldTapRegion(child: _list())
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _list() {
    final q = widget.controller.text;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141012),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              for (var i = 0; i < _items.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                InkWell(
                  onTap: () => _pick(_items[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        if (_items[i].leading != null)
                          SizedBox(
                              width: 32,
                              child: Text(_items[i].leading!, style: const TextStyle(fontSize: 20)))
                        else if (_items[i].icon != null)
                          SizedBox(
                              width: 32,
                              child: Icon(_items[i].icon, size: 20, color: AppColors.muted)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(_highlight(_items[i].label, q)),
                              if (_items[i].subtitle != null)
                                Text(_items[i].subtitle!,
                                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  InlineSpan _highlight(String label, String q) {
    final base = TextStyle(color: AppColors.text.withValues(alpha: 0.72), fontSize: 15);
    const strong =
        TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15);
    final fq = fold(q.trim());
    final fl = fold(label);
    final i = (fq.isEmpty || fl.length != label.length) ? -1 : fl.indexOf(fq);
    if (i < 0) return TextSpan(text: label, style: base);
    return TextSpan(children: [
      TextSpan(text: label.substring(0, i), style: base),
      TextSpan(text: label.substring(i, i + fq.length), style: strong),
      TextSpan(text: label.substring(i + fq.length), style: base),
    ]);
  }
}
