import 'package:flutter_test/flutter_test.dart';
import 'package:starlit/features/matches/data/demo_details.dart';
import 'package:starlit/features/matches/data/demo_feed_repository.dart';
import 'package:starlit/features/matches/domain/feed_models.dart';
import 'package:starlit/features/profile/domain/user_profile.dart';

void main() {
  group('profile fields (Phase 11)', () {
    test('prompts, languages, religion, intent and filters round-trip', () {
      const p = UserProfile(
        uid: 'u',
        name: 'Asha',
        prompts: [ProfilePrompt('A perfect Sunday looks like', 'Filter coffee')],
        languages: ['kannada', 'english'],
        religion: 'hindu',
        intent: 'marriage',
        filters: DiscoveryFilters(languages: ['kannada'], manglik: true, verifiedOnly: true),
        showTraditional: true,
      );
      final back = UserProfile.fromMap('u', p.toMap());
      expect(back.prompts.single.answer, 'Filter coffee');
      expect(back.languages, ['kannada', 'english']);
      expect(back.religion, 'hindu');
      expect(back.intent, 'marriage');
      expect(back.filters.manglik, isTrue);
      expect(back.filters.activeCount, 3);
      expect(back.showTraditional, isTrue);
    });

    test('ID verified and Plus are never written by the app', () {
      final map = UserProfile.fromMap('u', const {'idVerified': true, 'plus': true}).toMap();
      expect(map.containsKey('idVerified'), isFalse);
      expect(map.containsKey('plus'), isFalse);
    });

    test('clearing religion writes an empty value, read back as not set', () {
      const p = UserProfile(uid: 'u', religion: 'hindu');
      final cleared = p.copyWith(clearReligion: true);
      expect(cleared.toMap()['religion'], '');
      expect(UserProfile.fromMap('u', cleared.toMap()).religion, isNull);
    });
  });

  group('feed cards', () {
    test('checks, prompts and the ID badge come through', () {
      final c = FeedCandidate.fromMap(const {
        'uid': 'x',
        'name': 'Karan',
        'percent': 72,
        'idVerified': true,
        'checks': {'points': 25.5, 'mars': 'mismatch', 'nadi': 'cancelled', 'bhakoot': 'ok', 'confidence': 'approx'},
        'prompts': [
          {'q': 'My go-to chai order', 'a': 'Cutting, extra adrak'},
        ],
        'languages': ['hindi'],
        'intent': 'long_term',
      });
      expect(c.idVerified, isTrue);
      expect(c.checks!.mars, 'mismatch');
      expect(c.checks!.approx, isTrue);
      expect(c.checks!.points, 25.5);
      expect(c.prompts.single.question, 'My go-to chai order');
      expect(c.intent, 'long_term');
    });

    test('old cards without checks still parse', () {
      expect(FeedCandidate.fromMap(const {'uid': 'x'}).checks, isNull);
    });
  });

  test('Likes you: locked responses carry no people', () {
    final l = LikesYou.fromMap(const {
      'count': 2,
      'unlocked': false,
      'candidates': [],
      'teasers': [
        {'percent': 81, 'emoji': '✨'},
        {'percent': 64, 'emoji': '🔥'},
      ],
    });
    expect(l.count, 2);
    expect(l.unlocked, isFalse);
    expect(l.candidates, isEmpty);
    expect(l.teasers.first.percent, 81);
  });

  group('demo filters match the server rules', () {
    const d = DemoDetails(languages: ['kannada', 'english'], religion: 'hindu', intent: 'marriage', diet: 'veg');
    const ok = MatchChecks(mars: 'clear');
    bool pass(DiscoveryFilters f, {bool verified = false, MatchChecks checks = ok}) =>
        DemoFeedRepository.passesFilters(f, d, verified, checks);

    test('empty filters let everyone through', () => expect(pass(const DiscoveryFilters()), isTrue));
    test('language', () {
      expect(pass(const DiscoveryFilters(languages: ['kannada', 'tamil'])), isTrue);
      expect(pass(const DiscoveryFilters(languages: ['tamil'])), isFalse);
    });
    test('religion, diet, intent', () {
      expect(pass(const DiscoveryFilters(religions: ['muslim'])), isFalse);
      expect(pass(const DiscoveryFilters(diets: ['veg', 'jain'])), isTrue);
      expect(pass(const DiscoveryFilters(intents: ['dating'])), isFalse);
    });
    test('verified only and Manglik', () {
      expect(pass(const DiscoveryFilters(verifiedOnly: true)), isFalse);
      expect(pass(const DiscoveryFilters(verifiedOnly: true), verified: true), isTrue);
      expect(pass(const DiscoveryFilters(manglik: true), checks: const MatchChecks(mars: 'mismatch')), isFalse);
      expect(pass(const DiscoveryFilters(manglik: true), checks: const MatchChecks(mars: 'balanced')), isTrue);
    });
  });

  test('demo Likes you is locked until Plus, then shows people', () async {
    final repo = DemoFeedRepository();
    const me = UserProfile(uid: 'me', gender: 'woman', interestedIn: ['men'], onboardingComplete: true);
    final locked = await repo.likesYou(me);
    expect(locked.count, greaterThan(0));
    expect(locked.candidates, isEmpty);
    repo.plus = true;
    final open = await repo.likesYou(me);
    expect(open.candidates.map((c) => c.name), contains('Karan'));
    await repo.swipe('m5', like: true);
    expect((await repo.likesYou(me)).candidates.map((c) => c.uid), isNot(contains('m5')));
  });
}
