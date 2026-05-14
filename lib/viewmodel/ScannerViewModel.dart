import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

import '../model/BankModel.dart';
import '../model/CardModel.dart';
import '../utils/ScannerParser.dart';

enum ScannerState { idle, scanning, success, error }

class ScannerViewModel extends ChangeNotifier {
  final TextRecognizer _textRecognizer = TextRecognizer();
  ScannerState state = ScannerState.idle;

  CardModel? scannedCard;
  BankModel? scannedBank;
  String errorMessage = "";

  // Process Card OCR
  Future<void> processCardImage(InputImage inputImage) async {
    state = ScannerState.scanning;
    notifyListeners();

    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      // CALLING THE MANDATORY MANUAL PARSER
      final details = ScannerParser.parseCard(recognizedText.text);

      if (details.number != null) {
        scannedCard = CardModel(
          number: details.number!,
          expiry: details.expiry ?? "N/A",
          isValid: ScannerParser.isValidCard(details.number!),
        );
        state = ScannerState.success;
      } else {
        throw "No valid card number detected.";
      }
    } catch (e) {
      errorMessage = e.toString();
      state = ScannerState.error;
    }
    notifyListeners();
  }

  // Process Passbook OCR
  Future<void> processPassbookImage(InputImage inputImage) async {
    state = ScannerState.scanning;
    notifyListeners();

    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      // CALLING THE MANDATORY MANUAL PARSER
      final details = ScannerParser.parsePassbook(recognizedText.text);

      scannedBank = BankModel(
        accountNumber: details.accountNumber,
        ifscCode: details.ifscCode,
        accountHolder: details.accountHolder,
      );
      state = ScannerState.success;
    } catch (e) {
      errorMessage = "Failed to parse document";
      state = ScannerState.error;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _textRecognizer.close();
    super.dispose();
  }
}