import 'package:daily_expense/app/app.dart';
import 'package:daily_expense/app/providers.dart';
import 'package:daily_expense/core/utils/date_utils.dart';
import 'package:daily_expense/database/app_database.dart';
import 'package:daily_expense/features/categories/data/category_repository.dart';
import 'package:daily_expense/features/expenses/data/expense_repository.dart';
import 'package:daily_expense/features/settings/domain/app_settings.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'en_US';

  late AppDatabase db;
  late ExpenseRepository expenses;
  late CategoryRepository categories;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.select(db.categories).get();
    expenses = ExpenseRepository(db);
    categories = CategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialSettingsProvider.overrideWithValue(const AppSettings()),
        ],
        child: const DailyExpenseApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  testWidgets('dashboard shows totals, expenses, and primary navigation', (
    tester,
  ) async {
    final allCategories = await categories.getAll();
    final food = allCategories.firstWhere(
      (category) => category.name == 'Food & Groceries',
    );
    final now = DateTime.now();
    await expenses.create(
      description: 'Nasta',
      amount: 60,
      expenseDate: now,
      categoryId: food.id,
    );
    await expenses.create(
      description: 'Dinner',
      amount: 100,
      expenseDate: now.subtract(const Duration(days: 1)),
    );

    await pumpApp(tester);

    expect(find.text('Daily Expense'), findsOneWidget);
    expect(find.text('Spent in ${formatMonthYear(now)}'), findsOneWidget);
    expect(find.text('৳ 160'), findsOneWidget);
    expect(find.text('2 transactions'), findsOneWidget);
    expect(find.text('Nasta'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('Food & Groceries'), findsOneWidget);
    expect(find.byTooltip('Add expense'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
    expect(find.text('Nasta'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('2 expenses'), findsWidgets);

    await tester.tap(find.byIcon(Icons.bar_chart_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Reports'), findsWidgets);
    expect(find.text('Total spent'), findsOneWidget);
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('Food & Groceries'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('DATA & BACKUP'), findsOneWidget);
    expect(find.text('Export JSON backup'), findsOneWidget);
    expect(find.text('Restore from backup'), findsOneWidget);
    expect(find.byTooltip('Add expense'), findsNothing);

    await disposeApp(tester);
  });

  testWidgets('quick entry previews an addition expression and saves it', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.byKey(const Key('quickExpenseInput')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('quickExpenseInput')),
      'Nasta = 60+15',
    );
    await tester.pumpAndSettle();

    expect(find.text('Preview · ৳ 75'), findsOneWidget);
    expect(find.text('Nasta'), findsOneWidget);
    final description = tester.widget<TextField>(
      find.byKey(const Key('quickDescription')),
    );
    final amount = tester.widget<TextField>(
      find.byKey(const Key('quickAmount')),
    );
    expect(description.controller!.text, 'Nasta');
    expect(amount.controller!.text, '75');

    await tester.tap(find.byKey(const Key('saveExpenseButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Saved ৳ 75'), findsOneWidget);
    final saved = await db.allExpenses();
    expect(saved, hasLength(1));
    expect(saved.single.description, 'Nasta');
    expect(saved.single.amount, 75);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Expense'), findsOneWidget);
    expect(find.text('Nasta'), findsOneWidget);
    expect(find.text('৳ 75'), findsWidgets);

    await disposeApp(tester);
  });

  testWidgets('full form validates required fields and saves an expense', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Full form'));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);

    await tester.tap(find.byKey(const Key('saveExpenseButton')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a description.'), findsOneWidget);
    expect(find.text('Enter an amount greater than zero.'), findsOneWidget);
    expect(await db.allExpenses(), isEmpty);

    await tester.enterText(
      find.byKey(const Key('expenseDescription')),
      'Lunch',
    );
    await tester.enterText(find.byKey(const Key('expenseAmount')), '250');
    await tester.tap(find.byKey(const Key('saveExpenseButton')));
    await tester.pumpAndSettle();

    expect(find.text('Daily Expense'), findsOneWidget);
    final saved = await db.allExpenses();
    expect(saved, hasLength(1));
    expect(saved.single.description, 'Lunch');
    expect(saved.single.amount, 250);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('৳ 250'), findsWidgets);

    await disposeApp(tester);
  });

  testWidgets('history search and category filters narrow the list', (
    tester,
  ) async {
    final allCategories = await categories.getAll();
    final food = allCategories.firstWhere(
      (category) => category.name == 'Food & Groceries',
    );
    await expenses.create(
      description: 'Nasta',
      amount: 60,
      expenseDate: DateTime.now(),
      categoryId: food.id,
    );
    await expenses.create(
      description: 'Auto ride',
      amount: 40,
      expenseDate: DateTime.now(),
    );

    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Nasta'), findsOneWidget);
    expect(find.text('Auto ride'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search expenses'),
      'auto',
    );
    await tester.pumpAndSettle();
    expect(find.text('Auto ride'), findsOneWidget);
    expect(find.text('Nasta'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Nasta'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Uncategorized'));
    await tester.pumpAndSettle();

    expect(find.text('Nasta'), findsNothing);
    expect(find.text('Auto ride'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Uncategorized'), findsOneWidget);

    await disposeApp(tester);
  });
}
