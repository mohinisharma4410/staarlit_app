import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlit/features/chat/data/demo_chat_repository.dart';
import 'package:starlit/features/matches/data/demo_pairs.dart';
import 'package:starlit/features/matches/domain/feed_models.dart';
import 'package:starlit/features/presence/presence_providers.dart';
import 'package:starlit/features/presence/presence_service.dart';
import 'package:starlit/features/profile/application/profile_providers.dart';
import 'package:starlit/features/profile/domain/user_profile.dart';

void main() {
  test('show-active setting round-trips and defaults to on', () {
    expect(UserProfile.fromMap('u', const {}).showActive, isTrue);
    const off = UserProfile(uid: 'u', showActive: false);
    expect(UserProfile.fromMap('u', off.toMap()).showActive, isFalse);
  });

  test('demo presence: a few sample people are online', () async {
    final p = DemoPresenceService();
    expect(await p.watchActive('m5').first, isTrue);
    expect(await p.watchActive('m4').first, isFalse);
  });

  test('turning off my own "Active now" hides everyone else too', () async {
    ProviderContainer make(bool showActive) => ProviderContainer(overrides: [
          presenceServiceProvider.overrideWithValue(DemoPresenceService()),
          currentProfileProvider.overrideWith((ref) => Stream.value(UserProfile(uid: 'me', showActive: showActive))),
        ]);
    final on = make(true);
    addTearDown(on.dispose);
    await on.read(currentProfileProvider.future);
    expect(await on.read(activeNowProvider('m5').future), isTrue);

    final off = make(false);
    addTearDown(off.dispose);
    await off.read(currentProfileProvider.future);
    expect(await off.read(activeNowProvider('m5').future), isFalse);
  });

  test('demo typing: the match "types" between my message and their reply', () async {
    final pairs = DemoPairs()
      ..add(const MatchPair(id: 'demo_m5', otherUid: 'm5', otherName: 'Karan', otherPhoto: null, percent: 72, tag: null));
    final repo = DemoChatRepository(pairs, replyDelay: const Duration(milliseconds: 40));
    final seen = <bool>[];
    final sub = repo.watchTyping('demo_m5', 'm5').listen(seen.add);
    await repo.send('demo_m5', 'me', 'Coffee or chai?');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await sub.cancel();
    expect(seen, [false, true, false]);
  });
}
