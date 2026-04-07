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

class LoginAuthViaDeviceCredentials extends UserAuthEvent {}

class SuccessSignupEvent extends UserAuthEvent {}

class ResetCredentials extends UserAuthEvent {}

class FetchAuthList extends UserAuthEvent {}

class SignupAuthEvent extends UserAuthEvent {}

class LoginAuthEvent extends UserAuthEvent {}

class FetchAuthStatus extends UserAuthEvent {}
