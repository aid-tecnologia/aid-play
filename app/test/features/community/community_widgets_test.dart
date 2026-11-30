import 'package:aid_play/core/theme/app_theme.dart';
import 'package:aid_play/features/comments/data/comment_providers.dart';
import 'package:aid_play/features/comments/presentation/comments_section.dart';
import 'package:aid_play/features/ratings/data/rating_providers.dart';
import 'package:aid_play/features/ratings/presentation/rate_review_modal.dart';
import 'package:aid_play/features/ratings/presentation/ratings_reviews_screen.dart';
import 'package:aid_play/features/reports/data/report_providers.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/memory_community_repositories.dart';

Widget _harness({
  required Widget child,
  required MemoryRatingRepository ratings,
  required MemoryCommentRepository comments,
  required MemoryReportRepository reports,
}) {
  return ProviderScope(
    overrides: [
      ratingRepositoryProvider.overrideWithValue(ratings),
      commentRepositoryProvider.overrideWithValue(comments),
      reportRepositoryProvider.overrideWithValue(reports),
      currentUserIdProvider.overrideWithValue('user-a'),
    ],
    child: MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets('tela de avaliações mostra média, distribuição e comentários', (
    tester,
  ) async {
    final ratings = MemoryRatingRepository(currentUserId: 'user-a');
    await ratings.upsert(channelId: 'channel-1', score: 5);
    final comments = MemoryCommentRepository(currentUserId: 'user-a');
    await comments.create(channelId: 'channel-1', content: 'Ótimo canal');
    final reports = MemoryReportRepository(currentUserId: 'user-a');

    await tester.pumpWidget(
      _harness(
        ratings: ratings,
        comments: comments,
        reports: reports,
        child: const RatingsReviewsScreen(
          channelId: 'channel-1',
          channelName: 'BBC World News',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BBC World News'), findsWidgets);
    expect(find.text('Escrever avaliação'), findsWidgets);
    expect(find.text('5.0'), findsWidgets);
    expect(find.textContaining('recomendam'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(5));

    // O comentário ficou abaixo da dobra com o banner de recomendação.
    await tester.scrollUntilVisible(
      find.text('Ótimo canal'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ótimo canal'), findsWidgets);
    expect(find.text('Útil'), findsWidgets);
  });

  testWidgets('modal salva nota e comentário nos repositórios', (tester) async {
    final ratings = MemoryRatingRepository(currentUserId: 'user-a');
    final comments = MemoryCommentRepository(currentUserId: 'user-a');
    final reports = MemoryReportRepository(currentUserId: 'user-a');

    await tester.pumpWidget(
      _harness(
        ratings: ratings,
        comments: comments,
        reports: reports,
        child: const Scaffold(body: RateReviewModal(channelId: 'channel-1')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.star_border_rounded).at(3));
    await tester.enterText(find.byType(TextField), '_stream impecável_');
    await tester.scrollUntilVisible(
      find.text('Enviar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(ratings.items, hasLength(1));
    expect(ratings.items.single.score, 4);
    expect(comments.items.single.content, '_stream impecável_');
  });

  testWidgets('denúncia de comentário cria registro aberto', (tester) async {
    final ratings = MemoryRatingRepository(currentUserId: 'user-a');
    final reports = MemoryReportRepository(currentUserId: 'user-a');
    final comments = MemoryCommentRepository(
      currentUserId: 'user-a',
      reportRepository: reports,
    );
    // Troca a sessão para simular um comentário publicado por outro usuário.
    comments.currentUserId = 'user-b';
    await comments.create(channelId: 'channel-1', content: 'Comentário alheio');
    comments.currentUserId = 'user-a';

    await tester.pumpWidget(
      _harness(
        ratings: ratings,
        comments: comments,
        reports: reports,
        child: const Scaffold(
          body: SingleChildScrollView(
            child: CommentsSection(channelId: 'channel-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.flag_outlined).first);
    await tester.tap(find.byIcon(Icons.flag_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Denunciar conteúdo'), findsWidgets);

    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(reports.items, hasLength(1));
    expect(reports.items.single.targetType, ReportTargetTypes.comment);
    expect(reports.items.single.status, ReportStatuses.open);
  });
}
