import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/auth_service.dart';
import '../theme.dart';

const avatarColors = <String, Color>{
  'violet': G4Colors.violet,
  'teal': G4Colors.teal,
  'orange': G4Colors.orange,
  'pink': G4Colors.pink,
  'navy': G4Colors.navy,
};

const avatarSymbols = <String, IconData>{
  'pawn': Icons.sports_esports,
  'chess': Icons.extension,
  'book': Icons.menu_book,
  'music': Icons.music_note,
  'star': Icons.star,
  'fox': Icons.pets,
};

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, this.size = 92});

  final double size;

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    final color = avatarColors[auth.avatarColor] ?? G4Colors.violet;
    final icon = avatarSymbols[auth.avatarSymbol] ?? Icons.sports_esports;
    final name = auth.nickname.trim();
    final initial = name.isEmpty ? 'G' : name.characters.first.toUpperCase();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: size * 0.34),
          Text(initial,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

String _date(int millis) {
  if (millis <= 0) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  return '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class DigitalMemberCard extends StatelessWidget {
  const DigitalMemberCard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    final active = auth.membershipLevel.isNotEmpty &&
        auth.membershipUntil > DateTime.now().millisecondsSinceEpoch;
    final payload = [
      'G4',
      auth.uid,
      auth.email,
      auth.role,
      active ? auth.membershipLevel : 'non-attiva',
      '${auth.membershipUntil}',
    ].join('|');
    return Card(
      color: G4Colors.navy,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TESSERA G4',
                      style: TextStyle(
                          color: G4Colors.teal,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4)),
                  const SizedBox(height: 8),
                  Text(auth.nickname.isEmpty ? 'Socio G4' : auth.nickname,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900)),
                  Text(auth.roleLabel,
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 10),
                  Text(
                    active
                        ? '${auth.membershipLevel} · valida fino al ${_date(auth.membershipUntil)}'
                        : 'Tessera non ancora attiva',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  if (auth.approvedAt > 0)
                    Text('Socio dal ${_date(auth.approvedAt)}',
                        style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: QrImageView(data: payload, size: 104),
            ),
          ],
        ),
      ),
    );
  }
}
