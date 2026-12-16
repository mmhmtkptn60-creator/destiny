import 'package:flutter/material.dart';
import 'package:destiny/models/question_model.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/services/history_service.dart';
import 'package:destiny/services/share_service.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Question> _favorites = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favorites = await HistoryService.getFavorites();
    setState(() {
      _favorites = favorites;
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
        title: const Text('Favorites'),
      ),
      body: _favorites.isEmpty
          ? Center(
              child: Text(
                'No favorites yet',
                style: AppText.body.muted,
              ),
            )
          : ListView.builder(
              itemCount: _favorites.length,
              itemBuilder: (context, index) {
                final question = _favorites[index];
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
                        width: 76,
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
                                final history = await HistoryService.getHistory();
                                final historyIndex = history.indexWhere(
                                  (q) => q.question == question.question &&
                                      q.timestamp == question.timestamp,
                                );
                                if (historyIndex != -1) {
                                  question.isFavorite = false;
                                  await HistoryService.updateQuestion(historyIndex, question);
                                  _loadFavorites();
                                }
                              },
                              child: const Icon(
                                Icons.favorite,
                                color: AppColors.danger,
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

