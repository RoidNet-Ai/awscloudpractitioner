import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/free_tier.dart';
import '../../core/data/question_repository.dart';
import '../../core/state/app_state.dart';
import '../../core/l10n/direction.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../quiz/session.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  String _query = '';
  List<Question> _results = const [];
  int _lockedMatches = 0;
  bool _searching = false;

  Future<void> _run(String q) async {
    setState(() {
      _query = q;
      _searching = true;
    });
    final repo = ref.read(questionRepositoryProvider);
    final found = await repo.search(q);
    final bank = await repo.allQuestions();
    final open = FreeTier.filterOpen(
      found,
      bank,
      ref.read(progressProvider).unlocksToday,
      pro: ref.read(billingProvider).pro,
    );
    if (mounted) {
      setState(() {
        _results = open;
        _lockedMatches = found.length - open.length;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.tr('searchHint'),
            border: InputBorder.none,
          ),
          onChanged: _run,
        ),
      ),
      body: _searching
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? Center(
                  child: Text(_query.length < 2
                      ? ''
                      : _lockedMatches > 0
                          ? context.tr(
                              'searchLockedNote', {'n': '$_lockedMatches'})
                          : context.tr('searchEmpty')),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_lockedMatches > 0) ...[
                      Text(
                        context.tr(
                            'searchLockedNote', {'n': '$_lockedMatches'}),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: Text(
                          '${context.tr('practiceStart')} (${_results.length})'),
                      onPressed: () => context.push('/quiz',
                          extra: QuizConfig(
                            title: '"$_query"',
                            questions: List.of(_results)..shuffle(),
                            mode: QuizMode.practice,
                            categoryId: 'search',
                          )),
                    ),
                    const SizedBox(height: 12),
                    for (final q in _results)
                      Card(
                        child: ListTile(
                          title: Text(q.question,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: directionFor(q.question)),
                          subtitle: Text(q.source,
                              textDirection: directionFor(q.source),
                              style: Theme.of(context).textTheme.labelSmall),
                        ),
                      ),
                  ],
                ),
    );
  }
}
