import 'package:flutter/material.dart';
import '../theme.dart';

/// Logo G4 disegnato con forme e testo: G turchese, 4 arancione,
/// striscia a scacchiera e quattro puntini per i fondatori.
class G4Logo extends StatelessWidget {
  final double size;
  const G4Logo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: G4Colors.navy,
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: size * 0.18),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: size * 0.52,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                  children: const [
                    TextSpan(text: 'G', style: TextStyle(color: G4Colors.teal)),
                    TextSpan(
                        text: '4', style: TextStyle(color: G4Colors.orange)),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: size * 0.16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final c in [
                  G4Colors.teal,
                  G4Colors.orange,
                  G4Colors.pink,
                  G4Colors.yellow
                ])
                  Container(
                    width: size * 0.07,
                    height: size * 0.07,
                    margin: EdgeInsets.symmetric(horizontal: size * 0.025),
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: size * 0.12,
            child: Row(
              children: [
                for (var i = 0; i < 8; i++)
                  Expanded(
                    child: Container(
                      color: i.isEven ? Colors.white : const Color(0xFF3C286E),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
