part of '../main.dart';

const String appName = "Phil's Lists";

const Size windowSize = Size(400, 750);

const int previewItemCount = 4;

const double bottomFadeHeight = 200;
const double homeFadeHeight = 90;
const double homeListBottomPadding = 156;
const double blurStrength = 2.5;
const double bottomToolbarMargin = 24;
const double cardFadeHeight = 38;

const animationDuration = Duration(milliseconds: 220);
const listFocusDuration = Duration(milliseconds: 350);
const settingsScrollDuration = Duration(milliseconds: 300);

const searchAnimationDuration = Duration(milliseconds: 400);
const searchAnimationCurve = Curves.easeInOutCubic;

// ITEM SETTINGS

const double itemTitleSize = 14;
const double itemDescriptionSize = 11;
const double itemDescriptionSpacing = 0;
const double itemTitleLineHeight = 1.15;
const double itemDescriptionLineHeight = 1.2;

const int maxItemTitleLength = 30;
const int maxItemDescriptionLength = 45;

// SEARCH SETTINGS

const double searchWidth = 200;
double get searchHeight => 40.0 * buttonScale;

const List<String> reservedPrefixes = ['item:', 'desc:'];
// SPLASH SCREEN SETTINGS

const Color splashBackground = Color(0xFF20242B);
const Duration splashDuration = Duration(seconds: 2);
const double splashLogoSize = 160;

const double mobileFontScale = 1.12;
const double mobileButtonScale = 1.20;

bool get isMobile =>
    (defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS);

double get buttonScale => isMobile ? mobileButtonScale : 1.0;

bool get isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);
