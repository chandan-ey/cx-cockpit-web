import 'package:flutter/material.dart';

class Shree {
  static Color themeColorName = const Color.fromRGBO(0, 50, 160, 1);
  // static Color themeColorName = const Color.fromRGBO(194, 50, 53, 1);
  static String fontName = "OpenSans";
  static String flavorName = "Shree";
  static String logoSrc = "images/sjrc.png";
  static String cementBag1 = "images/bagg1.png";
  static String cementBag2 = "images/bagg2.png";
  static Color primaryBtnColor = const Color.fromRGBO(0, 50, 160, 1);
  static Color secondaryBtnColor = const Color.fromRGBO(0, 50, 160, 1);
  static Color bgGradientColor1 = const Color.fromRGBO(233, 219, 219, 1);
  static Color bgGradientColor2 = const Color.fromRGBO(194, 50, 53, 1);

  static Map themeDetails() {
    return {
      'themeColor': themeColorName,
      'fontFamily': fontName,
      'flavorName': flavorName,
      'loginLogoSRC': logoSrc,
      'primaryBtnColor': primaryBtnColor,
      'secondaryBtnColor': secondaryBtnColor,
      'cementBag1': cementBag1,
      'cementBag2': cementBag2,
      'gradientCol1': bgGradientColor1,
      'gradientCol2': bgGradientColor2
    };
  }
}
