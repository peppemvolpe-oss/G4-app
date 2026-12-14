import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/g4_logo.dart';

/// Schermata per chi non e' ancora approvato: presentazione minima,
/// accesso e richiesta di accesso. Niente sezioni dell'app.
class GateScreen extends StatefulWidget {
  const GateScreen({super.key});

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen> {
  bool _requestMode = false;
  bool _busy = false;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Metti email e password.');
      return;
    }
    if (_requestMode && _name.text.trim().isEmpty) {
      showMessage(context, 'Metti nome o nickname.');
      return;
    }
    setState(() => _busy = true);
    final auth = AuthService.instance;
    final error = _requestMode
        ? await auth.requestAccess(
            email: _email.text,
            password: _password.text,
            nickname: _name.text,
            reason: _reason.text,
          )
        : await auth.login(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Center(child: G4Logo(size: 120)),
            const SizedBox(height: 16),
            const Center(
              child: Text('G4',
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
            ),
            const Center(
              child: Text('Giochi, amici e idee a Grotte',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            const Text(
              'G4 è il ritrovo dei giovani a Grotte: scacchi, giochi, '
              'libri, manga e amici. L’app è ad accesso approvato: '
              'richiedi l’accesso e, quando un socio ti approva, entri '
              'in tutte le sezioni.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (auth.isPending) ...[
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Icon(Icons.hourglass_top,
                          size: 40, color: G4Colors.orange),
                      SizedBox(height: 10),
                      Text('In attesa di approvazione',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w900)),
                      SizedBox(height: 8),
                      Text(
                        'La tua richiesta è arrivata. Appena Peppe o un '
                        'socio approvatore la approva, questa schermata '
                        'si apre da sola sulle sezioni di G4.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => auth.logout(),
                child: const Text('Esci'),
              ),
            ] else if (auth.isRejected) ...[
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Icon(Icons.block, size: 40, color: G4Colors.pink),
                      SizedBox(height: 10),
                      Text('Richiesta non approvata',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w900)),
                      SizedBox(height: 8),
                      Text(
                        'Per ora non puoi entrare nell’app. Se pensi sia '
                        'un errore, scrivici a g4.grotte@gmail.com.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => auth.logout(),
                child: const Text('Esci'),
              ),
            ] else ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Accedi')),
                  ButtonSegment(value: true, label: Text('Richiedi accesso')),
                ],
                selected: {_requestMode},
                onSelectionChanged: (s) =>
                    setState(() => _requestMode = s.first),
              ),
              const SizedBox(height: 16),
              if (_requestMode) ...[
                TextField(
                  controller: _name,
                  decoration:
                      const InputDecoration(labelText: 'Nome o nickname'),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              if (_requestMode) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _reason,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Perché vuoi entrare? (facoltativo)',
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy
                    ? 'Un attimo…'
                    : _requestMode
                        ? 'Invia richiesta di accesso'
                        : 'Accedi'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    writeEmail(context, subject: 'G4 — richiesta di accesso'),
                child: const Text('Scrivici: g4.grotte@gmail.com'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Richieste in attesa: solo amministratore e soci approvatori.
class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  Future<void> _decide(BuildContext context, String uid,
      {required bool approve, bool asApprover = false}) async {
    final error = await AuthService.instance
        .decideRequest(uid, approve: approve, asApprover: asApprover);
    if (!context.mounted) return;
    showMessage(context,
        error ?? (approve ? 'Richiesta approvata.' : 'Richiesta rifiutata.'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Richieste da approvare')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: AuthService.instance.pendingRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Non riesco a leggere le richieste. Controlla connessione e regole Firebase.'),
              ),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('Nessuna richiesta in attesa.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              final uid = item['uid'].toString();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((item['nickname'] ?? 'Senza nome').toString(),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      Text((item['email'] ?? '').toString()),
                      if ((item['reason'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(item['reason'].toString()),
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: () =>
                                _decide(context, uid, approve: true),
                            child: const Text('Approva socio'),
                          ),
                          FilledButton.tonal(
                            onPressed: () => _decide(context, uid,
                                approve: true, asApprover: true),
                            child: const Text('Approva approvatore'),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                _decide(context, uid, approve: false),
                            child: const Text('Rifiuta'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


/// Soci e amministratori: visibile solo all'amministratore.
/// Da qui si promuove o si degrada chi e' gia' dentro l'app.
class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});
  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  bool _showRemoved = false;

  String _roleLabel(Map<String, dynamic> m) {
    if (m['status'] == 'pending') return 'In attesa';
    if (m['status'] == 'rejected') return 'Rifiutato';
    if (m['role'] == 'admin') return 'Amministratore';
    if (m['role'] == 'approver') return 'Socio approvatore';
    return 'Socio';
  }

  Future<void> _setRole(BuildContext context, Map<String, dynamic> m,
      String role, String label,
      {String status = 'approved'}) async {
    final error = await AuthService.instance
        .setMemberRole(m['uid'].toString(), role: role, status: status);
    if (!context.mounted) return;
    showMessage(context,
        error ?? '${m['nickname'] ?? m['email']} ora è $label.');
  }

  Future<void> _delete(
      BuildContext context, Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminare definitivamente?'),
        content: Text(
            '${m['nickname'] ?? m['email']} sparirà dall’elenco soci. Se accede di nuovo, dovrà richiedere l’accesso da capo.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annulla')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Elimina')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error =
        await AuthService.instance.deleteMember(m['uid'].toString());
    if (!context.mounted) return;
    showMessage(context, error ?? 'Account eliminato dall’app.');
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Soci e amministratori')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: auth.allMembers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Non riesco a leggere i soci. Controlla connessione e regole Firebase.'),
              ),
            );
          }
          final all = snapshot.data ?? [];
          final items = all
              .where((m) => _showRemoved || m['status'] != 'rejected')
              .toList();
          return Column(children: [
            SwitchListTile(
              title: const Text('Mostra rimossi'),
              subtitle: const Text(
                  'Gli account revocati restano nascosti finché non li elimini.'),
              value: _showRemoved,
              onChanged: (v) => setState(() => _showRemoved = v),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Nessun registrato.'))
                  : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final m = items[i];
              final isSelf = m['uid'] == auth.uid;
              final protected = isSelf ||
                  AuthService.adminEmails
                      .contains((m['email'] ?? '').toString().toLowerCase());
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(
                              (m['nickname'] ?? 'Senza nome').toString(),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w900)),
                        ),
                        Chip(label: Text(_roleLabel(m))),
                      ]),
                      Text((m['email'] ?? '').toString()),
                      if (!protected) ...[
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          if (m['role'] != 'admin' ||
                              m['status'] != 'approved')
                            FilledButton(
                              onPressed: () => _setRole(
                                  context, m, 'admin', 'amministratore'),
                              child: const Text('Rendi amministratore'),
                            ),
                          if (m['role'] != 'approver' ||
                              m['status'] != 'approved')
                            FilledButton.tonal(
                              onPressed: () => _setRole(
                                  context, m, 'approver', 'socio approvatore'),
                              child: const Text('Rendi approvatore'),
                            ),
                          if (m['role'] != 'member' ||
                              m['status'] != 'approved')
                            OutlinedButton(
                              onPressed: () =>
                                  _setRole(context, m, 'member', 'socio'),
                              child: const Text('Rendi socio'),
                            ),
                          if (m['status'] == 'approved')
                            OutlinedButton(
                              onPressed: () => _setRole(
                                  context, m, 'member', 'fuori dall’app',
                                  status: 'rejected'),
                              child: const Text('Revoca accesso'),
                            ),
                          OutlinedButton.icon(
                            onPressed: () => _delete(context, m),
                            icon: const Icon(Icons.delete_forever,
                                color: Colors.red),
                            label: const Text('Elimina definitivamente',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
              );
            },
                  ),
            ),
          ]);
        },
      ),
    );
  }
}
