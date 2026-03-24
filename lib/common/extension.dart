import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

extension IndianNumberFormatting on dynamic {
  String toIndianFormat() {
    try {
      String sanitizedInput;

      if (this is num) {
        sanitizedInput = toString();
      } else if (this is String) {
        sanitizedInput = this.replaceAll(",", "");
      } else {
        return "0"; // Return "0" for non-numeric inputs
      }

      final parsedNum = double.tryParse(sanitizedInput);
      if (parsedNum != null) {
        final formatter = NumberFormat('#,##,##0.00', 'en_IN');
        final formattedString = formatter.format(parsedNum);

        if (parsedNum == 0) {
          return "0.00"; // Return "0" if the number is zero
          //
        }

        return formattedString;
      } else {
        return "0.00"; // Return "0" for non-numeric or unparseable inputs
      }
    } catch (e) {
      print("Error: $e");
      return "0"; // Return "0" for any errors
    }
  }

  String toIndianFormatNonDecimal() {
    try {
      String sanitizedInput;

      if (this is num) {
        sanitizedInput = toString();
      } else if (this is String) {
        sanitizedInput = this.replaceAll(",", "");
      } else {
        return "0"; // Return "0" for non-numeric inputs
      }
      final parsedNum = double.tryParse(sanitizedInput);
      if (parsedNum != null) {
        final formatter = NumberFormat('#,##,###', 'en_IN');
        final formattedString = formatter.format(parsedNum);

        if (parsedNum == 0) {
          return "0"; // Return "0" if the number is zero
          //
        }

        return formattedString;
      } else {
        return "0"; // Return "0" for non-numeric or unparseable inputs
      }
    } catch (e) {
      print("Error: $e");
      return "0"; // Return "0" for any errors
    }
  }
}

extension WidgetModifier on Widget {
  Widget padding([EdgeInsetsGeometry value = const EdgeInsets.all(12)]) {
    return Padding(
      padding: value,
      child: this,
    );
  }

  Widget alignLeft() => Align(alignment: Alignment.centerLeft, child: this);

  Widget alignRight() => Align(alignment: Alignment.centerRight, child: this);

  Widget alignCenter() => Align(alignment: Alignment.center, child: this);

  Widget alignBottom() => Align(alignment: Alignment.bottomCenter, child: this);
}

extension FormatFile on String {
  bool isJpegFormat() {
    return (contains(".jpeg") || contains(".jpg"));
  }
}

extension StringExtension on String {
  String capitalizeWords() {
    if (isEmpty) {
      return this;
    }

    final words = split(' ');

    final capitalizedWords =
        words.map((word) => word.capitalizeFirstLetter()).join(' ');

    return capitalizedWords;
  }
}

extension WordExtension on String {
  String capitalizeFirstLetter() {
    if (isEmpty) {
      return this;
    }

    return this[0].toUpperCase() + substring(1);
  }
}
