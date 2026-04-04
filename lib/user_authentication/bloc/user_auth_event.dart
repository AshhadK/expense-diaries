part of 'user_auth_bloc.dart';

abstract class UserAuthEvent {
  const UserAuthEvent();
}

class OnChangedEmailEvent extends UserAuthEvent {
  final String email;
  const OnChangedEmailEvent({required this.email});
}

class OnChangedPasswordEvent extends UserAuthEvent {
  final String password;
  const OnChangedPasswordEvent({required this.password});
}

class OnChangedFullNameEvent extends UserAuthEvent {
  final String fullName;

  OnChangedFullNameEvent({required this.fullName});
}

class OnChangedStatus extends UserAuthEvent {
  final String status;
  const OnChangedStatus({required this.status});
}

class IsSavedEmailPassword extends UserAuthEvent {}

class OnChangeConnectivity extends UserAuthEvent {}

class GetAccountsFromFirebase extends UserAuthEvent {}

class OnChangedAlternateLoginEvent extends UserAuthEvent {
  final bool isAlternateLogin;

  OnChangedAlternateLoginEvent({required this.isAlternateLogin});
}

class LoginAuthViaBiometrics extends UserAuthEvent {}

class LoadEPINStatus extends UserAuthEvent {}

class LoginAuthViaEPIN extends UserAuthEvent {
  final String pin;
  const LoginAuthViaEPIN({required this.pin});
}

class SetEPINForCurrentUser extends UserAuthEvent {
  final String pin;
  const SetEPINForCurrentUser({required this.pin});
}

class SuccessSignupEvent extends UserAuthEvent {}

class ResetCredentials extends UserAuthEvent {}

class FetchAuthList extends UserAuthEvent {}

class SignupAuthEvent extends UserAuthEvent {
  final String? pin;
  const SignupAuthEvent({this.pin});
}

class LoginAuthEvent extends UserAuthEvent {}

class FetchAuthStatus extends UserAuthEvent {}
