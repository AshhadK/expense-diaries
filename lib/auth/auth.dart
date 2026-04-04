import 'package:local_auth/local_auth.dart';

class Auth {
  final LocalAuthentication auth = LocalAuthentication();

  Future<bool> canAuthenticate() async =>
      await auth.canCheckBiometrics || await auth.isDeviceSupported();

  Future<bool> authenticateViaDeviceCredentials() async {
    try {
      if (!await canAuthenticate()) return false;
      return await auth.authenticate(
        localizedReason: 'Authenticate to Verify Yourself',
        options: const AuthenticationOptions(
          useErrorDialogs: true,
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (e) {
      return false;
    }
  }
}
