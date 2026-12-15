import 'package:bonkuin/data/models/cached_expense_month.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/storage/expense_cache.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('conditional cleanup cannot erase a newer write from another storage instance', () async {
    final first = UserDataStorage(userId: 1, apiBaseUrl: 'https://bonkuin.vercel.app');
    final reopened = UserDataStorage(userId: 1, apiBaseUrl: 'https://bonkuin.vercel.app');
    await first.write('split_bill_draft', {'revision': 1});
    final cleanup = first.update('split_bill_draft', (_) => null);
    final newerDraft = reopened.write('split_bill_draft', {'revision': 2});
    await Future.wait([cleanup, newerDraft]);
    expect(await reopened.read('split_bill_draft'), {'revision': 2});
  });

  test('local records are isolated by account and API environment', () async {
    final first = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app/',
    );
    final sameUser = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    final otherUser = UserDataStorage(
      userId: 2,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    final otherApi = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'http://localhost:3000',
    );
    await first.write('split_bill_draft', {'title': 'Makan kantor'});
    expect(await sameUser.read('split_bill_draft'), {'title': 'Makan kantor'});
    expect(await otherUser.read('split_bill_draft'), isNull);
    expect(await otherApi.read('split_bill_draft'), isNull);
  });

  test(
    'concurrent cache removals preserve both completed deletions on disk',
    () async {
      final storage = UserDataStorage(
        userId: 1,
        apiBaseUrl: 'https://bonkuin.vercel.app',
      );
      final cache = ExpenseCache(storage: storage);
      final first = ExpenseModel(
        id: 1,
        amount: 25000,
        category: ExpenseCategory.ngopi,
        spentAt: DateTime(2026, 12, 15),
      );
      final second = ExpenseModel(
        id: 2,
        amount: 30000,
        category: ExpenseCategory.makan,
        spentAt: DateTime(2026, 12, 15),
      );
      await cache.save(
        '2026-12',
        CachedExpenseMonth(
          expenses: [first, second],
          updatedAt: DateTime(2026, 12, 15),
        ),
      );
      await Future.wait([
        cache.remove(first, DateTime(2026, 12, 16)),
        cache.remove(second, DateTime(2026, 12, 16)),
      ]);
      final restored = await ExpenseCache(storage: storage).read('2026-12');
      expect(restored?.expenses, isEmpty);
      expect(restored?.updatedAt, DateTime(2026, 12, 16));
    },
  );

  test('corrupt or wrongly scoped month data is ignored', () async {
    final storage = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    await storage.write('expenses:2026-12', {'items': 'broken'});
    expect(await ExpenseCache(storage: storage).read('2026-12'), isNull);
    await storage.write('expenses:2026-12', {
      'updated_at': '2026-12-15T10:00:00Z',
      'items': [
        {
          'id': 1,
          'amount': 25000,
          'category': 'Ngopi',
          'spent_at': '2026-11-30',
          'source': 'manual',
        },
      ],
    });
    expect(await ExpenseCache(storage: storage).read('2026-12'), isNull);
  });
}
