import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// Stream of auth state changes (login/logout/session restore).
final authStateProvider = StreamProvider<AuthState>((ref) {
  final service = ref.watch(authServiceProvider);
  return service.authStateChanges();
});

/// Convenience provider for current user (null when logged out).
final currentUserProvider = Provider<User?>((ref) {
  // Keep this provider reactive to auth changes.
  ref.watch(authStateProvider);
  return ref.watch(authServiceProvider).currentUser;
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
  return AuthController(ref.watch(authServiceProvider));
});

