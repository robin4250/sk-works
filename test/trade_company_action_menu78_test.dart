import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/companies/trade_company_action_menu.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(768, 1024),
  ]) {
    testWidgets(
      'company destinations use full screen and return selected action $size',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        int? selected;
        await t.pumpWidget(
          MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    selected = await Navigator.of(c).push<int>(
                      MaterialPageRoute(
                        builder: (_) => const TradeCompanyActionMenu<int>(
                          companyName: '長い会社名のテスト会社',
                          actions: [
                            TradeCompanyMenuAction(
                              1,
                              Icons.receipt_long,
                              '手当明細',
                              '手当の明細と支給条件を確認',
                            ),
                            TradeCompanyMenuAction(
                              2,
                              Icons.business,
                              '会社情報',
                              '会社の登録内容を確認',
                            ),
                          ],
                          otherActions: [
                            TradeCompanyMenuAction(
                              3,
                              Icons.delete,
                              '削除',
                              '会社の登録を削除する前に確認',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text('会社を開く'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('会社を開く'));
        await t.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(t.getSize(find.byType(Scaffold).last), size);
        expect(find.text('削除').hitTestable(), findsNothing);
        await t.tap(find.text('手当明細'));
        await t.pumpAndSettle();
        expect(selected, 1);
        expect(t.takeException(), isNull);
      },
    );
  }
}
