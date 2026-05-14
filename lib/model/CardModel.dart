class CardModel {
  final String number;
  final String expiry;
  final String? holderName;
  final bool isValid;

  CardModel({
    required this.number,
    required this.expiry,
    this.holderName,
    required this.isValid,
  });
}

