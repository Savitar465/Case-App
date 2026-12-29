import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/core/theme/app_theme.dart';
import 'package:market_app/features/favorites/domain/entities/favorite_entry.dart';
import 'package:market_app/features/favorites/domain/entities/favorite_kind.dart';
import 'package:market_app/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:market_app/features/favorites/domain/usecases/refresh_favorites_use_case.dart';
import 'package:market_app/features/favorites/domain/usecases/toggle_favorite_use_case.dart';
import 'package:market_app/features/favorites/domain/usecases/watch_favorites_use_case.dart';
import 'package:market_app/features/favorites/presentation/bloc/favorites_cubit.dart';
import 'package:market_app/features/items/domain/entities/item.dart';
import 'package:market_app/features/items/domain/entities/item_type.dart';
import 'package:market_app/features/items/domain/repositories/item_repository.dart';
import 'package:market_app/features/items/presentation/pages/item_list_page.dart';
import 'package:market_app/features/items/presentation/widgets/business_items_section.dart';
import 'package:market_app/features/market/presentation/bloc/market_cubit.dart';
import 'package:market_app/features/notifications/data/models/app_notification_model.dart';
import 'package:market_app/features/offers/domain/entities/discount_type.dart';
import 'package:market_app/features/offers/domain/entities/offer_detail.dart';
import 'package:market_app/features/offers/presentation/widgets/offer_card.dart';

class _FakeFavorites implements FavoritesRepository {
  int toggles = 0;

  @override
  Stream<List<FavoriteEntry>> watchFavorites() => const Stream.empty();

  @override
  Future<void> refreshFavorites() async {}

  @override
  Future<bool> toggleFavorite({
    required FavoriteKind kind,
    required String targetId,
  }) async {
    toggles++;
    return true;
  }
}

class _FakeItems implements ItemRepository {
  _FakeItems(this.items);
  final List<Item> items;

  @override
  Stream<List<Item>> watchItems(String businessId) => Stream.value(items);

  @override
  Future<void> refreshItems(String businessId) async {}

  @override
  Future<Item?> getItem(String id) async => null;
}

FavoritesCubit _favorites(FavoritesRepository repo) => FavoritesCubit(
  watchFavorites: WatchFavoritesUseCase(repo),
  refreshFavorites: RefreshFavoritesUseCase(repo),
  toggleFavorite: ToggleFavoriteUseCase(repo),
);

Item _item(String id, String name) => Item(
  id: id,
  businessId: 'b',
  name: name,
  description: 'Una descripción bastante larga que ocupa dos líneas enteras.',
  type: ItemType.product,
  price: 85,
  currency: 'BOB',
  isActive: true,
  createdAt: DateTime(2026),
  createdBy: 'u',
);

void main() {
  test('browsing a category is not counted as a filter', () {
    const state = MarketState(
      selectedParentCategoryId: 'edu',
      selectedSubcategoryId: 'uni',
    );
    expect(state.activeFiltersCount, 0);
    expect(state.hasCategory, isTrue);
    expect(state.copyWith(openNowOnly: true).activeFiltersCount, 1);
  });

  test('notification times without an offset are read as UTC', () {
    AppNotificationModel parse(String at) =>
        AppNotificationModel.fromRemote({'id': 'n', 'created_at': at});
    final expected = DateTime.utc(2026, 12, 28, 0, 43, 40);
    expect(
      parse('2026-12-28T00:43:40').createdAt.isAtSameMomentAs(expected),
      isTrue,
    );
    expect(
      parse('2026-12-27T20:43:40-04:00').createdAt.isAtSameMomentAs(expected),
      isTrue,
    );
  });

  test('a second tap while a favorite is saving is ignored', () async {
    final repo = _FakeFavorites();
    final cubit = _favorites(repo);
    final first = cubit.toggle(FavoriteKind.business, 'b');
    await cubit.toggle(FavoriteKind.business, 'b');
    await first;
    expect(repo.toggles, 1);
    expect(cubit.state.isFavorite(FavoriteKind.business, 'b'), isTrue);
    await cubit.close();
  });

  Future<void> pump(WidgetTester tester, Widget child, {double width = 360}) {
    tester.view.physicalSize = Size(width, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      RepositoryProvider<ItemRepository>.value(
        value: _FakeItems([_item('1', 'Pizza pepperoni'), _item('2', 'Pasta')]),
        child: BlocProvider(
          create: (_) => _favorites(_FakeFavorites()),
          child: MaterialApp(theme: AppTheme.light, home: child),
        ),
      ),
    );
  }

  testWidgets('"Ver todas" names the selected items in the button', (
    tester,
  ) async {
    await pump(
      tester,
      ItemListPage(
        businessId: 'b',
        businessName: 'Pizza Center',
        whatsapp: '+59170000000',
        initialItem: _item('1', 'Pizza pepperoni'),
      ),
      width: 320,
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tester.tap(find.text('Pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Pizza pepperoni, Pasta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without WhatsApp items are not selectable', (tester) async {
    await pump(
      tester,
      const ItemListPage(businessId: 'b', businessName: 'Pizza Center'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Consultar por WhatsApp'), findsNothing);
    expect(find.byIcon(Icons.circle_outlined), findsNothing);
  });

  testWidgets('cards show price, dates and fit small widths', (tester) async {
    final now = DateTime(2026, 12, 13, 12);
    OfferDetail offer({DateTime? start, int? buy}) => OfferDetail(
      id: 'o$start$buy',
      businessId: 'b',
      businessName: 'Un negocio con nombre muy largo',
      title: 'Hamburguesa clásica con papas',
      discountType: DiscountType.percentage,
      discountValue: 20,
      originalPrice: 35,
      startDate: start,
      endDate: DateTime(2026, 12, 20, 21),
      buyQuantity: buy,
      payQuantity: buy == null ? null : 1,
    );
    await pump(
      tester,
      Scaffold(
        body: Column(
          children: [
            Row(
              children: [
                for (final o in [
                  offer(),
                  offer(buy: 2),
                  offer(start: DateTime(2026, 12, 14, 8)),
                ])
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: SizedBox(
                      width: 148,
                      height: OfferCard.height,
                      child: OfferCard(offer: o, now: now, onTap: () {}),
                    ),
                  ),
              ],
            ),
            ItemsCardsCarousel(items: [_item('1', 'Pizza pepperoni')]),
          ],
        ),
      ),
      width: 480,
    );
    expect(find.text('Bs 28'), findsNWidgets(2));
    expect(find.text('20% DTO.'), findsNWidgets(2));
    expect(find.text('2x1'), findsNWidgets(2));
    expect(find.text('Desde 14/12 08:00'), findsOneWidget);
    expect(find.textContaining('descripción'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
