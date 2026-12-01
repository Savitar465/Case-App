import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/catalog_item.dart';
import '../../domain/entities/catalog_item_draft.dart';
import '../../domain/entities/catalog_offer.dart';
import '../../domain/entities/promotion_draft.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../bloc/catalog_cubit.dart';
import '../widgets/catalog_widgets.dart';
import '../widgets/flash_offer_fields.dart';
import 'catalog_list_page.dart';
import 'create_offer/combo_promotion_page.dart';
import 'create_offer/discount_promotion_page.dart';
import 'create_offer/flash_promotion_page.dart';
import 'create_offer/quantity_promotion_page.dart';
import 'create_offer/select_offer_items_page.dart';

/// Owner list of a business's offers ("Ofertas activas" on the dashboard):
/// create (flash, discount, quantity or combo), edit, pause/activate and
/// delete.
class ManageOffersPage extends StatelessWidget {
  const ManageOffersPage({
    super.key,
    required this.businessId,
    this.openCreateOnStart = false,
  });

  static const routeName = '/business/offers';

  final String businessId;

  /// Opens the create form once loaded (dashboard "Crear oferta").
  final bool openCreateOnStart;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CatalogCubit(
        repository: context.read<CatalogRepository>(),
        businessId: businessId,
      )..load(),
      child: _ManageOffersView(openCreateOnStart: openCreateOnStart),
    );
  }
}

class _ManageOffersView extends StatefulWidget {
  const _ManageOffersView({required this.openCreateOnStart});

  final bool openCreateOnStart;

  @override
  State<_ManageOffersView> createState() => _ManageOffersViewState();
}

class _ManageOffersViewState extends State<_ManageOffersView> {
  late bool _pendingCreate = widget.openCreateOnStart;

  /// "Crear oferta": pick items → promotion type → configure.
  Future<void> _create() async {
    final cubit = context.read<CatalogCubit>();
    final items = cubit.state.items.where((item) => item.isActive).toList();
    if (items.isEmpty) {
      await _askForItem();
      return;
    }
    final draft = await Navigator.of(context).push<PromotionDraft>(
      MaterialPageRoute(builder: (_) => SelectOfferItemsPage(items: items)),
    );
    if (draft != null) await cubit.savePromotion(draft);
  }

  Future<void> _edit(CatalogOffer offer) async {
    final cubit = context.read<CatalogCubit>();
    final page = _editPageFor(offer);
    if (page == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Esta oferta no está vinculada a tus productos y no se puede '
              'editar. Puedes pausarla o eliminarla.',
            ),
          ),
        );
      return;
    }
    final draft = await Navigator.of(
      context,
    ).push<PromotionDraft>(MaterialPageRoute(builder: (_) => page));
    if (draft != null) await cubit.savePromotion(draft, offerId: offer.id);
  }

  /// The configuration page prefilled with [offer], or null when its items
  /// are gone (legacy business-wide offers, deleted products).
  Widget? _editPageFor(CatalogOffer offer) {
    final schedule = offer.schedule;
    final window = OfferWindow(
      startDate: schedule.startDate,
      endDate: schedule.endDate,
      startTime: schedule.startTime,
      endTime: schedule.endTime,
      repeatWeekdays: schedule.repeatWeekdays,
    );
    if (offer.promoType == PromotionType.combo) {
      final lines = [
        for (final entry in offer.comboItems)
          if (_itemById(entry.itemId) case final item?)
            PromotionLine(item: item, quantity: entry.quantity),
      ];
      if (lines.isEmpty) return null;
      final items = context.read<CatalogCubit>().state.items;
      return ComboPromotionPage(
        items: [for (final line in lines) line.item],
        allItems: items.where((item) => item.isActive).toList(),
        initialImageUrl: offer.imageUrl,
        initial: PromotionDraft(
          type: PromotionType.combo,
          window: window,
          lines: lines,
          comboPrice: offer.comboPrice ?? offer.flashPrice,
          existingImagePath: offer.imagePath,
        ),
      );
    }
    final itemId = offer.itemId;
    final item = itemId == null ? null : _itemById(itemId);
    if (item == null) return null;
    return switch (offer.promoType) {
      PromotionType.flash => FlashPromotionPage(
        items: [item],
        initial: PromotionDraft(
          type: PromotionType.flash,
          window: window,
          lines: [PromotionLine(item: item, offerPrice: offer.flashPrice)],
        ),
      ),
      PromotionType.discount => DiscountPromotionPage(
        items: [item],
        initial: PromotionDraft(
          type: PromotionType.discount,
          window: window,
          lines: [PromotionLine(item: item)],
          discountMode: offer.discountMode,
          discountValue: offer.discountValue,
        ),
      ),
      PromotionType.quantity => QuantityPromotionPage(
        items: [item],
        initial: PromotionDraft(
          type: PromotionType.quantity,
          window: window,
          lines: [PromotionLine(item: item)],
          buyQuantity: offer.buyQuantity ?? 2,
          payQuantity: offer.payQuantity ?? 1,
        ),
      ),
      PromotionType.combo => null,
    };
  }

  Future<void> _delete(CatalogOffer offer) async {
    final cubit = context.read<CatalogCubit>();
    final confirmed = await confirmDestructive(
      context,
      title: '¿Eliminar oferta?',
      message:
          'La oferta de "${offer.itemName}" se eliminará para siempre. Si '
          'solo quieres detenerla por un tiempo, usa "Pausar".',
    );
    if (confirmed) await cubit.deleteOffer(offer);
  }

  /// Offers need an item: let the owner add one first, then come back.
  Future<void> _askForItem() async {
    final cubit = context.read<CatalogCubit>();
    final kind = await showModalBottomSheet<CatalogItemKind>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Primero agrega un producto o servicio',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Las ofertas se aplican a tus productos o servicios '
                'activos.',
                style: TextStyle(color: sheetContext.palette.textSecondary),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.purple,
                ),
                title: const Text('Agregar producto'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(CatalogItemKind.product),
              ),
              ListTile(
                leading: const Icon(
                  Icons.room_service_outlined,
                  color: AppColors.purple,
                ),
                title: const Text('Agregar servicio'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(CatalogItemKind.service),
              ),
            ],
          ),
        ),
      ),
    );
    if (kind == null || !mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: CatalogListPage.routeName),
        builder: (_) => CatalogListPage(
          businessId: cubit.state.businessId,
          kind: kind,
          openAddOnStart: true,
        ),
      ),
    );
    await cubit.load();
  }

  CatalogItem? _itemById(String id) {
    for (final item in context.read<CatalogCubit>().state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Active first, then scheduled, paused and expired.
  List<CatalogOffer> _sorted(List<CatalogOffer> offers, DateTime now) {
    const order = [
      CatalogOfferStatus.active,
      CatalogOfferStatus.scheduled,
      CatalogOfferStatus.paused,
      CatalogOfferStatus.expired,
    ];
    return [...offers]..sort(
      (a, b) => order
          .indexOf(a.statusAt(now))
          .compareTo(order.indexOf(b.statusAt(now))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(
        backgroundColor: context.palette.page,
        surfaceTintColor: context.palette.page,
        foregroundColor: context.palette.textPrimary,
        centerTitle: true,
        title: const Text(
          'Ofertas',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        backgroundColor: AppColors.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.local_offer_rounded),
        label: const Text('Crear oferta'),
      ),
      body: BlocConsumer<CatalogCubit, CatalogState>(
        listenWhen: (previous, current) =>
            catalogFeedbackChanged(previous, current) ||
            (!previous.hasLoaded && current.hasLoaded),
        listener: (context, state) {
          showCatalogFeedback(context, state);
          // Opened from "Crear oferta": wait for items before the form.
          if (_pendingCreate && state.hasLoaded) {
            _pendingCreate = false;
            _create();
          }
        },
        builder: (context, state) {
          if (!state.hasLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final offers = _sorted(state.offers, now);
          return RefreshIndicator(
            onRefresh: context.read<CatalogCubit>().load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              children: [
                if (offers.isEmpty)
                  const CatalogEmptyState(
                    icon: Icons.local_fire_department_outlined,
                    message:
                        'Aún no tienes ofertas. Crea una oferta, descuento, '
                        'promoción o combo para atraer más clientes.',
                  ),
                for (final offer in offers) ...[
                  _OfferTile(
                    offer: offer,
                    status: offer.statusAt(now),
                    isBusy: state.busyIds.contains(offer.id),
                    onEdit: () => _edit(offer),
                    onToggle: () => context.read<CatalogCubit>().setOfferActive(
                      offer,
                      isActive: !offer.isActive,
                    ),
                    onDelete: () => _delete(offer),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.offer,
    required this.status,
    required this.isBusy,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final CatalogOffer offer;
  final CatalogOfferStatus status;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final schedule = offer.schedule;
    final (label, color) = switch (status) {
      CatalogOfferStatus.active => ('Activa', const Color(0xFF22C55E)),
      CatalogOfferStatus.scheduled => ('Programada', AppColors.purple),
      CatalogOfferStatus.paused => ('Pausada', Colors.grey),
      CatalogOfferStatus.expired => ('Vencida', Colors.redAccent),
    };
    final type = offer.promoType.title;
    final buy = offer.buyQuantity;
    final pay = offer.payQuantity;
    return CatalogTile(
      imageUrl: offer.imageUrl,
      fallbackIcon: Icons.local_fire_department_outlined,
      title: offer.itemName,
      subtitle: offer.promoType == PromotionType.quantity && buy != null
          ? '$type: ${buy}x$pay · Bs ${formatAmount(offer.normalPrice)} c/u'
          : offer.normalPrice > 0
          ? '$type: Bs ${formatAmount(offer.normalPrice)} → '
                'Bs ${formatAmount(offer.flashPrice)}'
          : '$type: Bs ${formatAmount(offer.flashPrice)}',
      detail:
          '${formatDate(schedule.startDate)} – ${formatDate(schedule.endDate)}'
          ' · ${formatTime(schedule.startTime)}–${formatTime(schedule.endTime)}',
      badge: StatusChip(label: label, color: color),
      dimmed:
          status == CatalogOfferStatus.paused ||
          status == CatalogOfferStatus.expired,
      isBusy: isBusy,
      onTap: onEdit,
      actions: [
        CatalogAction('Editar', Icons.edit_outlined, onEdit),
        CatalogAction(
          offer.isActive ? 'Pausar' : 'Activar',
          offer.isActive
              ? Icons.pause_circle_outline
              : Icons.play_circle_outline,
          onToggle,
        ),
        CatalogAction(
          'Eliminar',
          Icons.delete_outline,
          onDelete,
          destructive: true,
        ),
      ],
    );
  }
}
