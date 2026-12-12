import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// مشارك في المكالمة.
class CallPeer {
  CallPeer({required this.id, required this.name});
  final String id;
  final String name;
  bool connected = false;
  bool muted = false;
  RTCPeerConnection? pc;
  MediaStream? remote;
}

/// مكالمة صوتية جماعية بسيطة (mesh) — الإشارات عبر Supabase Realtime Broadcast،
/// والصوت مباشر بين الأجهزة عبر WebRTC مع STUN من جوجل (بدون TURN).
class CallService {
  CallService._();
  static final CallService instance = CallService._();

  static const _ice = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  RealtimeChannel? _channel;
  MediaStream? _local;
  String _groupId = '';
  String _me = '';
  String _myName = '';

  final Map<String, CallPeer> peers = {};
  final ValueNotifier<List<CallPeer>> peersNotifier =
      ValueNotifier<List<CallPeer>>([]);
  final ValueNotifier<bool> mutedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> errorNotifier = ValueNotifier<String?>(null);

  bool get inCall => _channel != null;
  bool get muted => mutedNotifier.value;

  Future<void> join({
    required String groupId,
    required String deviceId,
    required String displayName,
  }) async {
    if (inCall) return;
    _groupId = groupId;
    _me = deviceId;
    _myName = displayName;
    errorNotifier.value = null;

    try {
      _local = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
    } catch (_) {
      errorNotifier.value = 'الصوت مش متاح — محتاجين إذن الميكروفون.';
      return;
    }

    final ch = Supabase.instance.client.channel(
      'call:$groupId',
      opts: const RealtimeChannelConfig(self: true),
    );
    _channel = ch;

    ch.onBroadcast(event: 'signal', callback: (payload) => _onSignal(payload));

    await ch.subscribe((status, err) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await _send({'type': 'hello', 'name': _myName});
      }
    });
    peersNotifier.value = List.of(peers.values);
  }

  Future<void> _send(Map<String, dynamic> data) async {
    final ch = _channel;
    if (ch == null) return;
    data['from'] = _me;
    try {
      await ch.sendBroadcastMessage(event: 'signal', payload: data);
    } catch (_) {}
  }

  Future<void> _onSignal(dynamic raw) async {
    final data = Map<String, dynamic>.from(raw as Map);
    final from = '${data['from'] ?? ''}';
    final to = '${data['to'] ?? ''}';
    if (from.isEmpty || from == _me) return;
    if (to.isNotEmpty && to != _me) return;
    final type = '${data['type']}';

    switch (type) {
      case 'hello':
        // حد جديد دخل: نرد عليه ونستنى هو اللي يعمل العرض.
        peers.putIfAbsent(
            from, () => CallPeer(id: from, name: '${data['name'] ?? 'عضو'}'));
        peersNotifier.value = List.of(peers.values);
        await _send({'type': 'here', 'to': from, 'name': _myName});
        break;
      case 'here':
        peers.putIfAbsent(
            from, () => CallPeer(id: from, name: '${data['name'] ?? 'عضو'}'));
        peersNotifier.value = List.of(peers.values);
        await _createOffer(from);
        break;
      case 'offer':
        await _onOffer(from, '${data['sdp']}');
        break;
      case 'answer':
        final p = peers[from];
        if (p?.pc != null) {
          await p!.pc!
              .setRemoteDescription(RTCSessionDescription('${data['sdp']}', 'answer'));
          p.connected = true;
          peersNotifier.value = List.of(peers.values);
        }
        break;
      case 'candidate':
        final p = peers[from];
        if (p?.pc != null && data['candidate'] != null) {
          try {
            await p!.pc!.addCandidate(RTCIceCandidate(
              '${data['candidate']}',
              '${data['sdpMid'] ?? ''}',
              (data['sdpMLineIndex'] as num?)?.toInt() ?? 0,
            ));
          } catch (_) {}
        }
        break;
      case 'mute':
        final p = peers[from];
        if (p != null) {
          p.muted = data['muted'] == true;
          peersNotifier.value = List.of(peers.values);
        }
        break;
      case 'bye':
        await _dropPeer(from, notify: false);
        break;
    }
  }

  Future<RTCPeerConnection> _newPc(String peerId) async {
    final pc = await createPeerConnection(_ice);
    final local = _local;
    if (local != null) {
      for (final track in local.getTracks()) {
        await pc.addTrack(track, local);
      }
    }
    pc.onIceCandidate = (c) {
      if (c.candidate == null) return;
      _send({
        'type': 'candidate',
        'to': peerId,
        'candidate': c.candidate,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      });
    };
    pc.onConnectionState = (state) {
      final p = peers[peerId];
      if (p == null) return;
      p.connected = state == RTCPeerConnectionState.RTCPeerConnectionStateConnected;
      peersNotifier.value = List.of(peers.values);
    };
    return pc;
  }

  Future<void> _createOffer(String peerId) async {
    final p = peers.putIfAbsent(
        peerId, () => CallPeer(id: peerId, name: peers[peerId]?.name ?? 'عضو'));
    final pc = await _newPc(peerId);
    p.pc = pc;
    final offer = await pc.createOffer({'offerToReceiveAudio': 1});
    await pc.setLocalDescription(offer);
    await _send({'type': 'offer', 'to': peerId, 'sdp': offer.sdp});
    peersNotifier.value = List.of(peers.values);
  }

  Future<void> _onOffer(String peerId, String sdp) async {
    final p = peers.putIfAbsent(
        peerId, () => CallPeer(id: peerId, name: peers[peerId]?.name ?? 'عضو'));
    final pc = await _newPc(peerId);
    p.pc = pc;
    await pc.setRemoteDescription(RTCSessionDescription(sdp, 'offer'));
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    await _send({'type': 'answer', 'to': peerId, 'sdp': answer.sdp});
    peersNotifier.value = List.of(peers.values);
  }

  Future<void> toggleMute() async {
    final local = _local;
    if (local == null) return;
    final next = !mutedNotifier.value;
    for (final t in local.getAudioTracks()) {
      t.enabled = !next;
    }
    mutedNotifier.value = next;
    await _send({'type': 'mute', 'muted': next});
  }

  Future<void> _dropPeer(String id, {bool notify = true}) async {
    final p = peers.remove(id);
    if (notify) await _send({'type': 'bye', 'to': id});
    try {
      await p?.pc?.close();
    } catch (_) {}
    peersNotifier.value = List.of(peers.values);
  }

  Future<void> leave() async {
    await _send({'type': 'bye'});
    for (final id in peers.keys.toList()) {
      await _dropPeer(id, notify: false);
    }
    try {
      await _channel?.unsubscribe();
    } catch (_) {}
    _channel = null;
    for (final t in _local?.getTracks() ?? const <MediaStreamTrack>[]) {
      await t.stop();
    }
    _local = null;
    mutedNotifier.value = false;
    peersNotifier.value = [];
  }
}
