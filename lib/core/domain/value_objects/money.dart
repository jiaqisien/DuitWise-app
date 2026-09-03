class Money {
  const Money({required this.minorUnits, this.currency = 'MYR'})
    : assert(minorUnits >= 0);

  final int minorUnits;
  final String currency;

  double get majorUnits => minorUnits / 100;

  String get formatted {
    final currencySymbol = currency == 'MYR' ? 'RM' : currency;
    return '$currencySymbol ${majorUnits.toStringAsFixed(2)}';
  }
}
