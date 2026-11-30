import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../market/domain/entities/category.dart';
import '../../domain/entities/business_draft.dart';
import '../../domain/entities/business_registration_failure.dart';
import '../../domain/entities/catalog_item_draft.dart';
import '../../domain/entities/day_schedule.dart';
import '../../domain/repositories/business_registration_repository.dart';

part 'business_register_state.dart';

class BusinessRegisterCubit extends Cubit<BusinessRegisterState> {
  BusinessRegisterCubit({required BusinessRegistrationRepository repository})
    : _repository = repository,
      super(BusinessRegisterState(draft: BusinessDraft()));

  final BusinessRegistrationRepository _repository;

  Future<void> loadCategories() async {
    if (state.categories.isNotEmpty) return;
    try {
      final categories = await _repository.getCategories();
      emit(state.copyWith(categories: categories));
    } catch (_) {
      // Non-fatal: the category step shows a retry affordance.
    }
  }

  // ── Field updates ──────────────────────────────────────────────────────
  void setName(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(name: value)));

  void selectCategory(MarketCategory category) =>
      emit(state.copyWith(draft: state.draft.copyWith(category: category)));

  void setAddress(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(address: value)));

  void setLocation(double latitude, double longitude) => emit(
    state.copyWith(
      draft: state.draft.copyWith(latitude: latitude, longitude: longitude),
    ),
  );

  void setWhatsapp(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(whatsapp: value)));

  void setTiktok(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(tiktok: value)));

  void setFacebook(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(facebook: value)));

  void setInstagram(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(instagram: value)));

  void setWebsite(String value) =>
      emit(state.copyWith(draft: state.draft.copyWith(website: value)));

  void setDay(int index, DaySchedule day) {
    final schedule = [...state.draft.schedule];
    schedule[index] = day;
    emit(state.copyWith(draft: state.draft.copyWith(schedule: schedule)));
  }

  void addPhotos(List<String> paths) => emit(
    state.copyWith(
      draft: state.draft.copyWith(photos: [...state.draft.photos, ...paths]),
    ),
  );

  void removePhoto(String path) => emit(
    state.copyWith(
      draft: state.draft.copyWith(
        photos: state.draft.photos.where((p) => p != path).toList(),
      ),
    ),
  );

  void addCatalogItem(CatalogItemDraft item) {
    if (item.kind == CatalogItemKind.service) {
      emit(
        state.copyWith(
          draft: state.draft.copyWith(
            services: [...state.draft.services, item],
          ),
        ),
      );
    } else {
      emit(
        state.copyWith(
          draft: state.draft.copyWith(
            products: [...state.draft.products, item],
          ),
        ),
      );
    }
  }

  void removeCatalogItem(CatalogItemDraft item) {
    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          services: state.draft.services.where((s) => s.id != item.id).toList(),
          products: state.draft.products.where((p) => p.id != item.id).toList(),
        ),
      ),
    );
  }

  // ── Step navigation ────────────────────────────────────────────────────
  /// Whether the current step's required fields are satisfied.
  bool get canAdvance {
    final draft = state.draft;
    return switch (state.step) {
      RegisterStep.name => draft.name.trim().isNotEmpty,
      RegisterStep.category => draft.category != null,
      RegisterStep.location =>
        draft.address.trim().isNotEmpty ||
            (draft.latitude != null && draft.longitude != null),
      RegisterStep.contact ||
      RegisterStep.verifyWhatsapp => state.isWhatsappVerified,
      RegisterStep.social => true,
      RegisterStep.schedule => draft.schedule.every(
        (day) => day.validationError == null,
      ),
      RegisterStep.photos => true,
      RegisterStep.catalog => true,
    };
  }

  void next() {
    if (!canAdvance || state.isLastStep) return;
    // An already verified number skips the code screen.
    if (state.step == RegisterStep.contact) {
      emit(state.copyWith(step: RegisterStep.social));
      return;
    }
    emit(state.copyWith(step: RegisterStep.values[state.step.index + 1]));
  }

  void back() {
    if (state.isFirstStep) return;
    if (state.step == RegisterStep.social && state.isWhatsappVerified) {
      emit(state.copyWith(step: RegisterStep.contact));
      return;
    }
    emit(state.copyWith(step: RegisterStep.values[state.step.index - 1]));
  }

  // ── WhatsApp verification ──────────────────────────────────────────────
  /// Bolivian mobile numbers: 8 digits starting with 6 or 7.
  bool get isWhatsappValid {
    final number = state.draft.whatsapp.replaceAll(RegExp(r'[\s-]'), '');
    if (number.startsWith('+')) {
      return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(number);
    }
    return RegExp(r'^[67]\d{7}$').hasMatch(number);
  }

  /// Sends the code and moves to the verify step. A number that is already
  /// verified goes straight on to the social networks step.
  Future<void> sendWhatsappCode() async {
    if (state.isWhatsappVerified) return next();
    final phone = state.draft.fullWhatsapp;
    if (!isWhatsappValid || phone == null) return;
    // Same number with a code still in its cooldown: just show the screen.
    if (phone == state.codeSentTo && resendCooldown > Duration.zero) {
      emit(state.copyWith(step: RegisterStep.verifyWhatsapp));
      return;
    }
    if (await _requestCode(phone)) {
      emit(state.copyWith(step: RegisterStep.verifyWhatsapp));
    }
  }

  Future<void> resendWhatsappCode() async {
    final phone = state.codeSentTo;
    if (phone == null || resendCooldown > Duration.zero) return;
    await _requestCode(phone);
  }

  /// Time left before another code can be requested.
  Duration get resendCooldown {
    final sentAt = state.codeSentAt;
    if (sentAt == null) return Duration.zero;
    final left = sentAt.add(resendInterval).difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Must match RESEND_COOLDOWN_SECONDS in the `whatsapp-otp` function.
  static const resendInterval = Duration(seconds: 60);

  Future<bool> _requestCode(String phone) async {
    emit(state.copyWith(otpStatus: WhatsappOtpStatus.sending));
    try {
      await _repository.sendWhatsappCode(phone);
      emit(
        state.copyWith(
          otpStatus: WhatsappOtpStatus.idle,
          codeSentTo: phone,
          codeSentAt: DateTime.now(),
        ),
      );
      return true;
    } on BusinessRegistrationFailure catch (failure) {
      _emitOtpError(failure.message);
    } catch (error) {
      _emitOtpError(error.toString());
    }
    return false;
  }

  Future<void> verifyWhatsappCode(String code) async {
    final phone = state.codeSentTo;
    if (phone == null || code.length != 6) return;
    emit(state.copyWith(otpStatus: WhatsappOtpStatus.verifying));
    try {
      await _repository.verifyWhatsappCode(phone: phone, code: code);
      emit(
        state.copyWith(
          otpStatus: WhatsappOtpStatus.idle,
          verifiedWhatsapp: phone,
          step: RegisterStep.social,
        ),
      );
    } on BusinessRegistrationFailure catch (failure) {
      _emitOtpError(failure.message);
    } catch (error) {
      _emitOtpError(error.toString());
    }
  }

  void _emitOtpError(String message) => emit(
    state.copyWith(otpStatus: WhatsappOtpStatus.idle, otpError: message),
  );

  // ── Publish ────────────────────────────────────────────────────────────
  Future<void> publish() async {
    if (!state.isWhatsappVerified) {
      emit(
        state.copyWith(
          status: RegisterStatus.failure,
          error: 'Verifica tu número de WhatsApp antes de publicar',
        ),
      );
      return;
    }
    emit(state.copyWith(status: RegisterStatus.submitting));
    try {
      final id = await _repository.publish(state.draft);
      emit(state.copyWith(status: RegisterStatus.success, publishedId: id));
    } on BusinessRegistrationFailure catch (failure) {
      emit(
        state.copyWith(status: RegisterStatus.failure, error: failure.message),
      );
    } catch (error) {
      emit(
        state.copyWith(status: RegisterStatus.failure, error: error.toString()),
      );
    }
  }
}
