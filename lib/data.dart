const feeZmw = 100; // landlord membership in Zambian kwacha
const fxDate = '2027-01-01';
const kinds = ['Boarding house', 'Apartment', 'Lodge', 'Hotel', 'Guest house', 'Hostel'];
const amenities = ['Water', 'Electricity', 'Security', 'Wi-Fi', 'Self-contained', 'Furnished'];
const roles = {
  'student': 'A student looking for a place',
  'seeker': 'Not a student, looking for a place',
  'landlord': 'A landlord, hotel or company',
};
const campusAreas = {
  'University of Zambia': ['Kalingalinga', 'Munali', 'Mass Media', 'Kalundu'],
  'Copperbelt University': ['Riverside'],
  'Mulungushi University': ['Mulungushi'],
};

class Country {
  final String dial, currency, example;
  final List<int> lengths;
  final double rate; // units per 1 US dollar on fxDate
  const Country(this.dial, this.currency, this.lengths, this.example, this.rate);
}

const countries = <String, Country>{
  'Zambia': Country('260', 'K', [9], '097 1234567', 22.5212),
  'Botswana': Country('267', 'BWP', [8], '71 123 456', 14.6119),
  'China': Country('86', 'CNY', [11], '131 2345 6789', 6.6664),
  'Ghana': Country('233', 'GHS', [9], '024 123 4567', 11.5899),
  'India': Country('91', 'INR', [10], '98765 43210', 93.6682),
  'Kenya': Country('254', 'KES', [9], '0712 345678', 130.03),
  'Malawi': Country('265', 'MWK', [9], '0991 23 45 67', 1733.99),
  'Namibia': Country('264', 'NAD', [9], '081 123 4567', 18.0617),
  'Nigeria': Country('234', 'NGN', [10], '0802 123 4567', 1388.62),
  'South Africa': Country('27', 'ZAR', [9], '071 123 4567', 18.0617),
  'Tanzania': Country('255', 'TZS', [9], '0621 234 567', 2820.67),
  'Turkey': Country('90', 'TRY', [10], '0501 234 56 78', 51.836),
  'Uganda': Country('256', 'UGX', [9], '0712 345678', 4341.37),
  'United Kingdom': Country('44', 'GBP', [10], '07400 123456', 0.78948),
  'United States': Country('1', 'USD', [10], '201 555 0123', 1),
  'Zimbabwe': Country('263', 'USD', [9], '071 234 5678', 1),
  'Other country': Country('', 'USD', [], '+ country code and number', 1),
};

/// Returns the number in +countrycode form, or null if it is not valid.
String? normalisePhone(String v, String cn) {
  final c = countries[cn]!;
  var d = v.replaceAll(RegExp(r'[\s().-]'), '');
  if (d.startsWith('00')) d = '+${d.substring(2)}';
  if (d.startsWith('+')) return RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(d) ? d : null;
  if (c.dial.isEmpty) return null;
  if (d.startsWith('0')) {
    d = d.substring(1);
  } else if (d.startsWith(c.dial) && c.lengths.contains(d.length - c.dial.length)) {
    d = d.substring(c.dial.length);
  }
  return RegExp(r'^[0-9]+$').hasMatch(d) && c.lengths.contains(d.length) ? '+${c.dial}$d' : null;
}

String money(num n, String cn) {
  final cur = (countries[cn] ?? countries['Zambia']!).currency;
  final s = n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return cur == 'K' ? 'K$s' : '$cur $s';
}

String feeText(String cn) {
  final c = countries[cn]!;
  final usd = feeZmw / countries['Zambia']!.rate;
  final dollars = 'US\$${usd.toStringAsFixed(2)}';
  final local = c.currency == 'K' || c.currency == 'USD' ? '' : ', about ${money(usd * c.rate, cn)}';
  return 'K$feeZmw (about $dollars$local, rate of $fxDate)';
}
