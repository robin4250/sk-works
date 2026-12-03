import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/group_checkout_dialog.dart';
import 'package:sk_works/features/attendance/group_checkout_repository.dart';

class RetryRepository implements GroupCheckoutRepository {
  final List<GroupCheckoutRequest> requests = [];
  @override
  Future<List<GroupCheckoutCandidate>?> loadIfEnabled(
    String anchorId,
    DateTime workDate,
  ) async => throw StateError('This test supplies its initial roster');
  @override
  Future<void> commit(GroupCheckoutRequest request) async {
    requests.add(request);
    if (requests.length == 1) {
      throw StateError('通信失敗');
    }
  }
}

void main() {
  testWidgets(
    'continue without sending leaves directly and never writes checkout',
    (tester) async {
      final repository = RetryRepository();
      final date = DateTime(2026, 10, 31);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GroupCheckoutPage(
                    repository: repository,
                    anchorId: 'anchor',
                    workDate: date,
                    initialCandidates: [
                      GroupCheckoutCandidate(
                        sourceId: 'pending',
                        workerId: 'one',
                        name: '一人目',
                        workDate: date,
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('開く'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('開く'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('日報へ進む'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupCheckoutPage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.requests, isEmpty);
    },
  );
  testWidgets(
    'uncertain send retains confirmation and recovery when continuing is cancelled',
    (tester) async {
      final repository = RetryRepository();
      final date = DateTime(2026, 10, 31);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GroupCheckoutPage(
                    repository: repository,
                    anchorId: 'anchor',
                    workDate: date,
                    initialCandidates: [
                      GroupCheckoutCandidate(
                        sourceId: 'pending',
                        workerId: 'one',
                        name: '一人目',
                        workDate: date,
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('開く'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('開く'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('選択したメンバーを代理退勤'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('日報へ進む'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('戻る'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupCheckoutPage), findsOneWidget);
      expect(find.text('同じ内容で再確認'), findsOneWidget);
      expect(repository.requests.length, 1);
    },
  );
  testWidgets(
    'uncertain send retries identical token and leaves early checkout unselected',
    (tester) async {
      final repository = RetryRepository();
      final date = DateTime(2026, 10, 31);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GroupCheckoutPage(
                    repository: repository,
                    anchorId: 'anchor',
                    workDate: date,
                    initialCandidates: [
                      GroupCheckoutCandidate(
                        sourceId: 'pending',
                        workerId: 'one',
                        name: '一人目',
                        workDate: date,
                      ),
                      GroupCheckoutCandidate(
                        sourceId: 'early',
                        workerId: 'two',
                        name: '二人目',
                        workDate: date,
                        clockOutAt: DateTime(2026, 10, 31, 23),
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('開く'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('開く'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('選択したメンバーを代理退勤'));
      await tester.pumpAndSettle();
      expect(find.text('同じ内容で再確認'), findsOneWidget);
      final checkboxes = tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .toList();
      expect(checkboxes.every((box) => box.onChanged == null), isTrue);
      expect(repository.requests.single.sourceIds, ['pending']);
      await tester.tap(find.text('同じ内容で再確認'));
      await tester.pumpAndSettle();
      expect(repository.requests.length, 2);
      expect(repository.requests.last.token, repository.requests.first.token);
    },
  );
}
