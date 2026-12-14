import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accesso G4 ad approvazione.
///
/// Registrarsi crea una richiesta in attesa: dentro l'app entra solo
/// chi e' approvato. Peppe (peppevolpe@outlook.com) e la mail del
/// locale (g4.grotte@gmail.com) sono amministratori dall'inizio.
/// I soci fondatori approvati diventano approvatori e possono
/// approvare le nuove richieste.
class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._();
  AuthService._();

  static const adminEmails = {'peppevolpe@outlook.com', 'g4.grotte@gmail.com'};
  static String? initErrorCode;

  User? _user;
  Map<String, dynamic>? _profile;
  String _nickname = '';
  bool _profileLoaded = false;
  StreamSubscription<DatabaseEvent>? _profileSub;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get profileLoaded => _profileLoaded;
  String get email => _user?.email ?? '';
  String get uid => _user?.uid ?? '';
  bool get isAdminEmail => adminEmails.contains(email.toLowerCase());

  String get status {
    if (_user == null) return 'signed-out';
    if (isAdminEmail) return 'approved';
    return (_profile?['status'] as String?) ?? 'pending';
  }

  String get role {
    if (isAdminEmail) return 'admin';
    return (_profile?['role'] as String?) ?? 'member';
  }

  bool get isApproved => _user != null && status == 'approved';
  bool get isPending => _user != null && status == 'pending';
  bool get isRejected => _user != null && status == 'rejected';
  bool get isAdmin => isApproved && role == 'admin';
  /// Solo Peppe, con il suo account personale, gestisce i ruoli.
  bool get isPeppeAdmin =>
      isApproved && email.toLowerCase() == 'peppevolpe@outlook.com';
  bool get canApprove => isApproved && (role == 'admin' || role == 'approver');

  String get roleLabel => isAdmin
      ? 'Amministratore'
      : canApprove
          ? 'Socio approvatore'
          : 'Socio approvato';
  String get avatarColor => (_profile?['avatarColor'] as String?) ?? 'violet';
  String get avatarSymbol => (_profile?['avatarSymbol'] as String?) ?? 'pawn';
  String get membershipLevel =>
      (_profile?['membershipLevel'] as String?) ?? '';
  int get membershipUntil =>
      ((_profile?['membershipUntil'] as num?) ?? 0).toInt();
  int get approvedAt => ((_profile?['approvedAt'] as num?) ?? 0).toInt();

  Future<void> _syncDirectory() async {
    if (_user == null || !isApproved) return;
    try {
      await FirebaseDatabase.instance.ref('g4/directory/${_user!.uid}').set({
        'nickname': nickname.isEmpty ? 'Socio G4' : nickname,
        'role': role,
        'avatarColor': avatarColor,
        'avatarSymbol': avatarSymbol,
      });
    } catch (_) {}
  }

  Future<String?> updateProfile({
    required String nickname,
    required String avatarColor,
    required String avatarSymbol,
  }) async {
    if (_user == null) return 'Accedi prima.';
    try {
      await _usersRef.child(_user!.uid).update({
        'nickname': nickname.trim(),
        'avatarColor': avatarColor,
        'avatarSymbol': avatarSymbol,
      });
      await setNickname(nickname);
      return null;
    } catch (_) {
      return 'Profilo non salvato. Controlla la connessione.';
    }
  }

  String get nickname {
    final fromProfile = (_profile?['nickname'] as String?) ?? '';
    if (fromProfile.isNotEmpty) return fromProfile;
    if (_nickname.isNotEmpty) return _nickname;
    return _user?.displayName ?? '';
  }

  DatabaseReference get _usersRef => FirebaseDatabase.instance.ref('g4/users');

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _nickname = prefs.getString('g4_nickname') ?? '';
    try {
      _user = FirebaseAuth.instance.currentUser;
      FirebaseAuth.instance.authStateChanges().listen((u) {
        _user = u;
        _watchProfile();
        notifyListeners();
      });
      _watchProfile();
    } catch (_) {
      _user = null;
      _profileLoaded = true;
    }
    notifyListeners();
  }

  void _watchProfile() {
    _profileSub?.cancel();
    _profile = null;
    _profileLoaded = _user == null;
    if (_user == null) return;
    _profileSub = _usersRef.child(_user!.uid).onValue.listen((event) {
      final value = event.snapshot.value;
      _profile =
          value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : null;
      _profileLoaded = true;
      _syncDirectory();
      notifyListeners();
    }, onError: (_) {
      _profileLoaded = true;
      notifyListeners();
    });
  }

  Future<void> _ensureProfile(
      {String nickname = '', String reason = ''}) async {
    if (_user == null) return;
    try {
      final ref = _usersRef.child(_user!.uid);
      final snap = await ref.get();
      if (snap.exists) return;
      await ref.set({
        'email': email.toLowerCase(),
        'nickname': nickname.trim().isNotEmpty
            ? nickname.trim()
            : (_user!.displayName ?? ''),
        'status': isAdminEmail ? 'approved' : 'pending',
        'role': isAdminEmail ? 'admin' : 'member',
        'reason': reason.trim(),
        'requestedAt': ServerValue.timestamp,
        if (isAdminEmail) 'approvedBy': 'admin-iniziale',
        if (isAdminEmail) 'approvedAt': ServerValue.timestamp,
      });
    } catch (_) {
      // Senza rete il profilo si crea al primo accesso online.
    }
  }

  Future<void> setNickname(String value) async {
    _nickname = value.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('g4_nickname', _nickname);
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      _user = cred.user;
      await _ensureProfile();
      _watchProfile();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Accesso non riuscito. Controlla la connessione e riprova.';
    }
  }

  /// Registrazione = richiesta di accesso, in attesa di approvazione.
  Future<String?> requestAccess({
    required String email,
    required String password,
    required String nickname,
    String reason = '',
  }) async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      _user = cred.user;
      if (nickname.trim().isNotEmpty) {
        await _user?.updateDisplayName(nickname.trim());
        await setNickname(nickname);
      }
      await _ensureProfile(nickname: nickname, reason: reason);
      _watchProfile();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Richiesta non riuscita. Controlla la connessione e riprova.';
    }
  }

  /// Elenco richieste in attesa: solo soci approvatori/amministratore.
  Stream<List<Map<String, dynamic>>> pendingRequests() {
    return _usersRef
        .orderByChild('status')
        .equalTo('pending')
        .onValue
        .map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <Map<String, dynamic>>[];
      final list = <Map<String, dynamic>>[];
      value.forEach((k, v) {
        if (v is Map) {
          final item = v.map((kk, vv) => MapEntry(kk.toString(), vv));
          item['uid'] = k.toString();
          list.add(item);
        }
      });
      list.sort((a, b) => ((a['requestedAt'] as num?) ?? 0)
          .compareTo((b['requestedAt'] as num?) ?? 0));
      return list;
    });
  }

  Future<String?> decideRequest(String targetUid,
      {required bool approve, bool asApprover = false}) async {
    if (!canApprove) return 'Solo i soci approvatori possono farlo.';
    try {
      await _usersRef.child(targetUid).update({
        'status': approve ? 'approved' : 'rejected',
        'role': approve ? (asApprover ? 'approver' : 'member') : 'member',
        'approvedBy': email.toLowerCase(),
        'approvedAt': ServerValue.timestamp,
      });
      return null;
    } catch (_) {
      return 'Non riuscito. Controlla la connessione e riprova.';
    }
  }

  /// Tutti i registrati: solo amministratore e approvatori possono
  /// leggerli dalle regole Firebase.
  Stream<List<Map<String, dynamic>>> allMembers() =>
      _allMembers().asBroadcastStream();

  Stream<List<Map<String, dynamic>>> _allMembers() {
    return _usersRef.onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <Map<String, dynamic>>[];
      final list = <Map<String, dynamic>>[];
      value.forEach((k, v) {
        if (v is Map) {
          final item = v.map((kk, vv) => MapEntry(kk.toString(), vv));
          item['uid'] = k.toString();
          list.add(item);
        }
      });
      int rank(Map<String, dynamic> m) {
        if (m['role'] == 'admin') return 0;
        if (m['role'] == 'approver') return 1;
        if (m['status'] == 'approved') return 2;
        if (m['status'] == 'pending') return 3;
        return 4;
      }
      list.sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        if (r != 0) return r;
        return (a['nickname'] ?? a['email'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['nickname'] ?? b['email'] ?? '').toString().toLowerCase());
      });
      return list;
    });
  }

  /// Cambia ruolo e stato di un socio. Solo l'amministratore.
  Future<String?> setMemberRole(String targetUid,
      {required String role, String status = 'approved'}) async {
    if (!isPeppeAdmin) return 'Solo Peppe può cambiare i ruoli.';
    if (targetUid == uid) return 'Non puoi cambiare il tuo ruolo.';
    try {
      await _usersRef.child(targetUid).update({
        'role': role,
        'status': status,
        'roleChangedBy': email.toLowerCase(),
        'roleChangedAt': ServerValue.timestamp,
      });
      try {
        await FirebaseDatabase.instance
            .ref('g4/directory/$targetUid/role')
            .set(role);
      } catch (_) {}
      return null;
    } catch (_) {
      return 'Cambio ruolo non riuscito. Controlla la connessione.';
    }
  }

  /// Elimina definitivamente il profilo dall'app. Solo Peppe.
  /// L'account di accesso Firebase resta, ma senza profilo rientra
  /// come nuova richiesta in attesa se accede di nuovo.
  Future<String?> deleteMember(String targetUid) async {
    if (!isPeppeAdmin) return 'Solo Peppe può eliminare i soci.';
    if (targetUid == uid) return 'Non puoi eliminare te stesso.';
    try {
      await _usersRef.child(targetUid).remove();
      try {
        await FirebaseDatabase.instance.ref('g4/directory/$targetUid').remove();
      } catch (_) {}
      try {
        await FirebaseDatabase.instance
            .ref('g4/notifications/$targetUid')
            .remove();
      } catch (_) {}
      return null;
    } catch (_) {
      return 'Eliminazione non riuscita. Controlla la connessione.';
    }
  }

  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    _user = null;
    _profile = null;
    _profileLoaded = true;
    notifyListeners();
  }

  String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Email non valida.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email o password non corrette.';
      case 'email-already-in-use':
        return 'Questa email è già registrata: prova ad accedere.';
      case 'weak-password':
        return 'Password troppo debole: almeno 6 caratteri.';
      case 'network-request-failed':
        return 'Nessuna connessione. Riprova quando sei online.';
      default:
        return 'Qualcosa è andato storto ($code). Riprova.';
    }
  }
}
