import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_service.dart';

final class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._service) : super(const AsyncData(null));

  final AuthService _service;

  Future<void> signUp(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _service.signUp(
          email: email,
          password: password,
        ));
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _service.login(
          email: email,
          password: password,
        ));
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _service.logout());
  }
}

