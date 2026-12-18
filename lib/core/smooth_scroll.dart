part of '../main.dart';

class SmoothScrollController extends ScrollController {
  final Duration scrollDuration;

  SmoothScrollController({this.scrollDuration = animationDuration});

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return SmoothScrollPosition(
      physics: physics,
      context: context,
      oldPosition: oldPosition,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      scrollDuration: scrollDuration,
    );
  }
}

class SmoothScrollPosition extends ScrollPositionWithSingleContext {
  final Duration scrollDuration;

  SmoothScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    super.initialPixels,
    super.keepScrollOffset,
    this.scrollDuration = animationDuration,
  });

  double? _target;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      _target = null;
      super.pointerScroll(delta);
      return;
    }

    if (!hasContentDimensions) return;

    // Small browser wheel deltas are commonly precision touchpad input.
    // Do not queue an animation for every such event.
    if (kIsWeb && delta.abs() < 40) {
      _target = null;
      super.pointerScroll(delta);
      return;
    }

    final bool isAnimating = activity is DrivenScrollActivity;

    double base = isAnimating ? (_target ?? pixels) : pixels;

    if ((base - pixels) * delta < 0) {
      base = pixels;
    }

    final double destination = (base + delta)
        .clamp(minScrollExtent, maxScrollExtent)
        .toDouble();

    if (isAnimating && destination == _target) return;

    if (!isAnimating && destination == pixels) return;

    _target = destination;

    updateUserScrollDirection(
      delta < 0 ? ScrollDirection.forward : ScrollDirection.reverse,
    );

    unawaited(
      animateTo(
        destination,
        duration: kIsWeb ? const Duration(milliseconds: 180) : scrollDuration,
        curve: Curves.easeOutCubic,
      ),
    );
  }
}
