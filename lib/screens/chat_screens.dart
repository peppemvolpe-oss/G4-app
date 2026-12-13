import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  String _title(Map<String, dynamic> chat) {
    final title = (chat['title'] ?? '').toString().trim();
    if (title.isNotEmpty) return title;
    final names = chat['memberNames'];
    if (names is Map) {
      final others = names.entries
          .where((e) => e.key.toString() != AuthService.instance.uid)
          .map((e) => e.value.toString())
          .toList();
      if (others.isNotEmpty) return others.join(', ');
    }
    return 'Chat G4';
  }

  Future<void> _adminChat(BuildContext context) async {
    final auth = AuthService.instance;
    final people = await DataService.instance.directory().first;
    final admins = people
        .where((p) => p['role'] == 'admin' && p['id'] != auth.uid)
        .toList();
    if (!context.mounted) return;
    if (admins.isEmpty) {
      showMessage(context,
          'Amministratore non ancora in rubrica: deve aprire G4 una volta.');
      return;
    }
    final admin = admins.first;
    final error = await DataService.instance.createChat(
      type: 'adminRequest',
      title: 'Chat con amministratore',
      members: {
        auth.uid: auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
        admin['id'].toString():
            (admin['nickname'] ?? 'Amministratore').toString(),
      },
      uid: auth.uid,
    );
    if (context.mounted) {
      showMessage(context, error ?? 'Chat con amministratore creata.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionTitle('Chat',
              subtitle: 'Chat dirette, gruppi e amministratore.'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const NewChatScreen(group: false))),
                icon: const Icon(Icons.person_add),
                label: const Text('Chat diretta'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const NewChatScreen(group: true))),
                icon: const Icon(Icons.group_add),
                label: const Text('Crea gruppo'),
              ),
              OutlinedButton.icon(
                onPressed: () => _adminChat(context),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Chiedi chat con amministratore'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance.myChats(auth.uid),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Ancora nessuna chat.')),
                );
              }
              return Column(
                children: [
                  for (final chat in items)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          chat['type'] == 'group'
                              ? Icons.groups
                              : chat['type'] == 'adminRequest'
                                  ? Icons.admin_panel_settings
                                  : Icons.person,
                          color: G4Colors.teal,
                        ),
                        title: Text(_title(chat),
                            style:
                                const TextStyle(fontWeight: FontWeight.w900)),
                        subtitle: Text(
                            (chat['lastMessage'] ?? '').toString().isEmpty
                                ? 'Nessun messaggio'
                                : chat['lastMessage'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ChatRoomScreen(
                              chatId: chat['id'].toString(),
                              title: _title(chat)),
                        )),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key, required this.group});
  final bool group;
  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _title = TextEditingController();
  final _selected = <String, String>{};

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final auth = AuthService.instance;
    if (_selected.isEmpty) {
      showMessage(context, 'Scegli almeno un socio.');
      return;
    }
    if (widget.group && _title.text.trim().isEmpty) {
      showMessage(context, 'Metti un nome al gruppo.');
      return;
    }
    final members = {
      auth.uid: auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
      ..._selected,
    };
    final error = await DataService.instance.createChat(
      type: widget.group ? 'group' : 'direct',
      title: widget.group ? _title.text : '',
      members: members,
      uid: auth.uid,
    );
    if (!mounted) return;
    if (error == null) Navigator.of(context).pop();
    showMessage(context, error ?? 'Chat creata.');
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      appBar:
          AppBar(title: Text(widget.group ? 'Crea gruppo' : 'Chat diretta')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (widget.group) ...[
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Nome gruppo'),
            ),
            const SizedBox(height: 14),
          ],
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance.directory(),
            builder: (context, snapshot) {
              final people = (snapshot.data ?? [])
                  .where((p) => p['id'] != auth.uid)
                  .toList();
              if (people.isEmpty) {
                return const Text(
                    'Nessun socio in rubrica: devono aprire G4 una volta.');
              }
              return Column(
                children: [
                  for (final person in people)
                    Card(
                      child: CheckboxListTile(
                        value: _selected.containsKey(person['id']),
                        title: Text(
                            (person['nickname'] ?? 'Socio G4').toString(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(person['role'] == 'admin'
                            ? 'Amministratore'
                            : person['role'] == 'approver'
                                ? 'Socio approvatore'
                                : 'Socio approvato'),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              if (!widget.group) _selected.clear();
                              _selected[person['id'].toString()] =
                                  (person['nickname'] ?? 'Socio G4')
                                      .toString();
                            } else {
                              _selected.remove(person['id'].toString());
                            }
                          });
                        },
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _create,
            child: Text(widget.group ? 'Crea gruppo' : 'Crea chat'),
          ),
        ],
      ),
    );
  }
}

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({super.key, required this.chatId, required this.title});
  final String chatId;
  final String title;
  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_text.text.trim().isEmpty) return;
    final auth = AuthService.instance;
    final error = await DataService.instance.sendChatMessage(
      chatId: widget.chatId,
      text: _text.text,
      author: auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
      uid: auth.uid,
    );
    if (!mounted) return;
    if (error == null) _text.clear();
    if (error != null) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: DataService.instance.chatMessages(widget.chatId),
              builder: (context, snapshot) {
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('Scrivi il primo messaggio.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final msg = items[i];
                    final mine = msg['authorUid'] == auth.uid;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: mine ? G4Colors.violet : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!mine)
                              Text((msg['author'] ?? 'Socio G4').toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: G4Colors.teal)),
                            Text((msg['text'] ?? '').toString(),
                                style: TextStyle(
                                    color:
                                        mine ? Colors.white : G4Colors.ink)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      decoration:
                          const InputDecoration(labelText: 'Messaggio'),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _send, child: const Text('Invia')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
