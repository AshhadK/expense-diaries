import 'package:flutter_expense_app/home/gold_rate_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const metaPage =
      '<html><head><meta name="description" content="Today gold rate in '
      'Pakistan (7 Nov 2026): 24K Rs 425,100/tola, 22K Rs 389,675/tola. Live '
      'gold price, silver, USD &amp; crypto rates." /></head><body></body></html>';

  const headlinePage =
      '<html><body><h1><span>Gold Rate in Pakistan Today</span> — 24K Rs '
      '425,100 / <span data-en="Tola">Tola</span></h1></body></html>';

  test('turns the published 24K tola benchmark into rupees per gram', () {
    final perGram = 425100 / 11.6638038;
    expect(
      GoldRateService.parseRupeesPer24kGram(metaPage),
      closeTo(perGram, 0.001),
    );
    expect(
      GoldRateService.parseRupeesPer24kGram(headlinePage),
      closeTo(perGram, 0.001),
    );
  });

  test('refuses a page that carries no believable rate', () {
    expect(
      GoldRateService.parseRupeesPer24kGram('<html>403 Forbidden</html>'),
      isNull,
    );
    expect(GoldRateService.parseRupeesPer24kGram('24K Rs 10/tola'), isNull);
  });
}
