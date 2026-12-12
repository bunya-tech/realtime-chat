import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/call_service.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/avatar.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.group});
  final Group group;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final _svc = CallService.instance;
  bool _joining = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _svc.join(
      groupId: widget.group.id,
      deviceId: Store.deviceId,
      displayName: Store.displayName,
    );
    if (mounted) setState(() => _joining = false);
  }

  Future<void> _leave() async {
    await _svc.leave();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مكالمة صوتية'),
          leading: IconButton(
            onPressed: _leave,
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: ValueListenableBuilder<List<CallPeer>>(
          valueListenable: _svc.peersNotifier,
          builder: (context, peers, _) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(B.s16, B.s8, B.s16, 0),
                  child: Row(
                    children: [
                      InitialsAvatar(name: widget.group.name, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.group.name,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              peers.isEmpty
                                  ? 'مستنيين حد يدخل معاك'
                                  : '${peers.length + 1} في المكالمة',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: _svc.errorNotifier,
                  builder: (context, err, _) {
                    if (err == null) return const SizedBox(height: B.s8);
                    return Container(
                      margin: const EdgeInsets.fromLTRB(B.s16, B.s16, B.s16, 0),
                      padding: const EdgeInsets.all(B.s16),
                      decoration: BoxDecoration(
                        color: const Color(0x14B3261E),
                        borderRadius: BorderRadius.circular(B.r16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mic_off_rounded,
                              color: B.danger, size: 20),
                          const SizedBox(width: B.s8),
                          Expanded(
                            child: Text(err,
                                style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    color: B.danger)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Expanded(
                  child: _joining
                      ? const Center(child: CircularProgressIndicator())
                      : GridView.count(
                          padding: const EdgeInsets.all(B.s16),
                          crossAxisCount: 2,
                          mainAxisSpacing: B.s16,
                          crossAxisSpacing: B.s16,
                          childAspectRatio: 0.92,
                          children: [
                            _Tile(
                              name: Store.displayName,
                              connected: true,
                              muted: _svc.muted,
                              me: true,
                            ),
                            for (final p in peers)
                              _Tile(
                                name: p.name,
                                connected: p.connected,
                                muted: p.muted,
                                me: false,
                              ),
                          ],
                        ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(B.s16, B.s16, B.s16,
                      B.s16 + MediaQuery.of(context).viewPadding.bottom),
                  decoration: const BoxDecoration(color: B.card),
                  child: Row(
                    children: [
                      Expanded(
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _svc.mutedNotifier,
                          builder: (context, muted, _) => FilledButton.icon(
                            onPressed: _svc.toggleMute,
                            icon: Icon(
                              muted
                                  ? Icons.mic_off_rounded
                                  : Icons.mic_rounded,
                              size: 20,
                            ),
                            label: Text(muted ? 'اتكلم' : 'اكتم'),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  muted ? B.navy : const Color(0xFFE9EDF7),
                              foregroundColor: muted ? Colors.white : B.navy,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: B.s16),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _leave,
                          icon: const Icon(Icons.call_end_rounded, size: 20),
                          label: const Text('خروج'),
                          style: FilledButton.styleFrom(
                              backgroundColor: B.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({
    required this.name,
    required this.connected,
    required this.muted,
    required this.me,
  });

  final String name;
  final bool connected;
  final bool muted;
  final bool me;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: B.card,
        borderRadius: BorderRadius.circular(B.r24),
        boxShadow: B.softShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = widget.connected ? _c.value : 0.0;
              return Container(
                padding: EdgeInsets.all(6 + 6 * t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: B.blue.withValues(alpha: 0.06 + 0.10 * t),
                ),
                child: child,
              );
            },
            child: InitialsAvatar(
              name: widget.name,
              size: 64,
              ring: widget.connected,
            ),
          ),
          const SizedBox(height: B.s16),
          Text(
            widget.me ? 'أنا' : widget.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.muted ? Icons.mic_off_rounded : Icons.graphic_eq_rounded,
                size: 14,
                color: widget.muted ? B.danger : B.success,
              ),
              const SizedBox(width: 4),
              Text(
                widget.muted
                    ? 'مكتوم'
                    : (widget.connected ? 'متصل' : 'بيتصل'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
