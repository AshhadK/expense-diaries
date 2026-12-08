import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';
import '../../../user_authentication/password_hash.dart';
import '../../../user_authentication/ui/login.dart';
import '../../bloc/home_bloc.dart';
import 'home_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final HomeBloc homeBloc = HomeBloc();
  bool uploading = false;
  String imageUrl = "";
  double _uploadProgress = 0.0;
  File? _image;
  final ImagePicker _picker = ImagePicker();
  Timer? _timer;

  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    _loadImage(); // Load image when the page initializes
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _timer?.cancel();
    homeBloc.close();
    super.dispose();
  }

  bool _isStrongPassword(String password) {
    return RegExp(
      r"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[A-Za-z\d]{8,}$",
    ).hasMatch(password);
  }

  Future<void> _loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final List<Map<String, dynamic>> userList = await retrieveList(
      "key-user-credentials",
    );
    final user = userList.firstWhere(
      (u) => (u['token']?.toString() ?? '') == token,
      orElse: () => {},
    );
    if (!mounted) return;
    setState(() {
      _currentUser = user.isEmpty ? null : user;
    });
  }

  Future<void> _updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    if (token.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text('Not logged in'),
        ),
      );
      return;
    }

    final List<Map<String, dynamic>> userList = await retrieveList(
      "key-user-credentials",
    );
    final index = userList.indexWhere(
      (u) => (u['token']?.toString() ?? '') == token,
    );
    if (index == -1) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text('User not found'),
        ),
      );
      return;
    }

    if (!passwordMatches(userList[index], currentPassword)) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text('Current password is incorrect'),
        ),
      );
      return;
    }
    if (!_isStrongPassword(newPassword)) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text('Password is not strong enough'),
        ),
      );
      return;
    }

    final salt = generatePasswordSalt();
    final passwordHash = hashPassword(newPassword, salt);
    userList[index]
      ..['salt'] = salt
      ..['passwordHash'] = passwordHash
      ..remove('password');
    await storeList(userList, "key-user-credentials");
    await _loadCurrentUser();

    try {
      final firestore = FirebaseFirestore.instance;
      final snap = await firestore
          .collection('key-user-credentials')
          .where('token', isEqualTo: token)
          .get();
      for (final doc in snap.docs) {
        await doc.reference.set({
          'salt': salt,
          'passwordHash': passwordHash,
          'password': FieldValue.delete(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}

    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: successGreen,
        content: const Text('Password updated'),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final currentPassword = currentController.text;
                final newPassword = newController.text;
                final confirmPassword = confirmController.text;
                if (currentPassword.isEmpty ||
                    newPassword.isEmpty ||
                    confirmPassword.isEmpty) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: errorRed,
                      content: const Text('All fields are required'),
                    ),
                  );
                  return;
                }
                if (newPassword != confirmPassword) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: errorRed,
                      content: const Text('Passwords do not match'),
                    ),
                  );
                  return;
                }
                Navigator.pop(context);
                await _updatePassword(
                  currentPassword: currentPassword,
                  newPassword: newPassword,
                );
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  // Function to load the image from shared preferences
  Future<void> _loadImage() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedImageUrl = prefs.getString(
      "image-url",
    ); // Use a dedicated key for image URL
    if (savedImageUrl != null && savedImageUrl.isNotEmpty) {
      setState(() {
        imageUrl = savedImageUrl;
        _image = File(imageUrl); // Set the image file from the saved path
      });
    }
  }

  Future<List<Map<String, dynamic>>> retrieveList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    String? encodedList = prefs.getString(key);
    try {
      if (encodedList != null) {
        List<dynamic> decodedList = jsonDecode(encodedList);
        return decodedList.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('Failed to decode list for $key: $e');
    }
    return [];
  }

  Future<void> _saveImageLocally(String email) async {
    if (_image == null) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.png';

      // Get the list of users
      final List<Map<String, dynamic>> userList = await retrieveList(
        "key-user-credentials",
      );

      // Retrieve the user based on the email or token (assuming `uid` is the token)
      var user = userList.firstWhere(
        (user) => user['email'] == email, // Match based on email or token
        orElse: () => {},
      );

      if (user.isNotEmpty) {
        final uid = user['token']; // User's token (UID)

        // Create a directory for the user's images based on their token (UID)
        final userDirectory = Directory('${directory.path}/$uid');
        if (!await userDirectory.exists()) {
          await userDirectory.create(recursive: true);
        }

        // Save the image in the user's directory
        final savedImage = await _image!.copy(
          '${userDirectory.path}/$fileName',
        );

        // Save the local image path (associated with the user)
        setState(() {
          imageUrl = savedImage.path;
        });

        // Update the user data with the new image URL and store the list back
        user['imageUrl'] = imageUrl; // Add image URL to the user data
        await storeList(userList, "key-user-credentials"); // Store updated list

        // Save the image URL in SharedPreferences so it persists between sessions
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("image-url", imageUrl); // Save image URL
      } else {
        debugPrint('User not found while saving local image.');
      }
    } catch (e) {
      debugPrint('Error occurred while saving image locally: $e');
    }
  }

  FutureOr<void> storeList(List<Map<String, dynamic>> list, String key) async {
    final prefs = await SharedPreferences.getInstance();
    String encodedList = jsonEncode(list);
    await prefs.setString(key, encodedList);
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _startTimer() {
    _timer?.cancel(); // Cancel previous timer if any
    _timer = Timer.periodic(const Duration(milliseconds: 800), (timer) {
      setState(() {
        uploading = true;
        _uploadProgress += 0.2;
        if (_uploadProgress >= 1) {
          uploading = false;
          _stopTimer();
        }
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _uploadProgress = 0.0;
  }

  Future<void> _pickImage(String email) async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SizedBox(
          height: 150,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    // Pick an image from the camera
                    final pickedFile = await _picker.pickImage(
                      source: ImageSource.camera,
                    );
                    if (pickedFile != null) {
                      setState(() {
                        _image = File(pickedFile.path);
                        _startTimer();
                      });
                      await _saveImageLocally(email);
                    }
                  } catch (e) {
                    // Handle any camera-specific issues
                    debugPrint('Error picking image from camera: $e');
                    _showErrorDialog(
                      'Failed to access the camera. Please try again.',
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text('Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    // Pick an image from the gallery
                    final pickedFile = await _picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (pickedFile != null) {
                      setState(() {
                        _image = File(pickedFile.path);
                        _startTimer();
                      });
                      await _saveImageLocally(email);
                    }
                  } catch (e) {
                    // Handle any gallery-specific issues
                    debugPrint('Error picking image from gallery: $e');
                    _showErrorDialog(
                      'Failed to access the gallery. Please try again.',
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;

    return BlocListener<HomeBloc, HomeState>(
      bloc: homeBloc,
      listener: (context, state) {
        if (state.uuid.isEmpty) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const Login(), // Navigate to Login screen
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Text(
            "Profile".toUpperCase(),
            style: TextStyle(
              color: primaryColor,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomePage()),
              );
            },
          ),
        ),
        body: SingleChildScrollView(
          child: SafeArea(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  Center(
                    child: _image != null
                        ? CircleAvatar(
                            radius: 50,
                            backgroundImage: FileImage(_image!),
                          )
                        : Icon(
                            Icons.person_outlined,
                            size: 100,
                            color: primaryColor,
                          ),
                  ),
                  Center(
                    child: uploading
                        ? Container(
                            margin: const EdgeInsets.symmetric(vertical: 20),
                            child: LinearProgressIndicator(
                              value: _uploadProgress,
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(20),
                            ),
                          )
                        : ElevatedButton(
                            onPressed: () {
                              homeBloc.add(OnPageLoadEvents());
                              _pickImage(homeBloc.state.email);
                            },
                            child: imageUrl.isEmpty
                                ? const Text("Upload Image")
                                : const Text("Update Image"),
                          ),
                  ),
                  const SizedBox(height: 30),
                  BlocBuilder<HomeBloc, HomeState>(
                    bloc: homeBloc,
                    builder: (context, state) {
                      return Column(
                        children: [
                          FieldAnswer(
                            field: "Name",
                            fieldValue: state.fullName,
                          ),
                          FieldAnswer(
                            field: "Email",
                            fieldValue: state.email.isEmpty
                                ? (_currentUser?['email']?.toString() ?? '')
                                : state.email,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 30),
                  GestureDetector(
                    onTap: _showChangePasswordDialog,
                    child: Container(
                      width: screenSize.width,
                      margin: const EdgeInsets.only(
                        bottom: 15,
                        top: 10,
                        left: 10,
                        right: 10,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: primaryColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          "Change Password",
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: screenSize.height / 4),
                  GestureDetector(
                    onTap: () {
                      homeBloc.add(Logout());
                    },
                    child: Container(
                      width: screenSize.width,
                      margin: const EdgeInsets.only(
                        bottom: 15,
                        top: 10,
                        left: 10,
                        right: 10,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          "Logout",
                          style: TextStyle(
                            color: white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FieldAnswer extends StatelessWidget {
  final String field;
  final String fieldValue;

  const FieldAnswer({super.key, required this.field, required this.fieldValue});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          field,
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(
            bottom: 15,
            top: 10,
            left: 10,
            right: 10,
          ),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primaryColor, width: 2),
          ),
          child: Center(
            child: Text(fieldValue, style: TextStyle(color: primaryColor)),
          ),
        ),
      ],
    );
  }
}
