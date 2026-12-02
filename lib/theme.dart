import 'package:material_ui/material_ui.dart';

const accent = Color(0xffffbc53);
const background = Color(0xff111318);
const surface = Color(0xff1b1e25);
const muted = Color(0xffa5adbc);

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = 18});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xff303642)),
      ),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
  }
}

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator(semanticsLabel: 'Loading')),
  );
}

class MessagePanel extends StatelessWidget {
  const MessagePanel({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        if (onRetry != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ],
    ),
  );
}

class SeasonHero extends StatelessWidget {
  const SeasonHero({
    super.key, required this.year, required this.demo, required this.raceCount,
  });

  final int year;
  final bool demo;
  final int raceCount;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff1a212b), Color(0xff392c22)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _CircuitLines())),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(demo ? 'OFFLINE DEMO' : 'FORMULA 1 CALENDAR',
                    style: const TextStyle(
                      color: accent, letterSpacing: 1.6, fontSize: 11,
                      fontWeight: FontWeight.w800,
                    )),
                  const SizedBox(height: 10),
                  Text(demo ? 'Sample weekend' : '$year\nSeason',
                    style: const TextStyle(
                      fontSize: 40, height: 1.0, fontWeight: FontWeight.w800,
                      letterSpacing: -1.2, color: Color(0xfff7f2e9),
                    )),
                  const SizedBox(height: 12),
                  Text(
                    demo ? 'Fictional race and championship data'
                        : raceCount == 0 ? 'Race results and driver comparisons'
                            : '$raceCount Grands Prix',
                    style: const TextStyle(color: Color(0xffded7cb)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircuitLines extends CustomPainter {
  const _CircuitLines();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .68, size.height * .14)
      ..cubicTo(size.width * .82, size.height * -.02,
          size.width * .96, size.height * .12, size.width * .92, size.height * .34)
      ..lineTo(size.width * .79, size.height * .62)
      ..quadraticBezierTo(size.width * .71, size.height * .83,
          size.width * .92, size.height * .93)
      ..lineTo(size.width * 1.05, size.height * .98);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 22
      ..color = const Color(0x26ffbc53);
    canvas.drawPath(path, paint);
    paint.strokeWidth = 2;
    paint.color = const Color(0x99ffbc53);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CircuitLines oldDelegate) => false;
}

class PositionChangeBar extends StatelessWidget {
  const PositionChangeBar({super.key, required this.label, required this.gain});

  final String label;
  final int? gain;

  @override
  Widget build(BuildContext context) {
    final value = gain;
    final text = value == null ? '—' : value > 0 ? '+$value' : '$value';
    return Row(
      children: [
        SizedBox(width: 66, child: Text(label)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final midpoint = constraints.maxWidth / 2;
              final fraction = ((value?.abs() ?? 0) / 20).clamp(0.0, 1.0).toDouble();
              final width = midpoint * fraction;
              return SizedBox(
                height: 14,
                child: Stack(
                  children: [
                    Positioned.fill(
                      top: 6, bottom: 6,
                      child: ColoredBox(color: Colors.white24),
                    ),
                    Positioned(
                      left: midpoint - 1, top: 0, bottom: 0, width: 2,
                      child: const ColoredBox(color: Colors.white54),
                    ),
                    if (value != null && value != 0)
                      Positioned(
                        left: value < 0 ? midpoint - width : midpoint,
                        width: width, top: 3, bottom: 3,
                        child: ColoredBox(
                          color: value < 0 ? const Color(0xfff59796) : accent,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(width: 38, child: Text(text, textAlign: TextAlign.end)),
      ],
    );
  }
}
