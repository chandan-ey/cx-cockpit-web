import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart' as intl;
import 'package:mime/mime.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common/bottomBar.dart';
import '../../common/navigation/appbar.dart';
import '../../common/validationDialogs.dart';
import '../../core/injection_container.dart';
import '../../core/sclHttpClient.dart';
import '../../theme/theme.dart';
import 'services/infoDeskServices.dart';

class SchemesDuplicatorForm extends StatefulWidget {
  final List selectedDataList;
  const SchemesDuplicatorForm({required this.selectedDataList, super.key});

  @override
  State<SchemesDuplicatorForm> createState() => _SchemesDuplicatorFormState();
}

class _SchemesDuplicatorFormState extends State<SchemesDuplicatorForm> {
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  final format = intl.DateFormat("dd-MM-yyyy");
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _schemeNumber = [];
  final List<TextEditingController> _schemeName = [];
  final List<TextEditingController> _productGrade = [];
  final List<TextEditingController> _schemePeriod = [];
  final List<TextEditingController> _schemeStartDate = [];
  final List<TextEditingController> _schemeEndDate = [];
  final List<TextEditingController> _internalSchemeNumber = [];
  List<dynamic> schemesData = [];
  final horizontalController = ScrollController();
  final WebStorage webStorage = WebStorage();
  List<List<FocusNode>> focusNodes = [];
  bool _isProcessing = false;
  final List<DateTime?> _endDateAndTime = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initializeSchemesData();
    });
  }

  _handleKeyPress(BuildContext context, int row, int col) async {
    if (_isProcessing) return; // Prevent duplicate calls
    _isProcessing = true;
    int nextRow = row;
    int nextCol = col + 1;
    if (nextCol >= 7) {
      nextCol = 0;
      nextRow++;
    }
    if (context.mounted) {}
    Future.delayed(const Duration(milliseconds: 100), () {
      FocusScope.of(context).requestFocus(focusNodes[nextRow][nextCol]);
      _isProcessing = false;
    });
  }

  initializeSchemesData() async {
    showLoaderDialog(context);
    var userID = await webStorage.getUserId();
    if (userID != null) {
      debugPrint('');
      if (widget.selectedDataList.isNotEmpty) {
        List schemesDataFromSource = widget.selectedDataList;
        for (int i = 0; i < schemesDataFromSource.length; i++) {
          focusNodes.add(List.generate(7, (_) => FocusNode()));

          setState(() {
            _schemeNumber.add(TextEditingController());
            _schemeName.add(TextEditingController());
            _productGrade.add(TextEditingController());
            _schemePeriod.add(TextEditingController());
            _schemeStartDate.add(TextEditingController());
            _schemeEndDate.add(TextEditingController());
            _internalSchemeNumber.add(TextEditingController());
            schemesData.add({
              "userCommunicationId": schemesDataFromSource[i]['ucId'],
              "zones": schemesDataFromSource[i]['zones'],
              "states": schemesDataFromSource[i]['states'],
              "regions": schemesDataFromSource[i]['regions'],
              "districts": schemesDataFromSource[i]['districts'],
              "appName": schemesDataFromSource[i]['appName'],
              "personas": schemesDataFromSource[i]['personas'],
              "schemeNumber": schemesDataFromSource[i]['schemeNo'],
              "schemeName": schemesDataFromSource[i]['schemeName'],
              "internalSchemeNo": schemesDataFromSource[i]['internalSchemeNo'],
              "productGrade": schemesDataFromSource[i]['productGradeText'],
              "schemePeriod": schemesDataFromSource[i]['schemePeriod'],
              "schemeStartDate": intl.DateFormat('dd-MM-yyyy').format(
                  intl.DateFormat('dd-MMM-yyyy')
                      .parse(schemesDataFromSource[i]['schemeStartDate'])),
              "schemeEndDate": intl.DateFormat('dd-MM-yyyy').format(
                  intl.DateFormat('dd-MMM-yyyy')
                      .parse(schemesDataFromSource[i]['schemeEndDate'])),
              "documentName": schemesDataFromSource[i]['documentName'],
              "documentType": schemesDataFromSource[i]['documentType'],
              "documentSubType": null,
              "documentData": null,
              "mediaUrl": schemesDataFromSource[i]['media'],
              "isMediaChange": false,
              "status": 'NEW',
            });
            _schemeNumber[i].text = schemesDataFromSource[i]['schemeNo'];
            _schemeName[i].text = schemesDataFromSource[i]['schemeName'];
            _productGrade[i].text =
                schemesDataFromSource[i]['productGradeText'];
            _schemePeriod[i].text = schemesDataFromSource[i]['schemePeriod'];
            _schemeStartDate[i].text = intl.DateFormat('dd-MM-yyyy').format(
                intl.DateFormat('dd-MMM-yyyy')
                    .parse(schemesDataFromSource[i]['schemeStartDate']));
            _schemeEndDate[i].text = intl.DateFormat('dd-MM-yyyy').format(
                intl.DateFormat('dd-MMM-yyyy')
                    .parse(schemesDataFromSource[i]['schemeEndDate']));
            _endDateAndTime.add(intl.DateFormat('dd-MM-yyyy').parse(
                (intl.DateFormat('dd-MM-yyyy').format(
                    intl.DateFormat('dd-MMM-yyyy')
                        .parse(schemesDataFromSource[i]['schemeEndDate'])))));
            _internalSchemeNumber[i].text =
                schemesDataFromSource[i]['internalSchemeNo'];
          });
        }

        await webStorage.deleteDataByKey('selectedSchemesData');
        if (mounted) closeLoaderDialog(context);
      } else {
        if (mounted) {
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
                  text: 'No Schemes Data Found to Duplicate.',
                  desc: 'Please select schemes from dashboard to continue',
                  route: '/infodeskmgmt/dashboard/Schemes',
                ),
              );
            },
          );
        }
      }
    }
  }

  Future<void> launchPDF(String url, {bool isNewTab = true}) async {
    await launchUrl(
      Uri.parse(url),
      webOnlyWindowName: isNewTab ? '_blank' : '_self',
    );
  }

  deleteSchemesDataByRow(index) async {
    setState(() {
      _schemeNumber[index].text = '';
      _schemeName[index].text = '';
      _productGrade[index].text = '';
      _schemePeriod[index].text = '';
      _schemeStartDate[index].text = '';
      _schemeEndDate[index].text = '';
      _internalSchemeNumber[index].text = '';
      _schemeNumber.removeAt(index);
      _schemeName.removeAt(index);
      _productGrade.removeAt(index);
      _schemePeriod.removeAt(index);
      _schemeStartDate.removeAt(index);
      _schemeEndDate.removeAt(index);
      schemesData.removeAt(index);
      _endDateAndTime.removeAt(index);
      _internalSchemeNumber.removeAt(index);
    });
  }

  Future getImage(context, type, index) async {
    double sizeKbs = 0;
    const int maxSizeKbs = 10240;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'pdf',
        'png',
      ],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      throw Exception('No files picked or file picker was canceled');
    }

    final file = result.files.first;
    final filePath = file.name;
    final size = result.files.first.size;
    sizeKbs = size / 1024;
    if (sizeKbs > maxSizeKbs) {
      CommonHelpers.showToast("Media size should not exceed 10 MB",
          gravity: ToastGravity.TOP);
    } else {
      setState(() {
        schemesData[index]['documentName'] = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        schemesData[index]['documentType'] = contentType!.type;
        schemesData[index]['documentSubType'] = contentType.subtype;
        //fileReadStreamApp = file.bytes;
        schemesData[index]['documentData'] =
            base64Encode(file.bytes as List<int>);
        schemesData[index]['isMediaChange'] = true;
      });
    }
  }

  submitSchemesData() async {
    showLoaderDialog(context);
    try {
      int successCount = 0;
      int errorCount = 0;
      for (var i = 0; i < schemesData.length; i++) {
        Map requestBody = {
          "action": "UPDATE",
          "infoType": "SCHEMES",
          "userCommunicationId": schemesData[i]['userCommunicationId'],
          "isMediaChange": schemesData[i]['isMediaChange'],
          "appName": schemesData[i]['appName']
              .toString()
              .toUpperCase()
              .replaceAll(' ', '_'),
          "assignedBy": await webStorage.getUserId(),
          "schemeNo": schemesData[i]['schemeNumber'],
          "schemeName": schemesData[i]['schemeName'],
          "schemeInternalNo": schemesData[i]['internalSchemeNo'],
          "productGradeText": schemesData[i]['productGrade'],
          "activeFrom": _schemeStartDate[i].text,
          "activeTo": _schemeEndDate[i].text,
          "schemePeriod": schemesData[i]['schemePeriod'],
          "docType": schemesData[i]['isMediaChange']
              ? schemesData[i]['documentSubType']?.toUpperCase()
              : schemesData[i]['documentType']?.toUpperCase(),
          "persona": (schemesData[i]['personas'] as List)
              .map((persona) => persona == 'DO' ? 'SO' : persona)
              .toList(),
          "zoneRegion": {
            "regionName": "ZONE_LEVEL",
            "regionValue": schemesData[i]['zones']
          },
          "stateRegion": {
            "regionName": "STATE_LEVEL",
            "regionValue": schemesData[i]['states']
          },
          "region": {
            "regionName": "REGION_LEVEL",
            "regionValue": schemesData[i]['regions']
          },
          "districtRegion": {
            "regionName": "DISTRICT_LEVEL",
            "regionValue": schemesData[i]['districts']
          }
        };
        debugPrint('requestBody $requestBody');
        bool resonse = false;
        if (schemesData[i]['isMediaChange']) {
          resonse = await _infoDeskService.submitInfoDeskDataForApps(
              requestBody, schemesData[i]);
        } else {
          resonse = await _infoDeskService
              .submitInfoDeskDataForAppsWithOutMedia(requestBody);
        }
        if (resonse && context.mounted) {
          setState(() {
            successCount = successCount + 1;
            schemesData[i]['status'] = 'SUCCESS';
          });
        } else {
          errorCount = errorCount + 1;
          schemesData[i]['status'] = 'UPLOAD_ERROR';
        }
      }
      if (successCount == schemesData.length) {
        if (mounted) closeLoaderDialog(context);
        if (mounted) {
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
                  type: 'success',
                  text: 'Schemes Scheduled Successfully.',
                  desc: '',
                  route: '/infodeskmgmt/dashboard/Schemes',
                ),
              );
            },
          );
        }
      } else {
        if (mounted) closeLoaderDialog(context);
        if (mounted) {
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
                  text: 'Schemes Scheduling Failed.',
                  desc: 'Please try again after some time.',
                  route: '',
                ),
              );
            },
          );
        }
      }
    } catch (e) {
      debugPrint('$e');
      if (mounted) closeLoaderDialog(context);
    }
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
                  "Confirm Schemes",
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
                const Text('You are about to schedule Schemes for :'),
                const SizedBox(
                  height: 20,
                ),
                // Row(
                //   children: [
                //     Text('Persona : ${widget.persona}'),
                //   ],
                // ),
                // const SizedBox(
                //   height: 20,
                // ),
                // if (widget.zones!.isNotEmpty) ...[
                //   Row(
                //     children: [
                //       const Text('Zone : '),
                //       if (widget.zones!.length == 1) ...[
                //         Text(widget.zones!.join('')),
                //       ] else ...[
                //         const Text('Multiple'),
                //       ]
                //     ],
                //   ),
                // ],
                // const SizedBox(
                //   height: 10,
                // ),
                // if (widget.states!.isNotEmpty) ...[
                //   Row(
                //     children: [
                //       const Text('State : '),
                //       if (widget.states!.length == 1) ...[
                //         Text(widget.states!.join('')),
                //       ] else ...[
                //         const Text('Multiple'),
                //       ]
                //     ],
                //   ),
                // ],
                // const SizedBox(
                //   height: 10,
                // ),
                // if (widget.regions!.isNotEmpty) ...[
                //   Row(
                //     children: [
                //       const Text('Regions : '),
                //       if (widget.regions!.length == 1) ...[
                //         Text(widget.regions!.join('')),
                //       ] else ...[
                //         const Text('Multiple'),
                //       ]
                //     ],
                //   ),
                // ],
                // const SizedBox(
                //   height: 10,
                // ),
                // if (widget.districts!.isNotEmpty) ...[
                //   Row(
                //     children: [
                //       const Text('District : '),
                //       if (widget.districts!.length == 1) ...[
                //         Text(widget.districts!.join('')),
                //       ] else ...[
                //         const Text('Multiple'),
                //       ]
                //     ],
                //   ),
                // ],
                // const SizedBox(
                //   height: 10,
                // ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    const Text('Scheme Name: '),
                    for (int i = 0; i < schemesData.length; i++) ...[
                      Text(
                          "${schemesData[i]['schemeNumber']} - ${schemesData[i]['schemeName']}"),
                    ],
                  ],
                ),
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
                  submitSchemesData();
                },
                child: const Text('Confirm'),
              ),
            ),
          ],
        );
      },
    );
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

  showMediaChangeAlert(index) async {
    Widget cancelButton = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: SiteTheme.primaryBtnColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(2)),
        ),
        foregroundColor: Colors.white,
      ),
      child: const Text("Cancel"),
      onPressed: () {
        Navigator.pop(context);
      },
    );
    Widget continueButton = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: SiteTheme.primaryBtnColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(2)),
        ),
        foregroundColor: Colors.white,
      ),
      child: const Text("Continue"),
      onPressed: () async {
        Navigator.pop(context);
        await getImage(context, 'app', index);
      },
    );
    AlertDialog alert = AlertDialog(
      title: const Center(child: Text("Media Change Alert !!!")),
      content: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text("You are about to change Media for the scheme "),
              Text(
                '"${schemesData[index]['schemeName']}".',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              )
            ],
          ),
          const Text("Are you sure you want to continue?"),
        ],
      ),
      actions: [
        cancelButton,
        continueButton,
      ],
    );
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const BottomBar(),
      appBar: ShreeAppBar(
        title: 'Scheme Duplicator',
      ),
      body: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        height: MediaQuery.of(context).size.height * 0.8,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(
                  height: 25,
                ),
                Container(
                  padding: const EdgeInsets.all(0),
                  margin: const EdgeInsets.all(0),
                  height: (schemesData.length * 120) + 55,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            iconTheme: const IconThemeData(
                              color:
                                  Colors.black, // Set your desired color here
                            ),
                            scrollbarTheme: ScrollbarThemeData(
                              thumbColor:
                                  WidgetStateProperty.all<Color>(Colors.grey),
                              thickness: WidgetStateProperty.all(10),
                            ),
                          ),
                          child: DataTable2(
                            isHorizontalScrollBarVisible: true,
                            horizontalScrollController: horizontalController,
                            minWidth: 3000,
                            columnSpacing: 15,
                            sortAscending: true,
                            headingRowHeight: 50,
                            dataRowHeight: 120,
                            showBottomBorder: true,
                            border: TableBorder.all(
                              color: SiteTheme.primaryBtnColor,
                              width: 2,
                            ),
                            dataRowColor: WidgetStateColor.resolveWith(
                                (states) => const Color(0xffffffff)),
                            headingRowColor: WidgetStateColor.resolveWith(
                                (states) => SiteTheme.primaryBtnColor),
                            columns: [
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Zones',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'States',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Regions',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Districts',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Persona',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.L,
                                fixedWidth: 250,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Scheme No.',
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.L,
                                fixedWidth: 250,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Scheme Name',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontSize: 14,
                                      letterSpacing: 1,
                                      height: 1,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.L,
                                fixedWidth: 250,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Internal Scheme Number',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontSize: 14,
                                      letterSpacing: 1,
                                      height: 1,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.L,
                                fixedWidth: 250,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Product',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.L,
                                fixedWidth: 250,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Scheme Period',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Valid From',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Valid To',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                fixedWidth: 200,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  child: const Text(
                                    'Media',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              DataColumn2(
                                size: ColumnSize.S,
                                fixedWidth: 100,
                                label: Container(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'Action',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      letterSpacing: 1,
                                      height: 1,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            rows: schemesData.mapIndexed(
                              (i, item) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      SingleChildScrollView(
                                        scrollDirection: Axis.vertical,
                                        child: SizedBox(
                                          child: Text(
                                            '${schemesData[i]['zones'].join(',')}',
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SingleChildScrollView(
                                        scrollDirection: Axis.vertical,
                                        child: SizedBox(
                                          child: Text(
                                            '${schemesData[i]['states'].join(',')}',
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SingleChildScrollView(
                                        scrollDirection: Axis.vertical,
                                        child: SizedBox(
                                          child: Text(
                                            '${schemesData[i]['regions'].join(',')}',
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SingleChildScrollView(
                                        scrollDirection: Axis.vertical,
                                        child: SizedBox(
                                          child: Text(
                                            '${schemesData[i]['districts'].join(',')}',
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        child: Text(
                                          '${schemesData[i]['personas'].join(',')}',
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) async {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            await _handleKeyPress(
                                                context, i, 0);
                                          }
                                        },
                                        child: TextFormField(
                                          autofocus: true,
                                          focusNode: focusNodes[i][0],
                                          controller: _schemeNumber[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Scheme Number',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 12.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please Scheme Number.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              schemesData[i]['schemeNumber'] =
                                                  value;
                                            });
                                          },
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp('[a-zA-Z0-9-/ ]'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 1);
                                          }
                                        },
                                        child: TextFormField(
                                          focusNode: focusNodes[i][1],
                                          controller: _schemeName[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Scheme Name',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 12.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter Scheme Name.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              schemesData[i]['schemeName'] =
                                                  value;
                                            });
                                          },
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp('[a-zA-Z0-9-/ ]'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 2);
                                          }
                                        },
                                        child: TextFormField(
                                          focusNode: focusNodes[i][2],
                                          controller: _internalSchemeNumber[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Internal Scheme Number',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 12.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          // validator: (value) {
                                          //   if (value == null || value.isEmpty) {
                                          //     return 'Please Internal Scheme Number.';
                                          //   }
                                          //   return null;
                                          // },
                                          onChanged: (value) {
                                            setState(() {
                                              schemesData[i]
                                                  ['internalSchemeNo'] = value;
                                            });
                                          },
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp('[a-zA-Z0-9-/ ]'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 3);
                                          }
                                        },
                                        child: TextFormField(
                                          focusNode: focusNodes[i][3],
                                          controller: _productGrade[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Product Grade',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 12.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter Product Grade.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              schemesData[i]['productGrade'] =
                                                  value;
                                            });
                                          },
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp('[a-zA-Z0-9-/ ]'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 4);
                                          }
                                        },
                                        child: TextFormField(
                                          focusNode: focusNodes[i][4],
                                          controller: _schemePeriod[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Scheme Period',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Color(0xff1CBED2)),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 12.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please enter Scheme Period.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              schemesData[i]['schemePeriod'] =
                                                  value;
                                            });
                                          },
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp('[a-zA-Z0-9-/ ]'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 5);
                                          }
                                        },
                                        child: DateTimeField(
                                          focusNode: focusNodes[i][5],
                                          controller: _schemeStartDate[i],
                                          initialValue:
                                              intl.DateFormat('dd-MM-yyyy')
                                                  .parse(schemesData[i]
                                                      ['schemeStartDate']),
                                          decoration: const InputDecoration(
                                            hintText: 'Select From Date',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            border: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 16.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                            suffixIcon:
                                                Icon(Icons.calendar_month),
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null) {
                                              return 'Please select from Date.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) =>
                                              _handleKeyPress(context, i, 5),
                                          format: format,
                                          onShowPicker:
                                              (context, currentValue) async {
                                            return await showDatePicker(
                                                helpText: 'Select From Date',
                                                context: context,
                                                firstDate: DateTime(1900),
                                                initialDate: intl.DateFormat(
                                                        'dd-MM-yyyy')
                                                    .parse(schemesData[i]
                                                        ['schemeStartDate']),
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
                                              _endDateAndTime[i] = date;
                                              return date;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      KeyboardListener(
                                        focusNode: FocusNode(),
                                        onKeyEvent: (KeyEvent event) {
                                          if (event.logicalKey ==
                                                  LogicalKeyboardKey.tab &&
                                              event.physicalKey ==
                                                  PhysicalKeyboardKey.tab &&
                                              event is KeyDownEvent) {
                                            _handleKeyPress(context, i, 6);
                                          }
                                        },
                                        child: DateTimeField(
                                          focusNode: focusNodes[i][6],
                                          controller: _schemeEndDate[i],
                                          initialValue:
                                              intl.DateFormat('dd-MM-yyyy')
                                                  .parse(schemesData[i]
                                                      ['schemeEndDate']),
                                          decoration: const InputDecoration(
                                            hintText: 'Select To Date',
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            border: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.black),
                                            ),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 16.0,
                                                    horizontal: 10.0),
                                            filled: true,
                                            fillColor: Colors.white,
                                            suffixIcon:
                                                Icon(Icons.calendar_month),
                                          ),
                                          style: const TextStyle(
                                              fontSize: 15.0,
                                              color: Colors.black),
                                          validator: (value) {
                                            if (value == null) {
                                              return 'Please select to Date.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) =>
                                              _handleKeyPress(context, i, 6),
                                          format: format,
                                          onShowPicker:
                                              (context, currentValue) async {
                                            return await showDatePicker(
                                                helpText: 'Select To Date',
                                                context: context,
                                                firstDate: intl.DateFormat(
                                                        'dd-MM-yyyy')
                                                    .parse(_schemeStartDate[i]
                                                        .text),
                                                initialDate: intl.DateFormat(
                                                        'dd-MM-yyyy')
                                                    .parse(schemesData[i]
                                                        ['schemeEndDate']),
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
                                                });
                                          },
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Column(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            width: double.infinity,
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: schemesData[i]
                                                            ['documentName'] !=
                                                        null
                                                    ? SiteTheme.primaryBtnColor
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
                                                showMediaChangeAlert(i);
                                              },
                                              child: Text(schemesData[i]
                                                      ['documentName'] ??
                                                  'Browse'),
                                            ),
                                          ),
                                          if (schemesData[i]['mediaUrl'] !=
                                                  null &&
                                              schemesData[i]['mediaUrl'] !=
                                                  "") ...[
                                            Center(
                                              child: MouseRegion(
                                                cursor:
                                                    SystemMouseCursors.click,
                                                child: Tooltip(
                                                  message:
                                                      'Click to open in new tab.',
                                                  child: GestureDetector(
                                                    onTap: () {
                                                      launchPDF(
                                                          schemesData[i]
                                                              ['mediaUrl'],
                                                          isNewTab: true);
                                                    },
                                                    child: const Icon(
                                                      Icons.file_open,
                                                      color: Colors.red,
                                                      size: 32,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              height: 8,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Center(
                                        child: IconButton(
                                          onPressed:
                                              schemesData[i]['status'] == 'NEW'
                                                  ? () async {
                                                      await deleteSchemesDataByRow(
                                                          i);
                                                    }
                                                  : null,
                                          icon: Icon(
                                            schemesData[i]['status'] == 'NEW'
                                                ? Icons.delete_forever_outlined
                                                : schemesData[i]['status'] ==
                                                        'UPLOAD_ERROR'
                                                    ? Icons.error_rounded
                                                    : Icons.check_circle,
                                            color: schemesData[i]['status'] ==
                                                        'NEW' ||
                                                    schemesData[i]['status'] ==
                                                        'UPLOAD_ERROR'
                                                ? Colors.red
                                                : Colors.green,
                                            size: 40,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 45,
                ),
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SiteTheme.primaryBtnColor,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        if (_formKey.currentState!.validate()) {
                          confirmationDialog();
                        }
                      });
                    },
                    child: const Text('Schedule'),
                  ),
                ),
                const SizedBox(
                  height: 45,
                ),
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SiteTheme.primaryBtnColor,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      context.go('/infodeskmgmt/dashboard/Schemes');
                    },
                    child: const Text('Back to Schemes Dashboard'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
