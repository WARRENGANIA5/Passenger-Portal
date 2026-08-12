import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../models/chat_message.dart';

/// Live per-trip chat between a passenger and their assigned driver, backed
/// by the `trips/{tripId}/messages` subcollection — readable/writable by
/// whichever uid the parent trip doc names as `requestedByUid` or
/// `driverID` (see firestore.rules), so both apps share the same thread
/// without either side needing broader Firestore access.
class ChatService extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _tripId;

  List<ChatMessage> _messages = [];
  // "Delete for me" — hides a message on this browser only, without
  // touching the Firestore doc (so the driver still sees it). There's no
  // per-user account concept worth threading through here, so this is
  // scoped to the device/browser via localStorage, keyed per trip.
  Set<String> _hiddenForMe = {};
  List<ChatMessage> get messages =>
      List.unmodifiable(_messages.where((m) => !_hiddenForMe.contains(m.id)));
  String? get tripId => _tripId;

  void attachTrip(String? tripId) {
    if (tripId == _tripId) return;
    _tripId = tripId;
    _sub?.cancel();
    _messages = [];
    _hiddenForMe = tripId == null ? {} : _loadHidden(tripId);
    if (tripId == null || tripId.isEmpty) {
      notifyListeners();
      return;
    }
    _sub = _db
        .collection('trips')
        .doc(tripId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .listen((snap) {
      _messages = snap.docs.map((d) => ChatMessage.fromFirestore(d.id, d.data())).toList();
      notifyListeners();
    });
  }

  String _hiddenStorageKey(String tripId) => 'gsu_chat_hidden_$tripId';

  Set<String> _loadHidden(String tripId) {
    final raw = web.window.localStorage.getItem(_hiddenStorageKey(tripId));
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as List).cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  /// Hides a message from this browser's view only — the other party (and
  /// this same account on another device) still sees it. Unlike `delete`,
  /// this never touches Firestore, so it works on either party's messages.
  void hideForMe(String messageId) {
    final tripId = _tripId;
    if (tripId == null || tripId.isEmpty) return;
    _hiddenForMe = {..._hiddenForMe, messageId};
    web.window.localStorage.setItem(_hiddenStorageKey(tripId), jsonEncode(_hiddenForMe.toList()));
    notifyListeners();
  }

  Future<void> send({required String senderUid, required String text}) async {
    final tripId = _tripId;
    final trimmed = text.trim();
    if (tripId == null || tripId.isEmpty || trimmed.isEmpty) return;
    await _db.collection('trips').doc(tripId).collection('messages').add({
      'senderUid': senderUid,
      'senderRole': 'passenger',
      'text': trimmed,
      'sentAt': DateTime.now().toIso8601String(),
    });
  }

  /// Stamps every not-yet-seen message from the driver as seen — call this
  /// once the passenger has actually viewed the thread (see ChatPage), not
  /// just whenever ChatService happens to be attached, so "seen" reflects
  /// the passenger looking at the conversation rather than merely being
  /// signed in. Firestore rules only let the *recipient* of a message set
  /// this field, and only this field, on an otherwise-immutable message doc.
  Future<void> markSeen(String myUid) async {
    final tripId = _tripId;
    if (tripId == null || tripId.isEmpty) return;
    final unseen = _messages.where((m) => m.senderUid != myUid && !m.seen);
    if (unseen.isEmpty) return;
    final batch = _db.batch();
    for (final m in unseen) {
      batch.update(
        _db.collection('trips').doc(tripId).collection('messages').doc(m.id),
        {'seenAt': DateTime.now().toIso8601String()},
      );
    }
    await batch.commit();
  }

  /// Unsends one of the passenger's own messages. Firestore rules only let
  /// the original sender delete a message, so this is never offered for a
  /// message the driver sent.
  Future<void> delete(String messageId) async {
    final tripId = _tripId;
    if (tripId == null || tripId.isEmpty) return;
    await _db.collection('trips').doc(tripId).collection('messages').doc(messageId).delete();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
