import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const g4Email = 'g4.grotte@gmail.com';

Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Non riesco ad aprire il link.')),
    );
  }
}

/// Apre Grotte nell'app mappe nativa del telefono (intent geo:).
/// Se nessuna app mappe risponde, ripiega su Google Maps nel browser.
Future<void> openNativeMap(BuildContext context) async {
  final geo = Uri.parse('geo:0,0?q=${Uri.encodeComponent('Grotte, Agrigento')}');
  var ok = false;
  try {
    ok = await launchUrl(geo, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    await openLink(context,
        'https://www.google.com/maps/search/?api=1&query=Grotte%2C+Agrigento');
  }
}

Future<void> writeEmail(BuildContext context,
    {String subject = 'G4 — Grotte', String body = ''}) {
  final url =
      'mailto:$g4Email?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
  return openLink(context, url);
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? subtitle;
  const SectionTitle(this.text, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(subtitle!, style: const TextStyle(fontSize: 15)),
            ),
        ],
      ),
    );
  }
}
