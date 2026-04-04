// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import '../../auth/auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'user_auth_event.dart';
part 'user_auth_state.dart';

class UserAuthBloc extends Bloc<UserAuthEvent, UserAuthState> {
  UserAuthBloc() : super(const UserAuthState()) {
    on<OnChangedEmailEvent>(onChangedEmailEvent);
    on<OnChangedPasswordEvent>(onChangedPasswordEvent);
    on<OnChangedFullNameEvent>(onChangedFullNameEvent);
    on<OnChangedAlternateLoginEvent>(onChangedAlternateLoginEvent);
    on<OnChangedStatus>(onChangedStatus);
    on<SignupAuthEvent>(signupAuthEvent);
    on<IsSavedEmailPassword>(isSavedEmailPassword);
    on<LoadEPINStatus>(loadEPINStatus);
    on<LoginAuthViaBiometrics>(loginAuthViaBiometrics);
    on<LoginAuthViaEPIN>(loginAuthViaEPIN);
    on<SetEPINForCurrentUser>(setEPINForCurrentUser);
    on<LoginAuthEvent>(loginAuthEvent);
    on<FetchAuthList>(fetchAuthList);
    on<ResetCredentials>(resetCredentials);
    on<GetAccountsFromFirebase>(getAccountsFromFirebase);
    // on<OnChangeConnectivity>(onChangeConnectivity);
  }

  FutureOr<void> onChangedEmailEvent(
      OnChangedEmailEvent event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(email: event.email));
  }

  FutureOr<void> onChangedAlternateLoginEvent(
      OnChangedAlternateLoginEvent event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(isAlternateLogin: event.isAlternateLogin));
  }

  FutureOr<void> onChangedPasswordEvent(
      OnChangedPasswordEvent event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(password: event.password));
  }

  FutureOr<void> onChangedFullNameEvent(
      OnChangedFullNameEvent event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(fullName: event.fullName));
  }

  Future<List<Map<String, dynamic>>> retrieveList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    String? encodedList = prefs.getString(key);
    if (encodedList != null) {
      List<dynamic> decodedList = jsonDecode(encodedList);
      return decodedList.cast<Map<String, dynamic>>();
    }
    return [];
  }

  FutureOr<void> storeList(List<Map<String, dynamic>> list, String key) async {
    final prefs = await SharedPreferences.getInstance();
    String encodedList = jsonEncode(list);
    await prefs.setString(key, encodedList);
  }

  String generateToken(String email, String password) {
    // Combine email and password
    String combined = '$email:$password';

    // Encode to base64
    String token = base64Encode(utf8.encode(combined));

    return token;
  }

  String _hashPin(String token, String pin) {
    final bytes = utf8.encode('$token|$pin');
    return sha256.convert(bytes).toString();
  }

  bool _isValidPin(String pin) {
    return RegExp(r'^\d{4}$').hasMatch(pin);
  }

  FutureOr<void> onChangedStatus(
      OnChangedStatus event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(status: event.status));
  }

  FutureOr<void> loginAuthEvent(
      LoginAuthEvent event, Emitter<UserAuthState> emit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Validate input and set initial status/message
      String message =
          validateLoginInput(state.email, state.password, state.userList);
      if (message.isNotEmpty) {
        // If there is a validation error
        emit(state.copyWith(status: 'error', message: message));
        return; // Exit early to avoid further processing
      }
      var user = state.userList.firstWhere(
        (user) =>
            user['email'] == state.email && user['password'] == state.password,
        orElse: () => {},
      );

      emit(state.copyWith(
          status: 'loading', message: 'Verifying Credentials...'));
      prefs.setString('token', user['token']);
      if (state.isAlternateLogin) {
        bool isAuth = await authBiometrics();
        prefs.setBool('savedAndAuth', isAuth);
      } else {
        prefs.setBool('savedAndAuth', false);
      }

      await Future.delayed(
          const Duration(milliseconds: 1500)); // Update state to success status

      emit(state.copyWith(status: 'success', token: user['token']));
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  Future<void> loginAuthViaBiometrics(
      LoginAuthViaBiometrics event, Emitter<UserAuthState> emit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      bool isAuthenticated = await authBiometrics();
      if (token != null && isAuthenticated) {
        emit(state.copyWith(
            status: 'authenticating', message: "Authenticating..."));
        await Future.delayed(const Duration(milliseconds: 1500));
        // Update state to success status
        emit(state.copyWith(status: 'success', token: token));
        await prefs.setBool('savedAndAuth', true);
      } else {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Biometric authentication failed',
          ),
        );
        await prefs.setBool('savedAndAuth', false);
      }
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  Future<void> loadEPINStatus(
    LoadEPINStatus event,
    Emitter<UserAuthState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) {
      emit(state.copyWith(hasToken: false, hasEPIN: false));
      return;
    }
    final userList = await retrieveList("key-user-credentials");
    final user = userList.firstWhere(
      (u) => (u['token']?.toString() ?? '') == token,
      orElse: () => {},
    );
    final pinHash = user['pinHash']?.toString() ?? '';
    emit(state.copyWith(hasToken: true, hasEPIN: pinHash.isNotEmpty));
  }

  Future<void> loginAuthViaEPIN(
    LoginAuthViaEPIN event,
    Emitter<UserAuthState> emit,
  ) async {
    try {
      final pin = event.pin.trim();
      if (!_isValidPin(pin)) {
        emit(state.copyWith(status: 'error', message: 'Enter 4 digit ePIN'));
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Login with email/password first',
          ),
        );
        return;
      }

      final userList = await retrieveList("key-user-credentials");
      final user = userList.firstWhere(
        (u) => (u['token']?.toString() ?? '') == token,
        orElse: () => {},
      );
      final storedHash = user['pinHash']?.toString() ?? '';
      if (storedHash.isEmpty) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Set ePIN first',
          ),
        );
        emit(state.copyWith(hasToken: true, hasEPIN: false));
        return;
      }

      final inputHash = _hashPin(token, pin);
      if (inputHash != storedHash) {
        emit(state.copyWith(status: 'error', message: 'Incorrect ePIN'));
        return;
      }

      emit(
        state.copyWith(status: 'authenticating', message: "Authenticating..."),
      );
      await Future.delayed(const Duration(milliseconds: 900));
      emit(state.copyWith(status: 'success', token: token));
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  Future<void> setEPINForCurrentUser(
    SetEPINForCurrentUser event,
    Emitter<UserAuthState> emit,
  ) async {
    try {
      final pin = event.pin.trim();
      if (!_isValidPin(pin)) {
        emit(state.copyWith(status: 'error', message: 'Enter 4 digit ePIN'));
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Login with email/password first',
          ),
        );
        return;
      }

      final userList = await retrieveList("key-user-credentials");
      final index = userList.indexWhere(
        (u) => (u['token']?.toString() ?? '') == token,
      );
      if (index == -1) {
        emit(state.copyWith(status: 'error', message: 'User not found'));
        return;
      }

      final pinHash = _hashPin(token, pin);
      userList[index]['pinHash'] = pinHash;
      await storeList(userList, "key-user-credentials");

      try {
        final firestore = FirebaseFirestore.instance;
        final snapshot = await firestore
            .collection('key-user-credentials')
            .where('token', isEqualTo: token)
            .get();
        for (final doc in snapshot.docs) {
          await doc.reference.update({'pinHash': pinHash});
        }
      } catch (_) {}

      emit(
        state.copyWith(
          status: 'success',
          token: token,
          hasToken: true,
          hasEPIN: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  FutureOr<void> signupAuthEvent(
      SignupAuthEvent event, Emitter<UserAuthState> emit) async {
    FirebaseFirestore? firestore;
    try {
      firestore = FirebaseFirestore.instance;
    } catch (e) {
      firestore = null;
    }

    // Validate input and set initial status/message
    String message = validateSignupInput(
        state.email, state.password, state.fullName, state.userList);
    if (message.isNotEmpty) {
      // If there is a validation error
      emit(state.copyWith(status: 'error', message: message));
      return; // Exit early to avoid further processing
    }

    // Update state to loading status
    emit(state.copyWith(status: 'loading', message: 'Signing up...'));

    // Generate token and update credentials list
    String token = generateToken(state.email, state.password);
    final Map<String, dynamic> userData = {
      "email": state.email,
      "fullName": state.fullName,
      "password": state.password,
      "token": token,
    };
    final pin = event.pin?.trim() ?? '';
    if (pin.isNotEmpty) {
      if (!_isValidPin(pin)) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'ePIN must be 4 digits',
          ),
        );
        return;
      }
      userData['pinHash'] = _hashPin(token, pin);
    }
    final updatedCredentialsList =
        List<Map<String, dynamic>>.from(state.userList)..add(userData);
    await storeList(updatedCredentialsList, "key-user-credentials");

    if (firestore != null) {
      try {
        await firestore
            .collection('key-user-credentials')
            .doc() // Create a new document with a unique ID
            .set(userData);

        // Simulate a delay for demonstration purposes
        await Future.delayed(const Duration(milliseconds: 1500));

        // Update state to success status
        emit(state.copyWith(
            status: 'success', userList: updatedCredentialsList));
      } catch (error) {
        // Handle any errors that occur during the async operation
        emit(state.copyWith(
            status: 'error', message: 'An error occurred: $error'));
      }
    } else {
      // If Firebase is not initialized, skip Firebase part
      // Simulate a delay for demonstration purposes
      await Future.delayed(const Duration(milliseconds: 1500));

      // Update state to success status
      emit(state.copyWith(status: 'success', userList: updatedCredentialsList));
    }
  }

  FutureOr<void> resetCredentials(
      ResetCredentials event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
        status: 'initial', message: '', savedEmailPassword: false));
  }

  // Future<void> fetchAuthStatus(
  //     FetchAuthStatus event, Emitter<UserAuthState> emit) async {
  //   final prefs = await SharedPreferences.getInstance();

  //   if (prefs.getString('email') != null ||
  //       prefs.getString('password') != null) {
  //     emit(state.copyWith(savedEmailPassword: true, status: "initial"));
  //   } else {
  //     emit(state.copyWith(savedEmailPassword: false, status: "initial"));
  //   }
  // }

  Future<void> fetchAuthList(
      FetchAuthList event, Emitter<UserAuthState> emit) async {
    List<Map<String, dynamic>> userList =
        await retrieveList("key-user-credentials");
    emit(state.copyWith(userList: userList, email: '', password: ''));
  }

  String validateSignupInput(String email, String password, String fullName,
      List<Map<String, dynamic>> userList) {
    if (email.isEmpty && password.isEmpty && fullName.isEmpty) {
      return 'All Fields are required';
    } else if (email.isEmpty) {
      return 'Email is required';
    } else if (!RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
        .hasMatch(email)) {
      return 'Invalid email format';
    } else if (fullName.isEmpty) {
      return 'Full Name is required';
    } else if (userList.any((user) => user['email'] == email)) {
      return 'Email Already Exists';
      // Check if the email exists for login
    } else if (password.isEmpty) {
      return 'Password is required';
    } else if (!RegExp(r"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[A-Za-z\d]{8,}$")
        .hasMatch(password)) {
      return "Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, and one number.";
    }

    return ''; // Or return ''; based on your requirements
  }

  String validateLoginInput(
      String email, String password, List<Map<String, dynamic>> userList) {
    if (email.isEmpty && password.isEmpty) {
      return 'Email & Password are required';
    } else if (email.isEmpty) {
      return 'Email is required';
    } else if (password.isEmpty) {
      return 'Password is required';
    } else {
      // Check if the email exists in the userList
      var user = userList.firstWhere(
        (user) => user['email'] == email,
        orElse: () => {},
      );

      if (user.isEmpty) {
        return "Email doesn't exist";
      } else if (user['password'] != password) {
        return "Incorrect Password";
      }
    }

    return ''; // Empty string indicates successful validation
  }

  Future<bool> connectionStatus() async {
    final List<ConnectivityResult> connectivityResult =
        await (Connectivity().checkConnectivity());

    if (connectivityResult.contains(ConnectivityResult.mobile)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.wifi)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.ethernet)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.vpn)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.bluetooth)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.other)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.none)) {
      return false;
    } else {
      return false;
    }
  }

  Future<void> isSavedEmailPassword(
      IsSavedEmailPassword event, Emitter<UserAuthState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    bool? saved = prefs.getBool('savedAndAuth');
    emit(state.copyWith(savedEmailPassword: saved));
    if (prefs.getBool('savedAndAuth') == null) {
      emit(state.copyWith(savedEmailPassword: false));
    }
  }

  Future<bool> authBiometrics() async {
    bool isAuthenticated = await Auth().authenticateViaDeviceCredentials();
    if (isAuthenticated) {
      return true;
    } else {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> firebaseList() async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      QuerySnapshot userSnapshots =
          await firestore.collection('key-user-credentials').get();

      // Return an empty array if the collection is empty or doesn't exist
      if (userSnapshots.docs.isEmpty) {
        return [];
      }

      // Map the documents to a list of maps
      List<Map<String, dynamic>> firebaseUsersList = userSnapshots.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();

      return firebaseUsersList;
    } catch (e) {
      // Return an empty array in case of any error
      return [];
    }
  }

  Future<void> deleteCollection(String collectionPath) async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;

    final collectionRef = firestore.collection(collectionPath);
    final snapshot = await collectionRef.get();
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> getAccountsFromFirebase(
      GetAccountsFromFirebase event, Emitter<UserAuthState> emit) async {
    add(FetchAuthList());
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    final prefs = await SharedPreferences.getInstance();
    bool? isConnected = await connectionStatus();
    if (isConnected) {
      try {
        List<Map<String, dynamic>> firebaseUserList = [];
        List<Map<String, dynamic>> userList = state.userList;

        if (firebaseUserList.isEmpty && userList.isEmpty) {
          emit(state.copyWith(status: 'success', message: 'Create An Account'));
          return;
        } else if (firebaseUserList.isNotEmpty) {
          if (prefs.containsKey("key-user-credentials")) {
            // Remove the existing data
            await prefs.remove("key-user-credentials");
            return;
          }
          await storeList(firebaseUserList, "key-user-credentials");

          add(FetchAuthList());
        } else if (firebaseUserList.isEmpty) {
          // deleteCollection("key-user-credentials");
          for (var userData in state.userList) {
            await firestore
                .collection('key-user-credentials')
                .doc() // Create a new document with a unique ID
                .set(userData);
          }
          return;
        }
      } catch (e) {
        // Handle exceptions properly
        print("Error in getAccountsFromFirebase: $e");
        // Optionally, you could emit an error state or handle the error as needed.
      }
    } else {
      emit(state.copyWith(status: 'error', message: 'Connect to Internet'));
    }
  }
}
