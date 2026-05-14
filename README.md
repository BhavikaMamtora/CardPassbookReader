# card_passbook_scanned

Card Scanner and Passbook / Bank Document Scanner

## Getting Started

This Flutter application provides a robust, MVVM-based solution for scanning Credit/Debit cards and Bank Passbooks. 
It leverages Google ML Kit for raw text recognition 
and utilizes parsing algorithms and the Luhn Algorithm to extract and validate sensitive information.

### Requirements

- Flutter version >= 2.2.0
- Dart version >= 2.13.0

#### Steps to run the project

1. Clone the project to your local machine
2. Open the project in your preferred IDE
3. Ensure you have the Flutter SDK installed and configured
4. Run the project using the appropriate command for your IDE

#### Libraries used

- camera
- google_ml_kit
- permission_handler

#### Assumptions made

- The project assumes that the passbook is scanned perfectly in the frame. 
- Any deviations from this could lead to incorrect results.
- Document Format: It is assumed that the Passbook contains labels such as SBI Passbook have scanned this.
     - Name:, Account No:, 
     - IFSC: followed by their respective values on the same or immediate subsequent lines.
- Card Formats: Assumes Credit/Debit cards

#### What was skipped and why

- The account number detection was not working properly. As the format of after colon is not consistent. Therefore, it was skipped.

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
