import 'ashtakoota_tables.dart';
import 'moon_profile.dart';

/// Traditional checks beside the match %. Mirrors
/// functions/kundli_engine/doshas.py (see there for the rules and sources).
abstract final class Doshas {
  static int _count(int from, int to, int n) => (to - from) % n + 1;

  /// "ok", "cancelled" (same Nadi but an exception applies) or "dosha".
  static String nadi(MoonProfile a, MoonProfile b) {
    if (nadiByNakshatra[a.nakshatra] != nadiByNakshatra[b.nakshatra]) return 'ok';
    if (a.rashi == b.rashi && a.nakshatra != b.nakshatra) return 'cancelled';
    if (a.nakshatra == b.nakshatra && (a.rashi != b.rashi || a.pada != b.pada)) return 'cancelled';
    return 'dosha';
  }

  /// "ok", "cancelled" (same or mutually friendly Moon-sign lords) or "dosha".
  static String bhakoot(MoonProfile a, MoonProfile b) {
    if (!bhakootBadCounts.contains(_count(a.rashi, b.rashi, 12))) return 'ok';
    final la = rashiLord[a.rashi];
    final lb = rashiLord[b.rashi];
    if (la == lb || (friendship[la][lb] == 'F' && friendship[lb][la] == 'F')) return 'cancelled';
    return 'dosha';
  }

  /// Pair-level Manglik result from each person's active (uncancelled) dosha.
  static String mars({required bool a, required bool b}) {
    if (a && b) return 'balanced';
    if (a || b) return 'mismatch';
    return 'clear';
  }
}
