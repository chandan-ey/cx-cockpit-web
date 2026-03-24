import 'package:cached_network_image/cached_network_image.dart';
import 'package:crm_admin_portal/modules/infodesk/infoDeskDashboard.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/theme.dart';

// import 'package:image/image.dart' hide Image;
class CommonHelpers {
  static Widget loadImage([image, size]) {
    return Image.asset(
      image,
      height: size,
      width: size,
    );
  }

  static bool checkRejectedColor(String value) {
    return (value.isNotEmpty &&
        (value.toUpperCase().contains("REJECT") ||
            value.toUpperCase().contains("CANCEL")));
  }

  static Widget divider() {
    return const Divider(
      color: Color(0xFFCBC8C8),
      thickness: 1.2,
    );
  }

  static Future<DateTime?> customDatePickerEndDate(context) async {
    return (await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        confirmText: "OK",
        cancelText: "CANCEL",
        firstDate: DateTime(1950),
        lastDate: DateTime(2050),
        builder: (c, a) {
          return Theme(
            data: ThemeData.light().copyWith(
              colorScheme: ColorScheme.light(
                primary: SiteTheme.themeColor,
              ),
            ),
            child: a!,
          );
        }));
  }

  static BoxDecoration brandingTypesDecoration({borderWidth}) {
    return BoxDecoration(
      border:
          Border.all(width: borderWidth ?? 1.0, color: Colors.grey.shade200),
      borderRadius: const BorderRadius.all(
          Radius.circular(5.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration typesDecoration({borderWidth}) {
    return BoxDecoration(
      border:
          Border.all(width: borderWidth ?? 1.0, color: Colors.grey.shade400),
      borderRadius: const BorderRadius.all(
          Radius.circular(4.0) //                 <--- border radius here
          ),
    );
  }

  static String currencyConversionReplaceMt(value) {
    var returnValue = value;
    var numberValue = returnValue.replaceAll('MT', '');

    if (numberValue != null && numberValue != '') {
      numberValue = double.parse(numberValue);
      var format = NumberFormat.currency(
        name: "INR",
        locale: 'en_IN',
        decimalDigits: 1, // change it to get decimal places
        symbol: '',
      );
      String newValue = format.format(numberValue);
      var parts = newValue.split('.');
      return parts[0];
    } else {
      return '${0}';
    }
  }

  static String currencyConversionWithoutSymbol(value) {
    var returnValue = value;
    var numberValue = returnValue.replaceAll(',', '');

    if (numberValue != null && numberValue != '') {
      numberValue = int.parse(numberValue);
      var format = NumberFormat.currency(
        name: "INR",
        locale: 'en_IN',
        decimalDigits: 0, // change it to get decimal places
        symbol: '',
      );
      return format.format(numberValue);
    } else {
      return '${0}';
    }
  }

  static String currencyConversion(value) {
    var returnValue = value;
    var numberValue = returnValue.replaceAll(',', '');

    if (numberValue != null && numberValue != '') {
      numberValue = double.parse(numberValue);
      var format = NumberFormat.currency(
        name: "INR",
        locale: 'en_IN',
        decimalDigits: 0, // change it to get decimal places
        symbol: '₹ ',
      );
      return format.format(numberValue);
    } else {
      return '₹ ${0}';
    }
  }

  static String currencyConversionDesSymbol(value) {
    var returnValue = value;
    var numberValue = returnValue.replaceAll(',', '');

    if (numberValue != null && numberValue != '') {
      numberValue = double.parse(numberValue);
      var format = NumberFormat.currency(
        name: "INR",
        locale: 'en_IN',
        decimalDigits: 0, // change it to get decimal places
        symbol: '₹ ',
      );
      return format.format(numberValue);
    } else {
      return '₹ ${0}';
    }
  }

  static String currencyConversionDeciamls(value) {
    var returnValue = value;
    var numberValue = returnValue.replaceAll(',', '');

    if (numberValue != null && numberValue != '') {
      numberValue = double.parse(numberValue);
      var format = NumberFormat.currency(
        name: "INR",
        locale: 'en_IN',
        decimalDigits: 1, // change it to get decimal places
        symbol: '',
      );
      String newValue = format.format(numberValue);
      var parts = newValue.split('.');
      return parts[0];
    } else {
      return '${0}';
    }
  }

  static BoxDecoration typesDecorationColor({borderWidth, color}) {
    return BoxDecoration(
      color: color ?? Colors.blue.shade400,
      border: Border.all(width: borderWidth ?? 1, color: Colors.black),
      borderRadius: const BorderRadius.all(
          Radius.circular(0.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration cashTypesDecoration({borderWidth}) {
    return BoxDecoration(
      border: Border.all(
        width: borderWidth ?? 1.0,
        color: const Color(0xff3BB900),
      ),
      borderRadius: const BorderRadius.all(
          Radius.circular(5.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration accountNumberTypesDecoration({borderWidth}) {
    return BoxDecoration(
      border: Border.all(
        width: borderWidth ?? 1.0,
        color: const Color(0xff1CBED2),
      ),
      borderRadius: const BorderRadius.all(
          Radius.circular(5.0) //                 <--- border radius here
          ),
      color: Colors.white,
    );
  }

  static BoxDecoration discountAndVolumeDecoration({borderWidth}) {
    return BoxDecoration(
      border:
          Border.all(width: borderWidth ?? 1.0, color: Colors.grey.shade200),
      borderRadius: const BorderRadius.all(
          Radius.circular(5.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration feedbackDecoration({borderWidth}) {
    return BoxDecoration(
      border: Border.all(width: borderWidth ?? 2.0, color: Colors.green),
      borderRadius: const BorderRadius.all(
          Radius.circular(3.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration schemeTypeDecoration({borderWidth}) {
    return BoxDecoration(
      border:
          Border.all(width: borderWidth ?? 1.5, color: Colors.grey.shade300),
      borderRadius: const BorderRadius.all(
          Radius.circular(5.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration leaderBoardCommencedDecoration({borderWidth}) {
    return BoxDecoration(
      border:
          Border.all(width: borderWidth ?? 1.5, color: Colors.grey.shade300),
      borderRadius: const BorderRadius.all(
          Radius.circular(8.0) //                 <--- border radius here
          ),
    );
  }

  static BoxDecoration filterAndCalenderDecoration({borderWidth, radius}) {
    return BoxDecoration(
      color: const Color(0xffE4EDF9),
      border:
          Border.all(width: borderWidth ?? 1.0, color: const Color(0xffE4EDF9)),
      borderRadius: const BorderRadius.all(
          Radius.circular(6.0) //                 <--- border radius here
          ),
    );
  }

  static OutlineInputBorder getOutLineInputBorder({color}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(5.0),
        borderSide: BorderSide(
          color: color ?? Colors.blue,
        ),
      );

  static InputDecoration brandingTypesFieldDecoration(
      {hint, suffixIcon, hintSize, iconSize}) {
    return InputDecoration(
        suffixIcon:
            suffixIcon != null ? Icon(suffixIcon, size: iconSize) : null,
        contentPadding: const EdgeInsets.all(8.0),
        focusedBorder: getOutLineInputBorder(),
        border: getOutLineInputBorder(),
        enabledBorder: getOutLineInputBorder(),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(),
        hintStyle: TextStyle(fontSize: hintSize),
        hintText: hint ?? "");
  }

  static InputDecoration dropDownTypeDecoration(
      {hint, suffixIcon, hintSize, iconSize, color}) {
    return InputDecoration(
        suffixIcon:
            suffixIcon != null ? Icon(suffixIcon, size: iconSize) : null,
        contentPadding: const EdgeInsets.all(8.0),
        focusedBorder: getOutLineInputBorder(color: color),
        border: getOutLineInputBorder(color: color),
        enabledBorder: getOutLineInputBorder(color: color),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(color: color),
        hintStyle: TextStyle(fontSize: hintSize),
        hintText: hint ?? "");
  }

  static InputDecoration brandingTypesFieldDecorationGrey(
      {hint, suffixIcon, hintSize}) {
    return InputDecoration(
        suffixIcon: suffixIcon != null ? Icon(suffixIcon) : null,
        contentPadding: const EdgeInsets.all(8.0),
        focusedBorder: getOutLineInputBorder(color: Colors.grey),
        border: getOutLineInputBorder(color: Colors.grey),
        enabledBorder: getOutLineInputBorder(color: Colors.grey),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(color: Colors.grey),
        hintStyle: TextStyle(fontSize: hintSize),
        hintText: hint ?? "");
  }

  static InputDecoration inputDecorationInventoryTable(
      {hint, suffixIcon, hintSize, enabled = false}) {
    return InputDecoration(
        fillColor: Colors.grey.shade200,
        filled: !enabled,
        enabled: enabled,
        suffixIcon: suffixIcon != null ? Icon(suffixIcon) : null,
        contentPadding: const EdgeInsets.all(8.0),
        focusedBorder: getOutLineInputBorder(),
        border: getOutLineInputBorder(color: Colors.grey),
        enabledBorder: getOutLineInputBorder(),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(color: Colors.grey),
        hintStyle: TextStyle(fontSize: hintSize),
        hintText: hint ?? "");
  }

  static InputDecoration uploadPhotoDecoration(
      {hint, suffixIcon, isForwardIcon = false}) {
    return InputDecoration(
        suffixIcon: Icon(
            isForwardIcon
                ? Icons.arrow_forward_ios_sharp
                : Icons.file_upload_outlined,
            color: Colors.blue),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        focusedBorder: getOutLineInputBorder(),
        border: getOutLineInputBorder(),
        enabledBorder: getOutLineInputBorder(),
        disabledBorder: getOutLineInputBorder(),
        errorBorder: getOutLineInputBorder(),
        hintStyle: const TextStyle(),
        hintText: hint ?? "");
  }

  static InputDecoration searchDisbursementCode({hint}) {
    return InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(vertical: -8.0, horizontal: 15.0),
        focusedBorder: getOutLineInputBorder(),
        border: getOutLineInputBorder(),
        enabledBorder: getOutLineInputBorder(),
        disabledBorder: getOutLineInputBorder(),
        errorBorder: getOutLineInputBorder(),
        hintStyle: const TextStyle(
            color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 14.0),
        hintText: hint ?? "");
  }

  /// make sure fields are using in multiple modules@warning do not change
  static InputDecoration searchCounterCode({hint, suffixIcon}) {
    return InputDecoration(
        isDense: true,
        prefixIconConstraints:
            const BoxConstraints(minWidth: 50, maxHeight: 25),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 20.0),
        prefixIcon: const Icon(
          Icons.search,
          color: Colors.grey,
          size: 25.0,
        ),
        focusedBorder: getOutLineInputBorder(color: Colors.grey),
        border: getOutLineInputBorder(color: Colors.grey),
        enabledBorder: getOutLineInputBorder(color: Colors.grey),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(color: Colors.grey),
        hintStyle: const TextStyle(),
        hintText: hint ?? "");
  }

  static InputDecoration searchDecorationRequisition({hint, suffixIcon}) {
    return InputDecoration(
        isDense: true,
        prefixIconConstraints:
            const BoxConstraints(minWidth: 50, maxHeight: 25),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 15, horizontal: 20.0),
        prefixIcon: const Icon(
          Icons.search,
          color: Colors.grey,
          size: 25.0,
        ),
        focusedBorder: getOutLineInputBorder(color: Colors.grey),
        border: getOutLineInputBorder(color: Colors.grey),
        enabledBorder: getOutLineInputBorder(color: Colors.grey),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(color: Colors.grey),
        hintStyle: const TextStyle(),
        hintText: hint ?? "");
  }

  static ButtonStyle elevatedButtonStyle = ElevatedButton.styleFrom(
    foregroundColor: const Color(0xffffffff),
    backgroundColor: SiteTheme.primaryBtnColor,
    minimumSize: const Size.fromHeight(46),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Color(0xff000000),
    ),
  );

  static InputDecoration loginFieldDecoration(
      {hint, prefixIcon, suffixIcon, hintSize, iconSize, onSuffixPressed}) {
    return InputDecoration(
        prefixIcon:
            prefixIcon != null ? Icon(prefixIcon, size: iconSize) : null,
        suffixIcon: GestureDetector(
            onTap: onSuffixPressed,
            child: Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Icon(suffixIcon, size: iconSize),
            )),
        // suffix: suffixIcon != null
        //     ? GestureDetector(
        //         onTap: onSuffixPressed,
        //         child: Padding(
        //           padding: const EdgeInsets.only(right: 8.0),
        //           child: Icon(suffixIcon, size: iconSize),
        //         ))
        //     : SizedBox.shrink(),
        contentPadding: const EdgeInsets.symmetric(vertical: 5.0),
        focusedBorder: getOutLineInputBorder(),
        border: getOutLineInputBorder(),
        enabledBorder: getOutLineInputBorder(),
        disabledBorder: getOutLineInputBorder(color: Colors.grey),
        errorBorder: getOutLineInputBorder(),
        hintStyle: TextStyle(fontSize: hintSize),
        fillColor: Colors.white,
        filled: true,
        hintText: hint ?? "");
  }

  static ButtonStyle elevatedCommonButtonStyle = ElevatedButton.styleFrom(
    foregroundColor: const Color(0xffffffff),
    backgroundColor: SiteTheme.primaryBtnColor,
    minimumSize: const Size.fromHeight(55),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Color(0xffffffff),
    ),
  );

  static ButtonStyle elevatedButtonLoginStyle = ElevatedButton.styleFrom(
    foregroundColor: const Color(0xffffffff),
    backgroundColor: const Color(0xff0032A0),
    // backgroundColor: const Color(0xffED3237),
    minimumSize: const Size.fromHeight(46),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Color(0xff000000),
    ),
  );

  static getGradientDecoration() {
    return const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [
          0.0,
          0.6,
        ],
        colors: [Colors.white, Colors.white],
      ),
    );
  }

  static ButtonStyle elevatedButtonSchemeStyle = ElevatedButton.styleFrom(
    foregroundColor: const Color(0xffffffff),
    backgroundColor: SiteTheme.primaryBtnColor,
    minimumSize: const Size.fromHeight(46),
    textStyle: const TextStyle(
      fontSize: 8,
      fontWeight: FontWeight.w500,
      color: Color(0xff000000),
    ),
  );

  static ButtonStyle elevatedBackButtonStyle = ElevatedButton.styleFrom(
    foregroundColor: Colors.grey,
    backgroundColor: Colors.white,
    minimumSize: const Size.fromHeight(46),
    elevation: 0.0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Colors.grey),
      borderRadius: BorderRadius.circular(4.0), // <-- Radius
    ),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Colors.grey,
    ),
  );

  static ButtonStyle trackStatusButtonStyle = ElevatedButton.styleFrom(
    foregroundColor: const Color(0xffEB5757),
    backgroundColor: Colors.white,
    minimumSize: const Size.fromHeight(50),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xffEB5757)),
      borderRadius: BorderRadius.circular(4.0), // <-- Radius
    ),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Color(0xffEB5757),
    ),
  );
  static ButtonStyle trackStatusButtonStylePrimary = ElevatedButton.styleFrom(
    foregroundColor: SiteTheme.primaryBtnColor,
    backgroundColor: Colors.white,
    minimumSize: const Size.fromHeight(50),
    shape: RoundedRectangleBorder(
      side: BorderSide(color: SiteTheme.primaryBtnColor),
      borderRadius: BorderRadius.circular(4.0), // <-- Radius
    ),
    textStyle: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: SiteTheme.primaryBtnColor,
    ),
  );
  static ButtonStyle outlineButtonStyle = ElevatedButton.styleFrom(
    foregroundColor: SiteTheme.primaryBtnColor,
    minimumSize: const Size.fromHeight(50),
    backgroundColor: Colors.white,
    elevation: 0.0,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: SiteTheme.primaryBtnColor),
      borderRadius: BorderRadius.circular(4.0), // <-- Radius
    ),
    textStyle: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: SiteTheme.primaryBtnColor,
    ),
  );

  static ButtonStyle outlineButtonStyleBlack = ElevatedButton.styleFrom(
    foregroundColor: SiteTheme.primaryBtnColor,
    minimumSize: const Size.fromHeight(50),
    backgroundColor: Colors.white,
    elevation: 0.0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Colors.black),
      borderRadius: BorderRadius.circular(4.0), // <-- Radius
    ),
    textStyle: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: SiteTheme.primaryBtnColor,
    ),
  );

  static Future showCustomDialog(context, widget,
      {barrierDismissible = false}) {
    return showDialog(
      barrierDismissible: barrierDismissible,
      context: context,
      builder: (BuildContext context) {
        return widget;
      },
    );
  }

  static Future<DateTime?> customDatePicker(context) async {
    return (await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        confirmText: "OK",
        cancelText: "CANCEL",
        firstDate: DateTime(1950),
        lastDate: DateTime.now(),
        builder: (c, a) {
          return Theme(
            data: ThemeData.light().copyWith(
              colorScheme: ColorScheme.light(
                primary: SiteTheme.themeColor,
              ),
            ),
            child: a!,
          );
        }));
  }

  static showToast(String message,
      {ToastGravity gravity = ToastGravity.BOTTOM}) {
    Fluttertoast.cancel();
    return Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: gravity,
      timeInSecForIosWeb: 4,
      backgroundColor: Colors.green,
      textColor: Colors.black,
      fontSize: 15.0,
    );
  }

  static showErrorToast(String message,
      {ToastGravity gravity = ToastGravity.BOTTOM}) {
    //Fluttertoast.cancel();
    return Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: gravity,
      timeInSecForIosWeb: 4,
      backgroundColor: Colors.red[700],
      webBgColor: "linear-gradient(to right, #ff132f, #ff132f)",
      textColor: Colors.white,
      webShowClose: true,
      fontSize: 18.0,
      fontAsset: 'fonts/OpenSans-Regular.ttf',
    );
  }

  static showCustomErrorToast(msg,
      {ToastGravity gravity = ToastGravity.BOTTOM,
      required BuildContext context}) {
    FToast fToast = FToast();

    fToast.init(context);
    Widget toast = Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6.0),
        color: const Color.fromRGBO(194, 43, 43, 1),
      ),
      child: Text(
        msg,
        style: const TextStyle(
          //fontFamily: 'CustomFont', // Use the custom font family
          fontSize: 16.0,
          color: Colors.white,
        ),
      ),
    );

    fToast.showToast(
      child: toast,
      gravity: gravity,
      isDismissible: true,
      toastDuration: const Duration(seconds: 4),
    );
  }

  static Future<void> launchPhoneDialer(String contactNumber) async {
    final Uri phoneUri = Uri(scheme: "tel", path: contactNumber);
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      }
    } catch (error) {
      throw ("Cannot dial");
    }
  }

  static launchEmail(url) async {
    final Uri url0 = Uri.parse('mailto://$url');
    if (!await launchUrl(url0)) {
      throw 'Could not launch $url0';
    }
  }

  static Widget filterWidget({text}) {
    return Container(
      decoration: CommonHelpers.filterAndCalenderDecoration(),
      child: Row(
        children: [
          CommonHelpers.loadImage("images/filtericon.png", 12.0),
          const SizedBox(width: 5.0),
          Text(
            text ?? "Filter",
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ).paddingAll(4.0)
        ],
      ).paddingSymmetric(horizontal: 8.0),
    );
  }

  static Widget sortContainerWidget() {
    return Container(
      height: 25.0,
      decoration: CommonHelpers.filterAndCalenderDecoration(),
      child: Row(
        children: [
          CommonHelpers.loadImage("images/vector_sort.png", 12.0),
          const SizedBox(width: 5.0),
          const Text(
            "Sort By",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ).paddingAll(4.0)
        ],
      ).paddingSymmetric(horizontal: 8.0),
    );
  }

  static Widget iconsWithDecorations(
      {text, icon, suffixTrue = false, prefixTrue = true}) {
    return Container(
      decoration: CommonHelpers.filterAndCalenderDecoration(),
      child: Row(
        children: [
          if (prefixTrue)
            CommonHelpers.loadImage("images/vector_sort.png", 15.0),
          const SizedBox(width: 5.0),
          Text(
            text ?? "",
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ).paddingAll(2.0),
          if (suffixTrue)
            const Text(
              "X",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ).paddingAll(2.0)
        ],
      ).paddingSymmetric(horizontal: 5.0, vertical: 3.0),
    );
  }

  static Widget customCircularWidget({size = 37.0, url = ''}) {
    return ClipOval(
      child: SizedBox(
        height: size,
        width: size,
        child: CachedNetworkImage(
          imageUrl: url,
          placeholder: (c, i) => const CupertinoActivityIndicator(),
          errorWidget: (c, i, m) => Image.asset("images/unknown-profile.jpg"),
        ),
      ),
    );
  }

  static findPercentage(input, min, max) {
    return ((input - min) * 100) / (max - min);
  }

  /// Warning , do not modify the decoration [is being used in multiple modules]
  static InputDecoration inputDecorationSearchInfluence(
          {text, suffixIcon, onTap}) =>
      InputDecoration(
          floatingLabelBehavior: FloatingLabelBehavior.never,
          border: const OutlineInputBorder(),
          hintText: text ?? 'Search Influence Code/Name/Number',
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16.0,
            horizontal: 10.0,
          ),
          filled: true,
          fillColor: Colors.white,
          suffixIcon: suffixIcon,
          prefixIcon: const Icon(Icons.search));

  static showLoaderDialog(BuildContext context, {text}) {
    AlertDialog alert = AlertDialog(
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Text(text ?? 'Loading...'),
        ],
      ),
    );
    return showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  static closeLoaderDialog(context) {
    Navigator.of(context).pop();
  }

  static String? validateContactNumber(primaryContact, String? value) {
    if (primaryContact.text.isNotEmpty) {
      return null;
    } else {
      if (value!.isNotEmpty && value.length < 10) {
        return "Contact number length must be of 10 digits";
      }
      if (value.isNotEmpty) {
        return null;
      }
      return "Please enter contact number";
    }
  }

  showMaintenanceDialog() {
    if (SiteConfig.maintenancePopup) {
      SiteConfig.maintenancePopup = false;
      Get.defaultDialog(
        title: "Server is under maintenance",
        titlePadding: const EdgeInsets.all(9.0),
        middleText: "Do you want to logout?",
        backgroundColor: Colors.white,
        titleStyle: const TextStyle(color: Colors.black),
        middleTextStyle: const TextStyle(color: Colors.black),
        radius: 5,
        barrierDismissible: false,
        confirm: ElevatedButton(
          onPressed: () async {
            final logout = await webStorage.removeTokens();
            SiteConfig.maintenancePopup = true;
            Get.back(closeOverlays: true);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: SiteTheme.primaryBtnColor,
            side: BorderSide(
              color: SiteTheme.primaryBtnColor,
              width: 1,
            ),
          ),
          child: const Text(
            'Yes',
            style: TextStyle(
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        cancel: ElevatedButton(
          onPressed: () {
            SiteConfig.maintenancePopup = true;
            Navigator.pop(Get.overlayContext!, true);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(
              color: Colors.black,
              width: 1,
            ),
          ),
          child: const Text(
            'No',
            style: TextStyle(
              fontSize: 18,
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        onConfirm: () async {
          // final logout = await _statesService.removeToken();
          // global.maintenancePopup=true;
          // Get.back(closeOverlays: true);
          // Get.offAll(SOLoginPageNew());
        },
        onCancel: () {},
        onWillPop: () => showMaintenanceDialog(),
      );
    }
  }
}
