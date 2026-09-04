abstract final class MoneyInputParser {
  static int? parseToMinorUnits(String input) {
    final normalisedInput = input
        .trim()
        .replaceAll('RM', '')
        .replaceAll(',', '')
        .replaceAll(' ', '');

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalisedInput)) {
      return null;
    }

    final parts = normalisedInput.split('.');
    final wholeRinggit = int.parse(parts.first);

    var sen = 0;

    if (parts.length == 2) {
      final decimalPart = parts[1];

      sen = decimalPart.length == 1
          ? int.parse(decimalPart) * 10
          : int.parse(decimalPart);
    }

    return (wholeRinggit * 100) + sen;
  }
}
