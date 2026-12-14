import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});
  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  bool _showArchived = false;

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

  Future<void> _chatOptions(Map<String, dynamic> chat, bool archived) async {
    final auth = AuthService.instance;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(archived ? Icons.unarchive : Icons.archive),
            title: Text(archived ? 'Ripristina chat' : 'Archivia chat'),
            onTap: () => Navigator.pop(context, 'archive'),
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Elimina chat per tutti',
                style: TextStyle(color: Colors.red)),
            onTap: () => Navigator.pop(context, 'delete'),
          ),
        ]),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'archive') {
      final error = await DataService.instance
          .archiveChat(chat['id'].toString(), auth.uid, !archived);
      if (mounted) {
        showMessage(
            context, error ?? (archived ? 'Chat ripristinata.' : 'Chat archiviata.'));
      }
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminare la chat?'),
          content: const Text(
              'La chat e tutti i messaggi verranno eliminati per tutti i partecipanti.'),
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
      if (ok != true || !mounted) return;
      final error =
          await DataService.instance.deleteChat(chat['id'].toString());
      if (mounted) showMessage(context, error ?? 'Chat eliminata.');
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
              OutlinedButton.icon(
                onPressed: () => setState(() => _showArchived = !_showArchived),
                icon: Icon(_showArchived ? Icons.chat : Icons.archive),
                label: Text(_showArchived ? 'Chat attive' : 'Archiviate'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance.myChats(auth.uid),
            builder: (context, snapshot) {
              final all = snapshot.data ?? [];
              final items = all.where((chat) {
                final archivedBy = chat['archivedBy'];
                final archived =
                    archivedBy is Map && archivedBy[auth.uid] == true;
                return archived == _showArchived;
              }).toList();
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                      child: Text(_showArchived
                          ? 'Nessuna chat archiviata.'
                          : 'Ancora nessuna chat.')),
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
                        trailing: IconButton(
                          icon: const Icon(Icons.more_vert),
                          onPressed: () => _chatOptions(chat, _showArchived),
                        ),
                        onLongPress: () => _chatOptions(chat, _showArchived),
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
  void initState() {
    super.initState();
    if (AuthService.instance.canApprove) {
      DataService.instance.syncDirectoryFromUsers();
    }
  }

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
  final _picker = ImagePicker();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  bool _emojiOpen = false;
  bool _recording = false;
  String? _playingId;

  static const _emojis = [
    '😀','😂','😍','😎','🤔','😴','😭','😡','👍','👏','🙏','💪',
    '❤️','🔥','🎉','🎲','♟️','🦊','🍕','🍺','☕','🎮','🎵','⭐',
    '😅','😉','😋','🤩','🥳','😱','🤯','👀','💡','🏆','🎯','🚀',
  ];

  @override
  void dispose() {
    _text.dispose();
    _recorder.dispose();
    _player.dispose();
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

  Future<void> _sendBytes(String type, List<int> bytes) async {
    if (bytes.length > 900000) {
      if (mounted) {
        showMessage(context,
            'File troppo grande: usa una foto o un audio più piccolo di circa 900 KB.');
      }
      return;
    }
    final auth = AuthService.instance;
    final error = await DataService.instance.sendChatAttachment(
      chatId: widget.chatId,
      type: type,
      dataBase64: base64Encode(bytes),
      author: auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
      uid: auth.uid,
    );
    if (mounted && error != null) showMessage(context, error);
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
        source: source, maxWidth: 1280, imageQuality: 70);
    if (file == null) return;
    await _sendBytes('image', await file.readAsBytes());
  }

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes != null) await _sendBytes('audio', bytes);
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _recorder.stop();
      setState(() => _recording = false);
      if (path != null) {
        await _sendBytes('audio', await File(path).readAsBytes());
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        showMessage(context, 'Serve il permesso microfono per i vocali.');
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/g4-vocale-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path);
    setState(() => _recording = true);
  }

  Future<void> _attachMenu() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Foto dalla galleria'),
              onTap: () => Navigator.pop(context, 'gallery')),
          ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Scatta foto'),
              onTap: () => Navigator.pop(context, 'camera')),
          ListTile(
              leading: const Icon(Icons.audio_file),
              title: const Text('Audio dal telefono'),
              onTap: () => Navigator.pop(context, 'audio')),
          ListTile(
              leading: const Icon(Icons.mic),
              title: const Text('Registra vocale'),
              onTap: () => Navigator.pop(context, 'record')),
        ]),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'gallery') await _pickImage(ImageSource.gallery);
    if (action == 'camera') await _pickImage(ImageSource.camera);
    if (action == 'audio') await _pickAudio();
    if (action == 'record') await _toggleRecord();
  }

  Future<void> _playAudio(Map<String, dynamic> msg) async {
    final id = msg['id'].toString();
    if (_playingId == id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }
    try {
      final bytes = base64Decode((msg['data'] ?? '').toString());
      await _player.play(BytesSource(bytes));
      setState(() => _playingId = id);
      _player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playingId = null);
      });
    } catch (_) {
      if (mounted) showMessage(context, 'Audio non riproducibile.');
    }
  }

  Widget _messageBody(Map<String, dynamic> msg, bool mine) {
    final type = (msg['type'] ?? 'text').toString();
    if (type == 'image') {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            base64Decode((msg['data'] ?? '').toString()),
            width: 240,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {
        return const Text('Foto non leggibile');
      }
    }
    if (type == 'audio') {
      final playing = _playingId == msg['id'].toString();
      return Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          onPressed: () => _playAudio(msg),
          icon: Icon(playing ? Icons.stop : Icons.play_arrow,
              color: mine ? Colors.white : G4Colors.violet),
        ),
        Text('Messaggio audio',
            style: TextStyle(color: mine ? Colors.white : G4Colors.ink)),
      ]);
    }
    return Text((msg['text'] ?? '').toString(),
        style: TextStyle(color: mine ? Colors.white : G4Colors.ink));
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
                            _messageBody(msg, mine),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_emojiOpen)
            SizedBox(
              height: 170,
              child: GridView.count(
                crossAxisCount: 8,
                children: [
                  for (final emoji in _emojis)
                    InkWell(
                      onTap: () {
                        _text.text += emoji;
                        _text.selection = TextSelection.collapsed(
                            offset: _text.text.length);
                      },
                      child: Center(
                          child: Text(emoji,
                              style: const TextStyle(fontSize: 26))),
                    ),
                ],
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Emoji',
                    onPressed: () =>
                        setState(() => _emojiOpen = !_emojiOpen),
                    icon: const Icon(Icons.emoji_emotions),
                  ),
                  IconButton(
                    tooltip: 'Allega foto o audio',
                    onPressed: _attachMenu,
                    icon: const Icon(Icons.attach_file),
                  ),
                  if (_recording)
                    IconButton(
                      tooltip: 'Ferma e invia vocale',
                      onPressed: _toggleRecord,
                      icon: const Icon(Icons.stop_circle, color: Colors.red),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      decoration: InputDecoration(
                          labelText: _recording
                              ? 'Registrazione in corso…'
                              : 'Messaggio'),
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
