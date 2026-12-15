part of '../main.dart';

class ActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color backgroundColor;
  final VoidCallback? onPressed;
  final double size;

  const ActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.backgroundColor,
    required this.onPressed,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final actualSize = size * buttonScale;

    final double iconSize = size >= 50
        ? 27
        : size >= 40
        ? 22
        : size <= 28
        ? 16
        : 18;

    final double radius = size >= 50
        ? 16
        : size <= 28
        ? 8
        : 11;

    return SizedBox(
      width: actualSize,
      height: actualSize,

      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,

        style: IconButton.styleFrom(
          foregroundColor: color,
          backgroundColor: backgroundColor,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          disabledForegroundColor: colors.muted.withValues(alpha: 0.45),
          disabledBackgroundColor: colors.softGrey,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius * buttonScale),
          ),
        ),

        icon: Icon(icon, size: iconSize * buttonScale),
      ),
    );
  }
}
