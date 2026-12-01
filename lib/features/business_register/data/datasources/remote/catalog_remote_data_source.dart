import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/catalog_item.dart';
import '../../../domain/entities/catalog_item_draft.dart';
import '../../../domain/entities/catalog_offer.dart';
import '../../../domain/entities/promotion_draft.dart';

/// Products, services and flash offers of a business, plus the storage
/// upload helper shared with business registration.
///
/// [insertCatalog] and [uploadPhoto] let Postgrest/Storage exceptions
/// escape (the registration publish maps them); the owner-facing methods
/// wrap them into [CatalogRemoteException].
class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _schema = 'public';
  static const String _businessesTable = 'businesses';
  static const String _itemsTable = 'items';
  static const String _itemImagesTable = 'item_images';
  static const String _offersTable = 'offers';
  static const String _offerItemsTable = 'offer_items';
  static const String _currency = 'BOB';
  static const String _imagesBucket = 'vikus';
  static const Uuid _uuid = Uuid();

  // ── Owner-facing reads ────────────────────────────────────────────────
  Future<List<CatalogItem>> fetchItems(String businessId) {
    return _guard(() async {
      final rows =
          await _client
                  .schema(_schema)
                  .from(_itemsTable)
                  .select('*, item_images(id, url, display_order)')
                  .eq('business_id', businessId)
                  .order('created_at', ascending: false)
              as List<dynamic>;
      return rows.whereType<Map<String, dynamic>>().map(_itemFromRow).toList();
    });
  }

  Future<List<CatalogOffer>> fetchOffers(String businessId) {
    return _guard(() async {
      final rows =
          await _client
                  .schema(_schema)
                  .from(_offersTable)
                  // `offers` reaches `items` both directly (item_id) and
                  // through `offer_items`, so the FK must be named.
                  .select(
                    '*, items!offers_item_id_fkey(name, price), '
                    'offer_items(item_id, quantity)',
                  )
                  .eq('business_id', businessId)
                  .order('created_at', ascending: false)
              as List<dynamic>;
      return rows.whereType<Map<String, dynamic>>().map(_offerFromRow).toList();
    });
  }

  // ── Owner-facing writes ───────────────────────────────────────────────
  Future<void> addItem(String businessId, CatalogItemDraft draft) {
    return _guard(() async {
      final user = _requireUser();
      final business = await _client
          .schema(_schema)
          .from(_businessesTable)
          .select('category_id')
          .eq('id', businessId)
          .single();
      await insertCatalog(
        businessId: businessId,
        userId: user.id,
        categoryId: business['category_id'] as String?,
        items: [draft],
      );
    });
  }

  Future<void> updateItem(CatalogItem item, CatalogItemDraft draft) {
    return _guard(() async {
      final user = _requireUser();
      await _client
          .schema(_schema)
          .from(_itemsTable)
          .update({
            'name': draft.name,
            'description': draft.description,
            'price': draft.price ?? 0,
            'stock': draft.quantity,
            'updated_by': user.id,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', item.id);

      final newPhoto = draft.photoPath;
      if (newPhoto != null) {
        final objectPath = await uploadPhoto(
          folder: '${item.businessId}/items',
          localPath: newPhoto,
        );
        final imageId = item.imageId;
        if (imageId != null) {
          await _client
              .schema(_schema)
              .from(_itemImagesTable)
              .update({'url': objectPath})
              .eq('id', imageId);
        } else {
          await _client.schema(_schema).from(_itemImagesTable).insert({
            'item_id': item.id,
            'url': objectPath,
            'display_order': 0,
          });
        }
        await _removeObjects([?item.photoStoragePath]);
      } else if (draft.clearPhoto && item.imageId != null) {
        await _client
            .schema(_schema)
            .from(_itemImagesTable)
            .delete()
            .eq('id', item.imageId!);
        await _removeObjects([?item.photoStoragePath]);
      }
    });
  }

  Future<void> setItemActive(String itemId, {required bool isActive}) {
    return _guard(() async {
      final user = _requireUser();
      await _client
          .schema(_schema)
          .from(_itemsTable)
          .update({
            'is_active': isActive,
            'updated_by': user.id,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', itemId);
    });
  }

  /// Images, offers and favorites cascade (migration 20261104).
  Future<void> deleteItem(CatalogItem item) {
    return _guard(() async {
      _requireUser();
      await _client
          .schema(_schema)
          .from(_itemsTable)
          .delete()
          .eq('id', item.id);
      await _removeObjects([?item.photoStoragePath]);
    });
  }

  Future<void> saveOffer({
    required CatalogItem item,
    required FlashOffer offer,
    String? offerId,
  }) {
    return _guard(() async {
      final user = _requireUser();
      final now = DateTime.now().toIso8601String();
      final row = offerRow(
        businessId: item.businessId,
        itemId: item.id,
        title: item.name,
        description: item.description,
        normalPrice: item.price,
        offer: offer,
        imagePath: item.photoStoragePath,
      );
      final offers = _client.schema(_schema).from(_offersTable);
      if (offerId == null) {
        await offers.insert({
          ...row,
          'is_active': true,
          'created_by': user.id,
          'created_at': now,
        });
      } else {
        await offers
            .update({...row, 'updated_by': user.id, 'updated_at': now})
            .eq('id', offerId);
      }
    });
  }

  Future<void> savePromotion({
    required String businessId,
    required PromotionDraft draft,
    String? offerId,
  }) {
    return _guard(() async {
      final user = _requireUser();
      final now = DateTime.now().toIso8601String();
      if (draft.type == PromotionType.combo) {
        await _saveCombo(
          businessId: businessId,
          draft: draft,
          offerId: offerId,
          userId: user.id,
          now: now,
        );
        return;
      }

      final rows = [
        for (final line in draft.lines)
          _promotionRow(businessId: businessId, draft: draft, line: line),
      ];
      final offers = _client.schema(_schema).from(_offersTable);
      if (offerId == null) {
        await offers.insert([
          for (final row in rows)
            {
              ...row,
              'is_active': true,
              'created_by': user.id,
              'created_at': now,
            },
        ]);
      } else {
        // Editing touches exactly one offer, i.e. one line.
        await offers
            .update({...rows.first, 'updated_by': user.id, 'updated_at': now})
            .eq('id', offerId);
      }
    });
  }

  Future<void> _saveCombo({
    required String businessId,
    required PromotionDraft draft,
    required String? offerId,
    required String userId,
    required String now,
  }) async {
    final id = offerId ?? _uuid.v4();
    var imagePath = draft.existingImagePath;
    final newPhoto = draft.imagePath;
    if (newPhoto != null) {
      imagePath = await uploadPhoto(
        folder: '$businessId/offers',
        localPath: newPhoto,
      );
    }
    // Without its own photo the combo shows its first item's photo.
    imagePath ??= draft.lines
        .map((line) => line.item.photoStoragePath)
        .whereType<String>()
        .firstOrNull;

    final row = {
      ..._windowColumns(draft),
      'business_id': businessId,
      'item_id': null,
      'promo_type': PromotionType.combo.remoteName,
      'title': draft.comboTitle,
      'description': [
        for (final line in draft.lines) '${line.quantity}× ${line.item.name}',
      ].join(', '),
      'discount_type': 'fixed_amount',
      'discount_value': (draft.comboRegularPrice - draft.comboPrice).clamp(
        0,
        double.infinity,
      ),
      'combo_price': draft.comboPrice,
      'buy_quantity': null,
      'pay_quantity': null,
      'image_url': imagePath,
    };

    final offers = _client.schema(_schema).from(_offersTable);
    final offerItems = _client.schema(_schema).from(_offerItemsTable);
    if (offerId == null) {
      await offers.insert({
        ...row,
        'id': id,
        'is_active': true,
        'created_by': userId,
        'created_at': now,
      });
    } else {
      await offers
          .update({...row, 'updated_by': userId, 'updated_at': now})
          .eq('id', id);
      await offerItems.delete().eq('offer_id', id);
    }
    await offerItems.insert([
      for (final line in draft.lines)
        {'offer_id': id, 'item_id': line.item.id, 'quantity': line.quantity},
    ]);
  }

  /// One `offers` row for a flash, discount or quantity [line].
  Map<String, dynamic> _promotionRow({
    required String businessId,
    required PromotionDraft draft,
    required PromotionLine line,
  }) {
    final item = line.item;
    final (String discountType, num discountValue) = switch (draft.type) {
      PromotionType.flash => (
        'fixed_amount',
        (item.price - (line.offerPrice ?? item.price)).clamp(
          0,
          double.infinity,
        ),
      ),
      PromotionType.discount => (
        draft.discountMode == DiscountMode.percentage
            ? 'percentage'
            : 'fixed_amount',
        draft.discountValue,
      ),
      // Equivalent per-unit discount, so views that only understand
      // percentages still show something sensible ("3x1" ≈ -67%).
      PromotionType.quantity => (
        'percentage',
        ((1 - draft.payQuantity / draft.buyQuantity) * 10000).round() / 100,
      ),
      PromotionType.combo => throw StateError('Combos use _saveCombo'),
    };
    final isQuantity = draft.type == PromotionType.quantity;
    return {
      ..._windowColumns(draft),
      'business_id': businessId,
      'item_id': item.id,
      'promo_type': draft.type.remoteName,
      'title': item.name,
      'description': isQuantity
          ? 'Lleva ${draft.buyQuantity} y paga ${draft.payQuantity}'
          : item.description ?? '',
      'discount_type': discountType,
      'discount_value': discountValue,
      'buy_quantity': isQuantity ? draft.buyQuantity : null,
      'pay_quantity': isQuantity ? draft.payQuantity : null,
      'combo_price': null,
      'image_url': item.photoStoragePath,
    };
  }

  /// Validity columns. Only flash offers have a daily window and repeat
  /// days; the other types run continuously from start to end.
  Map<String, dynamic> _windowColumns(PromotionDraft draft) {
    final window = draft.window;
    final isFlash = draft.type == PromotionType.flash;
    return {
      'start_date': window.startsAt.toIso8601String(),
      'end_date': window.endsAt.toIso8601String(),
      'start_time': isFlash ? _timeOf(window.startTime) : null,
      'end_time': isFlash ? _timeOf(window.endTime) : null,
      'repeat_days': isFlash
          ? (window.repeatWeekdays.toList()..sort())
          : const <int>[],
    };
  }

  static String _timeOf(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:00';

  Future<void> setOfferActive(String offerId, {required bool isActive}) {
    return _guard(() async {
      final user = _requireUser();
      await _client
          .schema(_schema)
          .from(_offersTable)
          .update({
            'is_active': isActive,
            'updated_by': user.id,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', offerId);
    });
  }

  Future<void> deleteOffer(String offerId) {
    return _guard(() async {
      _requireUser();
      await _client
          .schema(_schema)
          .from(_offersTable)
          .delete()
          .eq('id', offerId);
    });
  }

  // ── Shared with registration ──────────────────────────────────────────
  /// Inserts the services/products, their photos, and a row in `offers` for
  /// each flash offer. Item ids are generated client-side so images and
  /// offers can reference them without a round-trip per item.
  Future<void> insertCatalog({
    required String businessId,
    required String userId,
    required String? categoryId,
    required List<CatalogItemDraft> items,
  }) async {
    if (items.isEmpty) return;
    final now = DateTime.now().toIso8601String();

    final itemRows = [
      for (final item in items)
        <String, dynamic>{
          'id': item.id,
          'business_id': businessId,
          'type': item.kind.name,
          'name': item.name,
          'description': item.description,
          'price': item.price ?? 0,
          'currency': _currency,
          'category_id': ?categoryId,
          'stock': item.quantity,
          'is_active': true,
          'created_by': userId,
          'created_at': now,
        },
    ];
    await _client.schema(_schema).from(_itemsTable).insert(itemRows);

    final photoPaths = <String, String>{};
    for (final item in items) {
      final path = item.photoPath;
      if (path == null) continue;
      photoPaths[item.id] = await uploadPhoto(
        folder: '$businessId/items',
        localPath: path,
        name: item.id,
      );
    }
    if (photoPaths.isNotEmpty) {
      await _client.schema(_schema).from(_itemImagesTable).insert([
        for (final entry in photoPaths.entries)
          {'item_id': entry.key, 'url': entry.value, 'display_order': 0},
      ]);
    }

    final offerRows = [
      for (final item in items)
        if (item.offerType == OfferType.flash && item.flashOffer != null)
          {
            ...offerRow(
              businessId: businessId,
              itemId: item.id,
              title: item.name,
              description: item.description,
              normalPrice: item.price ?? 0,
              offer: item.flashOffer!,
              imagePath: photoPaths[item.id],
            ),
            'is_active': true,
            'created_by': userId,
            'created_at': now,
          },
    ];
    if (offerRows.isNotEmpty) {
      await _client.schema(_schema).from(_offersTable).insert(offerRows);
    }
  }

  /// Uploads a device photo to `vikus/<folder>/<name>.<ext>` (random name by
  /// default) and returns the object path stored in the image tables.
  Future<String> uploadPhoto({
    required String folder,
    required String localPath,
    String? name,
  }) async {
    final extension = _extensionOf(localPath);
    final objectPath = '$folder/${name ?? _uuid.v4()}.$extension';
    await _client.storage
        .from(_imagesBucket)
        .upload(
          objectPath,
          File(localPath),
          fileOptions: FileOptions(contentType: _contentType(extension)),
        );
    return objectPath;
  }

  /// Maps a flash offer onto the existing `offers` shape: a `fixed_amount`
  /// discount of (normal price − flash price), so current offer views render
  /// it unchanged, plus the item link and daily window/repeat days.
  Map<String, dynamic> offerRow({
    required String businessId,
    required String itemId,
    required String title,
    required String? description,
    required double normalPrice,
    required FlashOffer offer,
    required String? imagePath,
  }) {
    String timeOf(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:00';
    DateTime at(DateTime day, TimeOfDay t) =>
        DateTime(day.year, day.month, day.day, t.hour, t.minute);

    final discount = (normalPrice - (offer.price ?? 0)).clamp(
      0,
      double.infinity,
    );
    return {
      'business_id': businessId,
      'item_id': itemId,
      'promo_type': PromotionType.flash.remoteName,
      'title': title,
      'description': description ?? '',
      'discount_type': 'fixed_amount',
      'discount_value': discount,
      'start_date': at(offer.startDate, offer.startTime).toIso8601String(),
      'end_date': at(offer.endDate, offer.endTime).toIso8601String(),
      'start_time': timeOf(offer.startTime),
      'end_time': timeOf(offer.endTime),
      'repeat_days': offer.repeatWeekdays.toList()..sort(),
      'image_url': ?imagePath,
    };
  }

  // ── Mapping ───────────────────────────────────────────────────────────
  CatalogItem _itemFromRow(Map<String, dynamic> row) {
    final images =
        (row['item_images'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList()
          ..sort(
            (a, b) => ((a['display_order'] as num?) ?? 0).compareTo(
              (b['display_order'] as num?) ?? 0,
            ),
          );
    final image = images.isEmpty ? null : images.first;
    final raw = image?['url'] as String?;
    return CatalogItem(
      id: row['id'] as String,
      businessId: row['business_id'] as String,
      kind: row['type'] == CatalogItemKind.service.name
          ? CatalogItemKind.service
          : CatalogItemKind.product,
      name: row['name'] as String? ?? '',
      description: row['description'] as String?,
      price: (row['price'] as num?)?.toDouble() ?? 0,
      stock: (row['stock'] as num?)?.toInt(),
      isActive: row['is_active'] as bool? ?? true,
      photoUrl: _publicUrl(raw),
      photoStoragePath: _isExternal(raw) ? null : raw,
      imageId: image?['id'] as String?,
    );
  }

  CatalogOffer _offerFromRow(Map<String, dynamic> row) {
    final item = row['items'] as Map<String, dynamic>?;
    final type = PromotionTypeX.fromRemote(row['promo_type'] as String?);
    final value = (row['discount_value'] as num?)?.toDouble() ?? 0;
    final isPercentage = row['discount_type'] == 'percentage';
    final comboPrice = (row['combo_price'] as num?)?.toDouble();
    final isCombo = type == PromotionType.combo;
    // A combo's "normal" price is its regular total (combo price + savings).
    final normal = isCombo
        ? (comboPrice ?? 0) + value
        : (item?['price'] as num?)?.toDouble() ?? 0;
    final flash = isCombo
        ? comboPrice ?? 0
        : isPercentage
        ? normal * (1 - value / 100)
        : normal - value;
    final rawImage = row['image_url'] as String?;

    final start = _parseDate(row['start_date']);
    final end = _parseDate(row['end_date']);
    final startTime =
        _parseTime(row['start_time']) ?? TimeOfDay.fromDateTime(start);
    final endTime = _parseTime(row['end_time']) ?? TimeOfDay.fromDateTime(end);

    return CatalogOffer(
      id: row['id'] as String,
      itemId: row['item_id'] as String?,
      itemName: item?['name'] as String? ?? row['title'] as String? ?? '',
      normalPrice: normal,
      flashPrice: flash < 0 ? 0 : flash,
      isActive: row['is_active'] as bool? ?? true,
      imageUrl: _publicUrl(rawImage),
      imagePath: _isExternal(rawImage) ? null : rawImage,
      promoType: type,
      discountMode: isPercentage
          ? DiscountMode.percentage
          : DiscountMode.fixedAmount,
      discountValue: value,
      buyQuantity: (row['buy_quantity'] as num?)?.toInt(),
      payQuantity: (row['pay_quantity'] as num?)?.toInt(),
      comboPrice: comboPrice,
      comboItems: [
        for (final entry in row['offer_items'] as List<dynamic>? ?? const [])
          if (entry is Map<String, dynamic> && entry['item_id'] is String)
            OfferComboItem(
              itemId: entry['item_id'] as String,
              quantity: (entry['quantity'] as num?)?.toInt() ?? 1,
            ),
      ],
      schedule: FlashOffer(
        price: flash < 0 ? 0 : flash,
        startDate: DateTime(start.year, start.month, start.day),
        endDate: DateTime(end.year, end.month, end.day),
        startTime: startTime,
        endTime: endTime,
        repeatWeekdays: {
          for (final day in row['repeat_days'] as List<dynamic>? ?? const [])
            if (day is num) day.toInt(),
        },
      ),
    );
  }

  DateTime _parseDate(Object? value) =>
      DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();

  TimeOfDay? _parseTime(Object? value) {
    final parts = value?.toString().split(':');
    if (parts == null || parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  bool _isExternal(String? raw) =>
      raw != null && (raw.startsWith('http://') || raw.startsWith('https://'));

  String? _publicUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (_isExternal(raw)) return raw;
    return _client.storage.from(_imagesBucket).getPublicUrl(raw);
  }

  // ── Helpers ───────────────────────────────────────────────────────────
  User _requireUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const CatalogRemoteException(
        'Inicia sesión para administrar tu negocio',
      );
    }
    return user;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (error) {
      throw CatalogRemoteException(error.message);
    } on StorageException catch (error) {
      throw CatalogRemoteException(error.message);
    }
  }

  /// Best-effort cleanup: the rows are already updated, so an orphaned
  /// object only wastes storage and must not fail the operation.
  Future<void> _removeObjects(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage.from(_imagesBucket).remove(paths);
    } on StorageException catch (error) {
      developer.log(
        'Could not remove catalog photos: ${error.message}',
        name: 'Catalog',
      );
    }
  }

  String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return 'jpg';
    final extension = path.substring(dot + 1).toLowerCase();
    return extension.length > 4 ? 'jpg' : extension;
  }

  String _contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };
}

class CatalogRemoteException implements Exception {
  const CatalogRemoteException(this.message);

  final String message;

  @override
  String toString() => message;
}
