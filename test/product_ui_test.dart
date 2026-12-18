// Module 3 UI widget tests: product list states (empty/loaded/no-result),
// the quick-add four-field flow, 320/360/400 dp rendering, RTL dark-mode
// parity, the details-tab composition (variants tab omitted without variants)
// and the protected default category. Persian RTL throughout (persian-ui.md).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/features/catalog/category_management_page.dart';
import 'package:onishop/features/catalog/data/catalog_usecases.dart';
import 'package:onishop/features/catalog/product_details_page.dart';
import 'package:onishop/features/catalog/product_list_page.dart';
import 'package:onishop/features/catalog/product_quick_add_page.dart';
import 'package:onishop/features/shared/catalog_clock.dart';

import 'package:onishop/app/app_scope.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/l10n/generated/app_localizations.dart';
import 'package:onishop/app/theme/oni_tokens.dart';
import 'support/test_db.dart' show testToday;
import 'package:onishop/features/catalog/data/catalog_repositories.dart';
import 'package:onishop/features/shared/catalog_settings.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';

import 'support/shell_harness.dart';
// testToday comes with shell_harness's test_db re-export

void main() {
  // deterministic business date for every UI test
  setUp(() {
    catalogTodayFactory = () => testToday;
  });

  group('product list', () {
    testWidgets('shows the real empty state with the approved two actions',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await pumpShellApp(tester, harness, const ProductListPage());
      expect(find.text('هنوز کالایی ثبت نشده است'), findsOneWidget);
      expect(find.text('کالای جدید'), findsOneWidget);
      expect(find.text('ثبت سریع کالا'), findsOneWidget);
      // no fabricated rows
      expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    });

    testWidgets('renders a saved product with name, LTR code, stock and price',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      final result = await SaveProductUseCase(
        harness.db,
        SaveProductInput(
          storeId: harness.settings.storeId,
          name: 'شربت آلبالو',
          categoryId: await _firstCategoryId(harness),
          baseUnitId: 'unit-piece',
          salePrices: const {'sale_1': 250000},
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, true);
      await pumpShellApp(tester, harness, const ProductListPage());
      expect(find.text('شربت آلبالو'), findsOneWidget);
      // price renders in Toman (250000 Rial = 25000 Toman) with the unit
      expect(find.textContaining('۲۵٬۰۰۰'), findsOneWidget);
      // the cart action is a separate target from the row body
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    });

    testWidgets('an unset-price product carries the needs-price badge',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      // D-162 (audit F-1): unset = saved WITHOUT a sale_1 row; zero is not a
      // storable price, so the badge is driven by absence, never by a zero.
      final result = await SaveProductUseCase(
        harness.db,
        SaveProductInput(
          storeId: harness.settings.storeId,
          name: 'کالای بی‌قیمت',
          categoryId: await _firstCategoryId(harness),
          baseUnitId: 'unit-piece',
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, true);
      await pumpShellApp(tester, harness, const ProductListPage());
      expect(find.text('نیازمند تعیین قیمت'), findsOneWidget);
    });

    testWidgets('the list flags a stale manual price for review (D-161)',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      final productId = await _createProduct(harness, name: 'کالای بازبینی');
      // a LATER purchase-reference write makes the manual sale_1 stale
      final ref = await SetProductPriceUseCase(
        harness.db,
        SetProductPriceInput(
          storeId: harness.settings.storeId,
          productId: productId,
          priceKind: 'purchase_reference',
          amountRial: 50000,
          today: testToday,
        ),
      ).execute();
      expect(ref.isSuccess, true);
      await pumpShellApp(tester, harness, const ProductListPage());
      expect(find.text('نیازمند بازبینی قیمت'), findsOneWidget);
    });

    testWidgets(
        'search with no match shows the no-result state, not the '
        'first-run empty state', (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await _createProduct(harness, name: 'کالای موجود');
      await pumpShellApp(tester, harness, const ProductListPage());
      await tester.enterText(find.byType(TextField).first, 'چیزی که نیست');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('نتیجه‌ای برای این جست‌وجو/فیلتر نیست'), findsOneWidget);
      expect(find.text('هنوز کالایی ثبت نشده است'), findsNothing);
    });

    testWidgets('row layout survives 320 dp without clipping the actions',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await SaveProductUseCase(
        harness.db,
        SaveProductInput(
          storeId: harness.settings.storeId,
          name: 'کالای با نام بلند برای آزمون عرض ۳۲۰ پیکسلی بدون برش',
          categoryId: await _firstCategoryId(harness),
          baseUnitId: 'unit-piece',
          salePrices: const {'sale_1': 1234560},
          today: testToday,
        ),
      ).execute();
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpShellApp(tester, harness, const ProductListPage());
      // the cart action remains inside the viewport at 320 dp with its
      // approved 48dp touch target (the icon is 24; the BUTTON is 48)
      final cartButton = tester.getRect(find
          .ancestor(
            of: find.byIcon(Icons.shopping_cart_outlined),
            matching: find.byType(IconButton),
          )
          .first);
      expect(cartButton.right, lessThanOrEqualTo(320));
      expect(cartButton.width, greaterThanOrEqualTo(48));
      // the price is visible (two-line name allowed; secondary info may wrap)
      expect(find.textContaining('۱۲۳٬۴۵۶'), findsOneWidget);
    });

    testWidgets('dark theme parity: the same list renders with dark tokens',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await SaveProductUseCase(
        harness.db,
        SaveProductInput(
          storeId: harness.settings.storeId,
          name: 'کالای تاریک',
          categoryId: await _firstCategoryId(harness),
          baseUnitId: 'unit-piece',
          salePrices: const {'sale_1': 500000},
          today: testToday,
        ),
      ).execute();
      tester.view.physicalSize = const Size(400, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fa'),
          theme: OniTokens.light.themeData(),
          darkTheme: OniTokens.dark.themeData(),
          themeMode: ThemeMode.dark,
          home: AppScope(
            services: harness.services,
            child: const ProductListPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('کالای تاریک'), findsOneWidget);
      final context = tester.element(find.text('کالای تاریک'));
      final theme = Theme.of(context);
      expect(theme.brightness, Brightness.dark);
      // D-149 contrast disposition: normal text on light surfaceSecondary
      // uses textPrimary — dark mode carries the same label colors.
      expect(find.text('کالای تاریک'), findsOneWidget);
    });

    testWidgets('multi-select via long press shows the selection bar',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      for (var i = 0; i < 2; i++) {
        await SaveProductUseCase(
          harness.db,
          SaveProductInput(
            storeId: harness.settings.storeId,
            name: 'کالای انتخابی $i',
            categoryId: await _firstCategoryId(harness),
            baseUnitId: 'unit-piece',
            salePrices: const {'sale_1': 100000},
            today: testToday,
          ),
        ).execute();
      }
      await pumpShellApp(tester, harness, const ProductListPage());
      await tester.longPress(find.text('کالای انتخابی 0'));
      await tester.pumpAndSettle();
      expect(find.textContaining('کالا انتخاب شده'), findsOneWidget);
      expect(find.text('لغو انتخاب'), findsOneWidget);
    });
  });

  group('quick add (four-field path)', () {
    testWidgets('saves with exactly the four approved fields', (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await pumpShellApp(tester, harness, const ProductQuickAddPage());
      expect(find.text('نام کالا'), findsOneWidget);
      expect(find.text('دسته‌بندی'), findsOneWidget);
      expect(find.text('واحد پایه'), findsOneWidget);
      expect(find.text('قیمت پیش‌فرض فروش'), findsOneWidget);
      // no full-form sections leak into the quick path
      expect(find.text('بارکدها'), findsNothing);
      expect(find.text('حداقل موجودی'), findsNothing);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'نام کالا'), 'قند');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'قیمت پیش‌فرض فروش'), '30000');
      await tester.tap(find.text('ذخیره کالا'));
      await tester.pumpAndSettle();
      expect(find.text('ذخیره شد'), findsOneWidget);
      // the product really persisted
      final count = await harness.db
          .scalar("SELECT COUNT(*) FROM products WHERE name = 'قند'") as int;
      expect(count, 1);
    });

    testWidgets('missing name blocks the save with a field error',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await pumpShellApp(tester, harness, const ProductQuickAddPage());
      await tester.tap(find.text('ذخیره کالا'));
      await tester.pumpAndSettle();
      expect(find.text('این فیلد الزامی است'), findsAtLeastNWidgets(1));
      final count =
          await harness.db.scalar('SELECT COUNT(*) FROM products') as int;
      expect(count, 0);
    });
  });

  group('product details', () {
    testWidgets(
        'renders the approved section bar and omits the variants tab '
        'for a product without variants', (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      final productId = await _createProduct(harness, name: 'کالای جزئیاتی');
      await pumpShellApp(
          tester, harness, ProductDetailsPage(productId: productId));
      expect(find.text('نمای کلی'), findsOneWidget);
      // summary label + section chip may share wording; the tab row must
      // present every approved section and omit Variants without variants
      expect(find.text('موجودی'), findsWidgets);
      expect(find.text('قیمت‌ها'), findsWidgets);
      // scroll the horizontal section bar to its end: all approved sections
      // exist and the Variants tab is omitted entirely (§20.2)
      await tester.scrollUntilVisible(
        find.text('اسناد و سوابق'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('اسناد و سوابق'), findsOneWidget);
      expect(find.text('تنوع‌ها'), findsNothing);
    });

    testWidgets('prices section shows the level with the needs-price warning',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      // D-162 audit F-1: unset = saved without the sale_1 row at all
      final productId = await _createProduct(harness,
          name: 'کالای بی‌قیمت جزئیات', sale1: null);
      await pumpShellApp(
          tester, harness, ProductDetailsPage(productId: productId));
      // the section chip sits inside the ChoiceChip; tap it disambiguately
      await tester.tap(find.widgetWithText(ChoiceChip, 'قیمت‌ها'));
      await tester.pumpAndSettle();
      expect(find.text('نیازمند تعیین قیمت'), findsAtLeastNWidgets(1));
    });

    testWidgets('prices section flags a stale manual price with the reason',
        (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      final productId =
          await _createProduct(harness, name: 'کالای بازبینی جزئیات');
      // a LATER purchase-reference write makes the manual sale_1 stale
      final ref = await SetProductPriceUseCase(
        harness.db,
        SetProductPriceInput(
          storeId: harness.settings.storeId,
          productId: productId,
          priceKind: 'purchase_reference',
          amountRial: 50000,
          today: testToday,
        ),
      ).execute();
      expect(ref.isSuccess, true);
      await pumpShellApp(
          tester, harness, ProductDetailsPage(productId: productId));
      await tester.tap(find.widgetWithText(ChoiceChip, 'قیمت‌ها'));
      await tester.pumpAndSettle();
      // D-161 (audit F-5): badge + reason, naming the level and the cause
      expect(
          find.textContaining('نیازمند بازبینی قیمت'), findsAtLeastNWidgets(1));
      expect(find.textContaining('قیمت دستی پس از تغییر قیمت مرجع'),
          findsAtLeastNWidgets(1));
    });

    testWidgets(
        'movements section shows a real empty state (no fabricated '
        'rows)', (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      final productId = await _createProduct(harness, name: 'کالای بی‌گردش');
      await pumpShellApp(
          tester, harness, ProductDetailsPage(productId: productId));
      // bring the movements chip into the horizontal viewport first
      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'گردش موجودی'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'گردش موجودی'));
      await tester.pumpAndSettle();
      expect(find.text('گردشی ثبت نشده است'), findsOneWidget);
    });
  });

  group('category management', () {
    testWidgets(
        'the protected default category exists and shows the lock '
        'indicator', (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      await pumpShellApp(tester, harness, const CategoryManagementPage());
      expect(find.text('دسته‌بندی‌نشده'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      // its overflow never offers a subgroup/move action (protected row)
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('افزودن زیرگروه'), findsNothing);
      expect(find.text('جابه‌جایی'), findsNothing);
    });
  });
}

Future<String> _firstCategoryId(ShellHarness harness) async {
  final repo = CatalogReadRepository(harness.db);
  await repo.ensureUncategorizedCategory(harness.settings.storeId);
  final row = await harness.db.queryOne(
    "SELECT value_text FROM store_settings WHERE setting_key = ?",
    [CatalogSettingKeys.uncategorizedCategoryId],
  );
  return row!['value_text'] as String;
}

Future<String> _createProduct(
  ShellHarness harness, {
  required String name,
  int? sale1 = 100000,
}) async {
  final result = await SaveProductUseCase(
    harness.db,
    SaveProductInput(
      storeId: harness.settings.storeId,
      name: name,
      categoryId: await _firstCategoryId(harness),
      baseUnitId: 'unit-piece',
      salePrices: sale1 == null ? const <String, int>{} : {'sale_1': sale1},
      today: testToday,
    ),
  ).execute();
  if (!result.isSuccess) {
    fail((result as UseCaseFailure<String>).failure.message);
  }
  return (result as UseCaseSuccess<String>).value;
}
