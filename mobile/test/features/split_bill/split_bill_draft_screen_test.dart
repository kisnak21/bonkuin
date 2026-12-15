import 'package:bonkuin/app/app.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/split_bill/split_bill_screen.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app() => BonkuinApp(
  authRepository: FakeAuthRepository(
    delay: Duration.zero,
    initialUser: const UserModel(id: 1, name: 'Aku', email: 'aku@bonkuin.id'),
  ),
  expenseRepository: FakeExpenseRepository(
    delay: Duration.zero,
    initialExpenses: const [],
  ),
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('restores unsaved title and items after reopening the app', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split Bill'));
    await tester.pumpAndSettle();
    final titleField = find
        .descendant(
          of: find.byType(SplitBillScreen),
          matching: find.byType(TextField),
        )
        .first;
    await tester.enterText(titleField, 'Makan kantor');
    await tester.enterText(
      find.byKey(const ValueKey('item-name-0')),
      'Nasi ayam',
    );
    await tester.enterText(find.byKey(const ValueKey('item-price-0')), '30000');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split Bill'));
    await tester.pumpAndSettle();
    expect(find.text('Makan kantor'), findsOneWidget);
    expect(find.text('Nasi ayam'), findsOneWidget);
    expect(find.text('30000'), findsOneWidget);
  });
}
