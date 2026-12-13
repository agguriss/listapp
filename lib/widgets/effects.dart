part of '../main.dart';

class ProgressiveFade extends StatelessWidget {
  final Color color;
  final double strength;
  final bool screenFade;

  const ProgressiveFade({
    super.key,
    required this.color,
    this.strength = blurStrength,
    this.screenFade = false,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,

        children: [
          if (!kIsWeb) EdgeBlur(
            edge: BlurEdge.bottom,
            sigma: strength,
            curve: Curves.easeInOutSine,
          ),

          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,

                colors: List.generate(21, (index) {
                  final t = index / 20;

                  final opacity = screenFade
                      ? t * t * t * t
                      : t * t * (3 - 2 * t);

                  return color.withValues(alpha: opacity);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// BOTTOM SCREEN BLUR
// ═══════════════════════════════════════

class BottomBlur extends StatelessWidget {
  const BottomBlur({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ProgressiveFade(color: colors.background, screenFade: true);
  }
}
