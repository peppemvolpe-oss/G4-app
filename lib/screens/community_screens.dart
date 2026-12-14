import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/member_card.dart';
import 'auth_screens.dart';

class IdeasScreen extends StatefulWidget {
  const IdeasScreen({super.key});

  @override
  State<IdeasScreen> createState() => _IdeasScreenState();
}

class _IdeasScreenState extends State<IdeasScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    final auth = AuthService.instance;
    final error = await DataService.instance.addIdea(
        title, auth.nickname.isEmpty ? 'Socio G4' : auth.nickname, auth.uid);
    if (!mounted) return;
    if (error == null) _controller.clear();
    showMessage(context, error ?? 'Idea aggiunta per tutti i soci.');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SectionTitle('Le nostre idee',
            subtitle:
                'Idee condivise tra soci approvati. Vota le tue preferite.'),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration:
                    const InputDecoration(labelText: 'La tua idea per G4'),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(onPressed: _add, child: const Text('Aggiungi')),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: DataService.instance.ideas(),
          builder: (context, snapshot) {
            final items = [...(snapshot.data ?? [])];
            items.sort((a, b) => ((b['votes'] as num?) ?? 0)
                .compareTo((a['votes'] as num?) ?? 0));
            if (items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Ancora nessuna idea.')),
              );
            }
            return Column(
              children: [
                for (final item in items) _IdeaCard(item: item),
              ],
            );
          },
        ),
      ],
    );
  }
}


class _IdeaCard extends StatefulWidget {
  const _IdeaCard({required this.item});
  final Map<String, dynamic> item;
  @override
  State<_IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends State<_IdeaCard> {
  final _comment = TextEditingController();
  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String get _statusLabel {
    switch ((widget.item['status'] ?? 'proposta').toString()) {
      case 'approvata':
        return 'Approvata';
      case 'fatta':
        return 'Fatta';
      default:
        return 'Proposta';
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final id = item['id'].toString();
    final auth = AuthService.instance;
    return Card(
      child: ExpansionTile(
        title: Text((item['title'] ?? '').toString(),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('di ${(item['author'] ?? 'Socio G4')} · $_statusLabel'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${((item['votes'] as num?) ?? 0).toInt()}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            IconButton(
              icon: const Icon(Icons.favorite, color: G4Colors.pink),
              tooltip: 'Vota',
              onPressed: () async {
                final error =
                    await DataService.instance.voteIdea(id, auth.uid);
                if (context.mounted) {
                  showMessage(context, error ?? 'Voto registrato.');
                }
              },
            ),
          ],
        ),
        children: [
          if (auth.canApprove && !id.startsWith('seed'))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final status in ['proposta', 'approvata', 'fatta'])
                    ChoiceChip(
                      label: Text(status),
                      selected:
                          (item['status'] ?? 'proposta').toString() == status,
                      onSelected: (_) async {
                        final error = await DataService.instance
                            .setIdeaStatus(id, status);
                        if (context.mounted && error != null) {
                          showMessage(context, error);
                        }
                      },
                    ),
                ],
              ),
            ),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance.ideaComments(id),
            builder: (context, snapshot) {
              final comments = snapshot.data ?? [];
              if (comments.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Ancora nessun commento.'),
                );
              }
              return Column(
                children: [
                  for (final c in comments)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.chat_bubble_outline),
                      title: Text((c['text'] ?? '').toString()),
                      subtitle: Text((c['author'] ?? 'Socio G4').toString()),
                    ),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _comment,
                    decoration:
                        const InputDecoration(labelText: 'Scrivi un commento'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    if (_comment.text.trim().isEmpty) return;
                    final error = await DataService.instance.addIdeaComment(
                      ideaId: id,
                      text: _comment.text,
                      author:
                          auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
                      uid: auth.uid,
                    );
                    if (!context.mounted) return;
                    if (error == null) _comment.clear();
                    showMessage(context, error ?? 'Commento aggiunto.');
                  },
                  child: const Text('Invia'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MembershipScreen extends StatefulWidget {
  const MembershipScreen({super.key});

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  String _level = 'Base';
  bool _busy = false;

  static const levels = [
    (
      'Base',
      '15€ / anno',
      'Ingresso al ritrovo, serate e tornei, tessera digitale.'
    ),
    (
      'Sostenitore',
      '25€ / anno',
      'Tutto della Base, priorità agli eventi, badge e tessera fisica.'
    ),
    (
      'Benefattore',
      '50€ / anno',
      'Tutto del Sostenitore, premi speciali e nome nella bacheca dei sostenitori.'
    ),
  ];

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_name.text.trim().isEmpty || _contact.text.trim().isEmpty) {
      showMessage(context, 'Metti nome e un contatto.');
      return;
    }
    setState(() => _busy = true);
    final auth = AuthService.instance;
    final error = await DataService.instance.requestMembership(
      name: _name.text,
      contact: _contact.text,
      level: _level,
      uid: auth.uid,
      email: auth.email,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context,
        error ?? 'Richiesta tessera $_level inviata. Ti ricontattiamo noi.');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SectionTitle('La tua tessera digitale',
            subtitle: 'Mostra il QR in sede: contiene socio, ruolo e scadenza.'),
        const DigitalMemberCard(),
        const SizedBox(height: 18),
        if (AuthService.instance.canApprove) ...[
          const SectionTitle('Richieste tessera da attivare',
              subtitle: 'Solo amministratore e soci approvatori.'),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance.membershipRequests(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Nessuna richiesta tessera in attesa.'),
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    Card(
                      child: ListTile(
                        title: Text(
                            '${item['name'] ?? 'Socio'} — ${item['level'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                        subtitle: Text(
                            '${item['contact'] ?? ''}\n${item['email'] ?? ''}'),
                        isThreeLine: true,
                        trailing: FilledButton(
                          onPressed: () async {
                            final error =
                                await DataService.instance.activateMembership(
                              requestId: item['id'].toString(),
                              uid: (item['uid'] ?? '').toString(),
                              level: (item['level'] ?? 'Base').toString(),
                            );
                            if (context.mounted) {
                              showMessage(
                                  context, error ?? 'Tessera attivata per un anno.');
                            }
                          },
                          child: const Text('Attiva'),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
        ],
        const SectionTitle('Tessere da socio',
            subtitle:
                'Con la tessera sostieni G4 e fai parte della community.'),
        RadioGroup<String>(
          groupValue: _level,
          onChanged: (v) => setState(() => _level = v ?? 'Base'),
          child: Column(
            children: [
              for (final (name, price, text) in levels)
                Card(
                  color:
                      _level == name ? const Color(0xFFFFF1D6) : Colors.white,
                  child: ListTile(
                    title: Text('$name — $price',
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                    subtitle: Text(text),
                    trailing: Radio<String>(value: name),
                    onTap: () => setState(() => _level = name),
                  ),
                ),
            ],
          ),
        ),
        const SectionTitle('Richiedi la tessera'),
        TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nome')),
        const SizedBox(height: 12),
        TextField(
            controller: _contact,
            decoration: const InputDecoration(
                labelText: 'Contatto (telefono o email)')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _busy ? null : _send,
          child: Text(_busy ? 'Invio…' : 'Invia richiesta tessera'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => writeEmail(context,
              subject: 'G4 — richiesta tessera $_level',
              body:
                  'Ciao G4, sono ${_name.text}. Vorrei la tessera $_level. Il mio contatto: ${_contact.text}'),
          child: const Text('Oppure scrivi a g4.grotte@gmail.com'),
        ),
        const SizedBox(height: 18),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Privacy: nome e contatto servono solo per gestire la '
              'tessera e ricontattarti. Li leggono solo amministratore '
              'e soci approvatori, non sono pubblici. Per cancellare i '
              'tuoi dati scrivi a g4.grotte@gmail.com: eliminiamo '
              'richiesta, profilo e dati collegati.',
            ),
          ),
        ),
      ],
    );
  }
}

class FundEventsScreen extends StatefulWidget {
  const FundEventsScreen({super.key});

  @override
  State<FundEventsScreen> createState() => _FundEventsScreenState();
}

class _FundEventsScreenState extends State<FundEventsScreen> {
  final _amount = TextEditingController();
  final _name = TextEditingController();
  final _eventTitle = TextEditingController();
  final _eventWhen = TextEditingController();
  final _eventPlaces = TextEditingController();
  static const goal = 2000.0;

  static const programme = [
    ('Lunedì', 'Scacchi liberi e partite amichevoli', '18:00 – 22:00'),
    ('Martedì', 'Giochi da tavolo e carte', '18:00 – 22:00'),
    ('Mercoledì', 'Club di lettura e manga', '18:00 – 21:00'),
    ('Giovedì', 'Torneo di scacchi lampo', '19:00 – 22:00'),
    ('Venerdì', 'Serata giochi + quiz a squadre', '19:00 – 23:00'),
    ('Sabato', 'Serata amici: giochi, musica e cibo', '18:00 – 23:00'),
    ('Domenica', 'Pomeriggio relax: lettura e disegno', '16:00 – 20:00'),
  ];

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    _eventTitle.dispose();
    _eventWhen.dispose();
    _eventPlaces.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      showMessage(context, 'Metti un importo valido, ad esempio 10.');
      return;
    }
    final error = await DataService.instance.addContribution(
        amount: amount, name: _name.text, uid: AuthService.instance.uid);
    if (!mounted) return;
    if (error == null) {
      _amount.clear();
      _name.clear();
    }
    showMessage(context, error ?? 'Grazie! Contributo registrato.');
  }

  String _fundDate(Map<String, dynamic> item) {
    final t = ((item['createdAt'] as num?) ?? 0).toInt();
    if (t <= 0) return 'data non disponibile';
    final d = DateTime.fromMillisecondsSinceEpoch(t);
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SectionTitle('Raccolta fondi',
            subtitle:
                'G4 cresce con chi lo vive: giochi, libri, manga e locale più bello.'),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: DataService.instance.contributions(),
          builder: (context, snapshot) {
            final items = snapshot.data ?? [];
            final total = items.fold<double>(
                0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
            final now = DateTime.now();
            final monthTotal = items.where((e) {
              final t = ((e['createdAt'] as num?) ?? 0).toInt();
              if (t <= 0) return false;
              final d = DateTime.fromMillisecondsSinceEpoch(t);
              return d.year == now.year && d.month == now.month;
            }).fold<double>(
                0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Raccolti: ${total.toStringAsFixed(0)}€ su 2.000€ · questo mese ${monthTotal.toStringAsFixed(0)}€',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (total / goal).clamp(0, 1),
                          minHeight: 14,
                          borderRadius: BorderRadius.circular(999),
                          color: G4Colors.teal,
                          backgroundColor: const Color(0xFFE8E2F5),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Importo €'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                            labelText: 'Nome (facoltativo)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _add, child: const Text('Registra contributo')),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  const Text('Ancora nessun contributo registrato.')
                else
                  for (final item in items.take(20))
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.volunteer_activism,
                            color: G4Colors.pink),
                        title: Text(
                            '${((item['amount'] as num?) ?? 0).toStringAsFixed(0)}€'),
                        subtitle: Text(
                            '${(item['name'] ?? '').toString().isEmpty ? 'Socio G4' : item['name']} · ${_fundDate(item)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.receipt_long),
                          tooltip: 'Copia ricevuta',
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(
                                text:
                                    'G4 — ricevuta contributo\nImporto: ${((item['amount'] as num?) ?? 0).toStringAsFixed(2)}€\nNome: ${(item['name'] ?? '').toString().isEmpty ? 'Socio G4' : item['name']}\nData: ${_fundDate(item)}\nGrazie per sostenere G4.'));
                            if (context.mounted) {
                              showMessage(context, 'Ricevuta copiata.');
                            }
                          },
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
        const SectionTitle('Prossimi eventi',
            subtitle: 'Eventi veri creati dai soci approvatori.'),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: DataService.instance.events(),
          builder: (context, snapshot) {
            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Nessun evento in programma per ora.'),
              );
            }
            return Column(
              children: [
                for (final item in items)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((item['title'] ?? '').toString(),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w900)),
                          Text((item['when'] ?? '').toString()),
                          StreamBuilder<Map<String, bool>>(
                            stream: DataService.instance
                                .eventRsvps(item['id'].toString()),
                            builder: (context, rsvpSnap) {
                              final rsvps = rsvpSnap.data ?? {};
                              final going =
                                  rsvps[AuthService.instance.uid] == true;
                              final places =
                                  ((item['places'] as num?) ?? 0).toInt();
                              return Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                        '${rsvps.length} partecipanti${places > 0 ? ' su $places posti' : ''}'),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: () async {
                                      final error = await DataService.instance
                                          .toggleRsvp(item['id'].toString(),
                                              AuthService.instance.uid, !going);
                                      if (context.mounted && error != null) {
                                        showMessage(context, error);
                                      }
                                    },
                                    child: Text(
                                        going ? 'Non vengo più' : 'Parteciperò'),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (AuthService.instance.canApprove) ...[
          const SectionTitle('Crea evento',
              subtitle: 'Solo amministratore e soci approvatori.'),
          TextField(
              controller: _eventTitle,
              decoration: const InputDecoration(labelText: 'Titolo evento')),
          const SizedBox(height: 10),
          TextField(
              controller: _eventWhen,
              decoration: const InputDecoration(
                  labelText: 'Quando, ad esempio Venerdì 19 dicembre 19:00')),
          const SizedBox(height: 10),
          TextField(
              controller: _eventPlaces,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Posti, 0 = illimitati')),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              if (_eventTitle.text.trim().isEmpty ||
                  _eventWhen.text.trim().isEmpty) {
                showMessage(context, 'Metti titolo e quando.');
                return;
              }
              final error = await DataService.instance.addEvent(
                title: _eventTitle.text,
                when: _eventWhen.text,
                places: int.tryParse(_eventPlaces.text) ?? 0,
                uid: AuthService.instance.uid,
              );
              if (!context.mounted) return;
              if (error == null) {
                _eventTitle.clear();
                _eventWhen.clear();
                _eventPlaces.clear();
              }
              showMessage(context, error ?? 'Evento creato.');
            },
            child: const Text('Crea evento'),
          ),
          const SizedBox(height: 18),
        ],
        const SectionTitle('Eventi e serate',
            subtitle: 'Il programma settimanale di G4. Ogni sera è diversa.'),
        for (final (day, title, time) in programme)
          Card(
            child: ListTile(
              title: Text('$day — $title',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(time),
            ),
          ),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: MemberAvatar(size: 104)),
        const SizedBox(height: 16),
        Center(
          child: Text(auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ),
        Center(child: Text(auth.email)),
        const SizedBox(height: 12),
        Center(
          child: Wrap(
            spacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.verified, size: 18),
                label: Text(auth.isAdmin
                    ? 'Amministratore'
                    : auth.canApprove
                        ? 'Socio approvatore'
                        : 'Socio approvato'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton.icon(
            onPressed: () => _editProfile(context),
            icon: const Icon(Icons.edit),
            label: const Text('Modifica profilo e avatar'),
          ),
        ),
        const SizedBox(height: 16),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Ruoli G4: amministratore gestisce tutto; socio approvatore '
              'approva richieste e attiva tessere; socio approvato entra '
              'nelle sezioni, propone idee, vota e partecipa agli eventi.',
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (auth.canApprove)
          Card(
            child: ListTile(
              leading: const Icon(Icons.how_to_reg, color: G4Colors.teal),
              title: const Text('Richieste da approvare',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              subtitle: const Text(
                  'Approva soci e nuovi approvatori, come Manuel, B e Alessandro.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RequestsScreen()),
              ),
            ),
          ),
        if (auth.isPeppeAdmin)
          Card(
            child: ListTile(
              leading: const Icon(Icons.admin_panel_settings,
                  color: G4Colors.violet),
              title: const Text('Soci e amministratori',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              subtitle: const Text(
                  'Vedi chi è dentro e rendi socio, approvatore o amministratore.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MembersScreen()),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.mail, color: G4Colors.orange),
            title: const Text('Scrivici: g4.grotte@gmail.com'),
            onTap: () => writeEmail(context),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.privacy_tip, color: G4Colors.violet),
            title: const Text('Privacy e cancellazione dati'),
            subtitle: const Text(
                'Per cancellare profilo e dati scrivi a g4.grotte@gmail.com.'),
            onTap: () => writeEmail(context,
                subject: 'G4 — cancellazione dei miei dati',
                body:
                    'Ciao G4, chiedo la cancellazione del mio profilo e dei miei dati. Email account: ${auth.email}'),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: () => auth.logout(),
          child: const Text('Esci'),
        ),
        const SizedBox(height: 18),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            return Center(
              child: Text(info == null
                  ? 'G4 — Giochi, amici e idee a Grotte'
                  : 'G4 versione ${info.version}+${info.buildNumber}'),
            );
          },
        ),
      ],
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final auth = AuthService.instance;
    final name = TextEditingController(text: auth.nickname);
    var color = auth.avatarColor;
    var symbol = auth.avatarSymbol;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Profilo e avatar'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: name,
                  decoration:
                      const InputDecoration(labelText: 'Nome o nickname'),
                ),
                const SizedBox(height: 16),
                const Text('Colore avatar',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final entry in avatarColors.entries)
                      InkWell(
                        onTap: () => setState(() => color = entry.key),
                        child: CircleAvatar(
                          backgroundColor: entry.value,
                          child: color == entry.key
                              ? const Icon(Icons.check, color: Colors.white)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Simbolo avatar',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final entry in avatarSymbols.entries)
                      ChoiceChip(
                        label: Icon(entry.value, size: 20),
                        selected: symbol == entry.key,
                        onSelected: (_) => setState(() => symbol = entry.key),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Salva'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final error = await auth.updateProfile(
      nickname: name.text,
      avatarColor: color,
      avatarSymbol: symbol,
    );
    if (context.mounted) {
      showMessage(context, error ?? 'Profilo aggiornato.');
    }
  }
}
