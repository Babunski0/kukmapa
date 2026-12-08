import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'model/localized_text.dart';
import 'model/poi.dart';
import 'poi_style.dart';

Future<void> showPoiDetailSheet(BuildContext context, Poi poi) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        builder: (context, controller) =>
            PoiDetails(poi: poi, scrollController: controller),
      ),
    );

/// Body of the detail card: photo, name, category/status, then data fields.
class PoiDetails extends StatelessWidget {
  const PoiDetails({super.key, required this.poi, this.scrollController});

  final Poi poi;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        // 16:9 photo, but never taller than 220 px (landscape, tablets).
        LayoutBuilder(
          builder: (context, constraints) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: double.infinity,
              height: (constraints.maxWidth * 9 / 16).clamp(0, 220),
              child: Image.asset(
                poi.image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) =>
                    Image.asset(placeholderPoiImage, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          poi.name.resolve(lang),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Tag(
              icon: poi.category.icon,
              label: poi.category.label(l10n),
              color: poi.category.color,
            ),
            _Tag(
              icon: Icons.circle,
              label: poi.status.label(l10n),
              color: poi.status.color,
            ),
          ],
        ),
        // A missing description is left out rather than shown as "coming soon".
        ..._paragraph(
          context,
          null,
          null,
          poi.description,
          lang,
          showPending: false,
        ),
        ..._paragraph(
          context,
          Icons.schedule_rounded,
          l10n.poiHours,
          poi.hours,
          lang,
        ),
        ..._paragraph(
          context,
          Icons.sell_rounded,
          l10n.poiPrice,
          poi.price,
          lang,
        ),
        ..._paragraph(
          context,
          Icons.error_outline_rounded,
          l10n.poiNotes,
          poi.notes,
          lang,
        ),
      ],
    );
  }

  /// A titled data field, hidden when missing and "coming soon" when pending.
  List<Widget> _paragraph(
    BuildContext context,
    IconData? icon,
    String? title,
    LocalizedText? text,
    String lang, {
    bool showPending = true,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (body, pending) = switch (FieldText.of(text, lang)) {
      FieldMissing() => (null, false),
      FieldPending() => (showPending ? l10n.infoComingSoon : null, true),
      FieldValue(:final text) => (text, false),
    };
    if (body == null) return const [];
    return [
      const SizedBox(height: 16),
      if (title != null)
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
            ],
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      if (title != null) const SizedBox(height: 4),
      Text(
        body,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontStyle: pending ? FontStyle.italic : null,
          color: pending ? theme.colorScheme.onSurfaceVariant : null,
        ),
      ),
    ];
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: icon == Icons.circle ? 10 : 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
