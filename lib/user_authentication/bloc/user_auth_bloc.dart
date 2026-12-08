// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../auth/auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../password_hash.dart';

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
    on<LoginAuthViaBiometrics>(loginAuthViaBiometrics);
    on<LoginAuthViaDeviceCredentials>(loginAuthViaDeviceCredentials);
    on<LoginAuthEvent>(loginAuthEvent);
    on<FetchAuthList>(fetchAuthList);
    on<ResetCredentials>(resetCredentials);
    on<GetAccountsFromFirebase>(getAccountsFromFirebase);
    // on<OnChangeConnectivity>(onChangeConnectivity);
  }

  FutureOr<void> onChangedEmailEvent(
    OnChangedEmailEvent event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(email: event.email));
  }

  FutureOr<void> onChangedAlternateLoginEvent(
    OnChangedAlternateLoginEvent event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(isAlternateLogin: event.isAlternateLogin));
  }

  FutureOr<void> onChangedPasswordEvent(
    OnChangedPasswordEvent event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(password: event.password));
  }

  FutureOr<void> onChangedFullNameEvent(
    OnChangedFullNameEvent event,
    Emitter<UserAuthState> emit,
  ) {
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

  FutureOr<void> onChangedStatus(
    OnChangedStatus event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(status: event.status));
  }

  FutureOr<void> loginAuthEvent(
    LoginAuthEvent event,
    Emitter<UserAuthState> emit,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Validate input and set initial status/message
      String message = validateLoginInput(
        state.email,
        state.password,
        state.userList,
      );
      if (message.isNotEmpty) {
        // If there is a validation error
        emit(state.copyWith(status: 'error', message: message));
        return; // Exit early to avoid further processing
      }
      final index = state.userList.indexWhere(
        (user) => user['email'] == state.email,
      );
      var user = index == -1 ? <String, dynamic>{} : state.userList[index];
      if (user.isEmpty || !passwordMatches(user, state.password)) {
        emit(state.copyWith(status: 'error', message: 'Incorrect Password'));
        return;
      }
      if (user['password'] != null) {
        final secured = secureUserData(user)..remove('_docId');
        final updatedList = List<Map<String, dynamic>>.from(state.userList)
          ..[index] = secured;
        await storeList(updatedList, "key-user-credentials");
        emit(state.copyWith(userList: updatedList));
        user = secured;
        try {
          final snap = await FirebaseFirestore.instance
              .collection('key-user-credentials')
              .where('token', isEqualTo: user['token'])
              .get();
          for (final doc in snap.docs) {
            await doc.reference.set({
              'salt': secured['salt'],
              'passwordHash': secured['passwordHash'],
              'password': FieldValue.delete(),
            }, SetOptions(merge: true));
          }
        } catch (_) {}
      }

      // Run the OS credential prompt before showing any overlay, so the
      // loader never sits behind the biometric sheet.
      if (state.isAlternateLogin) {
        bool isAuth = await authDeviceCredentials();
        await prefs.setBool('savedAndAuth', isAuth);
      } else {
        await prefs.setBool('savedAndAuth', false);
      }

      emit(
        state.copyWith(status: 'loading', message: 'Verifying Credentials...'),
      );
      await prefs.setString('token', user['token']);
      await prefs.setString('current_email', user['email']?.toString() ?? '');
      await prefs.setString(
        'current_fullName',
        user['fullName']?.toString() ?? '',
      );

      emit(state.copyWith(status: 'success', token: user['token']));
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  Future<void> loginAuthViaBiometrics(
    LoginAuthViaBiometrics event,
    Emitter<UserAuthState> emit,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      bool isAuthenticated = await authBiometrics();
      if (token != null && isAuthenticated) {
        emit(
          state.copyWith(
            status: 'authenticating',
            message: "Authenticating...",
          ),
        );
        await prefs.setBool('savedAndAuth', true);
        emit(state.copyWith(status: 'success', token: token));
      } else {
        emit(
          state.copyWith(
            status: 'error',
            message: "Authentication didn't complete. Try again.",
          ),
        );
      }
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  Future<void> loginAuthViaDeviceCredentials(
    LoginAuthViaDeviceCredentials event,
    Emitter<UserAuthState> emit,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      bool isAuthenticated = await authDeviceCredentials();
      if (token != null && isAuthenticated) {
        emit(
          state.copyWith(
            status: 'authenticating',
            message: "Authenticating...",
          ),
        );
        await prefs.setBool('savedAndAuth', true);
        emit(state.copyWith(status: 'success', token: token));
      } else {
        emit(
          state.copyWith(
            status: 'error',
            message: "Authentication didn't complete. Try again.",
          ),
        );
      }
    } catch (e) {
      emit(state.copyWith(status: 'error', message: e.toString()));
    }
  }

  FutureOr<void> signupAuthEvent(
    SignupAuthEvent event,
    Emitter<UserAuthState> emit,
  ) async {
    FirebaseFirestore? firestore;
    try {
      firestore = FirebaseFirestore.instance;
    } catch (e) {
      firestore = null;
    }

    // Validate input and set initial status/message
    String message = validateSignupInput(
      state.email,
      state.password,
      state.fullName,
      state.userList,
    );
    if (message.isNotEmpty) {
      // If there is a validation error
      emit(state.copyWith(status: 'error', message: message));
      return; // Exit early to avoid further processing
    }

    // Update state to loading status
    emit(state.copyWith(status: 'loading', message: 'Signing up...'));

    // Generate token and update credentials list
    final String token = generateAuthToken();
    final String salt = generatePasswordSalt();
    final Map<String, dynamic> userData = {
      "email": state.email,
      "fullName": state.fullName,
      "salt": salt,
      "passwordHash": hashPassword(state.password, salt),
      "token": token,
    };
    final updatedCredentialsList = List<Map<String, dynamic>>.from(
      state.userList,
    )..add(userData);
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
        emit(
          state.copyWith(status: 'success', userList: updatedCredentialsList),
        );
      } catch (error) {
        // Handle any errors that occur during the async operation
        emit(
          state.copyWith(status: 'error', message: 'An error occurred: $error'),
        );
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
    ResetCredentials event,
    Emitter<UserAuthState> emit,
  ) {
    emit(
      state.copyWith(status: 'initial', message: '', savedEmailPassword: false),
    );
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
    FetchAuthList event,
    Emitter<UserAuthState> emit,
  ) async {
    final List<Map<String, dynamic>> rawList = await retrieveList(
      "key-user-credentials",
    );
    final List<Map<String, dynamic>> userList = rawList
        .map((user) => secureUserData(user)..remove('_docId'))
        .toList();
    await storeList(userList, "key-user-credentials");
    emit(state.copyWith(userList: userList, email: '', password: ''));
  }

  String validateSignupInput(
    String email,
    String password,
    String fullName,
    List<Map<String, dynamic>> userList,
  ) {
    if (email.isEmpty && password.isEmpty && fullName.isEmpty) {
      return 'All Fields are required';
    } else if (email.isEmpty) {
      return 'Email is required';
    } else if (!RegExp(
      r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$",
    ).hasMatch(email)) {
      return 'Invalid email format';
    } else if (fullName.isEmpty) {
      return 'Full Name is required';
    } else if (userList.any((user) => user['email'] == email)) {
      return 'Email Already Exists';
      // Check if the email exists for login
    } else if (password.isEmpty) {
      return 'Password is required';
    } else if (!RegExp(
      r"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[A-Za-z\d]{8,}$",
    ).hasMatch(password)) {
      return "Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, and one number.";
    }

    return ''; // Or return ''; based on your requirements
  }

  String validateLoginInput(
    String email,
    String password,
    List<Map<String, dynamic>> userList,
  ) {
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
      }
    }

    return ''; // Empty string indicates successful validation
  }

  Future<bool> connectionStatus() async {
    final List<ConnectivityResult> connectivityResult = await (Connectivity()
        .checkConnectivity());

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
    IsSavedEmailPassword event,
    Emitter<UserAuthState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    bool? saved = prefs.getBool('savedAndAuth');
    emit(state.copyWith(savedEmailPassword: saved));
    if (prefs.getBool('savedAndAuth') == null) {
      emit(state.copyWith(savedEmailPassword: false));
    }
  }

  Future<bool> authBiometrics() async {
    return Auth().authenticateViaBiometrics();
  }

  Future<bool> authDeviceCredentials() async {
    return Auth().authenticateViaDeviceCredentials();
  }

  Future<List<Map<String, dynamic>>> firebaseList() async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      QuerySnapshot userSnapshots = await firestore
          .collection('key-user-credentials')
          .get();

      // Return an empty array if the collection is empty or doesn't exist
      if (userSnapshots.docs.isEmpty) {
        return [];
      }

      // Map the documents to a list of maps
      List<Map<String, dynamic>> firebaseUsersList = userSnapshots.docs
          .map(
            (doc) => <String, dynamic>{
              ...(doc.data() as Map<String, dynamic>),
              '_docId': doc.id,
            },
          )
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
    GetAccountsFromFirebase event,
    Emitter<UserAuthState> emit,
  ) async {
    add(FetchAuthList());
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    bool? isConnected = await connectionStatus();
    if (isConnected) {
      try {
        List<Map<String, dynamic>> firebaseUserList = await firebaseList();
        List<Map<String, dynamic>> userList = state.userList;

        if (firebaseUserList.isEmpty && userList.isEmpty) {
          emit(state.copyWith(status: 'initial', message: 'Create An Account'));
          return;
        } else if (firebaseUserList.isNotEmpty) {
          final securedList = <Map<String, dynamic>>[];
          for (final rawUser in firebaseUserList) {
            final docId = rawUser['_docId']?.toString();
            final secured = secureUserData(rawUser)..remove('_docId');
            if (rawUser.containsKey('password') && docId != null) {
              try {
                await firestore
                    .collection('key-user-credentials')
                    .doc(docId)
                    .set({
                      'salt': secured['salt'],
                      'passwordHash': secured['passwordHash'],
                      'password': FieldValue.delete(),
                    }, SetOptions(merge: true));
              } catch (_) {}
            }
            securedList.add(secured);
          }
          await storeList(securedList, "key-user-credentials");
          add(FetchAuthList());
        } else if (firebaseUserList.isEmpty) {
          final securedLocal = state.userList
              .map((user) => secureUserData(user)..remove('_docId'))
              .toList();
          await storeList(securedLocal, "key-user-credentials");
          for (var userData in securedLocal) {
            await firestore
                .collection('key-user-credentials')
                .doc() // Create a new document with a unique ID
                .set(userData);
          }
          add(FetchAuthList());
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
