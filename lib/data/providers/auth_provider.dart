import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import '../services/api_service.dart';

class AuthProvider {
  final ApiService _api = Get.find<ApiService>();

  Future<Response<dynamic>> login(String identifier, String password) {
    final trimmed = identifier.trim();
    final isEmail = trimmed.contains('@');
    return _api.post(
      '/api/v1/auth/login',
      data: {
        if (isEmail) 'email': trimmed else 'phoneNumber': trimmed,
        'password': password,
      },
    );
  }

  Future<Response<dynamic>> signupUser({
    String? phone,
    required String username,
    required String password,
    required String email,
    String? contactPhone,
    String? otp,
  }) => _api.post(
    '/api/v1/auth/register/donor',
    data: {
      if (phone != null && phone.isNotEmpty) 'phoneNumber': phone,
      'name': username,
      'password': password,
      'email': email,
      if (contactPhone != null && contactPhone.isNotEmpty)
        'contactPhoneNumber': contactPhone,
      if (otp != null && otp.isNotEmpty) 'otp': otp,
    },
  );

  Future<Response<dynamic>> signupMonk({
    String? phone,
    required String username,
    required String password,
    required String monasteryName,
    required String monasteryAddress,
    required String email,
    String? otp,
  }) => _api.post(
    '/api/v1/auth/register/monk',
    data: {
      if (phone != null && phone.isNotEmpty) 'phoneNumber': phone,
      'name': username,
      'password': password,
      'monasteryName': monasteryName,
      'monasteryAddress': monasteryAddress,
      'email': email,
      if (otp != null && otp.isNotEmpty) 'otp': otp,
    },
  );

  Future<Response<dynamic>> getProfile(int id) => _api.get('/api/v1/user/$id');

  Future<Response<dynamic>> requestRegisterOtp(String destination) => _api.post(
    '/api/v1/auth/register/request-otp',
    data: {'destination': destination},
  );

  Future<Response<dynamic>> forgotPassword(String email) => _api.post(
    '/api/v1/auth/forgot-password',
    data: {'destination': email},
  );

  Future<Response<dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) => _api.post(
    '/api/v1/auth/reset-password',
    data: {'email': email, 'otp': otp, 'newPassword': newPassword},
  );

  Future<Response<dynamic>> requestChangePasswordOtp() =>
      _api.post('/api/v1/auth/change-password/request-otp');

  Future<Response<dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String otp,
  }) => _api.post(
    '/api/v1/auth/change-password',
    data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
      'otp': otp,
    },
  );

  Future<Response<dynamic>> logout({String? refreshToken}) =>
      _api.post('/api/v1/auth/logout', data: {'refreshToken': refreshToken});
}
