import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('API date & enum helpers', () {
    test('formats and parses YYYY-MM-DD calendar dates cleanly', () {
      expect(
        RupiahFormatter.formatApiDate(DateTime(2026, 2, 5, 19, 30)),
        '2026-02-05',
      );
      expect(
        RupiahFormatter.parseApiDate('2026-12-13'),
        DateTime(2026, 12, 13),
      );
      expect(
        () => RupiahFormatter.parseApiDate('not-a-date'),
        throwsFormatException,
      );
    });

    test('maps ExpenseCategory and ExpenseSource API values safely', () {
      expect(ExpenseCategory.fromApiValue('Makan'), ExpenseCategory.makan);
      expect(ExpenseCategory.fromApiValue('ngopi'), ExpenseCategory.ngopi);
      expect(
        ExpenseCategory.fromApiValue('Transport'),
        ExpenseCategory.transport,
      );
      expect(ExpenseCategory.fromApiValue('unknown'), ExpenseCategory.lainnya);

      expect(
        ExpenseSource.fromApiValue('split_bill'),
        ExpenseSource.splitBill,
      );
      expect(ExpenseSource.fromApiValue('manual'), ExpenseSource.manual);
      expect(ExpenseSource.fromApiValue(null), ExpenseSource.manual);
    });
  });

  group('Model JSON serialization', () {
    test('UserModel serializes and deserializes cleanly', () {
      final user = UserModel.fromJson({
        'id': 1,
        'name': 'Kresna',
        'email': 'kresna@bonkuin.id',
      });

      expect(
        user,
        const UserModel(id: 1, name: 'Kresna', email: 'kresna@bonkuin.id'),
      );
      expect(user.toJson(), {
        'id': 1,
        'name': 'Kresna',
        'email': 'kresna@bonkuin.id',
      });
    });

    test('ExpenseModel parses backend payload and serializes create payload', () {
      final model = ExpenseModel.fromJson({
        'id': 42,
        'amount': 25000,
        'category': 'Ngopi',
        'note': 'Kopi susu',
        'spent_at': '2026-12-13',
        'source': 'split_bill',
      });

      expect(
        model,
        ExpenseModel(
          id: 42,
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          spentAt: DateTime(2026, 12, 13),
          source: ExpenseSource.splitBill,
        ),
      );

      expect(
        ExpenseModel.createPayload(
          amount: 30000,
          category: ExpenseCategory.makan,
          note: '  Ayam bakar  ',
          spentAt: DateTime(2026, 12, 13, 18, 0),
        ),
        {
          'amount': 30000,
          'category': 'Makan',
          'note': 'Ayam bakar',
          'spent_at': '2026-12-13',
        },
      );

      expect(
        ExpenseModel.createPayload(
          amount: 10000,
          category: ExpenseCategory.transport,
          note: '   ',
          spentAt: DateTime(2026, 12, 13),
        ),
        {
          'amount': 10000,
          'category': 'Transport',
          'note': null,
          'spent_at': '2026-12-13',
        },
      );
    });

    test('Split bill input serializes snake_case JSON and response parses backend payload', () {
      const input = SaveSplitBillInput(
        title: 'Makan siang',
        taxPercent: 10,
        deliveryFee: 12000,
        myName: 'Aku',
        saveMyShare: true,
        items: [
          SplitBillItemInput(
            id: '1',
            name: 'Ayam bakar',
            price: 30000,
            participants: ['Aku', 'Budi'],
          ),
        ],
      );

      expect(input.toApiJson(spentAt: DateTime(2026, 12, 13)), {
        'title': 'Makan siang',
        'tax_percent': 10.0,
        'delivery_fee': 12000,
        'my_name': 'Aku',
        'save_my_share': true,
        'spent_at': '2026-12-13',
        'items': [
          {
            'id': '1',
            'name': 'Ayam bakar',
            'price': 30000,
            'participants': ['Aku', 'Budi'],
          },
        ],
      });

      final parsed = SplitBillSaveResponse.fromJson({
        'split_bill': {
          'id': 1,
          'title': 'Makan siang',
          'tax_percent': 10,
          'delivery_fee': 12000,
          'items_subtotal': 30000,
          'total_tax': 3000,
          'total_amount': 45000,
          'created_at': '2026-12-13T12:00:00.000Z',
        },
        'per_person': [
          {
            'name': 'Aku',
            'subtotal': 15000,
            'tax_share': 1500,
            'delivery_share': 6000,
            'total': 22500,
          },
          {
            'name': 'Budi',
            'subtotal': 15000,
            'tax_share': 1500,
            'delivery_share': 6000,
            'total': 22500,
          },
        ],
        'saved_expense': {
          'id': 2,
          'amount': 22500,
          'category': 'Makan',
          'note': 'Makan siang',
          'spent_at': '2026-12-13',
          'source': 'split_bill',
          'created_at': '2026-12-13T12:00:00.000Z',
        },
      });

      expect(parsed.title, 'Makan siang');
      expect(parsed.taxPercent, 10.0);
      expect(parsed.deliveryFee, 12000);
      expect(parsed.result.itemsSubtotal, 30000);
      expect(parsed.result.totalTax, 3000);
      expect(parsed.result.grandTotal, 45000);
      expect(parsed.result.perPerson.length, 2);
      expect(parsed.result.perPerson[0].total, 22500);
      expect(parsed.savedExpense?.source, ExpenseSource.splitBill);
      expect(parsed.savedExpense?.amount, 22500);
    });
  });
}
