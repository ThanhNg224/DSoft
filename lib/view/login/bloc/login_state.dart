part of 'login_bloc.dart';

class LoginState {
  final bool isShowPassWork;
  final bool scrolling;
  final String validateNumber;
  final String validatePassword;
  final bool rememberMe;
  final bool isSubmitting;
  LoginState({
    this.isShowPassWork = false,
    this.scrolling = false,
    this.validateNumber = "",
    this.validatePassword = "",
    this.rememberMe = false,
    this.isSubmitting = false,
  });

  LoginState copyWith({
    bool? isShowPassWork,
    bool? scrolling,
    String? validateNumber,
    String? validatePassword,
    bool? rememberMe,
    bool? isSubmitting,
  }) {
    return LoginState(
      isShowPassWork: isShowPassWork ?? this.isShowPassWork,
      scrolling: scrolling ?? this.scrolling,
      validateNumber: validateNumber ?? this.validateNumber,
      validatePassword: validatePassword ?? this.validatePassword,
      rememberMe: rememberMe ?? this.rememberMe,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

class InitLoginState extends LoginState {}
