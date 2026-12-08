import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import 'language.dart';
import 'locale.dart';
import 'router.dart';
import 'theme.dart';

/// Root widget: theme, localization and routing.
class KukMapApp extends ConsumerWidget {
  const KukMapApp({super.key, this.locale});

  /// Forces a locale (used in tests); `null` uses the language picked in
  /// the app, or else the device's.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: locale ?? ref.watch(languageChoiceProvider),
      supportedLocales: supportedAppLocales,
      // Material strings must come from material_ui's delegates: the ones in
      // flutter_localizations target the legacy flutter/material library.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeListResolutionCallback: (deviceLocales, _) =>
          resolveAppLocale(deviceLocales),
    );
  }
}
