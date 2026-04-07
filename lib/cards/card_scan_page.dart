import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constants/constants.dart';
import '../custom_widgets/custom_card_details.dart';
import '../home/bloc/home_bloc.dart';

class CardScanPage extends StatefulWidget {
  final HomeBloc homeBloc;

  const CardScanPage({super.key, required this.homeBloc});

  @override
  State<CardScanPage> createState() => _CardScanPageState();
}

class _CardScanPageState extends State<CardScanPage> {
  final ImagePicker _picker = ImagePicker();
  bool _loading = false;

  String _extractCardNumber(String text) {
    final normalized = text.replaceAll(RegExp(r'[^0-9]'), ' ');
    final matches = RegExp(r'\b\d{13,19}\b').allMatches(normalized);
    String best = '';
    for (final m in matches) {
      final v = m.group(0) ?? '';
      if (v.length == 16) return v;
      if (v.length > best.length) best = v;
    }

    final grouped = RegExp(r'(?:\d{4}[\s-]?){3}\d{4}')
        .allMatches(text)
        .map((m) => (m.group(0) ?? '').replaceAll(RegExp(r'[^0-9]'), ''))
        .where((v) => v.length == 16)
        .toList();
    if (grouped.isNotEmpty) return grouped.first;
    return best;
  }

  String _extractExpiry(String text) {
    final matches = RegExp(
      r'(0[1-9]|1[0-2])\s*[/\-]\s*(\d{2}|\d{4})',
    ).allMatches(text).toList();
    if (matches.isEmpty) return '';
    final m = matches.last;
    final mm = m.group(1) ?? '';
    var yy = m.group(2) ?? '';
    if (yy.length == 4) yy = yy.substring(2);
    if (mm.isEmpty || yy.isEmpty) return '';
    return '$mm/$yy';
  }

  String _extractType(String text) {
    final t = text.toUpperCase();
    if (t.contains('VISA')) return 'VISA';
    if (t.contains('MASTERCARD') || t.contains('MASTER CARD')) {
      return 'MASTERCARD';
    }
    if (t.contains('AMEX') || t.contains('AMERICAN EXPRESS')) {
      return 'AMEX';
    }
    return '';
  }

  Future<bool> _ensurePermission(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      return status.isGranted;
    }

    if (Platform.isAndroid) {
      final photos = await Permission.photos.request();
      if (photos.isGranted) return true;
      final storage = await Permission.storage.request();
      return storage.isGranted;
    }

    final photos = await Permission.photos.request();
    return photos.isGranted;
  }

  Future<void> _scan(ImageSource source) async {
    setState(() {
      _loading = true;
    });
    try {
      final allowed = await _ensurePermission(source);
      if (!allowed) {
        if (!mounted) return;
        setState(() {
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: errorRed,
            content: const Text('Permission denied'),
          ),
        );
        return;
      }

      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
        });
        return;
      }

      final input = InputImage.fromFile(File(picked.path));
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final recognized = await recognizer.processImage(input);
      await recognizer.close();

      final text = recognized.text;
      final cardNumber = _extractCardNumber(text);
      final expiry = _extractExpiry(text);
      final type = _extractType(text);

      if (!mounted) return;
      setState(() {
        _loading = false;
      });

      if (cardNumber.isEmpty && expiry.isEmpty && type.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: errorRed,
            content: const Text('Could not extract card details'),
          ),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: CustomCardDetails(
                homeBloc: widget.homeBloc,
                initialType: type,
                initialCardNumber: cardNumber,
                initialValidTill: expiry,
              ),
            ),
          );
        },
      );
    } catch (e, st) {
      debugPrint('Card scan failed: $e');
      debugPrintStack(stackTrace: st);
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      final msg = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: Text(msg.isEmpty ? 'Scan failed' : 'Scan failed: $msg'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'SCAN CARD',
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: CircularProgressIndicator(),
              )
            else ...[
              ListTile(
                leading: Icon(Icons.camera_alt, color: primaryColor),
                title: const Text('Scan with Camera'),
                onTap: () => _scan(ImageSource.camera),
              ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.photo, color: primaryColor),
                title: const Text('Upload from Gallery'),
                onTap: () => _scan(ImageSource.gallery),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
