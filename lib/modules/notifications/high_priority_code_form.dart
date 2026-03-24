import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:excel/excel.dart' as exl;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart' as intl;
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mime/mime.dart';
import 'package:universal_html/html.dart' as html;

import '../../common/bottomBar.dart';
import '../../common/navigation/appbar.dart';
import '../../common/services/webStorage.dart';
import '../../common/validationDialogs.dart';
import '../../core/injection_container.dart';
import '../../core/sclHttpClient.dart';
import '../../main.dart';
import '../../theme/theme.dart';
import 'services/communicationService.dart';

class HighPriorityCodeForm extends StatefulWidget {
  const HighPriorityCodeForm({super.key});

  @override
  State<HighPriorityCodeForm> createState() => _HighPriorityCodeFormState();
}

class _HighPriorityCodeFormState extends State<HighPriorityCodeForm> {
  final format = intl.DateFormat("dd-MM-yyyy hh:mm a");
  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());
  String? fileNameForApp, documentType, documentSubType;
  String qparams = '';
  final WebStorage webStorage = WebStorage();
  final TextEditingController _campaignName = TextEditingController();
  final TextEditingController _startDateTime = TextEditingController();
  final TextEditingController _endDateTime = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  int delayTimeInMinutes = 0;
  bool _campaignNameError = false;
  bool _startDateError = false;
  bool _endDateError = false;
  DateTime? startDateAndTime, endDateAndTime;
  MultipartFile? multipartFile;
  Uint8List? fileBytes;
  String? fileBytesForAPI;

  @override
  void initState() {
    super.initState();
    initializeData();
  }

  @override
  void dispose() async {
    super.dispose();
    _startDateTime.clear();
    _endDateTime.clear();
    _campaignName.clear();
  }

  validateFields() {
    _formKey.currentState!.validate();

    setState(() {
      _campaignNameError = _campaignName.text.isEmpty;
      _startDateError = _startDateTime.text.isEmpty;
      _endDateError = _endDateTime.text.isEmpty;
    });
    if (_campaignName.text.isNotEmpty &&
        _startDateTime.text.isNotEmpty &&
        _endDateTime.text.isNotEmpty &&
        _formKey.currentState!.validate()) {
      return true;
    } else {
      return false;
    }
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      await resetData();
      showLoaderDialog(context);
      await getOrderSettingsForApp();
      await Future.delayed(const Duration(milliseconds: 1000));
      closeLoaderDialog(context);
      await prePopulateFromSF();
    }
  }

  getOrderSettingsForApp() async {
    try {
      dynamic response = await _communicationService.getAppSettings();
      if (response != "") {
        List data = response["dropdown"];
        for (var i = 0; i < data.length; i++) {
          setState(() {
            if (data[i]["code"] == "USER_COMMUNICATIONS_TIME_MINUTES") {
              delayTimeInMinutes = int.parse(data[i]["name"].toString());
            }
          });
        }
      }
      print('delayTimeInMinutes $delayTimeInMinutes');
      return false;
    } catch (e) {
      return false;
    }
  }

  String personaCapitalize(String s) {
    if (s.isNotEmpty) {
      return s[0].toUpperCase() + s.substring(1);
    } else {
      return s;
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

  resetData() async {
    setState(() {
      _campaignName.text = '';
      _startDateTime.text = '';
      _endDateTime.text = '';
      startDateAndTime = null;
      endDateAndTime = null;
      fileNameForApp = null;
      fileBytesForAPI = null;
      fileBytes = null;
    });
  }

  saveHAPIInfo() async {
    if (_campaignName.text != '' ||
        _startDateTime.text != '' ||
        _endDateTime.text != '' ||
        fileBytes != null ||
        fileNameForApp != null) {
      showLoaderDialog(context);
      Map hpaiCodeObj = {
        "campaignName": _campaignName.text,
        "startDateTime": _startDateTime.text,
        "endDateTime": _endDateTime.text,
        "fileBytes": fileBytes,
        "fileNameForApp": fileNameForApp
      };
      await webStorage.setCommunicationFromData(
          data: json.encode(hpaiCodeObj), name: "hpaiCodeObj");
      debugPrint('');
      closeLoaderDialog(context);
    }
  }

  prePopulateFromSF() async {
    var storedData = await webStorage.getCommunicationFromData('hpaiCodeObj');
    debugPrint('');
    Map hpaiCodeObj = {};
    if (storedData != null && storedData != '') {
      hpaiCodeObj = json.decode(storedData);
    }
    if (hpaiCodeObj.isNotEmpty) {
      setState(() {
        final inputFormat = DateFormat("dd-MM-yyyy hh:mm a");
        _campaignName.text = hpaiCodeObj["campaignName"];
        _startDateTime.text = hpaiCodeObj["startDateTime"];
        _endDateTime.text = hpaiCodeObj["endDateTime"];
        if (hpaiCodeObj["startDateTime"] != "") {
          startDateAndTime = inputFormat.parse(hpaiCodeObj["startDateTime"]);
        }
        if (hpaiCodeObj["endDateTime"] != "") {
          endDateAndTime = inputFormat.parse(hpaiCodeObj["endDateTime"]);
        }
        fileNameForApp = hpaiCodeObj["fileNameForApp"];
        fileBytes = hpaiCodeObj["fileBytes"];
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
                  qparams.contains('udaanconnect')
                      ? "Confirm Important Communications"
                      : "Confirm High Proirity Action Items",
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
                Text(
                    'You are about to schedule ${qparams.contains('udaanconnect') ? "Important Communications" : "High Proirity Action Item Code"} for :'),
                const SizedBox(
                  height: 20,
                ),
                Text('Campaign : ${_campaignName.text}'),
                const SizedBox(
                  height: 20,
                ),
                Text('From : ${_startDateTime.text}'),
                const SizedBox(
                  height: 5,
                ),
                Text('To : ${_endDateTime.text}'),
                const SizedBox(
                  height: 20,
                ),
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
                  submitHPAIDetails();
                  await webStorage.deleteDataByKey('hpaiCodeObj');
                },
                child: const Text('Confirm'),
              ),
            ),
          ],
        );
      },
    );
  }

  submitHPAIDetails() async {
    closeLoaderDialog(context);
    showLoaderDialog(context);
    Map requestBody = {};
    if (qparams.contains('udaanconnect')) {
      requestBody = {
        "campaignName": _campaignName.text,
        "notificationType": "User_Communication",
        "appName": "UDAAN_CONNECT",
        "assignedBy": await webStorage.getUserId(),
        "activeFrom": _startDateTime.text,
        "activeTo": _endDateTime.text,
      };
    } else {
      requestBody = {
        "campaignName": _campaignName.text,
        "notificationType": "User_Communication",
        "appName": "UDAAN_PRO",
        "assignedBy": await webStorage.getUserId(),
        "activeFrom": _startDateTime.text,
        "activeTo": _endDateTime.text,
      };
    }
    if (requestBody.isNotEmpty) {
      log('requestBody ${jsonEncode(requestBody)}');
      final response =
          await _communicationService.submitHPAIUserMessagesFromCsv(requestBody,
              fileNameForApp, fileBytesForAPI, documentType, documentSubType);
      if (response['statusCode'] == 201 &&
          response['body']['errorData'] == null &&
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
                      "High Proirity Action Items",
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
                  Text(
                      'You have successfully scheduled ${qparams.contains('udaanconnect') ? "Important Communications" : "High Proirity Action Items"} :'),
                  const SizedBox(
                    height: 20,
                  ),
                  Text('Campaign : ${_campaignName.text}'),
                  const SizedBox(
                    height: 20,
                  ),
                  Text('From : ${_startDateTime.text}'),
                  const SizedBox(
                    height: 5,
                  ),
                  Text('To : ${_endDateTime.text}'),
                  const SizedBox(
                    height: 20,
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
                        "High Proirity Action Items Report",
                        style: TextStyle(
                          fontSize: 14,
                          color: SiteTheme.primaryBtnColor,
                          fontWeight: FontWeight.bold,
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
                        'There are some errors while uploading ${qparams.contains('udaanconnect') ? "Important Communications" : "High Proirity Action Items"} :'),
                    const SizedBox(
                      height: 20,
                    ),
                    Text('Campaign : ${_campaignName.text}'),
                    const SizedBox(
                      height: 20,
                    ),
                    Text('From : ${_startDateTime.text}'),
                    const SizedBox(
                      height: 5,
                    ),
                    Text('To : ${_endDateTime.text}'),
                    const SizedBox(
                      height: 20,
                    ),
                    Row(
                      children: [
                        const Text('No. of records '),
                        const Text(
                          'unsuccessful',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          ' : ${errorList.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    const Text('Click Excel to Download Error Report'),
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
                        icon: Image.asset('images/excel_file.png', width: 75),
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
                text: 'HPAI Scheduling Failed.',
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
    List<String> fromHeader = ["From", _startDateTime.text];
    for (int colIndex = 0; colIndex < fromHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 2));
      cell.value = exl.TextCellValue(fromHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
    List<String> toHeader = ["To", _endDateTime.text];
    for (int colIndex = 0; colIndex < toHeader.length; colIndex++) {
      var cell = sheetObject.cell(
          exl.CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: 3));
      cell.value = exl.TextCellValue(toHeader[colIndex]);
      cell.cellStyle = boldStyle; // Apply bold style
    }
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

  timeValidation() {
    DateTime now = DateTime.now();
    intl.DateFormat format = intl.DateFormat("dd-MM-yyyy hh:mm a");
    String formattedCurrentDateTime = format.format(now);
    print('formattedCurrentDateTime $formattedCurrentDateTime');
    DateTime startDateTime =
        intl.DateFormat('dd-MM-yyyy hh:mm a').parse(_startDateTime.text);
    String formattedStartDateTime = format.format(startDateTime);
    print('formattedStartDateTime $formattedStartDateTime');
    DateTime date1 = format.parse(formattedCurrentDateTime);
    DateTime date2 = format.parse(formattedStartDateTime);
    Duration difference = date2.difference(date1);
    int minutesDifference = difference.inMinutes;
    print('minutesDifference $minutesDifference');
    if (minutesDifference <= delayTimeInMinutes) {
      return false;
    } else {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    qparams = GoRouterState.of(context).uri.path;
    print('qparams $qparams');
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        context.go('/notifications/dashboard');
      },
      child: Scaffold(
        bottomNavigationBar: const BottomBar(),
        appBar: ShreeAppBar(
          title:
              qparams.contains('udaanconnect') ? 'UDAAN Connect' : 'UDAAN Pro',
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.fromLTRB(40, 20, 40, 20),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 1,
              child: SizedBox(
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
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.grey[300],
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                await saveHAPIInfo();
                                qparams.contains('udaanconnect')
                                    ? context.go(
                                        '/notifications/udaanconnect/banners')
                                    : context
                                        .go('/notifications/udaanpro/banners');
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
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.grey[300],
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                await saveHAPIInfo();
                                qparams.contains('udaanconnect')
                                    ? context
                                        .go('/notifications/udaanconnect/hpai')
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
                                disabledBackgroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.white,
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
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
                                    'HPAI (C)',
                                    style: TextStyle(
                                      color: SiteTheme.primaryBtnColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 30,
                                  ),
                                  Icon(
                                    Icons.co_present_rounded,
                                    size: 30,
                                    color: SiteTheme.primaryBtnColor,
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
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.grey[300],
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                await saveHAPIInfo();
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
                        if (permissions
                            .any((item) => item['code'] == 'PUSH_NOTIFICATION'))
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.grey[300],
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                await saveHAPIInfo();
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
                        if (permissions
                                .any((item) => item['code'] == 'WHITE_GOODS') &&
                            qparams.contains('udaanconnect'))
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.only(top: 20, bottom: 20),
                                backgroundColor: Colors.grey[300],
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(0)),
                                  side:
                                      BorderSide(color: Colors.grey, width: 2),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                await saveHAPIInfo();
                                qparams.contains('udaanconnect')
                                    ? context.go(
                                        '/notifications/udaanconnect/confirmations')
                                    : context.go(
                                        '/notifications/udaanpro/confirmations');
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  const Text(
                                    'Confirmations',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 30,
                                  ),
                                  Transform.scale(
                                    scale: 1.5,
                                    child: const Icon(
                                      Symbols.data_check,
                                      size: 30,
                                      color: Colors.black,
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
                            // Container(
                            //   width: MediaQuery.of(context).size.width * 1,
                            //   padding: const EdgeInsets.all(15),
                            //   decoration: BoxDecoration(
                            //     border:
                            //         Border.all(color: Colors.grey, width: 2),
                            //     borderRadius: const BorderRadius.all(
                            //         Radius.circular(5.0)),
                            //     color: Colors.white,
                            //   ),
                            //   child: Scrollbar(
                            //     thickness: 3,
                            //     controller:
                            //         _geographyScrollController, // <---- Here, the controller
                            //     thumbVisibility: true, // <---- Required
                            //     child: SingleChildScrollView(
                            //       scrollDirection: Axis.horizontal,
                            //       child: Row(
                            //         children: [
                            //           Container(
                            //             width: 300,
                            //             margin:
                            //                 const EdgeInsets.only(bottom: 10),
                            //             child: const Text('Geography'),
                            //           ),
                            //           Container(
                            //             padding:
                            //                 const EdgeInsets.only(bottom: 10),
                            //             width: 300,
                            //             child: zonesList.isEmpty
                            //                 ? MultiDropdown(
                            //                     items: zonesList,
                            //                     enabled: true,
                            //                     searchEnabled: true,
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText: 'Select Zones',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                   )
                            //                 : MultiDropdown(
                            //                     items: zonesList,
                            //                     controller:
                            //                         _zonesMultiDropdownController,
                            //                     enabled: true,
                            //                     searchEnabled: true,
                            //                     chipDecoration:
                            //                         ChipDecoration(
                            //                       backgroundColor: SiteTheme
                            //                           .primaryBtnColor,
                            //                       wrap: false,
                            //                       runSpacing: 2,
                            //                       spacing: 10,
                            //                       labelStyle: const TextStyle(
                            //                         color: Colors.white,
                            //                       ),
                            //                       deleteIcon: const Icon(
                            //                         Icons.close,
                            //                         color: Colors.white,
                            //                         size: 14,
                            //                       ),
                            //                     ),
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText: 'Select Zones',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                     dropdownDecoration:
                            //                         DropdownDecoration(
                            //                       elevation: 3,
                            //                       maxHeight: 250,
                            //                       header: CheckboxListTile(
                            //                         tileColor:
                            //                             zoneSelectAllCheckedValue
                            //                                 ? Colors
                            //                                     .grey.shade400
                            //                                 : Colors.white,
                            //                         dense: true,
                            //                         overlayColor:
                            //                             WidgetStateColor
                            //                                 .transparent,
                            //                         side: const BorderSide(
                            //                             color: Colors
                            //                                 .transparent),
                            //                         activeColor:
                            //                             Colors.transparent,
                            //                         fillColor:
                            //                             WidgetStateColor
                            //                                 .resolveWith(
                            //                                     (states) {
                            //                           if (states.contains(
                            //                               WidgetState
                            //                                   .selected)) {
                            //                             return SiteTheme
                            //                                 .primaryBtnColor;
                            //                           }
                            //                           return Colors
                            //                               .transparent;
                            //                         }),
                            //                         title: const Text(
                            //                           "Select All",
                            //                           style: TextStyle(
                            //                               fontSize: 14),
                            //                         ),
                            //                         value:
                            //                             zoneSelectAllCheckedValue,
                            //                         contentPadding:
                            //                             const EdgeInsets.only(
                            //                                 left: 18,
                            //                                 right: 20),
                            //                         onChanged: (newValue) {
                            //                           setState(() {
                            //                             zoneSelectAllCheckedValue =
                            //                                 newValue!;
                            //                           });
                            //                           if (zoneSelectAllCheckedValue) {
                            //                             _zonesMultiDropdownController
                            //                                 .selectAll();
                            //                           } else {
                            //                             _zonesMultiDropdownController
                            //                                 .clearAll();
                            //                           }
                            //                         },
                            //                         controlAffinity:
                            //                             ListTileControlAffinity
                            //                                 .trailing,
                            //                       ),
                            //                       borderRadius:
                            //                           const BorderRadius.all(
                            //                               Radius.circular(5)),
                            //                     ),
                            //                     dropdownItemDecoration:
                            //                         DropdownItemDecoration(
                            //                       textColor: Colors.black,
                            //                       backgroundColor:
                            //                           Colors.white,
                            //                       selectedBackgroundColor:
                            //                           Colors.grey[400],
                            //                       selectedIcon: Icon(
                            //                         Icons.check_box,
                            //                         color: SiteTheme
                            //                             .primaryBtnColor,
                            //                       ),
                            //                       disabledIcon: Icon(
                            //                         Icons.lock,
                            //                         color:
                            //                             Colors.grey.shade300,
                            //                       ),
                            //                     ),
                            //                     validator: (value) {
                            //                       if (value == null ||
                            //                           value.isEmpty) {
                            //                         return 'Please select a zone';
                            //                       }
                            //                       return null;
                            //                     },
                            //                     onSelectionChange:
                            //                         (selectedItems) {
                            //                       _formKey.currentState!
                            //                           .validate();
                            //                       debugPrint(
                            //                           "OnZoneSelectionChange: $selectedItems");

                            //                       if (!zoneSelectAllCheckedValue &&
                            //                           selectedItems.length ==
                            //                               zonesList.length) {
                            //                         setState(() {
                            //                           zoneSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       } else if (zoneSelectAllCheckedValue &&
                            //                           selectedItems.length <
                            //                               zonesList.length) {
                            //                         setState(() {
                            //                           zoneSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       }
                            //                       selectedZones =
                            //                           selectedItems;
                            //                       if (selectedZones
                            //                           .isNotEmpty) {
                            //                         getListOfStatesBasedOnZones(
                            //                             selectedZones);

                            //                         stateDropdownEnabled =
                            //                             true;
                            //                       } else {
                            //                         setState(() {
                            //                           _statesMultiDropdownController
                            //                               .clearAll();
                            //                           stateDropdownEnabled =
                            //                               false;
                            //                         });
                            //                       }
                            //                     },
                            //                   ),
                            //           ),
                            //           const SizedBox(
                            //             width: 60,
                            //           ),
                            //           Container(
                            //             padding:
                            //                 const EdgeInsets.only(bottom: 10),
                            //             width: 300,
                            //             child: statesList.isEmpty
                            //                 ? MultiDropdown(
                            //                     items: statesList,
                            //                     enabled: stateDropdownEnabled,
                            //                     searchEnabled: true,
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText: 'Select States',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                   )
                            //                 : MultiDropdown(
                            //                     items: statesList,
                            //                     controller:
                            //                         _statesMultiDropdownController,
                            //                     enabled: stateDropdownEnabled,
                            //                     searchEnabled: true,
                            //                     chipDecoration:
                            //                         ChipDecoration(
                            //                       backgroundColor: SiteTheme
                            //                           .primaryBtnColor,
                            //                       wrap: false,
                            //                       runSpacing: 2,
                            //                       spacing: 10,
                            //                       labelStyle: const TextStyle(
                            //                         color: Colors.white,
                            //                       ),
                            //                       deleteIcon: const Icon(
                            //                         Icons.close,
                            //                         color: Colors.white,
                            //                         size: 14,
                            //                       ),
                            //                     ),
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText: 'Select States',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                     dropdownDecoration:
                            //                         DropdownDecoration(
                            //                       elevation: 3,
                            //                       maxHeight: 250,
                            //                       header: CheckboxListTile(
                            //                         tileColor:
                            //                             stateSelectAllCheckedValue
                            //                                 ? Colors
                            //                                     .grey.shade400
                            //                                 : Colors.white,
                            //                         dense: true,
                            //                         overlayColor:
                            //                             WidgetStateColor
                            //                                 .transparent,
                            //                         side: const BorderSide(
                            //                             color: Colors
                            //                                 .transparent),
                            //                         activeColor:
                            //                             Colors.transparent,
                            //                         fillColor:
                            //                             WidgetStateColor
                            //                                 .resolveWith(
                            //                                     (states) {
                            //                           if (states.contains(
                            //                               WidgetState
                            //                                   .selected)) {
                            //                             return SiteTheme
                            //                                 .primaryBtnColor;
                            //                           }
                            //                           return Colors
                            //                               .transparent;
                            //                         }),
                            //                         title: const Text(
                            //                           "Select All",
                            //                           style: TextStyle(
                            //                               fontSize: 14),
                            //                         ),
                            //                         value:
                            //                             stateSelectAllCheckedValue,
                            //                         contentPadding:
                            //                             const EdgeInsets.only(
                            //                                 left: 18,
                            //                                 right: 20),
                            //                         onChanged: (newValue) {
                            //                           setState(() {
                            //                             stateSelectAllCheckedValue =
                            //                                 newValue!;
                            //                           });
                            //                           if (stateSelectAllCheckedValue) {
                            //                             _statesMultiDropdownController
                            //                                 .selectAll();
                            //                           } else {
                            //                             _statesMultiDropdownController
                            //                                 .clearAll();
                            //                           }
                            //                         },
                            //                         controlAffinity:
                            //                             ListTileControlAffinity
                            //                                 .trailing,
                            //                       ),
                            //                       borderRadius:
                            //                           const BorderRadius.all(
                            //                               Radius.circular(5)),
                            //                     ),
                            //                     dropdownItemDecoration:
                            //                         DropdownItemDecoration(
                            //                       textColor: Colors.black,
                            //                       backgroundColor:
                            //                           Colors.white,
                            //                       selectedBackgroundColor:
                            //                           Colors.grey[400],
                            //                       selectedIcon: Icon(
                            //                         Icons.check_box,
                            //                         color: SiteTheme
                            //                             .primaryBtnColor,
                            //                       ),
                            //                       disabledIcon: Icon(
                            //                         Icons.lock,
                            //                         color:
                            //                             Colors.grey.shade300,
                            //                       ),
                            //                     ),
                            //                     validator: (value) {
                            //                       if (value == null ||
                            //                           value.isEmpty) {
                            //                         return 'Please select a state';
                            //                       }
                            //                       return null;
                            //                     },
                            //                     onSelectionChange:
                            //                         (selectedItems) async {
                            //                       _formKey.currentState!
                            //                           .validate();
                            //                       debugPrint(
                            //                           "OnStateSelectionChange: $selectedItems");

                            //                       if (!stateSelectAllCheckedValue &&
                            //                           selectedItems.length ==
                            //                               statesList.length) {
                            //                         setState(() {
                            //                           stateSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       } else if (stateSelectAllCheckedValue &&
                            //                           selectedItems.length <
                            //                               statesList.length) {
                            //                         setState(() {
                            //                           stateSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       }
                            //                       selectedStates =
                            //                           selectedItems;

                            //                       if (selectedStates
                            //                           .isNotEmpty) {
                            //                         await getListOfDistrictsBasedOnState(
                            //                             selectedZones,
                            //                             selectedStates);
                            //                         districtDropdownEnabled =
                            //                             true;
                            //                       } else {
                            //                         setState(() {
                            //                           _districtsMultiDropdownController
                            //                               .clearAll();
                            //                           districtDropdownEnabled =
                            //                               false;
                            //                         });
                            //                       }
                            //                     },
                            //                   ),
                            //           ),
                            //           const SizedBox(
                            //             width: 60,
                            //           ),
                            //           Container(
                            //             padding:
                            //                 const EdgeInsets.only(bottom: 10),
                            //             width: 300,
                            //             child: districtsList.isEmpty
                            //                 ? MultiDropdown(
                            //                     items: districtsList,
                            //                     enabled:
                            //                         districtDropdownEnabled,
                            //                     searchEnabled: true,
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText:
                            //                           'Select Districts',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                   )
                            //                 : MultiDropdown(
                            //                     items: districtsList,
                            //                     enabled:
                            //                         districtDropdownEnabled,
                            //                     controller:
                            //                         _districtsMultiDropdownController,
                            //                     searchEnabled: true,
                            //                     chipDecoration:
                            //                         ChipDecoration(
                            //                       backgroundColor: SiteTheme
                            //                           .primaryBtnColor,
                            //                       wrap: false,
                            //                       runSpacing: 2,
                            //                       spacing: 10,
                            //                       labelStyle: const TextStyle(
                            //                         color: Colors.white,
                            //                       ),
                            //                       deleteIcon: const Icon(
                            //                         Icons.close,
                            //                         color: Colors.white,
                            //                         size: 14,
                            //                       ),
                            //                     ),
                            //                     fieldDecoration:
                            //                         FieldDecoration(
                            //                       hintText:
                            //                           'Select Districts',
                            //                       borderRadius: 2,
                            //                       hintStyle: const TextStyle(
                            //                         color: Colors.black87,
                            //                       ),
                            //                       showClearIcon: false,
                            //                       border: OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.grey,
                            //                         ),
                            //                       ),
                            //                       focusedBorder:
                            //                           OutlineInputBorder(
                            //                         borderRadius:
                            //                             BorderRadius.circular(
                            //                                 5),
                            //                         borderSide:
                            //                             const BorderSide(
                            //                           color: Colors.black87,
                            //                         ),
                            //                       ),
                            //                     ),
                            //                     dropdownDecoration:
                            //                         DropdownDecoration(
                            //                       elevation: 3,
                            //                       maxHeight: 250,
                            //                       header: CheckboxListTile(
                            //                         tileColor:
                            //                             districtSelectAllCheckedValue
                            //                                 ? Colors
                            //                                     .grey.shade400
                            //                                 : Colors.white,
                            //                         dense: true,
                            //                         overlayColor:
                            //                             WidgetStateColor
                            //                                 .transparent,
                            //                         side: const BorderSide(
                            //                             color: Colors
                            //                                 .transparent),
                            //                         activeColor:
                            //                             Colors.transparent,
                            //                         fillColor:
                            //                             WidgetStateColor
                            //                                 .resolveWith(
                            //                                     (states) {
                            //                           if (states.contains(
                            //                               WidgetState
                            //                                   .selected)) {
                            //                             return SiteTheme
                            //                                 .primaryBtnColor;
                            //                           }
                            //                           return Colors
                            //                               .transparent;
                            //                         }),
                            //                         title: const Text(
                            //                           "Select All",
                            //                           style: TextStyle(
                            //                               fontSize: 14),
                            //                         ),
                            //                         value:
                            //                             districtSelectAllCheckedValue,
                            //                         contentPadding:
                            //                             const EdgeInsets.only(
                            //                                 left: 18,
                            //                                 right: 20),
                            //                         onChanged: (newValue) {
                            //                           setState(() {
                            //                             districtSelectAllCheckedValue =
                            //                                 newValue!;
                            //                           });
                            //                           if (districtSelectAllCheckedValue) {
                            //                             _districtsMultiDropdownController
                            //                                 .selectAll();
                            //                           } else {
                            //                             _districtsMultiDropdownController
                            //                                 .clearAll();
                            //                           }
                            //                         },
                            //                         controlAffinity:
                            //                             ListTileControlAffinity
                            //                                 .trailing,
                            //                       ),
                            //                       borderRadius:
                            //                           const BorderRadius.all(
                            //                               Radius.circular(5)),
                            //                     ),
                            //                     dropdownItemDecoration:
                            //                         DropdownItemDecoration(
                            //                       textColor: Colors.black,
                            //                       backgroundColor:
                            //                           Colors.white,
                            //                       selectedBackgroundColor:
                            //                           Colors.grey[400],
                            //                       selectedIcon: Icon(
                            //                         Icons.check_box,
                            //                         color: SiteTheme
                            //                             .primaryBtnColor,
                            //                       ),
                            //                       disabledIcon: Icon(
                            //                         Icons.lock,
                            //                         color:
                            //                             Colors.grey.shade300,
                            //                       ),
                            //                     ),
                            //                     validator: (value) {
                            //                       if (value == null ||
                            //                           value.isEmpty) {
                            //                         return 'Please select a district';
                            //                       }
                            //                       return null;
                            //                     },
                            //                     onSelectionChange:
                            //                         (selectedItems) {
                            //                       _formKey.currentState!
                            //                           .validate();
                            //                       debugPrint(
                            //                           "OnDistrictSelectionChange: $selectedItems");

                            //                       if (!districtSelectAllCheckedValue &&
                            //                           selectedItems.length ==
                            //                               districtsList
                            //                                   .length) {
                            //                         setState(() {
                            //                           districtSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       } else if (districtSelectAllCheckedValue &&
                            //                           selectedItems.length <
                            //                               districtsList
                            //                                   .length) {
                            //                         setState(() {
                            //                           districtSelectAllCheckedValue =
                            //                               false;
                            //                         });
                            //                       }
                            //                       selectedDistricts =
                            //                           selectedItems;
                            //                     },
                            //                   ),
                            //           ),
                            //         ],
                            //       ),
                            //     ),
                            //   ),
                            // ),
                            // const SizedBox(
                            //   height: 25,
                            // ),
                            // Container(
                            //   padding: const EdgeInsets.all(15),
                            //   decoration: BoxDecoration(
                            //     border:
                            //         Border.all(color: Colors.grey, width: 2),
                            //     borderRadius: const BorderRadius.all(
                            //         Radius.circular(5.0)),
                            //     color: Colors.white,
                            //   ),
                            //   child: Column(
                            //     crossAxisAlignment: CrossAxisAlignment.start,
                            //     children: [
                            //       Scrollbar(
                            //         thickness: 3,
                            //         controller:
                            //             _personaScrollController, // <---- Here, the controller
                            //         thumbVisibility: true, // <---- Required
                            //         child: SingleChildScrollView(
                            //           scrollDirection: Axis.horizontal,
                            //           child: Row(
                            //             children: [
                            //               Container(
                            //                 width: 300,
                            //                 margin: const EdgeInsets.only(
                            //                     bottom: 10),
                            //                 child: const Text('Persona'),
                            //               ),
                            //               Wrap(
                            //                 spacing: 60.0,
                            //                 runSpacing: 8.0,
                            //                 children: [
                            //                   if (personaList.isNotEmpty)
                            //                     for (var i = 0;
                            //                         i < personaList.length;
                            //                         i++) ...[
                            //                       Container(
                            //                         margin:
                            //                             const EdgeInsets.only(
                            //                                 bottom: 10),
                            //                         width: 300,
                            //                         decoration: BoxDecoration(
                            //                           border: Border.all(
                            //                             color: Colors.grey,
                            //                             width: 1,
                            //                           ),
                            //                           borderRadius:
                            //                               BorderRadius
                            //                                   .circular(5),
                            //                         ),
                            //                         child: CheckboxListTile(
                            //                           activeColor: SiteTheme
                            //                               .primaryBtnColor,
                            //                           title: Text(personaList[
                            //                               i]['personaName']),
                            //                           value: personaList[i]
                            //                               ['personaFlag'],
                            //                           onChanged: (newValue) {
                            //                             if (personaList
                            //                                 .isNotEmpty) {
                            //                               setState(() {
                            //                                 personaSelectedFlag =
                            //                                     false;
                            //                               });
                            //                             }
                            //                             if (personaList[i][
                            //                                     'personaVal'] ==
                            //                                 'DEALER_STAFF') {
                            //                               setState(() {
                            //                                 personaList[i][
                            //                                         'personaFlag'] =
                            //                                     newValue!;
                            //                               });
                            //                               if (newValue ==
                            //                                   true) {
                            //                                 int index = personaList
                            //                                     .indexWhere((element) =>
                            //                                         element[
                            //                                             'personaVal'] ==
                            //                                         'DEALER');
                            //                                 setState(() {
                            //                                   personaList[index]
                            //                                           [
                            //                                           'personaFlag'] =
                            //                                       true;
                            //                                 });
                            //                               }
                            //                             } else if (personaList[
                            //                                         i][
                            //                                     'personaVal'] ==
                            //                                 'DEALER') {
                            //                               setState(() {
                            //                                 personaList[i][
                            //                                         'personaFlag'] =
                            //                                     newValue!;
                            //                               });
                            //                               if (newValue ==
                            //                                   false) {
                            //                                 int index = personaList
                            //                                     .indexWhere((element) =>
                            //                                         element[
                            //                                             'personaVal'] ==
                            //                                         'DEALER_STAFF');
                            //                                 setState(() {
                            //                                   personaList[index]
                            //                                           [
                            //                                           'personaFlag'] =
                            //                                       false;
                            //                                 });
                            //                               }
                            //                             } else {
                            //                               setState(() {
                            //                                 personaList[i][
                            //                                         'personaFlag'] =
                            //                                     newValue!;
                            //                               });
                            //                             }
                            //                             print(
                            //                                 'personaList $personaList');
                            //                           },
                            //                           controlAffinity:
                            //                               ListTileControlAffinity
                            //                                   .leading, //  <-- leading Checkbox
                            //                         ),
                            //                       )
                            //                     ]
                            //                 ],
                            //               )
                            //             ],
                            //           ),
                            //         ),
                            //       ),
                            //       Visibility(
                            //         visible: personaSelectedFlag,
                            //         child: Column(
                            //           children: [
                            //             const SizedBox(
                            //               height: 10,
                            //             ),
                            //             Text(
                            //               'Please select atleast one or more persona.',
                            //               style: TextStyle(
                            //                 color: Colors.red[900],
                            //                 height: 2,
                            //                 fontSize: 11.5,
                            //                 letterSpacing: 0.5,
                            //               ),
                            //             ),
                            //           ],
                            //         ),
                            //       ),
                            //     ],
                            //   ),
                            // ),
                            // const SizedBox(
                            //   height: 25,
                            // ),
                            Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: Colors.grey, width: 2),
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(5.0)),
                                color: Colors.white,
                              ),
                              child: Row(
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
                                                'Start Date & Time ',
                                                style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black),
                                              ),
                                              Text(
                                                '*',
                                                style: TextStyle(
                                                    color: Colors.red),
                                              )
                                            ],
                                          ),
                                        ),
                                        DateTimeField(
                                          controller: _startDateTime,
                                          onChanged: (value) {
                                            // _formKey.currentState!.validate();
                                            if (value!.toString().isNotEmpty) {
                                              setState(() {
                                                _startDateError = false;
                                              });
                                            }
                                          },
                                          decoration: InputDecoration(
                                            errorText: _startDateError
                                                ? 'Please enter Start Date & Time'
                                                : null,
                                            hintText: 'Enter Start Date & Time',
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
                                            suffixIcon: const Icon(
                                                Icons.calendar_month),
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          // validator: (value) {
                                          //   if (value == null) {
                                          //     return 'Please enter Start Date & Time.';
                                          //   }
                                          //   return null;
                                          // },
                                          format: format,
                                          onShowPicker:
                                              (context, currentValue) async {
                                            return await showDatePicker(
                                                context: context,
                                                firstDate: DateTime.now(),
                                                initialDate: startDateAndTime ??
                                                    // currentValue ??
                                                    DateTime.now(),
                                                lastDate: DateTime(2100),
                                                builder: (c, a) {
                                                  return Theme(
                                                    data: ThemeData.light()
                                                        .copyWith(
                                                      colorScheme:
                                                          ColorScheme.light(
                                                        primary: SiteTheme
                                                            .primaryBtnColor,
                                                      ),
                                                    ),
                                                    child: a!,
                                                  );
                                                }).then((DateTime? date) async {
                                              if (date != null) {
                                                final time =
                                                    await showTimePicker(
                                                  context: context,
                                                  builder:
                                                      (BuildContext context,
                                                          Widget? child) {
                                                    return Theme(
                                                      data: ThemeData.light()
                                                          .copyWith(
                                                        timePickerTheme:
                                                            TimePickerThemeData(
                                                          dayPeriodTextColor: WidgetStateColor
                                                              .resolveWith((states) =>
                                                                  states.contains(
                                                                          WidgetState
                                                                              .selected)
                                                                      ? Colors
                                                                          .white
                                                                      : Colors
                                                                          .black),
                                                        ),
                                                        colorScheme: ColorScheme.light(
                                                            primary: SiteTheme
                                                                .primaryBtnColor,
                                                            secondary: SiteTheme
                                                                .primaryBtnColor),
                                                      ),
                                                      child: child!,
                                                    );
                                                  },
                                                  initialTime:
                                                      TimeOfDay.fromDateTime(
                                                    startDateAndTime ??
                                                        //DateTime.now(),

                                                        DateTime.now().add(Duration(
                                                            minutes:
                                                                delayTimeInMinutes)),
                                                  ),
                                                );
                                                startDateAndTime =
                                                    DateTimeField.combine(
                                                        date, time);
                                                if (endDateAndTime != null) {
                                                  return startDateAndTime;
                                                } else {
                                                  endDateAndTime =
                                                      startDateAndTime;
                                                  return startDateAndTime;
                                                }
                                              }
                                              return null;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 80,
                                  ),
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
                                                'End Date & Time ',
                                                style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black),
                                              ),
                                              Text(
                                                '*',
                                                style: TextStyle(
                                                    color: Colors.red),
                                              )
                                            ],
                                          ),
                                        ),
                                        DateTimeField(
                                          controller: _endDateTime,
                                          onChanged: (value) {
                                            // _formKey.currentState!.validate();
                                            if (value!.toString().isNotEmpty) {
                                              setState(() {
                                                _endDateError = false;
                                              });
                                            }
                                          },
                                          decoration: InputDecoration(
                                            errorText: _endDateError
                                                ? 'Please enter End Date & Time'
                                                : null,
                                            hintText: 'Enter End Date & Time',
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
                                            suffixIcon: const Icon(
                                                Icons.calendar_month),
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          // validator: (value) {
                                          //   if (value == null) {
                                          //     return 'Please enter End Date & Time.';
                                          //   }
                                          //   return null;
                                          // },
                                          format: format,
                                          onShowPicker:
                                              (context, currentValue) async {
                                            return await showDatePicker(
                                                context: context,
                                                firstDate: startDateAndTime ??
                                                    // currentValue ??
                                                    endDateAndTime ??
                                                    DateTime.now(),
                                                initialDate: startDateAndTime ??
                                                    // currentValue ??
                                                    endDateAndTime ??
                                                    DateTime.now(),
                                                lastDate: DateTime(2100),
                                                builder: (c, a) {
                                                  return Theme(
                                                    data: ThemeData.light()
                                                        .copyWith(
                                                      colorScheme:
                                                          ColorScheme.light(
                                                        primary: SiteTheme
                                                            .primaryBtnColor,
                                                      ),
                                                    ),
                                                    child: a!,
                                                  );
                                                }).then((DateTime? date) async {
                                              if (date != null) {
                                                final time =
                                                    await showTimePicker(
                                                  context: context,
                                                  builder:
                                                      (BuildContext context,
                                                          Widget? child) {
                                                    return Theme(
                                                      data: ThemeData.light()
                                                          .copyWith(
                                                        timePickerTheme:
                                                            TimePickerThemeData(
                                                          dayPeriodTextColor: WidgetStateColor
                                                              .resolveWith((states) =>
                                                                  states.contains(
                                                                          WidgetState
                                                                              .selected)
                                                                      ? Colors
                                                                          .white
                                                                      : Colors
                                                                          .black),
                                                        ),
                                                        colorScheme: ColorScheme.light(
                                                            primary: SiteTheme
                                                                .primaryBtnColor,
                                                            secondary: SiteTheme
                                                                .primaryBtnColor),
                                                      ),
                                                      child: child!,
                                                    );
                                                  },
                                                  initialTime:
                                                      TimeOfDay.fromDateTime(
                                                    endDateAndTime ??
                                                        startDateAndTime ??
                                                        DateTime.now(),
                                                  ),
                                                );
                                                endDateAndTime =
                                                    DateTimeField.combine(
                                                        date, time);
                                                return endDateAndTime;
                                              }
                                              return null;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(
                              height: 25,
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Container(
                                  width:
                                      MediaQuery.of(context).size.width * 0.4,
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Colors.grey, width: 2),
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(5.0)),
                                    color: Colors.white,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(
                                            0, 10, 0, 10),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 2,
                                              child: Row(
                                                children: [
                                                  const Text(
                                                    'Upload File ',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w400,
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
                                                    padding:
                                                        const EdgeInsets.all(5),
                                                    decoration:
                                                        const BoxDecoration(
                                                            color:
                                                                Color.fromARGB(
                                                                    255,
                                                                    98,
                                                                    94,
                                                                    150)),
                                                    richMessage: WidgetSpan(
                                                      alignment:
                                                          PlaceholderAlignment
                                                              .baseline,
                                                      baseline: TextBaseline
                                                          .alphabetic,
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(10),
                                                        constraints:
                                                            const BoxConstraints(
                                                                maxWidth: 400),
                                                        child: const Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .start,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          mainAxisSize:
                                                              MainAxisSize.max,
                                                          children: [
                                                            Text(
                                                              '\u2022 Recommended File type : CSV, XLSX, XLS File',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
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
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            SizedBox(
                                                              height: 15,
                                                            ),
                                                            Text(
                                                              '\u2022 Maximum no of rows in a sheet allowed : 3000',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            SizedBox(
                                                              height: 15,
                                                            ),
                                                            Text(
                                                              '\u2022 User Id/Email Id should be always in lower case letters',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              8),
                                                      child: const Icon(
                                                        Icons.info,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: 40,
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      fileNameForApp != null
                                                          ? SiteTheme
                                                              .primaryBtnColor
                                                          : Colors.grey,
                                                  shape:
                                                      const RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.all(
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
                                ),
                                Column(
                                  children: [
                                    Container(
                                      width: 350,
                                      //MediaQuery.of(context).size.width * 0.2,
                                      padding: const EdgeInsets.all(15),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                            color: Colors.grey, width: 2),
                                        borderRadius: const BorderRadius.all(
                                            Radius.circular(5.0)),
                                        color: Colors.white,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(
                                                0, 10, 0, 10),
                                            child: Row(
                                              children: [
                                                const Expanded(
                                                  flex: 2,
                                                  child: Row(
                                                    children: [
                                                      Text(
                                                        'Download Format ',
                                                        style: TextStyle(
                                                          fontSize: 18,
                                                          fontWeight:
                                                              FontWeight.w400,
                                                          letterSpacing: 0.15,
                                                          color: Colors.black,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: 40,
                                                ),
                                                SizedBox(
                                                  //flex: 2,
                                                  child: Center(
                                                    child: Tooltip(
                                                      message:
                                                          'Click to download format.',
                                                      child: IconButton(
                                                        style: TextButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              Colors.white,
                                                          elevation: 0,
                                                          enabledMouseCursor:
                                                              SystemMouseCursors
                                                                  .click,
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(0),
                                                          splashFactory: NoSplash
                                                              .splashFactory,
                                                          overlayColor:
                                                              Colors.white,
                                                        ),
                                                        onPressed: () async {
                                                          String filePath = qparams
                                                                  .contains(
                                                                      'udaanconnect')
                                                              ? 'files/UdaanConnect_HPAI_C_Format.xlsx'
                                                              : 'files/UdaanPro_HPAI_C_Format.xlsx';
                                                          String downloadName = qparams
                                                                  .contains(
                                                                      'udaanconnect')
                                                              ? 'UdaanConnect_HPAI_C_Format'
                                                              : 'UdaanPro_HPAI_C_Format';
                                                          await downloadSampleAndFormat(
                                                              filePath,
                                                              downloadName);
                                                        },
                                                        icon: Image.asset(
                                                            'images/excel_file.png',
                                                            width: 75),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(
                                                0, 10, 0, 10),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                const Text(
                                                  'View Sample ',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 40,
                                                ),
                                                Center(
                                                  child: MouseRegion(
                                                    cursor: SystemMouseCursors
                                                        .click,
                                                    child: Tooltip(
                                                      message:
                                                          'Click to download sample image.',
                                                      child: GestureDetector(
                                                        onTap: () async {
                                                          String filePath = qparams
                                                                  .contains(
                                                                      'udaanconnect')
                                                              ? 'assets/images/udaan_connect_hpai_sample.png'
                                                              : 'assets/images/udaan_pro_hpai_sample.png';
                                                          openImageInNewTab(
                                                              filePath);
                                                        },
                                                        child: qparams.contains(
                                                                'udaanconnect')
                                                            ? Container(
                                                                child: Image.asset(
                                                                    'images/udaan_connect_hpai_sample.png',
                                                                    scale: 1),
                                                              )
                                                            : Container(
                                                                child:
                                                                    Image.asset(
                                                                  'images/udaan_connect_hpai_sample.png',
                                                                  scale: 10,
                                                                ),
                                                              ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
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
                              height: 45,
                            ),
                            // Center(
                            //   child: ElevatedButton(
                            //     style: ElevatedButton.styleFrom(
                            //       backgroundColor: SiteTheme.primaryBtnColor,
                            //       shape: const RoundedRectangleBorder(
                            //         borderRadius:
                            //             BorderRadius.all(Radius.circular(2)),
                            //       ),
                            //       foregroundColor: Colors.white,
                            //     ),
                            //     onPressed: () {
                            //       // _formKey.currentState!.reset();
                            //       resetData();
                            //     },
                            //     child: const Text('Clear'),
                            //   ),
                            // ),
                            // const SizedBox(
                            //   height: 45,
                            // ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: SiteTheme.primaryBtnColor,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(2)),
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
                                    backgroundColor: SiteTheme.primaryBtnColor,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(2)),
                                    ),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      if (validateFields()) {
                                        if (endDateAndTime!
                                            .isBefore(startDateAndTime!)) {
                                          CommonHelpers.showToast(
                                              "End Date & Time should be greater than Start Date & Time",
                                              gravity: ToastGravity.TOP);
                                        } else if (startDateAndTime!
                                            .isAfter(endDateAndTime!)) {
                                          CommonHelpers.showToast(
                                              "Start Date & Time should be less than End Date & Time",
                                              gravity: ToastGravity.TOP);
                                        } else if (timeValidation()) {
                                          confirmationDialog();
                                        } else {
                                          CommonHelpers.showToast(
                                              "You are not allowed to schedule communication for less than $delayTimeInMinutes minutes time.",
                                              gravity: ToastGravity.TOP);
                                        }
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
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
