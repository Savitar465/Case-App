import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/contact_launcher.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_type.dart';
import '../bloc/item_list_cubit.dart';
import '../widgets/business_items_section.dart';

/// "Ver todas": the catalog of a business. Customers pick one or more items
/// and ask about them on WhatsApp.
class ItemListPage extends StatefulWidget {
  const ItemListPage({
    super.key,
    required this.businessId,
    required this.businessName,
    this.whatsapp,
    this.cubit,
    this.initialItem,
  });

  static const String routeName = '/items';

  final String businessId;
  final String businessName;

  /// Without a number there is nobody to ask, so items aren't selectable.
  final String? whatsapp;

  /// The business profile's cubit, so its Servicios / Productos tab carries
  /// over. When null, the page loads its own.
  final ItemListCubit? cubit;

  /// Item already selected when the page opens.
  final Item? initialItem;

  @override
  State<ItemListPage> createState() => _ItemListPageState();
}

class _ItemListPageState extends State<ItemListPage> {
  late final Map<String, Item> _selected = {
    if (widget.initialItem case final item?) item.id: item,
  };

  bool get _canAsk => widget.whatsapp?.trim().isNotEmpty ?? false;

  void _toggle(Item item) {
    setState(() {
      if (_selected.remove(item.id) == null) _selected[item.id] = item;
    });
  }

  String get _message {
    final name = widget.businessName;
    final items = _selected.values.toList();
    if (items.isEmpty) {
      return 'Hola $name, quisiera hacer una consulta sobre sus servicios y '
          'productos.';
    }
    if (items.length == 1) {
      final item = items.single;
      final kind = item.type == ItemType.service
          ? 'el servicio'
          : 'el producto';
      return 'Hola $name, me interesa consultar sobre $kind "${item.name}" '
          '(${formatItemPrice(item.currency, item.price)}). '
          '¿Tienen disponibilidad o más información?';
    }
    return [
      'Hola $name, me interesa consultar sobre los siguientes '
          'productos/servicios:',
      for (final item in items)
        '• ${item.name} (${formatItemPrice(item.currency, item.price)})',
      '',
      '¿Tienen disponibilidad o más información?',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(
        backgroundColor: context.palette.page,
        title: const Text('Productos y servicios'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: BusinessItemsSection(
          businessId: widget.businessId,
          cubit: widget.cubit,
          asCards: false,
          selectedItemIds: _selected.keys.toSet(),
          onItemTap: _canAsk ? _toggle : null,
        ),
      ),
      bottomNavigationBar: _canAsk
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _AskButton(
                itemNames: [for (final item in _selected.values) item.name],
                onPressed: () => ContactLauncher.openWhatsApp(
                  context,
                  widget.whatsapp!,
                  message: _message,
                ),
              ),
            )
          : null,
    );
  }
}

class _AskButton extends StatelessWidget {
  const _AskButton({required this.itemNames, required this.onPressed});

  final List<String> itemNames;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.whatsapp,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      icon: const FaIcon(FontAwesomeIcons.whatsapp),
      label: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Consultar por WhatsApp',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (itemNames.isNotEmpty)
            Text(
              itemNames.join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
        ],
      ),
    );
  }
}
