import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dati condivisi G4 su Firebase, nodo g4/.
/// Con cache locale: se la rete manca si vede l'ultima copia salvata.
class DataService {
  static final DataService instance = DataService._();
  DataService._();

  DatabaseReference get _root => FirebaseDatabase.instance.ref('g4');

  static const seedIdeas = [
    {
      'id': 'seed1',
      'title': 'Torneo di scacchi lampo il giovedì',
      'author': 'G4',
      'votes': 0
    },
    {
      'id': 'seed2',
      'title': 'Scaffale manga da scambiare',
      'author': 'G4',
      'votes': 0
    },
    {
      'id': 'seed3',
      'title': 'Serata quiz a squadre',
      'author': 'G4',
      'votes': 0
    },
    {
      'id': 'seed4',
      'title': 'Angolo disegno sempre pronto',
      'author': 'G4',
      'votes': 0
    },
  ];

  List<Map<String, dynamic>> _asList(Object? value) {
    if (value is! Map) return [];
    final list = <Map<String, dynamic>>[];
    value.forEach((k, v) {
      if (v is Map) {
        final item = v.map((kk, vv) => MapEntry(kk.toString(), vv));
        item['id'] = k.toString();
        list.add(item);
      }
    });
    return list;
  }

  Future<void> _cache(String key, List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('g4_cache_$key', jsonEncode(data));
  }

  Future<List<Map<String, dynamic>>> _cached(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('g4_cache_$key');
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => (e as Map).map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> ideas() => _ideas().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _ideas() async* {
    yield await _cached('ideas');
    try {
      await for (final event in _root.child('ideas').onValue) {
        final list = _asList(event.snapshot.value);
        final shown = list.isEmpty ? seedIdeas : list;
        await _cache('ideas', shown);
        yield shown;
      }
    } catch (_) {
      final cached = await _cached('ideas');
      yield cached.isEmpty ? seedIdeas : cached;
    }
  }

  Future<String?> addIdea(String title, String author, String uid) async {
    try {
      await _root.child('ideas').push().set({
        'title': title.trim(),
        'author': author,
        'authorUid': uid,
        'votes': 0,
        'createdAt': ServerValue.timestamp,
      });
      await _notifyAllExcept(uid, 'Nuova idea', title.trim());
      return null;
    } catch (_) {
      return 'Idea non inviata. Serve connessione ed accesso approvato.';
    }
  }

  /// Un voto per utente: g4/votes/{ideaId}/{uid} = true.
  Future<String?> voteIdea(String ideaId, String uid) async {
    if (ideaId.startsWith('seed')) {
      return 'Questa è un’idea di esempio: aggiungine una tua per votare online.';
    }
    try {
      final voteRef = _root.child('votes/$ideaId/$uid');
      final existing = await voteRef.get();
      if (existing.exists) return 'Hai già votato questa idea.';
      await voteRef.set(true);
      await _root.child('ideas/$ideaId/votes').runTransaction((current) {
        final n = (current as num?)?.toInt() ?? 0;
        return Transaction.success(n + 1);
      });
      return null;
    } catch (_) {
      return 'Voto non riuscito. Serve connessione ed accesso approvato.';
    }
  }

  Stream<List<Map<String, dynamic>>> contributions() => _contributions().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _contributions() async* {
    yield await _cached('fund');
    try {
      await for (final event in _root.child('fund').onValue) {
        final list = _asList(event.snapshot.value);
        list.sort((a, b) => ((b['createdAt'] as num?) ?? 0)
            .compareTo((a['createdAt'] as num?) ?? 0));
        await _cache('fund', list);
        yield list;
      }
    } catch (_) {
      yield await _cached('fund');
    }
  }

  Future<String?> addContribution(
      {required double amount, String name = '', required String uid}) async {
    try {
      await _root.child('fund').push().set({
        'amount': amount,
        'name': name.trim(),
        'authorUid': uid,
        'createdAt': ServerValue.timestamp,
      });
      return null;
    } catch (_) {
      return 'Contributo non registrato. Serve connessione ed accesso approvato.';
    }
  }

  /// Richiesta tessera con contatti personali: la leggono solo
  /// amministratore e soci approvatori (regole in FIREBASE_G4.md).
  Future<String?> requestMembership({
    required String name,
    required String contact,
    required String level,
    required String uid,
    required String email,
  }) async {
    try {
      await _root.child('membershipRequests').push().set({
        'name': name.trim(),
        'contact': contact.trim(),
        'level': level,
        'uid': uid,
        'email': email.toLowerCase(),
        'status': 'pending',
        'createdAt': ServerValue.timestamp,
      });
      await _notifyApproversExcept(
          uid, 'Richiesta tessera', '$name chiede la tessera $level');
      return null;
    } catch (_) {
      return 'Richiesta non inviata online: usa il pulsante email.';
    }
  }

  Stream<List<Map<String, dynamic>>> membershipRequests() => _membershipRequests().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _membershipRequests() {
    return _root.child('membershipRequests').onValue.map((event) {
      final list = _asList(event.snapshot.value)
          .where((e) => (e['status'] ?? 'pending') == 'pending')
          .toList();
      list.sort((a, b) => ((a['createdAt'] as num?) ?? 0)
          .compareTo((b['createdAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<String?> activateMembership({
    required String requestId,
    required String uid,
    required String level,
  }) async {
    try {
      final until = DateTime.now()
          .add(const Duration(days: 365))
          .millisecondsSinceEpoch;
      await _root.child('users/$uid').update({
        'membershipLevel': level,
        'membershipSince': ServerValue.timestamp,
        'membershipUntil': until,
      });
      await _root.child('membershipRequests/$requestId').update({
        'status': 'active',
        'activatedAt': ServerValue.timestamp,
      });
      return null;
    } catch (_) {
      return 'Attivazione non riuscita. Controlla connessione e permessi.';
    }
  }

  Stream<List<Map<String, dynamic>>> ideaComments(String ideaId) => _ideaComments(ideaId).asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _ideaComments(String ideaId) {
    return _root.child('ideaComments/$ideaId').onValue.map((event) {
      final list = _asList(event.snapshot.value);
      list.sort((a, b) => ((a['createdAt'] as num?) ?? 0)
          .compareTo((b['createdAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<String?> addIdeaComment({
    required String ideaId,
    required String text,
    required String author,
    required String uid,
  }) async {
    try {
      await _root.child('ideaComments/$ideaId').push().set({
        'text': text.trim(),
        'author': author,
        'authorUid': uid,
        'createdAt': ServerValue.timestamp,
      });
      return null;
    } catch (_) {
      return 'Commento non inviato. Serve connessione ed accesso approvato.';
    }
  }

  Future<String?> setIdeaStatus(String ideaId, String status) async {
    try {
      await _root.child('ideas/$ideaId/status').set(status);
      return null;
    } catch (_) {
      return 'Stato non aggiornato. Solo approvatori possono cambiarlo.';
    }
  }

  Stream<List<Map<String, dynamic>>> events() => _events().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _events() async* {
    yield await _cached('events');
    try {
      await for (final event in _root.child('events').onValue) {
        final list = _asList(event.snapshot.value);
        list.sort((a, b) => ((a['startsAt'] as num?) ?? 0)
            .compareTo((b['startsAt'] as num?) ?? 0));
        await _cache('events', list);
        yield list;
      }
    } catch (_) {
      yield await _cached('events');
    }
  }

  Future<String?> addEvent({
    required String title,
    required String when,
    required int places,
    required String uid,
  }) async {
    try {
      await _root.child('events').push().set({
        'title': title.trim(),
        'when': when.trim(),
        'places': places,
        'authorUid': uid,
        'createdAt': ServerValue.timestamp,
        'startsAt': ServerValue.timestamp,
      });
      await _notifyAllExcept(uid, 'Nuovo evento', '${title.trim()} · ${when.trim()}');
      return null;
    } catch (_) {
      return 'Evento non creato. Solo approvatori possono crearli.';
    }
  }

  Stream<Map<String, bool>> eventRsvps(String eventId) => _eventRsvps(eventId).asBroadcastStream();

  Stream<Map<String, bool>> _eventRsvps(String eventId) {
    return _root.child('eventRsvps/$eventId').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <String, bool>{};
      return value.map((k, v) => MapEntry(k.toString(), v == true));
    });
  }

  Future<String?> toggleRsvp(String eventId, String uid, bool going) async {
    try {
      final ref = _root.child('eventRsvps/$eventId/$uid');
      if (going) {
        await ref.set(true);
      } else {
        await ref.remove();
      }
      return null;
    } catch (_) {
      return 'Partecipazione non aggiornata. Controlla la connessione.';
    }
  }

  /// Amministratore e approvatori possono leggere i profili:
  /// mettono in rubrica tutti i soci approvati, anche se non hanno
  /// ancora aperto la nuova versione dell'app.
  Future<void> syncDirectoryFromUsers() async {
    try {
      final snap = await _root.child('users').get();
      final users = _asList(snap.value);
      for (final user in users) {
        if (user['status'] != 'approved') continue;
        final id = (user['id'] ?? '').toString();
        if (id.isEmpty) continue;
        try {
          await _root.child('directory/$id').set({
            'nickname': (user['nickname'] ?? '').toString().isEmpty
                ? 'Socio G4'
                : user['nickname'].toString(),
            'role': (user['role'] ?? 'member').toString(),
            'avatarColor': (user['avatarColor'] ?? 'violet').toString(),
            'avatarSymbol': (user['avatarSymbol'] ?? 'pawn').toString(),
          });
        } catch (_) {}
      }
    } catch (_) {}
  }

  Stream<List<Map<String, dynamic>>> directory() => _directory().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _directory() {
    return _root.child('directory').onValue.map((event) {
      final list = _asList(event.snapshot.value);
      list.sort((a, b) => (a['nickname'] ?? '')
          .toString()
          .toLowerCase()
          .compareTo((b['nickname'] ?? '').toString().toLowerCase()));
      return list;
    });
  }

  Stream<List<Map<String, dynamic>>> myChats(String uid) => _myChats(uid).asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _myChats(String uid) {
    return _root.child('chats').onValue.map((event) {
      final list = _asList(event.snapshot.value).where((chat) {
        final members = chat['members'];
        return members is Map && members[uid] == true;
      }).toList();
      list.sort((a, b) => ((b['lastAt'] as num?) ?? 0)
          .compareTo((a['lastAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<String?> createChat({
    required String type,
    required String title,
    required Map<String, String> members,
    required String uid,
  }) async {
    try {
      final ref = _root.child('chats').push();
      await ref.set({
        'type': type,
        'title': title.trim(),
        'members': {for (final id in members.keys) id: true},
        'memberNames': members,
        'createdBy': uid,
        'createdAt': ServerValue.timestamp,
        'lastMessage': '',
        'lastAt': ServerValue.timestamp,
      });
      return null;
    } catch (_) {
      return 'Chat non creata. Controlla connessione e regole Firebase.';
    }
  }

  Stream<List<Map<String, dynamic>>> chatMessages(String chatId) => _chatMessages(chatId).asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _chatMessages(String chatId) {
    return _root.child('chatMessages/$chatId').onValue.map((event) {
      final list = _asList(event.snapshot.value);
      list.sort((a, b) => ((a['createdAt'] as num?) ?? 0)
          .compareTo((b['createdAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<String?> sendChatMessage({
    required String chatId,
    required String text,
    required String author,
    required String uid,
  }) async {
    try {
      await _root.child('chatMessages/$chatId').push().set({
        'text': text.trim(),
        'author': author,
        'authorUid': uid,
        'createdAt': ServerValue.timestamp,
      });
      await _root.child('chats/$chatId').update({
        'lastMessage': text.trim(),
        'lastAt': ServerValue.timestamp,
      });
      try {
        final snap = await _root.child('chats/$chatId/members').get();
        final members = snap.value;
        if (members is Map) {
          final others = members.keys
              .map((e) => e.toString())
              .where((id) => id != uid)
              .toList();
          await _notifyUsers(others, uid, 'Messaggio da $author', text.trim());
        }
      } catch (_) {}
      return null;
    } catch (_) {
      return 'Messaggio non inviato. Controlla la connessione.';
    }
  }

  Future<String?> archiveChat(String chatId, String uid, bool archived) async {
    try {
      await _root.child('chats/$chatId/archivedBy/$uid').set(archived ? true : null);
      return null;
    } catch (_) {
      return 'Archiviazione non riuscita.';
    }
  }

  Future<String?> deleteChat(String chatId) async {
    try {
      await _root.child('chatMessages/$chatId').remove();
      await _root.child('chats/$chatId').remove();
      return null;
    } catch (_) {
      return 'Eliminazione non riuscita.';
    }
  }

  Future<String?> sendChatAttachment({
    required String chatId,
    required String type,
    required String dataBase64,
    required String author,
    required String uid,
  }) async {
    try {
      final label = type == 'image' ? 'Foto' : 'Audio';
      await _root.child('chatMessages/$chatId').push().set({
        'text': '',
        'type': type,
        'data': dataBase64,
        'author': author,
        'authorUid': uid,
        'createdAt': ServerValue.timestamp,
      });
      await _root.child('chats/$chatId').update({
        'lastMessage': label,
        'lastAt': ServerValue.timestamp,
      });
      try {
        final snap = await _root.child('chats/$chatId/members').get();
        final members = snap.value;
        if (members is Map) {
          final others = members.keys.map((e) => e.toString()).where((id) => id != uid).toList();
          await _notifyUsers(others, uid, '$label da $author', label);
        }
      } catch (_) {}
      return null;
    } catch (_) {
      return 'Allegato non inviato. Controlla connessione e dimensione.';
    }
  }

  Stream<List<Map<String, dynamic>>> notifications(String uid) => _notifications(uid).asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _notifications(String uid) {
    return _root.child('notifications/$uid').onValue.map((event) {
      final list = _asList(event.snapshot.value);
      list.sort((a, b) => ((b['createdAt'] as num?) ?? 0)
          .compareTo((a['createdAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<void> markNotificationsRead(String uid) async {
    try {
      final snap = await _root.child('notifications/$uid').get();
      final value = snap.value;
      if (value is! Map) return;
      final updates = <String, Object?>{};
      value.forEach((k, v) {
        if (v is Map && v['read'] != true) updates['$k/read'] = true;
      });
      if (updates.isNotEmpty) {
        await _root.child('notifications/$uid').update(updates);
      }
    } catch (_) {}
  }

  Future<void> _notifyUsers(
      List<String> uids, String fromUid, String title, String body) async {
    for (final id in uids) {
      try {
        await _root.child('notifications/$id').push().set({
          'title': title,
          'body': body,
          'fromUid': fromUid,
          'read': false,
          'createdAt': ServerValue.timestamp,
        });
      } catch (_) {}
    }
  }

  Future<List<Map<String, dynamic>>> _directoryOnce() async {
    try {
      final snap = await _root.child('directory').get();
      return _asList(snap.value);
    } catch (_) {
      return [];
    }
  }

  Future<void> _notifyAllExcept(
      String uid, String title, String body) async {
    final people = await _directoryOnce();
    final ids = people
        .map((e) => (e['id'] ?? '').toString())
        .where((id) => id.isNotEmpty && id != uid)
        .toList();
    await _notifyUsers(ids, uid, title, body);
  }

  Future<void> _notifyApproversExcept(
      String uid, String title, String body) async {
    final people = await _directoryOnce();
    final ids = people
        .where((e) => e['role'] == 'admin' || e['role'] == 'approver')
        .map((e) => (e['id'] ?? '').toString())
        .where((id) => id.isNotEmpty && id != uid)
        .toList();
    await _notifyUsers(ids, uid, title, body);
  }
}
