import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/constants.dart';

class MetalRates {
  final double? goldPer24kGram;
  final double? silverPerTola;

  const MetalRates({this.goldPer24kGram, this.silverPerTola});
}

/// Reads the 24K gold and local silver benchmarks off pakgold.net's page.
class GoldRateService {
  static const String pageUrl = 'https://www.pakgold.net/';

  static const Map<String, String> _headers = {
    'user-agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
    'accept': 'text/html',
  };

  static Future<double?> fetchRupeesPer24kGram() async =>
      (await fetchMetalRates())?.goldPer24kGram;

  static Future<MetalRates?> fetchMetalRates() async {
    try {
      final response = await http
          .get(Uri.parse(pageUrl), headers: _headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      final page = utf8.decode(response.bodyBytes);
      return MetalRates(
        goldPer24kGram: parseRupeesPer24kGram(page),
        silverPerTola: parseSilverRupeesPerTola(page),
      );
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

  static double? parseSilverRupeesPerTola(String page) {
    final tolaRupees = _silverTolaRupees(page);
    if (tolaRupees == null || tolaRupees < 100) return null;
    return tolaRupees;
  }

  static double? _firstTolaRupees(String text) {
    final pattern = RegExp(r'24K\s+Rs\.?\s*([\d,]+)(?:\s*/\s*)?[Tt]ola');
    for (final match in pattern.allMatches(text)) {
      final value = double.tryParse(match.group(1)!.replaceAll(',', ''));
      if (value != null && value > 0) return value;
    }
    return null;
  }

  static double? _silverTolaRupees(String page) {
    final idPattern = RegExp(
      r'id=["\x27]vSilverLocalSell["\x27][^>]*>\s*([\d,]+)',
    );
    for (final match in idPattern.allMatches(page)) {
      final value = double.tryParse(match.group(1)!.replaceAll(',', ''));
      if (value != null && value > 0) return value;
    }

    final textPattern = RegExp(
      r'[Ss]ilver\s+(?:per\s+)?[Tt]ola[^0-9]{0,120}([\d,]{3,})',
    );
    final text = page.replaceAll(RegExp(r'<[^>]*>'), ' ');
    for (final match in textPattern.allMatches(text)) {
      final value = double.tryParse(match.group(1)!.replaceAll(',', ''));
      if (value != null && value > 0) return value;
    }
    return null;
  }
}
