import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/choice_chips.dart';
import '../../../shared/widgets/decor.dart';
import '../application/profile_providers.dart';
import '../domain/profile_options.dart';
import '../domain/user_profile.dart';

/// Prompts, languages, religion and what you're looking for (Phase 11).
class AboutMeScreen extends ConsumerStatefulWidget {
  const AboutMeScreen({super.key});

  @override
  ConsumerState<AboutMeScreen> createState() => _AboutMeScreenState();
}

class _AboutMeScreenState extends ConsumerState<AboutMeScreen> {
  UserProfile? _p;
  var _saving = false;

  static const maxPrompts = 3;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(profileServiceProvider).saveProfile(_p!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    }
  }

  Future<void> _editPrompt({int? index}) async {
    final p = _p!;
    final current = index == null ? null : p.prompts[index];
    final used = {for (final x in p.prompts) x.question}..remove(current?.question);
    final result = await showModalBottomSheet<ProfilePrompt>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _PromptEditor(initial: current, taken: used),
    );
    if (result == null) return;
    final list = [...p.prompts];
    if (index == null) {
      list.add(result);
    } else {
      list[index] = result;
    }
    setState(() => _p = p.copyWith(prompts: list));
  }

  @override
  Widget build(BuildContext context) {
    final p = _p ??= ref.watch(currentProfileProvider).valueOrNull;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prompts & about me'),
        actions: [
          TextButton(
            key: const Key('save-about'),
            onPressed: _saving || p == null ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                const FieldLabel('Prompts', hint: 'Answer up to 3. They show on your profile and start conversations.'),
                for (final (i, prompt) in p.prompts.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SoftCard(
                      onTap: () => _editPrompt(index: i),
                      padding: const EdgeInsets.fromLTRB(16, 12, 6, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(prompt.question, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.pistachioInk)),
                                const SizedBox(height: 4),
                                Text(prompt.answer, style: theme.textTheme.titleMedium),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove prompt',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => _p = p.copyWith(prompts: [...p.prompts]..removeAt(i))),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (p.prompts.length < maxPrompts)
                  OutlinedButton.icon(
                    key: const Key('add-prompt'),
                    onPressed: () => _editPrompt(),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(p.prompts.isEmpty ? 'Add a prompt' : 'Add another prompt'),
                  ),
                const FieldLabel("I'm looking for"),
                SingleChoiceChips(
                  options: ProfileOptions.intents,
                  selected: p.intent,
                  onSelected: (v) => setState(() => _p = p.copyWith(intent: v)),
                ),
                const FieldLabel('Languages I speak', hint: 'Up to 6'),
                MultiChoiceChips(
                  options: ProfileOptions.languages,
                  selected: p.languages,
                  exclusiveIds: const {},
                  max: 6,
                  onChanged: (v) => setState(() => _p = p.copyWith(languages: v)),
                ),
                const FieldLabel('Religion', hint: 'Optional. Only shown if you pick one.'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Prefer not to say'),
                      selected: p.religion == null,
                      onSelected: (_) => setState(() => _p = p.copyWith(clearReligion: true)),
                    ),
                    for (final o in ProfileOptions.religions)
                      ChoiceChip(
                        label: Text(o.label),
                        selected: p.religion == o.id,
                        onSelected: (_) => setState(() => _p = p.copyWith(religion: o.id)),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _PromptEditor extends StatefulWidget {
  const _PromptEditor({this.initial, required this.taken});
  final ProfilePrompt? initial;
  final Set<String> taken;

  @override
  State<_PromptEditor> createState() => _PromptEditorState();
}

class _PromptEditorState extends State<_PromptEditor> {
  late String? _q = widget.initial?.question;
  late final _a = TextEditingController(text: widget.initial?.answer ?? '');

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = _q != null && _a.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_q == null ? 'Pick a prompt' : _q!, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_q == null)
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final q in ProfileOptions.prompts)
                    if (!widget.taken.contains(q))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(q),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => setState(() => _q = q),
                      ),
                ],
              ),
            )
          else ...[
            TextField(
              key: const Key('prompt-answer'),
              controller: _a,
              autofocus: true,
              maxLength: 200,
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Your answer', border: OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
            ),
            Row(
              children: [
                TextButton(onPressed: () => setState(() => _q = null), child: const Text('Change prompt')),
                const Spacer(),
                FilledButton(
                  key: const Key('prompt-done'),
                  onPressed: ready ? () => Navigator.of(context).pop(ProfilePrompt(_q!, _a.text.trim())) : null,
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
