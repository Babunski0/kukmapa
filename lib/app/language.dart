import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import 'build_flags.dart';
import 'locale.dart';

/// Language picked in the app; `null` follows the device. Presentation
/// builds start in Serbian.
class LanguageChoiceNotifier extends Notifier<Locale?> {
  @override
  Locale? build() => demoBuild ? serbianLatin : null;

  // ignore: use_setters_to_change_properties
  void set(Locale locale) => state = locale;
}

final languageChoiceProvider =
    NotifierProvider<LanguageChoiceNotifier, Locale?>(
      LanguageChoiceNotifier.new,
    );

/// Switches between Serbian and English; shows the language it switches to.
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serbian =
        Localizations.localeOf(context).languageCode ==
        serbianLatin.languageCode;
    return TextButton(
      onPressed: () => ref
          .read(languageChoiceProvider.notifier)
          .set(serbian ? english : serbianLatin),
      child: Text(
        serbian ? 'EN' : 'SR',
        semanticsLabel: AppLocalizations.of(context).languageSwitch,
      ),
    );
  }
}
