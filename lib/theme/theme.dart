import 'shree.dart';

// ignore: camel_case_types
class SiteTheme {
  static String brand = "scl";

  static Map getThemeDetails() {
    return Shree.themeDetails();
  }

  static get brandValue {
    return brand;
  }

  static get flavorName {
    var themeDetails = getThemeDetails();
    return themeDetails['flavorName'];
  }

  static get themeColor {
    var themeDetails = getThemeDetails();
    return themeDetails['themeColor'];
  }

  static get themeFont {
    var themeDetails = getThemeDetails();
    return themeDetails['fontFamily'];
  }

  static get themeLogo {
    var themeDetails = getThemeDetails();
    return themeDetails['loginLogoSRC'];
  }

  static get primaryBtnColor {
    var themeDetails = getThemeDetails();
    return themeDetails['primaryBtnColor'];
  }

  static get secondaryBtnColor {
    var themeDetails = getThemeDetails();
    return themeDetails['secondaryBtnColor'];
  }

  static get cementBagImage1 {
    var themeDetails = getThemeDetails();
    return themeDetails['cementBag1'];
  }

  static get cementBagImage2 {
    var themeDetails = getThemeDetails();
    return themeDetails['cementBag2'];
  }

  static get bgGradientColor1 {
    var themeDetails = getThemeDetails();
    return themeDetails['gradientCol1'];
  }

  static get bgGradientColor2 {
    var themeDetails = getThemeDetails();
    return themeDetails['gradientCol2'];
  }
}
