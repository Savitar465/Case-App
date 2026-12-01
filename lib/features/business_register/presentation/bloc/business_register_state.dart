part of 'business_register_cubit.dart';

enum RegisterStatus { editing, submitting, success, failure }

/// In-flight WhatsApp code request of the contact/verify steps.
enum WhatsappOtpStatus { idle, sending, verifying }

/// The wizard steps, in order. The intro screen lives outside the wizard.
enum RegisterStep {
  name,
  category,
  location,
  contact,
  verifyWhatsapp,
  social,
  schedule,
  photos,
  catalog,
}

class BusinessRegisterState extends Equatable {
  const BusinessRegisterState({
    required this.draft,
    this.step = RegisterStep.name,
    this.categories = const [],
    this.status = RegisterStatus.editing,
    this.error,
    this.publishedId,
    this.otpStatus = WhatsappOtpStatus.idle,
    this.otpError,
    this.codeSentTo,
    this.codeSentAt,
    this.verifiedWhatsapp,
  });

  final BusinessDraft draft;
  final RegisterStep step;
  final List<MarketCategory> categories;
  final RegisterStatus status;
  final String? error;
  final String? publishedId;

  final WhatsappOtpStatus otpStatus;

  /// User-facing error of the last send/verify call; cleared on next emit.
  final String? otpError;

  /// E.164 number the last code was sent to, and when (drives the resend
  /// countdown).
  final String? codeSentTo;
  final DateTime? codeSentAt;

  /// E.164 number confirmed with a correct code. Editing the number makes
  /// it differ from the draft, which un-verifies it.
  final String? verifiedWhatsapp;

  bool get isWhatsappVerified =>
      verifiedWhatsapp != null && verifiedWhatsapp == draft.fullWhatsapp;

  bool get isSubmitting => status == RegisterStatus.submitting;

  bool get isFirstStep => step.index == 0;
  bool get isLastStep => step.index == RegisterStep.values.length - 1;

  /// 0..1 progress shown in the header (the name step has no bar).
  double get progress => (step.index + 1) / RegisterStep.values.length;

  BusinessRegisterState copyWith({
    BusinessDraft? draft,
    RegisterStep? step,
    List<MarketCategory>? categories,
    RegisterStatus? status,
    String? error,
    String? publishedId,
    WhatsappOtpStatus? otpStatus,
    String? otpError,
    String? codeSentTo,
    DateTime? codeSentAt,
    String? verifiedWhatsapp,
  }) {
    return BusinessRegisterState(
      draft: draft ?? this.draft,
      step: step ?? this.step,
      categories: categories ?? this.categories,
      status: status ?? this.status,
      error: error,
      publishedId: publishedId ?? this.publishedId,
      otpStatus: otpStatus ?? this.otpStatus,
      otpError: otpError,
      codeSentTo: codeSentTo ?? this.codeSentTo,
      codeSentAt: codeSentAt ?? this.codeSentAt,
      verifiedWhatsapp: verifiedWhatsapp ?? this.verifiedWhatsapp,
    );
  }

  @override
  List<Object?> get props => [
    draft,
    step,
    categories,
    status,
    error,
    publishedId,
    otpStatus,
    otpError,
    codeSentTo,
    codeSentAt,
    verifiedWhatsapp,
  ];
}
