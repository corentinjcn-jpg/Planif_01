import 'package:flutter/material.dart';
import 'time_wheel_picker.dart';

/// Pop-up « Masquer l'adresse ». Retourne null si on ferme sans choisir,
/// sinon la date de fin (`until: null` = jusqu'à ce que je l'enlève).
Future<({DateTime? until})?> askHideAddress(BuildContext context) async {
  final pickDate = await showDialog<bool>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Masquer l\'adresse'),
      children: [
        ListTile(
          leading: const Icon(Icons.event_outlined),
          title: const Text('Jusqu\'au…'),
          subtitle: const Text('Choisir une date et une heure'),
          onTap: () => Navigator.pop(ctx, true),
        ),
        ListTile(
          leading: const Icon(Icons.lock_outline),
          title: const Text('Jusqu\'à ce que je l\'enlève'),
          onTap: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  if (pickDate == null || !context.mounted) return null;
  if (!pickDate) return (until: null);
  final now = DateTime.now();
  final d = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: now,
    lastDate: now.add(const Duration(days: 730)),
  );
  if (d == null || !context.mounted) return null;
  final t = await showTimeWheelPicker(context, initialTime: const TimeOfDay(hour: 18, minute: 0));
  if (t == null || !context.mounted) return null;
  final until = DateTime(d.year, d.month, d.day, t.hour, t.minute);
  if (!until.isAfter(DateTime.now())) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Cette date est déjà passée.')));
    return null;
  }
  return (until: until);
}
