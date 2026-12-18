part of '../main.dart';

class StorageBootstrap extends StatefulWidget {
  const StorageBootstrap({super.key});

  @override
  State<StorageBootstrap> createState() => _StorageBootstrapState();
}

class _StorageBootstrapState extends State<StorageBootstrap> {
  late Future<LocalRepository> _opening = LocalRepository.open();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LocalRepository>(
      future: _opening,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return MyListApp(repository: snapshot.data!);
        }
        return MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: createTheme(false),
          darkTheme: createTheme(true),
          supportedLocales: const [Locale('en'), Locale('el')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child:
                      snapshot.connectionState == ConnectionState.done &&
                          snapshot.hasError
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              WidgetsBinding
                                          .instance
                                          .platformDispatcher
                                          .locale
                                          .languageCode ==
                                      'el'
                                  ? 'Αδυναμία ανοίγματος αποθηκευμένων δεδομένων.'
                                  : 'Unable to open saved data.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              WidgetsBinding
                                          .instance
                                          .platformDispatcher
                                          .locale
                                          .languageCode ==
                                      'el'
                                  ? 'Δεν θα εγγραφούν νέα δεδομένα μέχρι να ανοίξει η αποθήκευση.'
                                  : 'No new data will be written until storage opens successfully.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => setState(() {
                                _opening = LocalRepository.open();
                              }),
                              child: Text(
                                WidgetsBinding
                                            .instance
                                            .platformDispatcher
                                            .locale
                                            .languageCode ==
                                        'el'
                                    ? 'Δοκιμή ξανά'
                                    : 'Retry',
                              ),
                            ),
                          ],
                        )
                      : const SplashScreen(progress: 0.55),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class MyListApp extends StatefulWidget {
  final LocalRepository repository;

  const MyListApp({super.key, required this.repository});

  @override
  State<MyListApp> createState() => _MyListAppState();
}

class _MyListAppState extends State<MyListApp>
    with SingleTickerProviderStateMixin {
  late final ValueNotifier<ThemeMode> _themeMode;
  late final ValueNotifier<String> _language;

  void _saveLanguage() {
    widget.repository.languageName = _language.value;
    _saveData();
    if (mounted) setState(() {});
  }

  void _saveData() {
    unawaited(widget.repository.save(themeName: _themeMode.value.name));
  }

  late final AnimationController _splashController;

  @override
  void initState() {
    super.initState();
    _themeMode = ValueNotifier(
      ThemeMode.values.firstWhere(
        (mode) => mode.name == widget.repository.themeName,
        orElse: () => ThemeMode.system,
      ),
    );
    _themeMode.addListener(_saveData);
    _language = ValueNotifier(widget.repository.languageName);
    _language.addListener(_saveLanguage);

    _splashController = AnimationController(
      vsync: this,
      duration: splashDuration,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _splashController.forward();
      }
    });
  }

  @override
  void dispose() {
    _splashController.dispose();
    _themeMode.removeListener(_saveData);
    _themeMode.dispose();
    _language.removeListener(_saveLanguage);
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,

      builder: (context, mode, child) {
        return MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,

          themeMode: mode,
          locale: _language.value == 'system' ? null : Locale(_language.value),
          supportedLocales: const [Locale('en'), Locale('el')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: createTheme(false),
          darkTheme: createTheme(true),

          themeAnimationDuration: animationDuration,
          themeAnimationCurve: Curves.easeInOut,

          scrollBehavior: const MaterialScrollBehavior().copyWith(
            scrollbars: false,
          ),

          home: HomePage(
            themeMode: _themeMode,
            language: _language,
            repository: widget.repository,
            onDataChanged: _saveData,
          ),

          builder: (context, child) {
            final media = MediaQuery.of(context);

            return AnimatedBuilder(
              animation: _splashController,

              child: isMobile
                  ? MediaQuery(
                      data: media.copyWith(
                        textScaler: MobileTextScaler(media.textScaler),
                      ),
                      child: child ?? const SizedBox.shrink(),
                    )
                  : child,

              builder: (context, child) {
                final progress = _splashController.value;

                final splashVisible = progress < 1;

                final fadeProgress = const Interval(
                  0.875,
                  1.0,
                  curve: Curves.easeInOut,
                ).transform(progress);

                return Stack(
                  fit: StackFit.expand,

                  children: [
                    IgnorePointer(
                      ignoring: splashVisible,

                      child: ExcludeSemantics(
                        excluding: splashVisible,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),

                    if (splashVisible)
                      Positioned.fill(
                        child: Opacity(
                          opacity: 1.0 - fadeProgress,

                          child: SplashScreen(progress: progress),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}
