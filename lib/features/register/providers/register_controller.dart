import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_service.dart';

typedef RegisterActionResult = ({bool didAuthenticate, String? errorMessage});

class RegisterState {
  final bool isRegisterLoading;
  final bool isGoogleLoading;
  final bool agreedToTerms;

  const RegisterState({
    this.isRegisterLoading = false,
    this.isGoogleLoading = false,
    this.agreedToTerms = false,
  });

  bool get isBusy => isRegisterLoading || isGoogleLoading;

  RegisterState copyWith({
    bool? isRegisterLoading,
    bool? isGoogleLoading,
    bool? agreedToTerms,
  }) {
    return RegisterState(
      isRegisterLoading: isRegisterLoading ?? this.isRegisterLoading,
      isGoogleLoading: isGoogleLoading ?? this.isGoogleLoading,
      agreedToTerms: agreedToTerms ?? this.agreedToTerms,
    );
  }
}

class RegisterController extends AutoDisposeNotifier<RegisterState> {
  bool _disposed = false;

  @override
  RegisterState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const RegisterState();
  }

  void setAgreedToTerms(bool value) {
    state = state.copyWith(agreedToTerms: value);
  }

  Future<RegisterActionResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (!state.agreedToTerms) {
      return (
        didAuthenticate: false,
        errorMessage: 'Please agree to the Terms & Services.',
      );
    }

    state = state.copyWith(isRegisterLoading: true);
    try {
      await ref
          .read(authServiceProvider)
          .signUpWithEmail(
            email: email,
            password: password,
            displayName: displayName,
          );
      return (didAuthenticate: true, errorMessage: null);
    } on AuthException catch (e) {
      return (didAuthenticate: false, errorMessage: e.message);
    } finally {
      if (!_disposed) {
        state = state.copyWith(isRegisterLoading: false);
      }
    }
  }

  Future<RegisterActionResult> signInWithGoogle() async {
    state = state.copyWith(isGoogleLoading: true);
    try {
      final credential = await ref.read(authServiceProvider).signInWithGoogle();
      return (didAuthenticate: credential != null, errorMessage: null);
    } on AuthException catch (e) {
      return (didAuthenticate: false, errorMessage: e.message);
    } finally {
      if (!_disposed) {
        state = state.copyWith(isGoogleLoading: false);
      }
    }
  }
}

final registerControllerProvider =
    NotifierProvider.autoDispose<RegisterController, RegisterState>(
      RegisterController.new,
    );
