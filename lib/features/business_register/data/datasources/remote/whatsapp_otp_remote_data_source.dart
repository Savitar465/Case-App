import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import 'business_registration_remote_data_source.dart';

/// Calls the `whatsapp-otp` Edge Function, which generates, stores (hashed)
/// and delivers the 6-digit codes. The app never sees the real code.
class WhatsappOtpRemoteDataSource {
  const WhatsappOtpRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _function = 'whatsapp-otp';

  Future<void> sendCode(String phone) async {
    final data = await _invoke({'action': 'send', 'phone': phone});
    // Only present when the function runs with OTP_DEBUG_RETURN_CODE=true.
    final debugCode = data['debug_code'];
    if (debugCode != null) {
      developer.log('WhatsApp debug code: $debugCode', name: _function);
    }
  }

  Future<void> verifyCode({required String phone, required String code}) =>
      _invoke({'action': 'verify', 'phone': phone, 'code': code});

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    if (_client.auth.currentUser == null) {
      throw const BusinessRegistrationException(
        'Inicia sesión para verificar tu número',
      );
    }
    try {
      final response = await _client.functions.invoke(_function, body: body);
      final data = response.data;
      return data is Map<String, dynamic> ? data : const {};
    } on FunctionException catch (error) {
      final details = error.details;
      final message = details is Map ? details['message'] : null;
      developer.log('whatsapp-otp ${error.status}: $details', name: _function);
      throw BusinessRegistrationException(
        message is String
            ? message
            : 'No pudimos verificar tu número. Intenta de nuevo.',
      );
    }
  }
}
