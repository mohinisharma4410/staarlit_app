import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/choice_chips.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/profile_options.dart';
import '../../profile/domain/user_profile.dart';

/// Who to show: age, distance, language, religion, diet, what they're
/// looking for, verified only, Manglik-compatible only. Saved on the profile;
/// the server applies it (the feed reloads by itself).
Future<void> showFiltersSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const FiltersSheet(),
    );

class FiltersSheet extends ConsumerStatefulWidget {
  const FiltersSheet({super.key});

  @override
  ConsumerState<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<FiltersSheet> {
  DiscoveryFilters? _f;
  RangeValues? _age;
  double? _distance;
  var _saving = false;

  Future<void> _save(UserProfile me) async {
    setState(() => _saving = true);
    try {
      await ref.read(profileServiceProvider).saveProfile(me.copyWith(
            filters: _f,
            ageMin: _age!.start.round(),
            ageMax: _age!.end.round(),
            maxDistanceKm: _distance!.round(),
          ));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't save your filters. Try again.")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
    final f = _f ??= me.filters;
    final age = _age ??= RangeValues(me.ageMin.toDouble(), me.ageMax.toDouble());
    final distance = _distance ??= me.maxDistanceKm.toDouble().clamp(1.0, 200.0);
    final theme = Theme.of(context);

    Widget label(String text, [String? hint]) => FieldLabel(text, hint: hint);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 16),
            children: [
              Row(
                children: [
                  Expanded(child: Text('Filters', style: theme.textTheme.headlineSmall)),
                  TextButton(
                    key: const Key('filters-reset'),
                    onPressed: () => setState(() {
                      _f = const DiscoveryFilters();
                      _age = const RangeValues(21, 35);
                      _distance = 25;
                    }),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              label('Age', '${age.start.round()} to ${age.end.round()}'),
              RangeSlider(
                values: age,
                min: 18,
                max: 60,
                divisions: 42,
                labels: RangeLabels('${age.start.round()}', '${age.end.round()}'),
                onChanged: (v) => setState(() => _age = v),
              ),
              label('Distance', 'Up to ${distance.round()} km'),
              Slider(
                value: distance,
                min: 1,
                max: 200,
                divisions: 199,
                label: '${distance.round()} km',
                onChanged: (v) => setState(() => _distance = v),
              ),
              label('Looking for', 'Leave empty for anyone'),
              MultiChoiceChips(
                options: ProfileOptions.intents,
                selected: f.intents,
                exclusiveIds: const {},
                onChanged: (v) => setState(() => _f = f.copyWith(intents: v)),
              ),
              label('Speaks'),
              MultiChoiceChips(
                options: ProfileOptions.languages,
                selected: f.languages,
                exclusiveIds: const {},
                onChanged: (v) => setState(() => _f = f.copyWith(languages: v)),
              ),
              label('Religion', 'Only people who chose to show theirs'),
              MultiChoiceChips(
                options: ProfileOptions.religions,
                selected: f.religions,
                exclusiveIds: const {},
                onChanged: (v) => setState(() => _f = f.copyWith(religions: v)),
              ),
              label('Diet'),
              MultiChoiceChips(
                options: ProfileOptions.diets,
                selected: f.diets,
                exclusiveIds: const {},
                onChanged: (v) => setState(() => _f = f.copyWith(diets: v)),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('filter-verified'),
                contentPadding: EdgeInsets.zero,
                value: f.verifiedOnly,
                onChanged: (v) => setState(() => _f = f.copyWith(verifiedOnly: v)),
                title: const Text('Verified people only'),
                subtitle: const Text('Selfie or ID verified'),
              ),
              SwitchListTile(
                key: const Key('filter-manglik'),
                contentPadding: EdgeInsets.zero,
                value: f.manglik,
                onChanged: (v) => setState(() => _f = f.copyWith(manglik: v)),
                title: const Text('Manglik-compatible only'),
                subtitle: const Text("Hide people whose Mars energy doesn't match yours. Nobody sees whether you're Manglik."),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, 8, Gap.page, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('filters-save'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.forest, minimumSize: const Size.fromHeight(52)),
                onPressed: _saving ? null : () => _save(me),
                child: Text(_saving ? 'Saving…' : 'Show people'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
