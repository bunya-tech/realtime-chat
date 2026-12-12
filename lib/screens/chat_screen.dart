import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/store.dart';
import '../main.dart';
import '../widgets/invite_sheet.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.group});
  final Group group;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final Stream<List<Message>> _stream;
  bool _sending = false;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _stream = Api.messages(widget.group.id);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    try {
      await Api.send(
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.group.name,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const Text(
              'كود الدعوة: اضغط للتفاصيل',
              style: TextStyle(fontSize: 11, color: Color(0xFF8A9A95)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'كود الدعوة',
            onPressed: () => showInviteSheet(context, widget.group),
            icon: const Icon(Icons.person_add_alt_rounded),
          ),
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
                      _scroll.jumpTo(0);
                    }
                  });
                }
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        'مفيش رسايل لسه. اكتب أول رسالة.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF8A9A95)),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final index = messages.length - 1 - i;
                    final msg = messages[index];
                    final prev = index > 0 ? messages[index - 1] : null;
                    final mine = msg.deviceId == Store.deviceId;
                    final showHeader = prev == null ||
                        prev.deviceId != msg.deviceId ||
                        msg.createdAt.difference(prev.createdAt).inMinutes >= 5 ||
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
                                  color: const Color(0xFFEDF1F0),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  formatDay(msg.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF7B8B86),
                                  ),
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
          _Composer(
            controller: _input,
            sending: _sending,
            onSend: _send,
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
      alignment:
          mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(
          top: showHeader ? 10 : 2,
          bottom: 2,
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: mine ? primary : Colors.white,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(16),
            topEnd: const Radius.circular(16),
            bottomStart: Radius.circular(mine ? 16 : 4),
            bottomEnd: Radius.circular(mine ? 4 : 16),
          ),
          border: mine ? null : Border.all(color: const Color(0xFFE7ECEA)),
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
                        ? Colors.white.withValues(alpha: 0.9)
                        : primary,
                  ),
                ),
              ),
            Text(
              message.body,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: mine ? Colors.white : const Color(0xFF15201D),
              ),
            ),
            const SizedBox(height: 3),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                formatTime(message.createdAt),
                style: TextStyle(
                  fontSize: 10.5,
                  color: mine
                      ? Colors.white.withValues(alpha: 0.75)
                      : const Color(0xFF9AA9A4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.primary,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE7ECEA))),
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.of(context).viewPadding.bottom,
      ),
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
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            height: 48,
            child: Material(
              color: primary,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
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
