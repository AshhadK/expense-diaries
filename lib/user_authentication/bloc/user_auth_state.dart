part of 'user_auth_bloc.dart';

class UserAuthState {
  final String email;
  final String password;
  final String message;
  final String token;
  final String status;
  final bool isAlternateLogin;
  final bool savedEmailPassword;
  final bool hasToken;
  final bool hasEPIN;
  final bool isConnected;
  final String fullName;

  final List<Map<String, dynamic>> userList;

  const UserAuthState(
      {this.email = '',
      this.password = '',
      this.message = '',
      this.token = '',
      this.isConnected = false,
      this.isAlternateLogin = false,
      this.savedEmailPassword = false,
      this.hasToken = false,
      this.hasEPIN = false,
      this.userList = const [],
      this.fullName = '',
      this.status = ''});

  UserAuthState copyWith(
      {String? email,
      String? password,
      String? message,
      String? token,
      List<Map<String, dynamic>>? userList,
      String? status,
      String? fullName,
      bool? savedEmailPassword,
      bool? hasToken,
      bool? hasEPIN,
      bool? isAlternateLogin,
      bool? isConnected}) {
    return UserAuthState(
        email: email ?? this.email,
        password: password ?? this.password,
        message: message ?? this.message,
        token: token ?? this.token,
        status: status ?? this.status,
        isAlternateLogin: isAlternateLogin ?? this.isAlternateLogin,
        isConnected: isConnected ?? this.isConnected,
        fullName: fullName ?? this.fullName,
        savedEmailPassword: savedEmailPassword ?? this.savedEmailPassword,
        hasToken: hasToken ?? this.hasToken,
        hasEPIN: hasEPIN ?? this.hasEPIN,
        userList: userList ?? this.userList);
  }
}
