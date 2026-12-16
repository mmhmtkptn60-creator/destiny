import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/models/question_model.dart';
import 'package:destiny/screens/revenuecat_paywall_screen.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/services/dna_insight_service.dart';
import 'package:destiny/services/history_service.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

// ── Data model ─────────────────────────────────────────────────────────────────

class _DnaInsights {
  final int total;
  final int categorized;
  final int uncategorized;
  final int favoritesCount;
  final Map<AnswerCategory, int> counts;
  final Map<AnswerCategory, double> percentages;
  final AnswerCategory? mostAsked;
  final AnswerCategory? secondMostAsked;
  final int thisWeek;
  final int thisMonth;

  const _DnaInsights({
    required this.total,
    required this.categorized,
    required this.uncategorized,
    required this.favoritesCount,
    required this.counts,
    required this.percentages,
    required this.mostAsked,
    required this.secondMostAsked,
    required this.thisWeek,
    required this.thisMonth,
  });

  bool get isEmpty => total == 0;
  bool get hasCategoryData => categorized > 0;

  double get dominantPercentage =>
      mostAsked != null ? (percentages[mostAsked] ?? 0.0) : 0.0;
}

// ── Screen ─────────────────────────────────────────────────────────────────────

class QuestionDnaScreen extends StatefulWidget {
  const QuestionDnaScreen({super.key});

  @override
  State<QuestionDnaScreen> createState() => _QuestionDnaScreenState();
}

class _QuestionDnaScreenState extends State<QuestionDnaScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _progressAnim;

  bool _isPremium = false;
  bool _isLoading = true;
  _DnaInsights? _insights;
  OracleInsight? _oracleInsight;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    _animController.reset();

    final prefs = await SharedPreferences.getInstance();
    final cachedPremium = prefs.getBool('is_premium') ?? false;

    final history = await HistoryService.getHistory();
    final insights = _computeInsights(history);
    final oracle = DNAInsightService.generateInsight(
      total: insights.total,
      categorized: insights.categorized,
      favoritesCount: insights.favoritesCount,
      thisWeek: insights.thisWeek,
      dominantCategory: insights.mostAsked,
      dominantPercentage: insights.dominantPercentage,
    );

    if (mounted) {
      setState(() {
        _isPremium = cachedPremium;
        _insights = insights;
        _oracleInsight = oracle;
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _animController.forward();
      });
    }

    // Fire analytics when there's enough data (regardless of premium status)
    if (oracle != null) {
      AnalyticsService().logDnaInsightViewed(
        dominantCategory: insights.mostAsked,
        totalQuestions: insights.total,
      );
    }

    // Background authoritative premium check
    final rcPremium = await RevenueCatService().isPremiumUser();
    await prefs.setBool('is_premium', rcPremium);
    if (mounted && rcPremium != _isPremium) {
      setState(() => _isPremium = rcPremium);
    }
  }

  _DnaInsights _computeInsights(List<Question> history) {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final monthAgo = now.subtract(const Duration(days: 30));

    final thisWeek = history.where((q) => q.timestamp.isAfter(weekAgo)).length;
    final thisMonth =
        history.where((q) => q.timestamp.isAfter(monthAgo)).length;
    final favoritesCount = history.where((q) => q.isFavorite).length;

    final categorized = history.where((q) => q.category != null).toList();
    final uncategorized = history.length - categorized.length;

    final counts = <AnswerCategory, int>{};
    for (final cat in AnswerCategory.values) {
      counts[cat] = categorized.where((q) => q.category == cat).length;
    }

    final total = categorized.length;
    final percentages = <AnswerCategory, double>{};
    for (final cat in AnswerCategory.values) {
      percentages[cat] = total > 0 ? counts[cat]! / total : 0.0;
    }

    AnswerCategory? mostAsked;
    AnswerCategory? secondMostAsked;
    if (total > 0) {
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      if (sorted.first.value > 0) mostAsked = sorted.first.key;
      if (sorted.length > 1 && sorted[1].value > 0) {
        secondMostAsked = sorted[1].key;
      }
    }

    return _DnaInsights(
      total: history.length,
      categorized: total,
      uncategorized: uncategorized,
      favoritesCount: favoritesCount,
      counts: counts,
      percentages: percentages,
      mostAsked: mostAsked,
      secondMostAsked: secondMostAsked,
      thisWeek: thisWeek,
      thisMonth: thisMonth,
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insights, color: AppColors.gold, size: 22),
            const SizedBox(width: 8),
            Text(
              'Question DNA',
              style: AppText.screenTitle.heavy,
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : _buildBody(),
    );
  }

  Widget _buildBody() {
    final insights = _insights!;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 20),
          _buildStatsRow(insights),
          const SizedBox(height: 24),
          if (insights.isEmpty)
            _buildEmptyState()
          else ...[
            if (!insights.hasCategoryData) _buildNoCategoryDataNote(),
            const SizedBox(height: 4),
            _buildLockedSection(insights),
            if (!_isPremium) ...[
              const SizedBox(height: 20),
              _buildPremiumUpsellBanner(),
            ],
          ],
        ],
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.insights, color: AppColors.onGold, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Question Patterns',
                  style: AppText.title.bold,
                ),
                const SizedBox(height: 4),
                Text(
                  'Discover what you seek most',
                  style: AppText.caption.medium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats Row ──────────────────────────────────────────────────────────────

  Widget _buildStatsRow(_DnaInsights ins) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            label: 'Total',
            value: '${ins.total}',
            icon: Icons.chat_bubble_outline_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            label: 'This Week',
            value: '${ins.thisWeek}',
            icon: Icons.calendar_view_week_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            label: 'This Month',
            value: '${ins.thisMonth}',
            icon: Icons.calendar_month_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: AppDecorations.card,
      child: Column(
        children: [
          Icon(icon, color: AppColors.gold, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppText.screenTitle.heavy.primary,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppText.label,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Locked Section (blur gate for free users) ──────────────────────────────

  Widget _buildLockedSection(_DnaInsights ins) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          _buildInsightsContent(ins),
          if (!_isPremium)
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.veil,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(
                      vertical: 48, horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold
                                  .withValues(alpha: 0.35),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.onGold,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Premium Insight',
                        style: AppText.heading.heavy.gold,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Unlock your full Question DNA\nand Oracle Insights to discover\nyour deepest patterns.',
                        textAlign: TextAlign.center,
                        style: AppText.bodySmall.medium.copyWith(height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      GestureDetector(
                        onTap: _openPaywall,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold
                                    .withValues(alpha: 0.4),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium,
                                  color: AppColors.onGold, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Unlock Premium',
                                style: AppText.body.heavy.onGold,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Insights Content ───────────────────────────────────────────────────────

  Widget _buildInsightsContent(_DnaInsights ins) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionLabel('Category Breakdown'),
        const SizedBox(height: 12),
        _buildCategoryBreakdown(ins),
        if (ins.mostAsked != null) ...[
          const SizedBox(height: 20),
          _buildSectionLabel('Most Asked Category'),
          const SizedBox(height: 12),
          _buildMostAskedCard(ins),
        ],
        // ── Oracle Insight (Phase 2) ─────────────────────────────────────
        const SizedBox(height: 24),
        _buildSectionLabel('Your Oracle Insight'),
        const SizedBox(height: 12),
        if (_oracleInsight != null)
          _buildOracleInsightCard(_oracleInsight!)
        else
          _buildInsightInsufficientData(),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: AppText.label.bold.copyWith(letterSpacing: 2),
    );
  }

  // ── Category Breakdown ─────────────────────────────────────────────────────

  Widget _buildCategoryBreakdown(_DnaInsights ins) {
    return Container(
      decoration: AppDecorations.card,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: AnswerCategory.values.map((cat) {
          final pct = ins.percentages[cat] ?? 0.0;
          final count = ins.counts[cat] ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _buildCategoryBar(
              category: cat,
              percentage: pct,
              count: count,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryBar({
    required AnswerCategory category,
    required double percentage,
    required int count,
  }) {
    final pctLabel =
        percentage > 0 ? '${(percentage * 100).round()}%' : '0%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(category.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(
              category.label,
              style: AppText.bodySmall.semiBold.primary,
            ),
            const Spacer(),
            Text(
              '$count',
              style: AppText.caption.semiBold,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 36,
              child: Text(
                pctLabel,
                textAlign: TextAlign.right,
                style: AppText.caption.bold.copyWith(color: category.accentColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: _progressAnim,
          builder: (context, _) {
            return Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor:
                      (percentage * _progressAnim.value).clamp(0.0, 1.0),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          category.accentColor.withValues(alpha: 0.7),
                          category.accentColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: category.accentColor.withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ── Most Asked ─────────────────────────────────────────────────────────────

  Widget _buildMostAskedCard(_DnaInsights ins) {
    final cat = ins.mostAsked!;
    final pct = ins.percentages[cat] ?? 0.0;
    final count = ins.counts[cat] ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cat.accentColor.withValues(alpha: 0.18),
            cat.accentColor.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cat.accentColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cat.accentColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Text(cat.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cat.label,
                  style: AppText.heading.heavy,
                ),
                const SizedBox(height: 4),
                Text(
                  '$count question${count == 1 ? '' : 's'} · ${(pct * 100).round()}% of your readings',
                  style: AppText.caption.medium,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cat.accentColor.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '#1',
              style: AppText.bodySmall.heavy.copyWith(color: cat.accentColor),
            ),
          ),
        ],
      ),
    );
  }

  // ── Oracle Insight Card ────────────────────────────────────────────────────

  Widget _buildOracleInsightCard(OracleInsight insight) {
    final accentColor = insight.dominantCategory?.accentColor ??
        AppColors.gold;

    return Container(
      decoration: AppDecorations.card.copyWith(
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.cardBorder,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    insight.dominantCategory?.emoji ?? '✨',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Oracle Reading',
                        style: AppText.bodySmall.heavy.copyWith(color: accentColor, letterSpacing: 0.5),
                      ),
                      if (insight.dominantCategory != null)
                        Text(
                          '${insight.dominantCategory!.label} Seeker',
                          style: AppText.caption.medium,
                        ),
                    ],
                  ),
                ),
                const Text(
                  '✨',
                  style: TextStyle(fontSize: 18),
                ),
              ],
            ),
          ),

          // Primary Insight
          _buildInsightRow(
            icon: '🔮',
            label: 'Primary Insight',
            text: insight.primaryInsight,
            textColor: AppColors.textPrimary,
            labelColor: AppColors.textSecondary,
            bottomBorder: true,
          ),

          // Secondary Insight
          _buildInsightRow(
            icon: '💡',
            label: 'Secondary Insight',
            text: insight.secondaryInsight,
            textColor: AppColors.textPrimary,
            labelColor: AppColors.textSecondary,
            bottomBorder: true,
          ),

          // Growth Suggestion
          _buildInsightRow(
            icon: '🌱',
            label: 'Growth Suggestion',
            text: insight.growthSuggestion,
            textColor: AppColors.growth,
            labelColor: AppColors.growth.withValues(alpha: 0.7),
            bottomBorder: false,
            isGrowth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightRow({
    required String icon,
    required String label,
    required String text,
    required Color textColor,
    required Color labelColor,
    required bool bottomBorder,
    bool isGrowth = false,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        border: bottomBorder
            ? const Border(
                bottom: BorderSide(
                  color: AppColors.cardBorder,
                  width: 1,
                ),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                label.toUpperCase(),
                style: AppText.label.bold.copyWith(color: labelColor, letterSpacing: 1.5),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: AppText.bodySmall.copyWith(color: textColor, height: 1.55, fontStyle: isGrowth ? FontStyle.italic : FontStyle.normal),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightInsufficientData() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          const Text('🔮', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Building Your Reading…',
                  style: AppText.body.bold,
                ),
                const SizedBox(height: 4),
                Text(
                  'Ask at least 3 questions with a category selected to unlock your personalized Oracle Insight.',
                  style: AppText.caption.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Premium Upsell Banner ──────────────────────────────────────────────────

  Widget _buildPremiumUpsellBanner() {
    return GestureDetector(
      onTap: _openPaywall,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: AppDecorations.card,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.workspace_premium,
                  color: AppColors.onGold, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unlock Full DNA + Oracle Insights',
                    style: AppText.body.bold.gold,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Category breakdown, your #1 topic, and a personalized Oracle Reading.',
                    style: AppText.caption.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios,
              color: AppColors.gold,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty / No-category states ─────────────────────────────────────────────

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: AppDecorations.card,
      child: Column(
        children: [
          const Text('🔮', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'No Questions Yet',
            style: AppText.heading,
          ),
          const SizedBox(height: 8),
          Text(
            'Ask your first question to start building your Question DNA.',
            textAlign: TextAlign.center,
            style: AppText.bodySmall.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildNoCategoryDataNote() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Select a category when asking questions to see your breakdown.',
              style: AppText.caption.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _openPaywall() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const RevenueCatPaywallScreen(
              question: '',
              showContinueFree: false,
              placement: PaywallPlacement.questionDna,
            ),
          ),
        )
        .then((_) => _loadData());
  }
}
