import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'utils.dart';

/// Ouvre un sélecteur d'heure « minuteur » : deux molettes qu'on fait défiler,
/// une pour les heures (0 → 23) et une pour les minutes (0 → 59).
/// Les molettes tournent en boucle (après 23 on revient à 0, après 59 à 0).
/// Retourne `null` si l'utilisateur annule.
Future<TimeOfDay?> showTimeWheelPicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: AppColors.sheet,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _TimeWheelSheet(initial: initialTime),
  );
}

class _TimeWheelSheet extends StatefulWidget {
  const _TimeWheelSheet({required this.initial});
  final TimeOfDay initial;
  @override
  State<_TimeWheelSheet> createState() => _TimeWheelSheetState();
}

class _TimeWheelSheetState extends State<_TimeWheelSheet> {
  late int _hour = widget.initial.hour;
  late int _minute = widget.initial.minute;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Heure de la soirée',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Bande de sélection au centre
                  IgnorePointer(
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.55)),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _Wheel(
                          count: 24, // 0 → 23
                          initial: _hour,
                          label: 'h',
                          onChanged: (v) => _hour = v,
                        ),
                      ),
                      Expanded(
                        child: _Wheel(
                          count: 60, // 0 → 59
                          initial: _minute,
                          label: 'min',
                          onChanged: (v) => _minute = v,
                        ),
                      ),
                    ],
                  ),
                  // Fondu haut / bas pour l'effet « molette »
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.sheet,
                            AppColors.sheet.withValues(alpha: 0),
                            AppColors.sheet.withValues(alpha: 0),
                            AppColors.sheet,
                          ],
                          stops: const [0, 0.3, 0.7, 1],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                        context, TimeOfDay(hour: _hour, minute: _minute)),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une molette numérique en boucle (0 → count-1).
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.count,
    required this.initial,
    required this.label,
    required this.onChanged,
  });
  final int count;
  final int initial;
  final String label;
  final ValueChanged<int> onChanged;
  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final FixedExtentScrollController _ctrl =
      FixedExtentScrollController(initialItem: widget.initial);
  late int _selected = widget.initial;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 70,
          child: ListWheelScrollView.useDelegate(
            controller: _ctrl,
            itemExtent: 52,
            diameterRatio: 1.6,
            perspective: 0.004,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) {
              final v = i % widget.count;
              HapticFeedback.selectionClick();
              setState(() => _selected = v);
              widget.onChanged(v);
            },
            childDelegate: ListWheelChildLoopingListDelegate(
              children: [
                for (var i = 0; i < widget.count; i++)
                  Center(
                    child: Text(
                      two(i),
                      style: style?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: i == _selected ? Colors.white : AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Text(widget.label,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
