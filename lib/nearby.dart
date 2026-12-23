import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'models.dart';

const _steps = [1, 2, 5, 10, 15, 25, 50, 100, 200, 300];
final Map<String, (double, double)?> _coords = {};

Future<(double, double)?> _locate(String address) async {
  if (address.trim().length < 3) return null;
  if (_coords.containsKey(address)) return _coords[address];
  try {
    final res = await http
        .get(Uri.https('api-adresse.data.gouv.fr', '/search/', {'q': address, 'limit': '1'}))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) return null;
    final f = jsonDecode(res.body)['features'] as List;
    final c = f.isEmpty ? null : f.first['geometry']['coordinates'] as List;
    return _coords[address] = c == null ? null : ((c[1] as num).toDouble(), (c[0] as num).toDouble());
  } catch (_) {
    return null;
  }
}

/// Curseur de rayon + filtrage des soirées publiques autour de moi.
class NearbyFilter extends StatefulWidget {
  const NearbyFilter({super.key, required this.parties, required this.builder});
  final List<Party> parties;
  final Widget Function(List<Party> near) builder;
  @override
  State<NearbyFilter> createState() => _NearbyFilterState();
}

class _NearbyFilterState extends State<NearbyFilter> {
  int _i = _steps.length - 1;
  Position? _me;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      final pos = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 15));
      if (mounted) setState(() => _me = pos);
      await _geocode();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _geocode() async {
    for (final p in widget.parties) {
      await _locate(p.address);
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(NearbyFilter old) {
    super.didUpdateWidget(old);
    if (widget.parties.any((p) => !_coords.containsKey(p.address))) _geocode();
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    final near = me == null
        ? widget.parties
        : widget.parties.where((p) {
            final c = _coords[p.address];
            return c != null &&
                Geolocator.distanceBetween(me.latitude, me.longitude, c.$1, c.$2) <= _steps[_i] * 1000;
          }).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
            _failed
                ? 'Position indisponible : toutes les soirées sont affichées.'
                : me == null ? 'Recherche de ta position…' : 'Rayon : ${_steps[_i]} km'),
      ),
      Slider(
        value: _i.toDouble(),
        max: _steps.length - 1,
        divisions: _steps.length - 1,
        label: '${_steps[_i]} km',
        onChanged: me == null ? null : (v) => setState(() => _i = v.round()),
      ),
      widget.builder(near),
    ]);
  }
}
