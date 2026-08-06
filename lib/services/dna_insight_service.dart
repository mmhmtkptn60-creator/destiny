import 'package:destiny/models/answer_category.dart';

// ── Output model ───────────────────────────────────────────────────────────────

class OracleInsight {
  final String primaryInsight;
  final String secondaryInsight;
  final String growthSuggestion;

  /// The category that drove the primary insight, or null for balanced seekers.
  final AnswerCategory? dominantCategory;

  const OracleInsight({
    required this.primaryInsight,
    required this.secondaryInsight,
    required this.growthSuggestion,
    required this.dominantCategory,
  });
}

// ── Lookup tables ──────────────────────────────────────────────────────────────
// All copy is in one place so it can be reviewed and updated independently
// of the logic below.

const Map<AnswerCategory, List<String>> _kPrimary = {
  AnswerCategory.love: [
    'Many of your questions revolve around emotional clarity and meaningful connections.',
    'Your heart consistently leads your seeking — the desire for true connection is a defining thread.',
    'Love and emotional certainty appear to be at the center of what matters most to you right now.',
  ],
  AnswerCategory.career: [
    'Your recent questions suggest a strong focus on future opportunities and long-term decisions.',
    'Professional purpose and direction are clearly on your mind — your questions map the path ahead.',
    'You approach your career with intention and forward-thinking, seeking clarity before each step.',
  ],
  AnswerCategory.money: [
    'Financial security appears to be a priority — your questions reflect a desire for stability and clarity.',
    'You seek certainty before acting on material matters, showing a careful and grounded approach.',
    'Questions about resources and security point to a desire for solid foundations in your life.',
  ],
  AnswerCategory.education: [
    'You appear to be investing significant thought into growth, learning, and future preparation.',
    'Knowledge and self-improvement are recurring themes — you approach life as a lifelong student.',
    'Your questions suggest a belief that the right insight can change the direction of everything.',
  ],
  AnswerCategory.personalGrowth: [
    'Your questions reveal a strong inner drive for self-discovery and personal evolution.',
    'The recurring desire for self-improvement suggests you are actively becoming your best self.',
    'You use your questions as mirrors, looking inward more than most seekers do.',
  ],
};

const List<String> _kPrimaryBalanced = [
  'Your questions span many areas of life — you are a wide-ranging and open-hearted seeker.',
  'You explore love, career, growth, and purpose without limiting your curiosity to one domain.',
  'A balanced seeker, you understand that life is multi-faceted and requires wisdom in all areas.',
];

// Secondary insights: keyed by (category, isHighFavRatio)
// true  = fav ratio ≥ 0.25
// false = fav ratio < 0.25
const Map<AnswerCategory, List<String>> _kSecondaryHighFav = {
  AnswerCategory.love: [
    'You save answers that touch something real — this suggests deep emotional attunement.',
    'The answers you hold onto reveal a strong sense of what your heart already knows.',
  ],
  AnswerCategory.career: [
    'You hold onto career insights that confirm what you sense about your path — a strategic instinct.',
    'The answers you save suggest you are building a map of your professional future, piece by piece.',
  ],
  AnswerCategory.money: [
    'You save financial insights that align with decisions you already know need to be made.',
    'Holding onto certain answers suggests you are building financial clarity with patience.',
  ],
  AnswerCategory.education: [
    'You collect insights that align with your learning path, showing deep commitment to growth.',
    'The answers you save reflect a desire to apply wisdom, not just gather it.',
  ],
  AnswerCategory.personalGrowth: [
    'You save answers that resonate with your inner truth — a sign of strong self-awareness.',
    'The insights you hold onto suggest a growing clarity about who you are becoming.',
  ],
};

const Map<AnswerCategory, List<String>> _kSecondaryLowFav = {
  AnswerCategory.love: [
    'Your questions indicate a strong desire to understand what is truly meant to be.',
    'You seek many answers in love, suggesting a searching heart still finding its rest.',
  ],
  AnswerCategory.career: [
    'Your questions indicate a strong desire to avoid unnecessary risk in your professional journey.',
    'You explore many directions before committing, which speaks to both caution and ambition.',
  ],
  AnswerCategory.money: [
    'Your questions suggest a careful approach — you prefer to weigh many options before choosing.',
    'You seek certainty in financial matters, suggesting that security is more than a preference.',
  ],
  AnswerCategory.education: [
    'Your questions suggest an open mind still exploring which knowledge path is right for you.',
    'You seek many kinds of understanding, as if the subject itself is still being discovered.',
  ],
  AnswerCategory.personalGrowth: [
    'Your questions suggest a desire for self-discovery that is still beautifully unfolding.',
    'You explore many aspects of yourself, searching for the threads that feel most true.',
  ],
};

const List<String> _kSecondaryBalancedHighFav = [
  'You save answers across many life areas, showing that wisdom has no single home for you.',
  'What you choose to keep suggests a soul that seeks meaning in many forms.',
];

const List<String> _kSecondaryBalancedLowFav = [
  'You often seek certainty before making important decisions, across all areas of life.',
  'Your searching nature spans many domains — you are not easily satisfied with simple answers.',
];

const Map<AnswerCategory, List<String>> _kGrowth = {
  AnswerCategory.love: [
    'Consider trusting your heart\'s instincts more often — clarity does not always require certainty.',
    'Meaningful connections grow through presence, not just through perfect answers.',
    'Ask yourself: am I seeking a sign, or already holding one?',
  ],
  AnswerCategory.career: [
    'Consider trusting your instincts more often when the facts are already clear.',
    'The next step forward rarely requires perfect information — it requires the courage to begin.',
    'Ask yourself which path feels most aligned with your values, not just your ambitions.',
  ],
  AnswerCategory.money: [
    'Sometimes the most important financial decision is made with patience rather than urgency.',
    'Consider whether your financial questions come from a place of fear or a place of vision.',
    'Stability grows not from avoiding risk, but from taking the right risks at the right moment.',
  ],
  AnswerCategory.education: [
    'Remember that knowledge without action remains theoretical — apply what you already know.',
    'Consider dedicating as much energy to experiencing as to learning.',
    'Ask yourself: what have I already learned that I haven\'t yet put into practice?',
  ],
  AnswerCategory.personalGrowth: [
    'The questions you ask most are already pointing toward the answers you need.',
    'Consider whether you are seeking growth or validating the growth already happening.',
    'Trust that the person you are becoming is already visible in the questions you choose to ask.',
  ],
};

const List<String> _kGrowthBalanced = [
  'Consider which area of your life currently needs your most focused and courageous attention.',
  'Your curiosity is a strength — trust that it is quietly pointing you toward what matters most.',
  'Instead of seeking balance across everything, ask which one thing deserves your full presence now.',
];

// ── Service ────────────────────────────────────────────────────────────────────

class DNAInsightService {
  // Minimum categorized questions required before generating insights.
  // Below this threshold there isn't enough signal to say anything meaningful.
  static const int _minCategorized = 3;

  // A category must account for at least this share of categorized questions
  // to be considered "dominant" and drive category-specific copy.
  static const double _dominantThreshold = 0.35;

  // Favorites-to-total ratio considered "high engagement".
  static const double _highFavThreshold = 0.25;

  /// Returns null when there is not enough data to generate a meaningful insight.
  ///
  /// All parameters come from the already-computed [_DnaInsights] model in the
  /// DNA screen — no additional async work is needed.
  ///
  /// The variant index uses a deterministic seed derived from the user's
  /// question history so the same data always produces the same insight,
  /// but different users (or the same user at a different stage) will see
  /// different copy without any randomness.
  static OracleInsight? generateInsight({
    required int total,
    required int categorized,
    required int favoritesCount,
    required int thisWeek,
    required AnswerCategory? dominantCategory,
    required double dominantPercentage,
  }) {
    if (categorized < _minCategorized) return null;

    // Deterministic seed — same history always gives the same insight
    final seed = total + categorized + favoritesCount + thisWeek;

    final bool isDominant =
        dominantCategory != null && dominantPercentage >= _dominantThreshold;
    final bool highFav =
        total > 0 && (favoritesCount / total) >= _highFavThreshold;

    final String primary;
    final String secondary;
    final String growth;

    if (isDominant) {
      final cat = dominantCategory;

      final pVariants = _kPrimary[cat]!;
      primary = pVariants[seed % pVariants.length];

      final sVariants = highFav ? _kSecondaryHighFav[cat]! : _kSecondaryLowFav[cat]!;
      secondary = sVariants[(seed + 1) % sVariants.length];

      final gVariants = _kGrowth[cat]!;
      growth = gVariants[(seed + 2) % gVariants.length];
    } else {
      // Balanced: no single category dominates
      primary = _kPrimaryBalanced[seed % _kPrimaryBalanced.length];

      final sVariants = highFav ? _kSecondaryBalancedHighFav : _kSecondaryBalancedLowFav;
      secondary = sVariants[(seed + 1) % sVariants.length];

      growth = _kGrowthBalanced[(seed + 2) % _kGrowthBalanced.length];
    }

    return OracleInsight(
      primaryInsight: primary,
      secondaryInsight: secondary,
      growthSuggestion: growth,
      dominantCategory: isDominant ? dominantCategory : null,
    );
  }
}
