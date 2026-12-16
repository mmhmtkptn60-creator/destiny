import 'package:flutter/material.dart';
import 'package:destiny/models/question_model.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/services/history_service.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/services/share_service.dart';
import 'package:destiny/services/review_service.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Question> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await HistoryService.getHistory();
    setState(() {
      _history = history;
    });
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildCategoryChip(AnswerCategory category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: category.accentColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: category.accentColor.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(category.emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 4),
          Text(
            category.label,
            style: AppText.label.copyWith(color: category.accentColor),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text('History'),
      ),
      body: _history.isEmpty
          ? Center(
              child: Text(
                'No questions yet',
                style: AppText.body.muted,
              ),
            )
          : ListView.builder(
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final question = _history[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    decoration: AppDecorations.card,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        question.question,
                        style: AppText.body.medium,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Text(
                            question.answer,
                            style: AppText.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          if (question.category != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _buildCategoryChip(question.category!),
                            ),
                          Text(
                            _getTimeAgo(question.timestamp),
                            style: AppText.caption,
                          ),
                        ],
                      ),
                      trailing: SizedBox(
                        width: 116,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: () => ShareService.shareAnswer(
                                context: context,
                                answer: question.answer,
                                question: question.question,
                                category: question.category,
                              ),
                              child: const Icon(
                                Icons.share_outlined,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () async {
                                setState(() {
                                  question.isFavorite = !question.isFavorite;
                                });
                                if (question.isFavorite) {
                                  AnalyticsService().logAnswerFavorited();
                                  ReviewService.requestReviewOnce(trigger: 'favorite');
                                }
                                await HistoryService.updateQuestion(index, question);
                              },
                              child: Icon(
                                question.isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: question.isFavorite ? AppColors.danger : AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () async {
                                await HistoryService.deleteQuestion(index);
                                _loadHistory();
                              },
                              child: const Icon(
                                Icons.delete_outline,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}