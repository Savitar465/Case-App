import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/promotion_draft.dart';
import '../../widgets/flash_offer_fields.dart';
import '../../widgets/promotion_widgets.dart';
import 'select_offer_items_page.dart';

/// "Crear Combo": several items (with quantities) sold together at one
/// price, with an optional photo. Pops a [PromotionDraft] of type combo.
class ComboPromotionPage extends StatefulWidget {
  const ComboPromotionPage({
    super.key,
    required this.items,
    this.allItems = const [],
    this.initial,
    this.initialImageUrl,
  });

  final List<CatalogItem> items;

  /// Choices for "Agregar otro producto"; empty hides the button.
  final List<CatalogItem> allItems;

  /// Set when editing an existing combo.
  final PromotionDraft? initial;

  /// Public URL of the stored combo photo, when editing.
  final String? initialImageUrl;

  @override
  State<ComboPromotionPage> createState() => _ComboPromotionPageState();
}

class _ComboPromotionPageState extends State<ComboPromotionPage> {
  late final _editor = FlashOfferEditor(
    window: widget.initial?.window ?? defaultPromotionWindow(),
  );
  late List<PromotionLine> _lines =
      widget.initial?.lines.toList() ??
      [for (final item in widget.items) PromotionLine(item: item)];
  late final _price = TextEditingController(
    text: widget.initial == null
        ? ''
        : formatAmount(widget.initial!.comboPrice),
  );

  /// Newly picked local photo.
  String? _photoPath;

  /// Stored photo still kept (edit only).
  late String? _keptImagePath = widget.initial?.existingImagePath;
  late String? _keptImageUrl = widget.initialImageUrl;

  bool get _isEdit => widget.initial != null;

  double get _regular =>
      _lines.fold(0, (sum, line) => sum + line.item.price * line.quantity);

  double? get _comboPrice => double.tryParse(_price.text.replaceAll(',', '.'));

  @override
  void dispose() {
    _editor.dispose();
    _price.dispose();
    super.dispose();
  }

  void _setQuantity(int index, int quantity) => setState(() {
    _lines[index] = PromotionLine(item: _lines[index].item, quantity: quantity);
  });

  void _remove(int index) => setState(() => _lines.removeAt(index));

  Future<void> _addProducts() async {
    final picked = await Navigator.of(context).push<List<CatalogItem>>(
      MaterialPageRoute(
        builder: (_) => SelectOfferItemsPage(
          items: widget.allItems,
          initialSelection: [for (final line in _lines) line.item],
          pickOnly: true,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final quantities = {for (final line in _lines) line.item.id: line.quantity};
    setState(() {
      _lines = [
        for (final item in picked)
          PromotionLine(item: item, quantity: quantities[item.id] ?? 1),
      ];
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() => _photoPath = picked.path);
    } catch (_) {
      if (!mounted) return;
      showPromoError(context, 'No se pudo abrir la galería.');
    }
  }

  void _removePhoto() => setState(() {
    _photoPath = null;
    _keptImagePath = null;
    _keptImageUrl = null;
  });

  void _submit() {
    if (_lines.length < 2) {
      showPromoError(context, 'Un combo necesita al menos 2 productos');
      return;
    }
    final price = _comboPrice;
    if (price == null || price <= 0) {
      showPromoError(context, 'Define el precio del combo');
      return;
    }
    if (price >= _regular) {
      showPromoError(
        context,
        'El precio del combo debe ser menor a Bs ${formatAmount(_regular)}',
      );
      return;
    }
    final window = _editor.buildWindow(
      onError: (message) => showPromoError(context, message),
      withRepeat: false,
    );
    if (window == null) return;
    final names = _lines.map((line) => line.item.name).join(' + ');
    Navigator.of(context).pop(
      PromotionDraft(
        type: PromotionType.combo,
        window: window,
        lines: List.unmodifiable(_lines),
        comboPrice: price,
        comboTitle: 'Combo: $names',
        imagePath: _photoPath,
        existingImagePath: _photoPath == null ? _keptImagePath : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = _comboPrice;
    final savings = price == null ? 0 : _regular - price;
    return PromotionScaffold(
      title: _isEdit ? 'Editar Combo' : 'Crear Combo',
      buttonLabel: _isEdit ? 'Guardar cambios' : 'Crear',
      onPressed: _submit,
      children: [
        _Header(
          icon: Icons.card_giftcard_rounded,
          title: '¿Qué productos incluir en tu combo?',
          subtitle: 'Selecciona los productos y la cantidad',
          large: true,
        ),
        const SizedBox(height: 12),
        PromoCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            children: [
              if (_lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Agrega los productos del combo.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ),
              for (var i = 0; i < _lines.length; i++) ...[
                if (i > 0) Divider(height: 1, color: context.palette.border),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      ItemThumb(url: _lines[i].item.photoUrl, size: 48),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _lines[i].item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      RoundStepper(
                        value: _lines[i].quantity.toDouble(),
                        onChanged: (value) => _setQuantity(i, value.round()),
                      ),
                      IconButton(
                        tooltip: 'Quitar',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _remove(i),
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: AppColors.purple,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.allItems.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: _addProducts,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agregar otro producto'),
              style: TextButton.styleFrom(
                foregroundColor: promoInkOf(context),
                backgroundColor: context.palette.purpleSurface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const _Header(
          icon: Icons.sell_rounded,
          title: 'Precio del combo',
          subtitle: 'Define un precio especial',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _price,
          onChanged: (_) => setState(() {}),
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: promoInkOf(context),
          ),
          decoration: InputDecoration(
            hintText: 'Bs 0',
            prefixText: 'Bs ',
            filled: true,
            fillColor: context.palette.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: context.palette.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.purple),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          savings > 0
              ? 'Precio normal: Bs ${formatAmount(_regular)} · '
                    'El cliente ahorra Bs ${formatAmount(savings.toDouble())}'
              : 'Precio normal: Bs ${formatAmount(_regular)}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: context.palette.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        const _Header(
          icon: Icons.photo_camera_rounded,
          title: 'Imagen del combo (opcional)',
          subtitle: 'Sube una foto mostrando todos los productos',
        ),
        const SizedBox(height: 10),
        _ComboPhoto(
          localPath: _photoPath,
          url: _keptImageUrl,
          onPick: _pickPhoto,
          onRemove: _removePhoto,
        ),
        PromoScheduleSection(
          title: 'Vigencia de la promoción',
          editor: _editor,
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.large = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.purple, size: large ? 38 : 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: large ? 18 : 16,
                  fontWeight: FontWeight.w800,
                  color: promoInkOf(context),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ComboPhoto extends StatelessWidget {
  const _ComboPhoto({
    required this.localPath,
    required this.url,
    required this.onPick,
    required this.onRemove,
  });

  final String? localPath;
  final String? url;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final local = localPath;
    final remote = url;
    final hasPhoto = local != null || remote != null;
    final button = OutlinedButton.icon(
      onPressed: onPick,
      icon: const Icon(Icons.photo_camera_outlined),
      label: Text(hasPhoto ? 'Cambiar imagen' : 'Subir imagen'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.purple,
        side: const BorderSide(color: AppColors.purple),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    if (!hasPhoto) return Align(alignment: Alignment.centerLeft, child: button);
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 140,
                height: 100,
                child: local != null
                    ? Image.file(File(local), fit: BoxFit.cover)
                    : Image.network(remote!, fit: BoxFit.cover),
              ),
            ),
            Positioned(
              top: -8,
              right: -8,
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.purple,
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(child: button),
      ],
    );
  }
}
