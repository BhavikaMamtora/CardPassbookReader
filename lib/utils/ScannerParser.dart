import 'package:card_passbook_scanned/model/BankModel.dart';
import 'package:card_passbook_scanned/model/CardModel.dart';

class ScannerParser {
  // 1. Luhn Algorithm
  static bool isValidCard(String cardNumber) {
    String cleanNumber = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanNumber.length < 13 || cleanNumber.length > 19) return false;

    int sum = 0;
    bool shouldDouble = false;

    for (int i = cleanNumber.length - 1; i >= 0; i--) {
      int digit = int.parse(cleanNumber[i]);

      if (shouldDouble) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }

      sum += digit;
      shouldDouble = !shouldDouble;
    }

    return sum % 10 == 0;
  }

  // 2. Card Parser
  static CardModel parseCard(String rawText) {
    String text = rawText.toUpperCase();

    // Pattern for card numbers (detects 13-19 digits with separators)
    RegExp cardRegex = RegExp(r'\b(?:\d[ -]*?){13,19}\b');
    Iterable<Match> matches = cardRegex.allMatches(text);
    String? validNum;

    for (var match in matches) {
      String clean = match.group(0)!.replaceAll(RegExp(r'[\s-]'), '');
      if (isValidCard(clean)) {
        validNum = clean;
        break;
      }
    }

    // Pattern for Expiry (MM/YY, MM-YY, MM/YYYY)
    RegExp expiryRegex = RegExp(r'\b(0[1-9]|1[0-2])\s?[\/-]\s?([2-3][0-9])\b');
    Match? expiryMatch = expiryRegex.firstMatch(text);
    String? expiry = expiryMatch != null
        ? "${expiryMatch.group(1)}/${expiryMatch.group(2)}"
        : null;
    bool isCardValid = validNum != null && expiry != null;

    return CardModel(
        number: validNum.toString(),
        expiry: expiry.toString(),
        isValid: isCardValid);
  }

  // 3. Passbook Parser
  static BankModel parsePassbook(String rawText) {
    // Now rawText ONLY contains what was inside the red/white box
    List<String> lines = rawText.split('\n').map((l) => l.trim()).toList();

    String? acc;
    String? name;
    String? ifsc;

    for (int i = 0; i < lines.length; i++) {
      String line = lines[i].toUpperCase();

      // Priority 1: Label-based detection
      if (line.contains("NAME")) name = _getValueAfterColon(lines[i]);
      if (line.contains("IFSC")) ifsc = _getValueAfterColon(lines[i]);

      // Priority 2: Account Number (Look for long digit string in the small crop)
      if (line.contains("ACCOUNT") || line.contains("ACC")) {
        // Search this line and the next 2 lines (since it's a small crop)
        for(int j = i; j < i + 5 && j < lines.length; j++) {
          String? found = _extractFirstNumber(lines[j]);
          if (found != null && found.length >= 9) {
            acc = found;
          }
        }
      }
    }

    // Final Safety check: If label wasn't found, but a long number exists in crop
    acc ??= RegExp(r'\d{9,18}').stringMatch(rawText.replaceAll(' ', ''));



    return BankModel(accountHolder: name, accountNumber: acc, ifscCode: ifsc);
  }

  // Helper to extract specifically digits from a string
  static String? _extractFirstNumber(String text) {
    // Remove common OCR character misreads in numbers
    String cleaned = text.toUpperCase()
        .replaceAll('O', '0')
        .replaceAll('I', '1')
        .replaceAll('L', '1');

    RegExp regExp = RegExp(r'\d{5,18}');
    return regExp.stringMatch(cleaned);
  }

  /// Helper to grab everything after the first colon on a line
  static String? _getValueAfterColon(String line) {
    if (!line.contains(':')) return null;

    // Split by the first colon found
    List<String> parts = line.split(':');
    print("parts : $parts");
    if (parts.length > 1) {
      String value = parts.sublist(1).join(':').trim();
      print("parts value : $value");
      return value.isNotEmpty ? value : null;
    }
    return null;
  }
}