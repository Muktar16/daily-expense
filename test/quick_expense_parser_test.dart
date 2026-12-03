import 'package:daily_expense/features/expenses/domain/quick_expense_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuickExpenseParser valid inputs', () {
    const cases = <(String, String, int)>[
      ('Nasta = 60', 'Nasta', 60),
      ('Dinner = 75', 'Dinner', 75),
      ('Gift = 500+1000', 'Gift', 1500),
      ('Transport = 20+30+50', 'Transport', 100),
      ('Metro recharge = 300', 'Metro recharge', 300),
      ('  Baby medicine   =  160  ', 'Baby medicine', 160),
      ('নারাস্তা = 45', 'নারাস্তা', 45),
      ('Lunch = 20 + 30 + 50', 'Lunch', 100),
      ('- Auto = 10', 'Auto', 10),
      ('Coffee: 120', 'Coffee', 120),
    ];

    for (final (input, description, amount) in cases) {
      test('parses "$input"', () {
        final result = QuickExpenseParser.parse(input);
        expect(result.isValid, isTrue);
        expect(result.description, description);
        expect(result.amount, amount);
      });
    }
  });

  group('QuickExpenseParser invalid inputs', () {
    const cases = <(String, String)>[
      ('', 'Type an expense'),
      ('Nasta', 'Use "description = amount"'),
      ('= 60', 'Use "description = amount"'),
      ('Nasta =', 'Use "description = amount"'),
      ('Nasta = -60', 'Negative amounts are not allowed'),
      ('Nasta = 60-10', 'Negative amounts are not allowed'),
      ('Nasta = 0', 'greater than zero'),
      ('Nasta = 0+20', 'greater than zero'),
      ('Nasta = 20.5', 'whole Taka'),
      ('Nasta = 20++30', 'whole numbers joined with'),
      ('Nasta = abc', 'whole numbers joined with'),
      ('Nasta = 60=70', 'whole numbers joined with'),
    ];

    for (final (input, message) in cases) {
      test('rejects "$input"', () {
        final result = QuickExpenseParser.parse(input);
        expect(result.isValid, isFalse);
        expect(result.error, contains(message));
      });
    }
  });
}
