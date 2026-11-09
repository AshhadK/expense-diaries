import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/constants.dart';

/// Reads the 24K sarafa benchmark per tola off pakgold.net's published page.
class GoldRateService {
  static const String pageUrl = 'https://www.pakgold.net/';

  static const Map<String, String> _headers = {
    'user-agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
    'accept': 'text/html',
  };

  static Future<double?> fetchRupeesPer24kGram() async {
    try {
      final response = await http
          .get(Uri.parse(pageUrl), headers: _headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      return parseRupeesPer24kGram(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  static double? parseRupeesPer24kGram(String page) {
    final tolaRupees =
        _firstTolaRupees(page) ??
        _firstTolaRupees(page.replaceAll(RegExp(r'<[^>]*>'), ' '));
    if (tolaRupees == null || tolaRupees < 1000) return null;
    return tolaRupees / goldGramsPerTola;
  }

  static double? _firstTolaRupees(String text) {
    final pattern = RegExp(r'24K\s+Rs\.?\s*([\d,]+)(?:\s*/\s*)?[Tt]ola');
    for (final match in pattern.allMatches(text)) {
      final value = double.tryParse(match.group(1)!.replaceAll(',', ''));
      if (value != null && value > 0) return value;
    }
    return null;
  }
}
