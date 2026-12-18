part of '../main.dart';

const String appName = "Phil's Lists";

const Size windowSize = Size(400, 750);

const int previewItemCount = 3;

const double homeListBottomPadding = 90;
const double bottomToolbarMargin = 24;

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

const int maxTitleLength = 100;
const int maxDescriptionLength = 500;
const int maxItemTitleLength = maxTitleLength;
const int maxItemDescriptionLength = maxDescriptionLength;

// SEARCH SETTINGS

const double searchWidth = 220;
double get searchHeight => 40.0 * buttonScale;

// SPLASH SCREEN SETTINGS

const Color splashBackground = Color(0xFF20242B);
const Duration splashDuration = Duration(milliseconds: 350);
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

// Desktop browsers need wheel smoothing too; native window setup stays separate.
bool get useSmoothWheel => isDesktop || (kIsWeb && !isMobile);
