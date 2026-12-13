part of '../main.dart';

class MobileTextScaler extends TextScaler {
  final TextScaler base;

  const MobileTextScaler(this.base);

  @override
  double scale(double fontSize) {
    return base.scale(fontSize) * mobileFontScale;
  }

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is MobileTextScaler && other.base == base;

  @override
  int get hashCode => base.hashCode;
}
