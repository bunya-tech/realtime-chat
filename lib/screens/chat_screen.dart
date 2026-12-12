import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/watcher.dart';
import '../widgets/avatar.dart';
import '../widgets/empty_state.dart';
import '../main.dart';
import '../widgets/invite_sheet.dart';
import 'call_screen.dart';
import 'map_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.group, this.messagesStream});
  final Group group;
  final Stream<List<Message>>? messagesStream;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  late final Stream<List<Message>> _stream;
  bool _sending = false;
  bool _recording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _stream = widget.messagesStream ?? Api.messages(widget.group.id);
    Watcher.instance.openGroupId = widget.group.id;
    Watcher.instance.clear(widget.group.id);
  }

  @override
  void dispose() {
    if (Watcher.instance.openGroupId == widget.group.id) {
      Watcher.instance.openGroupId = null;
    }
    _recordTimer?.cancel();
    _recorder.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    try {
      await Api.sendText(
        groupId: widget.group.id,
        deviceId: Store.deviceId,
        senderName: Store.displayName,
        body: text,
      );
    } catch (e) {
      if (mounted) {
        _input.text = text;
        showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('محتاجين إذن الميكروفون عشان تسجل رسالة صوتية.',
                  textDirection: TextDirection.ltr),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: path,
      );
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _stopAndSend() async {
    _recordTimer?.cancel();
    final seconds = _recordSeconds;
    setState(() {
      _recording = false;
      _recordSeconds = 0;
    });
    try {
      final path = await _recorder.stop();
      if (path == null) return;
      final file = File(path);
      if (!await file.exists() || await file.length() < 1200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('التسجيل قصير أوي، جرّب تاني.',
                  textDirection: TextDirection.ltr),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      setState(() => _sending = true);
      final url = await Api.uploadVoice(file);
      await Api.sendVoice(
        groupId: widget.group.id,
        deviceId: Store.deviceId,
        senderName: Store.displayName,
        url: url,
        durationMs: seconds * 1000,
      );
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    setState(() {
      _recording = false;
      _recordSeconds = 0;
    });
  }

  void _openMap() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MapScreen(group: widget.group)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            InitialsAvatar(name: widget.group.name, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: B.navy)),
                  Text('اضغط الخريطة تشوف مكان الأعضاء',
                      style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'مكالمة صوتية',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CallScreen(group: widget.group),
              ),
            ),
            icon: const Icon(Icons.call_rounded, color: B.blue),
          ),
          IconButton(
            tooltip: 'الخريطة',
            onPressed: _openMap,
            icon: const Icon(Icons.map_rounded, color: B.navy),
          ),
          IconButton(
            tooltip: 'كود الدعوة',
            onPressed: () => showInviteSheet(context, widget.group),
            icon: const Icon(Icons.person_add_alt_rounded, color: B.navy),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('مش قادر أجيب الرسايل، جرّب تاني.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                if (messages.length != _lastCount) {
                  _lastCount = messages.length;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scroll.hasClients) {
                      _scroll.animateTo(
                        0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    }
                  });
                }
                if (messages.isEmpty) {
                  return const EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'ابدأ الكلام',
                    subtitle: 'اكتب أول رسالة، أو سجّل رسالة صوتية من الزرار اللي تحت.',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final index = messages.length - 1 - i;
                    final msg = messages[index];
                    final prev = index > 0 ? messages[index - 1] : null;
                    final mine = msg.deviceId == Store.deviceId;
                    final showHeader = prev == null ||
                        prev.deviceId != msg.deviceId ||
                        msg.createdAt.difference(prev.createdAt).inMinutes >=
                            5 ||
                        formatDay(prev.createdAt) != formatDay(msg.createdAt);
                    final showDay = prev == null ||
                        formatDay(prev.createdAt) != formatDay(msg.createdAt);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showDay)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: B.card,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: B.softShadow,
                                ),
                                child: Text(
                                  formatDay(msg.createdAt),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(fontSize: 11.5),
                                ),
                              ),
                            ),
                          ),
                        _Bubble(
                          message: msg,
                          mine: mine,
                          showHeader: showHeader,
                          primary: scheme.primary,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_recording)
            _RecordingBar(
              seconds: _recordSeconds,
              onCancel: _cancelRecording,
              onSend: _stopAndSend,
            )
          else
            _Composer(
              controller: _input,
              sending: _sending,
              onSend: _sendText,
              onMic: _startRecording,
              primary: scheme.primary,
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.showHeader,
    required this.primary,
  });

  final Message message;
  final bool mine;
  final bool showHeader;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(top: showHeader ? 10 : 2, bottom: 2),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: mine ? B.blue : B.card,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(18),
            topEnd: const Radius.circular(18),
            bottomStart: Radius.circular(mine ? 18 : 6),
            bottomEnd: Radius.circular(mine ? 6 : 18),
          ),
          boxShadow: mine ? null : B.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  mine ? 'أنا' : message.senderName,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: mine
                        ? Colors.white.withValues(alpha: 0.92)
                        : B.blue,
                  ),
                ),
              ),
            if (message.isVoice)
              VoiceBubble(
                url: message.mediaUrl!,
                durationMs: message.durationMs,
                mine: mine,
                primary: primary,
              )
            else
              Text(
                message.body,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  height: 1.55,
                  color: mine ? Colors.white : B.navy,
                ),
              ),
            const SizedBox(height: 3),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                formatTime(message.createdAt),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  color: mine
                      ? Colors.white.withValues(alpha: 0.7)
                      : B.faint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VoiceBubble extends StatefulWidget {
  const VoiceBubble({
    super.key,
    required this.url,
    required this.durationMs,
    required this.mine,
    required this.primary,
  });

  final String url;
  final int durationMs;
  final bool mine;
  final Color primary;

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

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
    } else {
      setState(() => _playing = true);
      try {
        await _player.play(UrlSource(widget.url));
      } catch (e) {
        if (mounted) setState(() => _playing = false);
      }
    }
  }

  String get _label {
    final s = (widget.durationMs / 1000).round();
    final m = s ~/ 60;
    final r = s % 60;
    return m > 0 ? '$m:${r.toString().padLeft(2, '0')}' : '$r ث';
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.mine ? Colors.white : B.navy;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.mine
                  ? Colors.white.withValues(alpha: 0.22)
                  : B.blue.withValues(alpha: 0.12),
            ),
            child: Icon(
              _playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              size: 22,
              color: widget.mine ? Colors.white : B.blue,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Icon(Icons.graphic_eq_rounded,
            size: 18,
            color: widget.mine
                ? Colors.white.withValues(alpha: 0.9)
                : B.blue),
        const SizedBox(width: 8),
        Text(_label, style: TextStyle(fontSize: 13, color: fg)),
      ],
    );
  }
}

class _RecordingBar extends StatelessWidget {
  const _RecordingBar({
    required this.seconds,
    required this.onCancel,
    required this.onSend,
  });

  final int seconds;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final m = seconds ~/ 60;
    final r = seconds % 60;
    final label = '$m:${r.toString().padLeft(2, '0')}';
    return Container(
      decoration: const BoxDecoration(color: B.card, boxShadow: B.shadow),
      padding: EdgeInsets.fromLTRB(
          B.s16, 12, B.s16, 12 + MediaQuery.of(context).viewPadding.bottom),
      child: Row(
        children: [
          const Icon(Icons.fiber_manual_record, color: B.danger, size: 18),
          const SizedBox(width: 8),
          Text('جاري التسجيل  $label',
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  color: B.navy)),
          const Spacer(),
          TextButton(onPressed: onCancel, child: const Text('إلغاء')),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: onSend,
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('ابعت'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.onMic,
    required this.primary,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onMic;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: B.card, boxShadow: B.shadow),
      padding: EdgeInsets.fromLTRB(
          B.s16, 12, B.s16, 12 + MediaQuery.of(context).viewPadding.bottom),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'اكتب رسالة',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 44,
            height: 44,
            child: Material(
              color: B.paper,
              borderRadius: BorderRadius.circular(B.r12),
              child: InkWell(
                borderRadius: BorderRadius.circular(B.r12),
                onTap: sending ? null : onMic,
                child: const Icon(Icons.mic_rounded, color: B.navy, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 48,
            height: 48,
            child: Material(
              color: B.blue,
              borderRadius: BorderRadius.circular(B.r12),
              child: InkWell(
                borderRadius: BorderRadius.circular(B.r12),
                onTap: sending ? null : onSend,
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
