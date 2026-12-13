import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/g4_logo.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: G4Logo(size: 110)),
        const SizedBox(height: 14),
        const Center(
          child: Text('Il posto dove stare bene insieme.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text('Giochi, amici e idee a Grotte',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        const Text(
          'A Grotte mancava un posto tranquillo dove incontrarsi, giocare '
          'a scacchi e a giochi da tavolo, leggere un manga o un libro, '
          'ascoltare buona musica e conoscere persone nuove. G4 è nato '
          'così: un ritrovo aperto, semplice e accogliente, fatto dai '
          'giovani per i giovani.',
        ),
        const SectionTitle('Dove siamo',
            subtitle: 'Posizione approssimativa — Grotte (AG), Sicilia.'),
        const _MapCard(),
        const SectionTitle('Novità in arrivo'),
        const _NewsCard('NUOVO',
            'Torneo di scacchi lampo ogni giovedì sera: partite veloci, classifica e premio per il vincitore della serata.'),
        const _NewsCard('NUOVO',
            'Scaffale manga in crescita: porta un manga che hai già letto e scambialo con uno nuovo.'),
        const _NewsCard('IN ARRIVO',
            'Serata quiz a squadre: domande su giochi, film, musica e Agrigento. Forma la tua squadra!'),
        const _NewsCard('IN ARRIVO',
            'Angolo disegno: matite, pennini e fogli sempre pronti per chi ama disegnare.'),
        const SectionTitle('Perché G4?'),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'G come Grotte e Giochi. 4 come i quattro fondatori: '
              'Giuseppe, Manuel, B e Alessandro. E g4 è una mossa degli '
              'scacchi, strana e coraggiosa: non è la mossa che fanno '
              'tutti, è quella di chi vuole scompigliare la partita. '
              'Come noi.',
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => writeEmail(context),
            child: const Text('Scrivici: g4.grotte@gmail.com'),
          ),
        ),
      ],
    );
  }
}

class _NewsCard extends StatelessWidget {
  final String badge;
  final String text;
  const _NewsCard(this.badge, this.text);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Chip(
          label: Text(badge, style: const TextStyle(fontSize: 11)),
          backgroundColor: G4Colors.yellow,
        ),
        title: Text(text),
      ),
    );
  }
}

/// Mappa approssimativa disegnata nell'app, con pulsante per aprirla
/// nelle mappe del telefono. Nessun indirizzo preciso.
class _MapCard extends StatelessWidget {
  const _MapCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: CustomPaint(
              painter: _MapPainter(),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on, size: 52, color: G4Colors.pink),
                    Chip(label: Text('G4 — Grotte (AG)')),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                      'Siamo a Grotte, in provincia di Agrigento. Per l’indirizzo preciso scrivici o passa a trovarci.'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => openLink(context,
                      'https://www.openstreetmap.org/search?query=Grotte%2C%20Agrigento'),
                  child: const Text('Apri mappa'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFDFF3E4);
    canvas.drawRect(Offset.zero & size, bg);
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.75),
        Offset(size.width, size.height * 0.3), road);
    canvas.drawLine(Offset(size.width * 0.25, 0),
        Offset(size.width * 0.6, size.height), road);
    canvas.drawLine(Offset(0, size.height * 0.25),
        Offset(size.width, size.height * 0.85), road);
    final block = Paint()..color = const Color(0xFFFFE3B3);
    for (final rect in [
      Rect.fromLTWH(size.width * 0.08, size.height * 0.08, 70, 44),
      Rect.fromLTWH(size.width * 0.68, size.height * 0.1, 84, 50),
      Rect.fromLTWH(size.width * 0.12, size.height * 0.62, 76, 46),
      Rect.fromLTWH(size.width * 0.72, size.height * 0.64, 70, 44),
    ]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)), block);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AreasScreen extends StatelessWidget {
  const AreasScreen({super.key});

  static const areas = [
    (
      '🎲',
      'Area Giochi',
      'Scacchi, dama, giochi da tavolo, carte e tornei. Tavoli sempre pronti e avversari sempre disponibili.',
      ['Scacchi', 'Tornei', 'Giochi da tavolo', 'Carte']
    ),
    (
      '🍕',
      'Area Cibo',
      'Snack, bevande e merende da condividere tra una partita e l’altra.',
      ['Snack', 'Bevande', 'Merende', 'Serate a tema']
    ),
    (
      '🤝',
      'Area Amici',
      'Il cuore di G4: conoscere gente nuova, formare squadre, organizzare serate e fare gruppo.',
      ['Community', 'Serate', 'Squadre', 'Nuovi amici']
    ),
    (
      '📖',
      'Area Lettura',
      'Un angolo tranquillo con poltrone e luce calda, per leggere in pace o chiacchierare a voce bassa.',
      ['Relax', 'Silenzio', 'Poltrone']
    ),
    (
      '📚',
      'Area Libri',
      'Libri da sfogliare, consigliare e scambiare. Fantasy, avventura, fumetti e storie da scoprire.',
      ['Fantasy', 'Avventura', 'Scambio libri', 'Consigli']
    ),
    (
      '🎌',
      'Area Manga',
      'Manga, anime e disegno: lo scaffale dei fan, le serie da consigliare e lo spazio per chi disegna.',
      ['Manga', 'Anime', 'Disegno', 'Cosplay']
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SectionTitle('Le aree di G4',
            subtitle: 'Sei aree, sei modi di stare insieme.'),
        for (final (emoji, title, text, tags) in areas)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$emoji $title',
                      style: const TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(text),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final t in tags) Chip(label: Text(t))],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
