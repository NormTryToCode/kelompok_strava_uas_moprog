import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_service.dart';

typedef ForgetPasswordActionResult = ({bool didSend, String? errorMessage});

class ForgetPasswordState {
  final bool isLoading;
  final bool isSent;
  final String submittedEmail;

  const ForgetPasswordState({
    this.isLoading = false,
    this.isSent = false,
    this.submittedEmail = '',
  });

  bool get isBusy => isLoading;

  ForgetPasswordState copyWith({
    bool? isLoading,
    bool? isSent,
    String? submittedEmail,
  }) {
    return ForgetPasswordState(
      isLoading: isLoading ?? this.isLoading,
      isSent: isSent ?? this.isSent,
      submittedEmail: submittedEmail ?? this.submittedEmail,
    );
  }
}

class ForgetPasswordController
    extends AutoDisposeNotifier<ForgetPasswordState> {
  bool _disposed = false;

  @override
  ForgetPasswordState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const ForgetPasswordState();
  }

  void tryAnotherEmail() {
    state = state.copyWith(isSent: false);
  }

  Future<ForgetPasswordActionResult> sendResetLink({
    required String email,
  }) async {
    final trimmedEmail = email.trim();
    state = state.copyWith(isLoading: true);
    try {
      await ref
          .read(authServiceProvider)
          .sendPasswordResetEmail(trimmedEmail);
      if (!_disposed) {
        state = state.copyWith(
          isSent: true,
          submittedEmail: trimmedEmail,
        );
      }
      return (didSend: true, errorMessage: null);
    } on AuthException catch (e) {
      return (didSend: false, errorMessage: e.message);
    } finally {
      if (!_disposed) {
        state = state.copyWith(isLoading: false);
      }
    }
  }
}

final forgetPasswordControllerProvider = NotifierProvider.autoDispose<
  ForgetPasswordController,
  ForgetPasswordState
>(ForgetPasswordController.new);
