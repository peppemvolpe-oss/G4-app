import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DataService.instance
          .markNotificationsRead(AuthService.instance.uid);
    });
  }

  String _when(Object? value) {
    final ms = (value as num?)?.toInt();
    if (ms == null) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifiche')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream:
            DataService.instance.notifications(AuthService.instance.uid),
        builder: (context, snap) {
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nessuna notifica per ora.\nQui arrivano avvisi per idee, eventi, chat e richieste.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final n = items[i];
              final unread = n['read'] != true;
              return Card(
                child: ListTile(
                  leading: Icon(
                    unread
                        ? Icons.notifications_active
                        : Icons.notifications_none,
                  ),
                  title: Text((n['title'] ?? 'G4').toString(),
                      style: TextStyle(
                          fontWeight:
                              unread ? FontWeight.w900 : FontWeight.w600)),
                  subtitle: Text((n['body'] ?? '').toString()),
                  trailing: Text(_when(n['createdAt'])),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
