import '../entities/promotion_draft.dart';
import '../repositories/catalog_repository.dart';

class SavePromotionUseCase {
  const SavePromotionUseCase(this._repository);

  final CatalogRepository _repository;

  Future<void> call({
    required String businessId,
    required PromotionDraft draft,
    String? offerId,
  }) => _repository.savePromotion(
    businessId: businessId,
    draft: draft,
    offerId: offerId,
  );
}
