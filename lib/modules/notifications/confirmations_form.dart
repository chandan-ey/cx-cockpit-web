import 'dart:convert';
import 'dart:developer';

import 'package:crm_admin_portal/common/bottomBar.dart';
import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/common/navigation/appbar.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/common/validationDialogs.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/main.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:crm_admin_portal/theme/theme.dart';
import 'package:excel/excel.dart' as exl;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:http_parser/http_parser.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mime/mime.dart';
import 'package:universal_html/html.dart' as html;
import 'package:intl/intl.dart' as intl;

import 'package:path/path.dart' as p;

class ConfirmationsForm extends StatefulWidget {
  const ConfirmationsForm({super.key});

  @override
  State<ConfirmationsForm> createState() => _ConfirmationsFormState();
}

class _ConfirmationsFormState extends State<ConfirmationsForm> {
  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());
  String qparams = '';
  Uint8List? fileBytes;
  String? fileNameForApp, documentType, documentSubType, fileBytesForAPI;
  String? fileNameWithoutExtension;
  final TextEditingController _campaignName = TextEditingController();
  bool _campaignNameError = false;
  final WebStorage webStorage = WebStorage();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    initializeData();
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      await resetData();
      showLoaderDialog(context);
      // await getOrderSettingsForApp();
      await Future.delayed(const Duration(milliseconds: 1000));
      closeLoaderDialog(context);
      await prePopulateFromSF();
    }
  }

  @override
  void dispose() async {
    super.dispose();
    _campaignName.clear();
  }

  validateFields() {
    _formKey.currentState!.validate();

    setState(() {
      _campaignNameError = _campaignName.text.isEmpty;
    });
    if (_campaignName.text.isNotEmpty && _formKey.currentState!.validate()) {
      return true;
    } else {
      return false;
    }
  }

  saveConfirmationInfo() async {
    if (_campaignName.text != '' ||
        fileBytes != null ||
        fileNameForApp != null) {
      showLoaderDialog(context);
      Map confirmationsObj = {
        "campaignName": _campaignName.text,
        "fileBytes": fileBytes,
        "fileNameForApp": fileNameForApp
      };
      await webStorage.setCommunicationFromData(
          data: json.encode(confirmationsObj), name: "confirmationsObj");
      debugPrint('');
      closeLoaderDialog(context);
    }
  }

  prePopulateFromSF() async {
    var storedData =
        await webStorage.getCommunicationFromData('confirmationsObj');
    debugPrint('');
    Map confirmationsObj = {};
    if (storedData != null && storedData != '') {
      confirmationsObj = json.decode(storedData);
    }
    if (confirmationsObj.isNotEmpty) {
      setState(() {
        _campaignName.text = confirmationsObj["campaignName"];
        fileNameForApp = confirmationsObj["fileNameForApp"];
        fileBytes = confirmationsObj["fileBytes"];
        fileBytesForAPI = base64Encode(fileBytes as List<int>);
        final mimeType =
            fileNameForApp != '' ? lookupMimeType(fileNameForApp!) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        documentType = contentType!.type;
        documentSubType = contentType.subtype;
      });
    }
    debugPrint('');
  }

  void getExcelAndCSV() async {
    try {
      showLoaderDialog(context);
      debugPrint('file pick');
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls'],
      );
      if (result != null) {
        final file = result.files.first;
        final filePath = file.name;

        fileBytes = result.files.first.bytes!;
        var excel = exl.Excel.decodeBytes(fileBytes!);
        int sheetCount = excel.tables.keys.length;
        if (sheetCount == 1) {
          // for (var sheetName in excel.tables.keys) {
          //   var sheet = excel.tables[sheetName];
          //   int rowCount = sheet?.rows.length ?? 0;
          //   if (rowCount > 3000) {
          //     CommonHelpers.showCustomErrorToast(
          //         "Sheet '$sheetName' has more than 1000 rows: $rowCount rows.",
          //         gravity: ToastGravity.TOP_RIGHT,
          //         context: context);
          //   } else {
          //     print("Sheet '$sheetName' has $rowCount rows.");
          //     print("The Excel file has one sheet.");
          setState(() {
            fileNameForApp = filePath;
            fileBytesForAPI = base64Encode(fileBytes as List<int>);
            final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
            final contentType =
                mimeType != null ? MediaType.parse(mimeType) : null;
            documentType = contentType!.type;
            documentSubType = contentType.subtype;
            fileNameWithoutExtension = p.basenameWithoutExtension(filePath);
            // MultipartFile multipartFile = MultipartFile(fileBytes,
            //     filename: fileNameForApp.toString());
            // print('multipartFile $multipartFile');
          });
          //   }
          // }

          closeLoaderDialog(context);
        } else {
          CommonHelpers.showCustomErrorToast(
              "The Excel file has more than 1 sheet",
              gravity: ToastGravity.TOP_RIGHT,
              context: context);
          closeLoaderDialog(context);
        }
      } else {
        if (mounted) {
          closeLoaderDialog(context);
        }
      }
    } catch (e) {
      debugPrint('exception $e');
      CommonHelpers.showCustomErrorToast(
          "Error in File selected. Please check the file or download the sample and try again.",
          gravity: ToastGravity.TOP_RIGHT,
          context: context);
      closeLoaderDialog(context);
    }
  }

  showLoaderDialog(BuildContext context) {
    AlertDialog alert = const AlertDialog(
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Text('Loading...'),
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

  closeLoaderDialog(context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  void openImageInNewTab(String assetPath) async {
    // ByteData data = await rootBundle.load(assetPath);
    // Uint8List bytes = data.buffer.asUint8List();
    // final blob = html.Blob([bytes]);
    // final url = html.Url.createObjectUrlFromBlob(blob);
    // final anchor = html.AnchorElement(href: url)
    //   ..setAttribute("download", assetPath)
    //   ..click();
    // html.Url.revokeObjectUrl(url);
    html.window.open(assetPath, "_blank");
  }

  downloadSampleAndFormat(path, fileName) async {
    ByteData data = await rootBundle.load(path);
    Uint8List bytes = data.buffer.asUint8List();
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute("download", "$fileName.xlsx")
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  resetData() async {
    setState(() {
      _campaignName.text = '';
      fileNameForApp = null;
      fileBytesForAPI = null;
      fileBytes = null;
    });
  }

  confirmationDialog() async {
    showDialog(
      barrierDismissible: true,
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(10.0),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(0, 20, 0, 20),
          titlePadding: const EdgeInsets.fromLTRB(15, 0, 0, 10),
          insetPadding: const EdgeInsets.all(0),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.max,
            children: [
              Center(
                child: Text(
                  "Confirmation",
                  style: TextStyle(
                    fontSize: 14,
                    color: SiteTheme.primaryBtnColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  CupertinoIcons.clear_thick_circled,
                  size: 24,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 300.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('You are about to schedule Confirmations'),
                const SizedBox(
                  height: 20,
                ),
                Text('Campaign : ${_campaignName.text}'),
                const SizedBox(
                  height: 10,
                ),
                const Text(
                  'Please note: Once a confirmation is created and responded to by any user, it cannot be deleted.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.bold),
                )
              ],
            ),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SiteTheme.primaryBtnColor,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  submitConfirmationDetails();
                  await webStorage.deleteDataByKey('confirmationsObj');
                },
                child: const Text('Confirm'),
              ),
            ),
          ],
        );
      },
    );
  }

  submitConfirmationDetails() async {
    closeLoaderDialog(context);
    showLoaderDialog(context);
    Map requestBody = {};
    if (qparams.contains('udaanconnect')) {
      requestBody = {
        "campaignName": _campaignName.text,
        "notificationType": "User_Communication",
        "appName": "UDAAN_CONNECT",
        "assignedBy": await webStorage.getUserId(),
        "fileName": fileNameWithoutExtension
      };
    } else {
      requestBody = {
        "campaignName": _campaignName.text,
        "notificationType": "User_Communication",
        "appName": "UDAAN_PRO",
        "assignedBy": await webStorage.getUserId(),
        "fileName": fileNameWithoutExtension
      };
    }
    if (requestBody.isNotEmpty) {
      log('requestBody ${jsonEncode(requestBody)}');
      final response = await _communicationService.submitConfirmationFromCsv(
          requestBody,
          fileNameForApp,
          fileBytesForAPI,
          documentType,
          documentSubType);
      debugPrint('');
      if (response['statusCode'] == 201 &&
          (response['body']['errorData'] as List).isEmpty &&
          context.mounted) {
        closeLoaderDialog(context);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                children: [
                  Center(
                    child: Text(
                      "Confirmation Items Report",
                      style: TextStyle(
                        fontSize: 14,
                        color: SiteTheme.primaryBtnColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              scrollable: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(4.0),
                ),
              ),
              content: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.max,
                children: [
                  const Text('You have scheduled Confirmaiton Items: ',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(
                    height: 20,
                  ),
                  Text(
                    'Campaign : ${_campaignName.text}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        context.go('/notifications/dashboard');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SiteTheme.primaryBtnColor,
                        side: BorderSide(
                          color: SiteTheme.primaryBtnColor,
                          width: 1,
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      } else if (response['statusCode'] == 201 &&
          response['body']['errorData'] != null &&
          context.mounted) {
        var errorData = response['body']['errorData'];
        if (errorData.length > 0) {
          List errorList = [];
          for (var i = 0; i < errorData.length; i++) {
            errorList.add({
              'message': errorData[i]['errorMgs'],
              'recordNo': errorData[i]['recordNo'],
            });
          }
          var totalRecords = response['body']['totalRecords'];
          var successfulRecords = response['body']['successfulRecords'];
          debugPrint('');
          closeLoaderDialog(context);
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext context) {
              return AlertDialog(
                scrollable: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(4.0),
                  ),
                ),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Center(
                      child: Text(
                        "Confirmation Items Report",
                        style: TextStyle(
                          fontSize: 14,
                          color: SiteTheme.primaryBtnColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Text(
                      'Campaign: ${_campaignName.text}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    // Text('Campaign : ${_campaignName.text}'),
                    RichText(
                      text: TextSpan(
                        text: 'Confirmation Scheduled ',
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w600),
                        children: <TextSpan>[
                          const TextSpan(
                            text: 'successfully',
                            style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w600),
                          ),
                          TextSpan(
                            text: ' for: $successfulRecords rows',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    RichText(
                      text: TextSpan(
                        text: 'Confirmation Scheduling ',
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w600),
                        children: <TextSpan>[
                          const TextSpan(
                            text: 'failed',
                            style: TextStyle(
                                color: Colors.red, fontWeight: FontWeight.w600),
                          ),
                          TextSpan(
                            text: ': ${errorList.length} rows',
                          ),
                        ],
                      ),
                    ),
                    // Text(
                    //     'There are some errors while uploading ${qparams.contains('udaanconnect') ? "Important Communications" : "High Proirity Action Items"} :'),
                    // const SizedBox(
                    //   height: 20,
                    // ),
                    const SizedBox(
                      height: 20,
                    ),
                    Text(
                      'Total records: $totalRecords rows',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    RichText(
                      text: TextSpan(
                        text: 'Click here to download ',
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w600),
                        children: <TextSpan>[
                          const TextSpan(
                            text: 'failed',
                            style: TextStyle(
                                color: Colors.red, fontWeight: FontWeight.w600),
                          ),
                          TextSpan(
                            text: ': ${errorList.length} rows',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Center(
                      child: IconButton(
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          elevation: 0,
                          enabledMouseCursor: SystemMouseCursors.click,
                          padding: const EdgeInsets.all(0),
                          splashFactory: NoSplash.splashFactory,
                          overlayColor: Colors.white,
                        ),
                        onPressed: () async {
                          await createExcelFile(
                              errorList,
                              response['body']['totalRecords'],
                              response['body']['successfulRecords']);
                        },
                        icon: Image.asset(
                          'images/excel_file.png',
                          width: 75,
                          height: 50,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 25,
                    ),
                    Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          context.go('/notifications/dashboard');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SiteTheme.primaryBtnColor,
                          side: BorderSide(
                            color: SiteTheme.primaryBtnColor,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
      } else {
        closeLoaderDialog(context);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return const AlertDialog(
              scrollable: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(4.0),
                ),
              ),
              content: ValidationDialog(
                type: 'error',
                text: 'Confirmation Scheduling Failed.',
                desc: 'Please try again after some time.',
                route: '',
              ),
            );
          },
        );
      }
    }
  }

  createExcelFile(List errors, total, success) async {
    var excel = exl.Excel.createExcel();
    exl.Sheet sheetObject = excel['Errors'];
    exl.CellStyle boldStyle = exl.CellStyle(
      bold: true,
    );
    List<String> campaignHeader = ["Campaign Name", _campaignName.text];
    for (int colIndex = 0; colIndex < campaignHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 0));
      cell.value = exl.TextCellValue(campaignHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    List<String> appNameHeader = [
      "App Name",
      qparams.contains('udaanconnect') ? "Udaan Connect" : "Udaan Pro"
    ];
    for (int colIndex = 0; colIndex < appNameHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 1));
      cell.value = exl.TextCellValue(appNameHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    // List<String> fromHeader = ["From", _startDateTime.text];
    // for (int colIndex = 0; colIndex < fromHeader.length; colIndex++) {
    //   var cell = sheetObject.cell(
    //       exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 2));
    //   cell.value = exl.TextCellValue(fromHeader[colIndex]);
    //   cell.cellStyle = boldStyle; // Apply bold style
    // }
    // List<String> toHeader = ["To", _endDateTime.text];
    // for (int colIndex = 0; colIndex < toHeader.length; colIndex++) {
    //   var cell = sheetObject.cell(
    //       exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 3));
    //   cell.value = exl.TextCellValue(toHeader[colIndex]);
    //   cell.cellStyle = boldStyle; // Apply bold style
    // }
    List<String> totalHeader = ["Total Records", total.toString()];
    for (int colIndex = 0; colIndex < totalHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 4));
      cell.value = exl.TextCellValue(totalHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    List<String> successHeader = ["Successful Records", success.toString()];
    for (int colIndex = 0; colIndex < successHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 5));
      cell.value = exl.TextCellValue(successHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    List<String> errorHeader = ["Error Records", errors.length.toString()];
    for (int colIndex = 0; colIndex < errorHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 6));
      cell.value = exl.TextCellValue(errorHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    List<String> headers = ["Record No", "Error Message"];
    for (int colIndex = 0; colIndex < headers.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 8));
      cell.value = exl.TextCellValue(headers[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    excel.delete('Sheet1');
    // Auto-fit column widths
    for (int colIndex = 0; colIndex < headers.length; colIndex++) {
      int maxLength = headers[colIndex].length; // Start with header length
      for (int rowIndex = 1; rowIndex < sheetObject.rows.length; rowIndex++) {
        var cellValue =
            sheetObject.rows[rowIndex][colIndex]?.value.toString() ?? "";
        maxLength = maxLength > cellValue.length ? maxLength : cellValue.length;
      }
      // Set the column width based on the max content length
      // Multiply by a factor (e.g., 7) to approximate the width in Excel units
      sheetObject.setColumnWidth(colIndex, maxLength * 7);
    }
    for (var error in errors) {
      sheetObject.appendRow([
        exl.TextCellValue(error["recordNo"] ?? ""),
        exl.TextCellValue(error["message"] ?? ""),
      ]);
    }
    excel.save(
            fileName:
                'ErrorReport-${_campaignName.text}-${intl.DateFormat('dd-MM-yyyy-hh-mm-a').format(DateTime.now())}.xlsx')
        as Uint8List;
  }

  @override
  Widget build(BuildContext context) {
    qparams = GoRouterState.of(context).uri.path;

    return PopScope(
        canPop: true,
        onPopInvokedWithResult: (bool didPop, Object? result) async {
          context.go('/notifications/dashboard');
        },
        child: Scaffold(
            bottomNavigationBar: const BottomBar(),
            appBar: ShreeAppBar(
              title: qparams.contains('udaanconnect')
                  ? 'UDAAN Connect'
                  : 'UDAAN Pro',
            ),
            body: SingleChildScrollView(
              child: Container(
                  padding: const EdgeInsets.fromLTRB(40, 20, 40, 20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          if (permissions
                              .any((item) => item['code'] == 'BANNER_ON_TOP'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.grey[300],
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await saveConfirmationInfo();
                                  qparams.contains('udaanconnect')
                                      ? context.go(
                                          '/notifications/udaanconnect/banners')
                                      : context.go(
                                          '/notifications/udaanpro/banners');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'Banner',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 30,
                                    ),
                                    Icon(
                                      Icons.image_outlined,
                                      size: 30,
                                      color: Colors.black,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          if (permissions.any((item) =>
                              item['code'] == 'HIGH_PRIORITY_ACTION_ITEMS'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.grey[300],
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await saveConfirmationInfo();
                                  qparams.contains('udaanconnect')
                                      ? context.go(
                                          '/notifications/udaanconnect/hpai')
                                      : context
                                          .go('/notifications/udaanpro/hpai');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'HPAI',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 30,
                                    ),
                                    Icon(
                                      Icons.messenger_outline_outlined,
                                      size: 30,
                                      color: Colors.black,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          if (permissions.any((item) =>
                              item['code'] ==
                              'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.grey[300],
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await saveConfirmationInfo();
                                  qparams.contains('udaanconnect')
                                      ? context.go(
                                          '/notifications/udaanconnect/hpai-code')
                                      : context.go(
                                          '/notifications/udaanpro/hpai-code');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'HPAI (C)',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 30,
                                    ),
                                    Icon(
                                      Icons.co_present_rounded,
                                      size: 30,
                                      color: Colors.black,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          if (permissions
                              .any((item) => item['code'] == 'POP_UP_SURVEYS'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.grey[300],
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await saveConfirmationInfo();
                                  qparams.contains('udaanconnect')
                                      ? context.go(
                                          '/notifications/udaanconnect/survey-popup')
                                      : context.go(
                                          '/notifications/udaanpro/survey-popup');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'Pop Up',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 30,
                                    ),
                                    Icon(
                                      Icons.wysiwyg_rounded,
                                      size: 30,
                                      color: Colors.black,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          if (permissions.any(
                              (item) => item['code'] == 'PUSH_NOTIFICATION'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.grey[300],
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await saveConfirmationInfo();
                                  qparams.contains('udaanconnect')
                                      ? context.go(
                                          '/notifications/udaanconnect/push-notification')
                                      : context.go(
                                          '/notifications/udaanpro/push-notification');
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'Push',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 30,
                                    ),
                                    Icon(
                                      Icons.install_mobile_outlined,
                                      size: 30,
                                      color: Colors.black,
                                    )
                                  ],
                                ),
                              ),
                            ),
                          if (permissions.any(
                                  (item) => item['code'] == 'WHITE_GOODS') &&
                              qparams.contains('udaanconnect'))
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 20),
                                  backgroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.white,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(0)),
                                    side: BorderSide(
                                        color: Colors.grey, width: 2),
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: null,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Text(
                                      'Confirmations',
                                      style: TextStyle(
                                        color: SiteTheme.primaryBtnColor,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(
                                      width: 30,
                                    ),
                                    Transform.scale(
                                      scale: 1.5,
                                      child: Icon(
                                        Symbols.data_check,
                                        size: 30,
                                        color: SiteTheme.primaryBtnColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      Form(
                        key: _formKey,
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            borderRadius:
                                const BorderRadius.all(Radius.circular(0.0)),
                            color: Colors.white,
                            border: Border.all(color: Colors.grey),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      children: [
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.fromLTRB(
                                              0, 10, 0, 10),
                                          child: const Row(
                                            children: [
                                              Text(
                                                'Campaign Name ',
                                                style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black),
                                              ),
                                              Text(
                                                '*',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              )
                                            ],
                                          ),
                                        ),
                                        TextFormField(
                                          controller: _campaignName,
                                          decoration: InputDecoration(
                                            errorText: _campaignNameError
                                                ? 'Please enter Campaign Name'
                                                : null,
                                            hintText: 'Enter Campaign Name',
                                            focusedBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            enabledBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            border: const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            focusedErrorBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            errorBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 16.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          // validator: (value) {
                                          //   if (value == null ||
                                          //       value.isEmpty) {
                                          //     return 'Please enter Campaign Name.';
                                          //   }
                                          //   return null;
                                          // },
                                          onChanged: (value) {
                                            // _formKey.currentState!.validate();
                                            if (value.isNotEmpty) {
                                              setState(() {
                                                _campaignNameError = false;
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 80,
                                  ),
                                  Container(
                                    width: MediaQuery.of(context).size.width *
                                        0.45,
                                    padding: const EdgeInsets.all(25),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey, width: 2),
                                      borderRadius: const BorderRadius.all(
                                          Radius.circular(5.0)),
                                      color: Colors.white,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Text(
                                              'Upload File ',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w400,
                                                letterSpacing: 0.15,
                                                color: Colors.black,
                                              ),
                                            ),
                                            const Text(
                                              '*',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                            Tooltip(
                                              padding: const EdgeInsets.all(5),
                                              decoration: const BoxDecoration(
                                                  color: Color.fromARGB(
                                                      255, 98, 94, 150)),
                                              richMessage: WidgetSpan(
                                                alignment: PlaceholderAlignment
                                                    .baseline,
                                                baseline:
                                                    TextBaseline.alphabetic,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(10),
                                                  constraints:
                                                      const BoxConstraints(
                                                          maxWidth: 400),
                                                  child: const Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.start,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      Text(
                                                        '\u2022 Recommended File type : CSV, XLSX, XLS File',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                      // Text(
                                                      //   ' \u2022 CSV, XLSX, XLS File​',
                                                      //   style:
                                                      //       TextStyle(
                                                      //     color: Colors
                                                      //         .white,
                                                      //   ),
                                                      // ),
                                                      SizedBox(
                                                        height: 15,
                                                      ),
                                                      Text(
                                                        '\u2022 Recommended No. Of Sheets in file : 1',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                      SizedBox(
                                                        height: 15,
                                                      ),
                                                      Text(
                                                        '\u2022 Maximum No. of rows in a sheet allowed : 2000',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                      // SizedBox(
                                                      //   height: 15,
                                                      // ),
                                                      // Text(
                                                      //   '\u2022 User Id should be always in lower case letters',
                                                      //   style: TextStyle(
                                                      //     color: Colors.white,
                                                      //   ),
                                                      // ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                child: const Icon(
                                                  Icons.info,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          width: 40,
                                        ),
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: fileNameForApp !=
                                                      null
                                                  ? SiteTheme.primaryBtnColor
                                                  : Colors.grey,
                                              shape:
                                                  const RoundedRectangleBorder(
                                                borderRadius: BorderRadius.all(
                                                  Radius.circular(2),
                                                ),
                                              ),
                                              foregroundColor: Colors.white,
                                            ),
                                            onPressed: () async {
                                              getExcelAndCSV();
                                            },
                                            child: Text(
                                                fileNameForApp ?? 'Browse'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Column(
                                    children: [
                                      Container(
                                        width: 350,
                                        padding: const EdgeInsets.all(15),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: Colors.grey, width: 2),
                                          borderRadius: const BorderRadius.all(
                                              Radius.circular(5.0)),
                                          color: Colors.white,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              children: [
                                                const Text(
                                                  'Upload Format ',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w400,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 40,
                                                ),
                                                Tooltip(
                                                  message:
                                                      'Click to download format.',
                                                  child: IconButton(
                                                    style: TextButton.styleFrom(
                                                      backgroundColor: Colors.white,
                                                      elevation: 0,
                                                      enabledMouseCursor:
                                                          SystemMouseCursors.click,
                                                      padding:
                                                          const EdgeInsets.all(0),
                                                      splashFactory:
                                                          NoSplash.splashFactory,
                                                      overlayColor: Colors.white,
                                                    ),
                                                    onPressed: () async {
                                                      String filePath = qparams
                                                              .contains(
                                                                  'udaanconnect')
                                                          ? 'files/Confiramtion_Format.xlsx'
                                                          : 'files/Confiramtion_Format.xlsx';
                                                      String downloadName = qparams
                                                              .contains(
                                                                  'udaanconnect')
                                                          ? 'Confiramtion_Format'
                                                          : 'Confiramtion_Format';
                                                      await downloadSampleAndFormat(
                                                          filePath, downloadName);
                                                    },
                                                    icon: Image.asset(
                                                      'images/excel_file.png',
                                                      width: 70,
                                                      height: 55,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              // crossAxisAlignment:
                                              //     CrossAxisAlignment.start,
                                              // mainAxisSize: MainAxisSize.max,
                                              children: [
                                                const Text(
                                                  'Sample Output ',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w400,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 40,
                                                ),
                                                MouseRegion(
                                                  cursor: SystemMouseCursors.click,
                                                  child: Tooltip(
                                                    message:
                                                        'Click to download sample image.',
                                                    child: GestureDetector(
                                                        onTap: () async {
                                                          String filePath =
                                                              'assets/images/udaan_connect_gift_confirmation_sample.png';
                                                          openImageInNewTab(
                                                              filePath);
                                                        },
                                                        child: const Icon(
                                                          Icons.image,
                                                          size: 55,
                                                        )),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(
                                        height: 8,
                                      ),
                                      qparams.contains('udaanconnect')
                                          ? const Text(
                                        '* Applicable for Dealer and Retailer only.',
                                        style: TextStyle(color: Colors.red),
                                      )
                                          : Container(),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          SiteTheme.primaryBtnColor,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(2)),
                                      ),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () {
                                      // _formKey.currentState!.reset();
                                      resetData();
                                    },
                                    child: const Text('Clear'),
                                  ),
                                  const SizedBox(
                                    width: 45,
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          SiteTheme.primaryBtnColor,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(2)),
                                      ),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        if (validateFields()) {
                                          confirmationDialog();
                                        }
                                      });
                                    },
                                    child: const Text('Schedule'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  )),
            )));
  }
}
