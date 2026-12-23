import 'package:flutter/material.dart';
import '../address_api.dart';
import '../app_state.dart';
import '../catalog.dart';
import '../hide_address.dart';
import '../item_editor.dart';
import '../models.dart';
import '../suggest_field.dart';
import '../theme/app_theme.dart';
import '../theme/party_themes.dart';
import '../theme/theme_art.dart';
import '../time_wheel_picker.dart';
import '../utils.dart';
import '../widgets.dart';
import 'party_screen.dart';

/// Création d'une soirée sur une seule page, guidée :
/// quoi → quand → où → combien → qui ramène quoi → options.
/// Tout est pré-rempli et proposé (autocomplétion, raccourcis), seul le nom est obligatoire.
class CreatePartyScreen extends StatefulWidget {
  const CreatePartyScreen({super.key});
  @override
  State<CreatePartyScreen> createState() => _CreatePartyScreenState();
}

class _CreatePartyScreenState extends State<CreatePartyScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  // Garde la page (et son défilement) quand on ajoute ou retire l'habillage d'un thème.
  final _pageKey = GlobalKey();
  late DateTime _date = _atHour(_nextSaturday(), 21);

  PartyVisibility _visibility = PartyVisibility.private;
  bool _surprise = false;
  int _theme = kNoTheme; // thème facultatif : par défaut, le style de base de l'appli
  bool _unlimited = true;
  int _max = 20;
  bool _hideAddress = false;
  DateTime? _hiddenUntil; // null = jusqu'à ce que je l'enlève
  PlaylistMode _mode = PlaylistMode.organizer;
  int _threshold = 5;
  bool _playlistVisible = true;
  bool _showOptions = false;
  final List<ItemDraft> _items = [];

  // ---------- dates ----------

  static DateTime _atHour(DateTime d, int h, [int m = 0]) =>
      DateTime(d.year, d.month, d.day, h, m);

  static DateTime _day(int plus) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + plus);
  }

  static DateTime _nextSaturday() {
    final n = DateTime.now();
    var add = (6 - n.weekday) % 7;
    if (add == 0) add = 7;
    return DateTime(n.year, n.month, n.day + add);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<(String, DateTime)> _dayPresets() {
    final out = <(String, DateTime)>[];
    void add(String l, DateTime d) {
      if (out.every((e) => !_sameDay(e.$2, d))) out.add((l, d));
    }

    add('Ce soir', _day(0));
    add('Demain', _day(1));
    add(DateTime.now().weekday == 6 ? 'Samedi prochain' : 'Samedi', _nextSaturday());
    add('Dans 1 semaine', _day(7));
    return out;
  }

  bool get _isPast => _date.isBefore(DateTime.now());

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(DateTime.now()) ? DateTime.now() : _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _date = _atHour(d, _date.hour, _date.minute));
  }

  Future<void> _pickTime() async {
    final t = await showTimeWheelPicker(context,
        initialTime: TimeOfDay(hour: _date.hour, minute: _date.minute));
    if (t != null) setState(() => _date = _atHour(_date, t.hour, t.minute));
  }

  // ---------- cycle de vie ----------

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(_refresh);
    _address.addListener(_refresh);
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _itemCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _setText(TextEditingController c, String t) => c.value =
      TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));

  // ---------- nom ----------

  List<Party> _recentParties() {
    final seen = <String>{};
    return appState.myParties.reversed.where((p) => seen.add(fold(p.name))).take(3).toList();
  }

  List<Suggestion> _suggestNames(String q) {
    final fq = fold(q.trim());
    if (fq.isEmpty) return const [];
    final out = <Suggestion>[
      for (final t in suggestTemplates(q))
        Suggestion(t.name,
            leading: t.emoji, subtitle: t.surprise ? 'Groupe surprise' : null, data: t),
    ];
    var past = 0;
    for (final p in _recentParties()) {
      if (past < 2 && fold(p.name).contains(fq)) {
        out.add(Suggestion(p.name,
            icon: Icons.history, subtitle: 'Refaire comme cette soirée', data: p));
        past++;
      }
    }
    return out;
  }

  void _pickName(Suggestion s) {
    final d = s.data;
    if (d is PartyTemplate) {
      if (d.surprise) setState(() => _surprise = true);
    } else if (d is Party) {
      _applyPast(d);
    }
  }

  void _applyTemplate(PartyTemplate t) {
    if (t.surprise) _surprise = true;
    _setText(_name, '${t.name} ');
    _nameFocus.requestFocus();
  }

  void _applyPast(Party p) {
    _setText(_name, p.name);
    _setText(_address, p.address);
    setState(() {
      _hideAddress = p.locationHidden;
      _hiddenUntil = null;
      _surprise = p.surprise;
      _theme = p.themeId;
      _visibility = p.visibility;
      _unlimited = p.maxPeople == null;
      if (p.maxPeople != null) _max = p.maxPeople!;
      _mode = p.playlistMode;
      _threshold = p.thresholdVotes;
      _playlistVisible = p.playlistVisible;
      _items
        ..clear()
        ..addAll(p.items.map((i) => (name: i.name, emoji: i.emoji, limit: i.limit)));
    });
    snack(context, 'Repris de « ${p.name} » — change ce que tu veux.');
  }

  // ---------- lieu ----------

  List<String> _pastAddresses() {
    final seen = <String>{};
    return [
      for (final p in appState.myParties.reversed)
        if (p.address.trim().isNotEmpty && seen.add(fold(p.address))) p.address.trim(),
    ];
  }

  Future<List<Suggestion>> _suggestPlaces(String q) async {
    final fq = fold(q.trim());
    final out = <Suggestion>[
      for (final a in _pastAddresses())
        if (fq.isEmpty || fold(a).contains(fq))
          Suggestion(a, icon: Icons.history, subtitle: 'Déjà utilisé'),
    ];
    if (fq.length >= 3) {
      for (final a in await fetchAddresses(q)) {
        if (out.every((s) => fold(s.label) != fold(a))) {
          out.add(Suggestion(a, icon: Icons.place_outlined));
        }
      }
    }
    return out;
  }

  // ---------- articles ----------

  void _addItem(String name, String emoji, int? limit) {
    if (_items.any((e) => fold(e.name) == fold(name))) {
      snack(context, '« $name » est déjà dans la liste.');
      return;
    }
    setState(() => _items.add((name: name, emoji: emoji, limit: limit)));
  }

  void _addCatalog(Suggestion s) {
    final c = s.data;
    if (c is CatalogItem) _addItem(c.name, c.emoji, c.limit ?? 5);
  }

  void _addFree(String v) {
    final n = v.trim();
    if (n.isEmpty) return;
    final c = findItem(n);
    _addItem(c?.name ?? n, c?.emoji ?? '🛒', c?.limit ?? 5);
    _itemCtrl.clear();
  }

  Future<void> _editItem(int i) async {
    final cur = _items[i];
    final d = await showItemEditor(
      context,
      title: 'Modifier l\'article',
      confirmLabel: 'Enregistrer',
      name: cur.name,
      emoji: cur.emoji,
      limit: cur.limit,
      taken: [
        for (var j = 0; j < _items.length; j++)
          if (j != i) _items[j].name,
      ],
    );
    if (d != null && mounted) setState(() => _items[i] = d);
  }

  // ---------- création ----------

  void _create() {
    final name = _name.text.trim();
    if (name.isEmpty || _isPast) return;
    final addr = _address.text.trim();
    final p = appState.createParty(
      name: name,
      date: _date,
      address: addr,
      visibility: _visibility,
      surprise: _surprise,
      themeId: _theme,
      maxPeople: _unlimited ? null : _max,
      locationHidden: _hideAddress,
      hiddenUntil: _hideAddress ? _hiddenUntil : null,
      playlistMode: _mode,
      thresholdVotes: _threshold,
      playlistVisible: _playlistVisible,
    );
    for (final it in _items) {
      appState.addItem(p, it.name, it.emoji, it.limit);
    }
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => PartyScreen(party: p)));
  }

  // ---------- interface ----------

  Widget _chip(String label, bool selected, VoidCallback onTap) =>
      ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap());

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Le thème choisi s'applique tout de suite à cet écran (aperçu en direct).
    final pal = paletteOf(_theme);
    final page = KeyedSubtree(key: _pageKey, child: _scaffold(keyboard));
    return pal == null ? page : PartyThemed(palette: pal, child: page);
  }

  Widget _scaffold(bool keyboard) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle soirée')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 140),
          children: [
            _preview(),
            _nameSection(),
            _themeSection(),
            _dateSection(),
            _placeSection(),
            _peopleSection(),
            _shopSection(),
            _optionsSection(),
          ],
        ),
      ),
      bottomNavigationBar: keyboard ? null : _bottomBar(),
    );
  }

  Widget _bottomBar() {
    final nameOk = _name.text.trim().isNotEmpty;
    final ok = nameOk && !_isPast;
    final label = !nameOk
        ? 'Donne un nom à ta soirée'
        : _isPast
            ? 'Choisis une heure à venir'
            : 'Créer la soirée 🎉';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        border: const Border(top: BorderSide(color: AppColors.glassBorder)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: ok ? _create : null, child: Text(label)),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    final tt = Theme.of(context).textTheme;
    final name = _name.text.trim();
    final addr = _address.text.trim();
    final emoji = _surprise ? '🎁' : (templateFor(name)?.emoji ?? '🎉');
    final people = _unlimited ? '1 · illimité' : '1/$_max';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Glass(
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: (paletteOf(_theme)?.accent ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.30)),
              child: Text(emoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name.isEmpty ? 'Nom de ta soirée' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium?.copyWith(
                          fontSize: 18, color: name.isEmpty ? AppColors.muted : null)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 14, runSpacing: 4, children: [
                    _mini(Icons.calendar_today_outlined, fmtDateTime(_date)),
                    _mini(Icons.group_outlined, people),
                    _mini(_hideAddress ? Icons.lock_outline : Icons.place_outlined,
                        addr.isEmpty ? 'Lieu à définir' : addr),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.muted),
          const SizedBox(width: 5),
          Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.text.withValues(alpha: 0.85)))),
        ],
      );

  Widget _nameSection() {
    final empty = _name.text.trim().isEmpty;
    final recents = _recentParties();
    return _Section(
      icon: Icons.celebration_outlined,
      title: 'C\'est quoi comme soirée ?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SuggestField(
            controller: _name,
            focusNode: _nameFocus,
            label: 'Nom de la soirée',
            hint: 'ex : Anniv de Léa',
            icon: Icons.edit_outlined,
            suggest: _suggestNames,
            onPicked: _pickName,
            unfocusOnPick: false,
            pickSuffix: ' ',
          ),
          if (empty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final t in partyTemplates)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text('${t.emoji} ${t.name}'),
                        onPressed: () => _applyTemplate(t),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (empty && recents.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Refaire comme…', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final p in recents)
                ActionChip(
                  avatar: const Icon(Icons.history, size: 18),
                  label: Text(p.name),
                  onPressed: () => _applyPast(p),
                ),
            ]),
          ],
        ],
      ),
    );
  }

  /// Pastille d'un choix de thème. Le nom n'apparaît que sous la pastille touchée.
  Widget _themeChip({
    required int id,
    required String name,
    required Widget preview,
  }) {
    final tt = Theme.of(context).textTheme;
    final on = _theme == id;
    return Semantics(
      button: true,
      selected: on,
      label: name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _theme = id),
        child: SizedBox(
          width: 72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 54,
                height: 54,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: on ? Colors.white : Colors.white24,
                    width: on ? 2.5 : 1,
                  ),
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      preview,
                      if (on)
                        const Center(
                            child: Icon(Icons.check_rounded, color: Colors.white, size: 24)),
                    ],
                  ),
                ),
              ),
              // hauteur réservée : les pastilles ne bougent pas quand le nom apparaît
              SizedBox(
                height: 20,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: on ? 1 : 0,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: tt.bodySmall?.copyWith(color: AppColors.text, fontSize: 11),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeSection() {
    return _Section(
      icon: Icons.palette_outlined,
      title: 'Thème',
      subtitle: 'Facultatif : sans thème, ta soirée garde le style de l\'appli.',
      child: Wrap(
        spacing: 4,
        runSpacing: 6,
        children: [
          // 1er choix : aucun thème = style de base de l'application
          _themeChip(
            id: kNoTheme,
            name: 'Style de l\'appli',
            preview: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.bgTop, AppColors.bgBottom],
                ),
              ),
              child: Center(child: Icon(Icons.auto_awesome_rounded, size: 20, color: Colors.white70)),
            ),
          ),
          for (final t in kPartyThemes)
            _themeChip(
              id: t.id,
              name: t.name,
              preview: Stack(
                fit: StackFit.expand,
                children: [
                  ThemeArt(t),
                  // pastille de la couleur principale du thème
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: t.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white70, width: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateSection() {
    final presets = _dayPresets();
    final matched = presets.any((e) => _sameDay(e.$2, _date));
    const hours = [18, 19, 20, 21, 22, 23];
    final hourMatched = _date.minute == 0 && hours.contains(_date.hour);
    return _Section(
      icon: Icons.event_outlined,
      title: 'Quand ?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in presets)
              _chip(e.$1, _sameDay(e.$2, _date),
                  () => setState(() => _date = _atHour(e.$2, _date.hour, _date.minute))),
            _chip(matched ? '📅 Autre date' : '📅 ${fmtDate(_date)}', !matched, _pickDate),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final h in hours)
              _chip('${h}h', _date.hour == h && _date.minute == 0,
                  () => setState(() => _date = _atHour(_date, h))),
            _chip(hourMatched ? '🕒 Autre heure' : '🕒 ${fmtTime(_date)}', !hourMatched,
                _pickTime),
          ]),
          if (_isPast)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.accentText),
                const SizedBox(width: 6),
                Text('Cette heure est déjà passée.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.accentText)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _placeSection() {
    return _Section(
      icon: Icons.place_outlined,
      title: 'Où ?',
      subtitle: 'Commence à taper : on te propose des adresses.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SuggestField(
            controller: _address,
            label: 'Lieu',
            hint: 'Adresse, ville ou nom du lieu',
            icon: Icons.place_outlined,
            capitalization: TextCapitalization.words,
            debounce: const Duration(milliseconds: 350),
            suggest: _suggestPlaces,
            onPicked: (_) {},
          ),
          if (_address.text.trim().isEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final e in const [
                ('🏠', 'Chez moi'),
                ('🌳', 'Parc'),
                ('🍻', 'Bar'),
                ('🍽️', 'Restaurant'),
              ])
                ActionChip(
                  label: Text('${e.$1} ${e.$2}'),
                  onPressed: () => _setText(_address, e.$2),
                ),
            ]),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Masquer l\'adresse'),
            subtitle: Text(_hideAddress && _hiddenUntil != null
                ? 'Masquée jusqu\'au ${fmtDateTime(_hiddenUntil!)}'
                : 'Les invités peuvent la demander à l\'organisateur'),
            value: _hideAddress,
            onChanged: (v) async {
              if (!v) {
                setState(() {
                  _hideAddress = false;
                  _hiddenUntil = null;
                });
                return;
              }
              final choice = await askHideAddress(context);
              if (choice == null || !mounted) return;
              setState(() {
                _hideAddress = true;
                _hiddenUntil = choice.until;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _peopleSection() {
    return _Section(
      icon: Icons.group_outlined,
      title: 'Combien de personnes ?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip('∞ Illimité', _unlimited, () => setState(() => _unlimited = true)),
            for (final n in const [8, 15, 30, 50])
              _chip('$n', !_unlimited && _max == n, () => setState(() {
                    _unlimited = false;
                    _max = n;
                  })),
          ]),
          if (!_unlimited)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                QtyStepper(
                    value: _max, min: 2, max: 500, onChanged: (v) => setState(() => _max = v)),
                const SizedBox(width: 12),
                Text('personnes max (toi inclus)', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _shopSection() {
    final tpl = templateFor(_name.text);
    final taken = _items.map((e) => fold(e.name)).toSet();
    final base = tpl == null
        ? popularItems
        : tpl.items.map(findItem).whereType<CatalogItem>().toList();
    final toAdd = base.where((c) => !taken.contains(fold(c.name))).toList();
    return _Section(
      icon: Icons.shopping_basket_outlined,
      title: 'Qui ramène quoi ?',
      subtitle: 'Facultatif — les invités touchent un article pour dire qu\'ils le ramènent.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SuggestField(
            controller: _itemCtrl,
            label: 'Ajouter un article',
            hint: 'ex : Chips, Bières, Gâteau…',
            icon: Icons.add_shopping_cart,
            clearOnPick: true,
            unfocusOnPick: false,
            suggest: (q) => itemSuggestions(q, taken: _items.map((e) => e.name)),
            onPicked: _addCatalog,
            onSubmitted: _addFree,
          ),
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (var i = 0; i < _items.length; i++)
                InputChip(
                  avatar: Text(_items[i].emoji),
                  label: Text(_items[i].limit == null
                      ? _items[i].name
                      : '${_items[i].name} · ${_items[i].limit}'),
                  onPressed: () => _editItem(i),
                  onDeleted: () => setState(() => _items.removeAt(i)),
                ),
            ]),
          ],
          if (toAdd.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(tpl == null ? 'Idées' : 'Idées pour : ${tpl.name}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final c in toAdd)
                ActionChip(
                  label: Text('+ ${c.emoji} ${c.name}'),
                  onPressed: () => _addItem(c.name, c.emoji, c.limit ?? 5),
                ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _optionsSection() {
    return _Section(
      icon: Icons.tune,
      title: 'Options',
      subtitle: 'Tout est modifiable plus tard.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            onTap: () => setState(() => _showOptions = !_showOptions),
            child: Row(children: [
              Expanded(
                  child: Text(_showOptions
                      ? 'Masquer les options'
                      : 'Visibilité, surprise, playlist…')),
              Icon(_showOptions ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_showOptions
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      const Text('Qui peut voir cette soirée ?'),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: _visCard(PartyVisibility.private, Icons.lock_outline, 'Privée',
                              'Sur invitation : code, QR ou lien'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _visCard(PartyVisibility.public, Icons.public, 'Publique',
                              'Visible par tous, sans code'),
                        ),
                      ]),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Groupe surprise 🎁'),
                        subtitle: const Text('Pour un anniversaire ou une surprise'),
                        value: _surprise,
                        onChanged: (v) => setState(() => _surprise = v),
                      ),
                      const Divider(height: 28),
                      PlaylistSettings(
                        mode: _mode,
                        threshold: _threshold,
                        visible: _playlistVisible,
                        onMode: (m) => setState(() => _mode = m),
                        onThreshold: (t) => setState(() => _threshold = t),
                        onVisible: (v) => setState(() => _playlistVisible = v),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _visCard(PartyVisibility v, IconData icon, String title, String sub) => Glass(
        selected: _visibility == v,
        onTap: () => setState(() => _visibility = v),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _visibility == v ? AppColors.accentText : AppColors.muted),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(sub, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.tertiary),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: tt.titleMedium?.copyWith(fontSize: 17))),
          ]),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!, style: tt.bodySmall?.copyWith(color: AppColors.muted)),
            ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
