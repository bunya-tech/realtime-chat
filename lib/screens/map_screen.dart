import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/api.dart';
import '../core/location_service.dart';
import '../core/store.dart';
import '../main.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.group, this.locationsStream});
  final Group group;
  final Stream<List<MemberLocation>>? locationsStream;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final Stream<List<MemberLocation>> _stream;
  bool _sharing = false;
  bool _busy = false;
  String? _error;
  LatLng? _me;

  @override
  void initState() {
    super.initState();
    _stream = widget.locationsStream ?? Api.locations(widget.group.id);
    _sharing = LocationService.instance.isSharing;
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _toggle() async {
    setState(() => _busy = true);
    try {
      if (_sharing) {
        await LocationService.instance
            .stop(groupId: widget.group.id, deviceId: Store.deviceId);
        setState(() {
          _sharing = false;
          _me = null;
          _error = null;
        });
      } else {
        final err = await LocationService.ensurePermission();
        if (err != null) {
          setState(() => _error = err);
          return;
        }
        await LocationService.instance.start(
          groupId: widget.group.id,
          deviceId: Store.deviceId,
          displayName: Store.displayName,
        );
        setState(() {
          _sharing = true;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('خريطة ${widget.group.name}')),
      body: StreamBuilder<List<MemberLocation>>(
        stream: _stream,
        builder: (context, snapshot) {
          final members = snapshot.data ?? const <MemberLocation>[];
          final mine = members
              .where((m) => m.deviceId == Store.deviceId)
              .toList();
          if (mine.isNotEmpty) {
            _me = LatLng(mine.first.lat, mine.first.lon);
          }
          final center = _me ??
              (members.isNotEmpty
                  ? LatLng(members.first.lat, members.first.lon)
                  : const LatLng(30.0, 31.0));
          return Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    FlutterMap(
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom: members.isEmpty ? 6 : 14,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.bunya.chat',
                        ),
                        MarkerLayer(
                          markers: [
                            for (final m in members)
                              Marker(
                                point: LatLng(m.lat, m.lon),
                                width: 120,
                                height: 54,
                                child: _Pin(
                                  name: m.deviceId == Store.deviceId
                                      ? 'أنا'
                                      : m.displayName,
                                  mine: m.deviceId == Store.deviceId,
                                  primary: scheme.primary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 12,
                                offset: Offset(0, 4)),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.people_alt_rounded,
                                size: 18, color: scheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              members.isEmpty
                                  ? 'محدش بيشارك موقعه دلوقتي'
                                  : '${members.length} عضو بيشاركوا موقعهم',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                        color: Color(0xFFB3261E), fontSize: 13),
                  ),
                ),
              _People(
                members: members,
                primary: scheme.primary,
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    16, 8, 16, 12 + MediaQuery.of(context).viewPadding.bottom),
                child: FilledButton.icon(
                  onPressed: _busy ? null : _toggle,
                  icon: Icon(
                    _sharing ? Icons.location_off_rounded : Icons.my_location,
                    size: 20,
                  ),
                  label: Text(_sharing ? 'وقّف مشاركة موقعي' : 'شارك موقعي'),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _sharing ? const Color(0xFF8A9A95) : scheme.primary,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.name,
    required this.mine,
    required this.primary,
  });
  final String name;
  final bool mine;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: mine ? primary : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primary, width: 1.2),
          ),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: mine ? Colors.white : primary,
            ),
          ),
        ),
        Icon(Icons.place_rounded, color: primary, size: 22),
      ],
    );
  }
}

class _People extends StatelessWidget {
  const _People({required this.members, required this.primary});
  final List<MemberLocation> members;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return const SizedBox.shrink();
    final me = members.where((m) => m.deviceId == Store.deviceId).toList();
    final others = members.where((m) => m.deviceId != Store.deviceId).toList();
    others.sort((a, b) {
      if (me.isEmpty) return 0;
      final da = const Distance().as(
          LengthUnit.Meter, LatLng(me.first.lat, me.first.lon),
          LatLng(a.lat, a.lon));
      final db = const Distance().as(
          LengthUnit.Meter, LatLng(me.first.lat, me.first.lon),
          LatLng(b.lat, b.lon));
      return da.compareTo(db);
    });
    return Container(
      constraints: const BoxConstraints(maxHeight: 132),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7ECEA)),
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        children: [
          for (final m in others)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(Icons.person_pin_circle_rounded,
                      size: 18, color: primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      m.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    me.isEmpty
                        ? ''
                        : _dist(LatLng(me.first.lat, me.first.lon),
                            LatLng(m.lat, m.lon)),
                    style: const TextStyle(
                        fontSize: 12.5, color: Color(0xFF7B8B86)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _dist(LatLng a, LatLng b) {
    final meters = const Distance().as(LengthUnit.Meter, a, b);
    if (meters < 1000) return '${meters.round()} م';
    return '${(meters / 1000).toStringAsFixed(1)} كم';
  }
}
