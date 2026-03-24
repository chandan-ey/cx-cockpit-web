import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart' as intl;
import 'package:mime/mime.dart';

import '../../common/validationDialogs.dart';
import '../../core/injection_container.dart';
import '../../core/sclHttpClient.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/infoDeskServices.dart';

class AnnouncementForm extends StatefulWidget {
  final List<String>? persona;
  final String? appName;
  List<String>? zones;
  List<String>? states;
  List<String>? regions;
  List<String>? districts;
  AnnouncementForm(
      {required this.persona,
      required this.appName,
      required this.zones,
      required this.states,
      required this.regions,
      required this.districts,
      super.key});

  @override
  State<AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<AnnouncementForm> {
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  final format = intl.DateFormat("dd-MM-yyyy");
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _announcementTitle = [];
  final List<TextEditingController> _announcementText = [];
  final List<TextEditingController> _announcementUrl = [];
  final List<TextEditingController> _announcementStartDate = [];
  final List<TextEditingController> _announcementEndDate = [];
  final horizontalController = ScrollController();
  List<dynamic> announcementData = [];
  final WebStorage webStorage = WebStorage();
  List<DropdownItem<String>> districtsList = [];
  List<List<FocusNode>> focusNodes = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    initDistrictsDropdown();
    initializeAnnouncementData();
  }

  initDistrictsDropdown() async {
    if (widget.districts!.isNotEmpty) {
      setState(() {
        List<String> districtResponse = widget.districts!;
        for (int i = 0; i < districtResponse.length; i++) {
          districtsList.add(DropdownItem(
              label: districtResponse[i], value: districtResponse[i]));
        }
      });
    }
  }

  initializeAnnouncementData() async {
    setState(() {
      _announcementTitle.add(TextEditingController());
      _announcementText.add(TextEditingController());
      _announcementUrl.add(TextEditingController());
      _announcementStartDate.add(TextEditingController());
      _announcementEndDate.add(TextEditingController());
      announcementData.add({
        "selectedDistrictsFromDropdown": <String>[],
        "districtsMultiDropdownController": MultiSelectController<String>(),
        "districtSelectAllCheckedValue": false,
        "announcementTitle": '',
        "announcementText": '',
        "announcementUrl": '',
        "announcementStartDate": '',
        "announcementEndDate": '',
        "documentName": null,
        "documentType": null,
        "documentSubType": null,
        "documentData": null,
        "status": 'NEW',
      });
      announcementData[(announcementData.length - 1)]
              ['districtsMultiDropdownController']
          .setItems(districtsList);
      focusNodes.add(List.generate(5, (_) => FocusNode()));
    });
  }

  deleteAnnouncementDataByRow(index) async {
    setState(() {
      _announcementTitle[index].text = '';
      _announcementText[index].text = '';
      _announcementUrl[index].text = '';
      _announcementStartDate[index].text = '';
      _announcementEndDate[index].text = '';
      _announcementTitle.removeAt(index);
      _announcementText.removeAt(index);
      _announcementUrl.removeAt(index);
      _announcementStartDate.removeAt(index);
      _announcementEndDate.removeAt(index);
      announcementData.removeAt(index);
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
        announcementData[index]['documentName'] = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        announcementData[index]['documentType'] = contentType!.type;
        announcementData[index]['documentSubType'] = contentType.subtype;
        //fileReadStreamApp = file.bytes;
        announcementData[index]['documentData'] =
            base64Encode(file.bytes as List<int>);
      });
    }
  }

  _handleKeyPress(BuildContext context, int row, int col) async {
    if (_isProcessing) return; // Prevent duplicate calls
    _isProcessing = true;
    int nextRow = row;
    int nextCol = col + 1;
    if (nextCol >= 5) {
      nextCol = 0;
      nextRow++;
    }
    if (context.mounted) {}
    Future.delayed(const Duration(milliseconds: 100), () {
      FocusScope.of(context).requestFocus(focusNodes[nextRow][nextCol]);
      _isProcessing = false;
    });
  }

  submitAnnouncementData() async {
    showLoaderDialog(context);
    try {
      int successCount = 0;
      int errorCount = 0;
      for (var i = 0; i < announcementData.length; i++) {
        Map requestBody = {
          "action": "CREATE",
          "infoType": "ANNOUNCEMENTS",
          "appName": widget.appName,
          'title': announcementData[i]['announcementTitle'],
          'messageText': announcementData[i]['announcementText'],
          "videoUrl": announcementData[i]['announcementUrl'],
          "assignedBy": await webStorage.getUserId(),
          "activeFrom": _announcementStartDate[i].text,
          "activeTo": _announcementEndDate[i].text != ''
              ? _announcementEndDate[i].text
              : '31-12-9999',
          "docType": announcementData[i]['documentSubType'] != null
              ? announcementData[i]['documentSubType'].toUpperCase()
              : '',
          "persona": widget.persona,
          "zoneRegion": {
            "regionName": "ZONE_LEVEL",
            "regionValue": widget.zones
          },
          "stateRegion": {
            "regionName": "STATE_LEVEL",
            "regionValue": widget.states
          },
          "region": {
            "regionName": "REGION_LEVEL",
            "regionValue": widget.regions
          },
          "districtRegion": {
            "regionName": "DISTRICT_LEVEL",
            "regionValue": announcementData[i]['selectedDistrictsFromDropdown']
          }
        };
        print('requestBody $requestBody');
        bool resonse = false;
        if (announcementData[i]['documentSubType'] != null) {
          resonse = await _infoDeskService.submitInfoDeskDataForApps(
              requestBody, announcementData[i]);
        } else {
          resonse = await _infoDeskService
              .submitInfoDeskDataForAppsWithOutMedia(requestBody);
        }
        if (resonse && context.mounted) {
          setState(() {
            successCount = successCount + 1;
            announcementData[i]['status'] = 'SUCCESS';
          });
        } else {
          errorCount = errorCount + 1;
          announcementData[i]['status'] = 'UPLOAD_ERROR';
        }
      }
      if (successCount == announcementData.length) {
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
              content: ValidationDialog(
                type: 'success',
                text: announcementData.length > 1
                    ? 'Announcements Scheduled Successfully.'
                    : 'Announcement Scheduled Successfully.',
                desc: '',
                route: '/infodeskmgmt/dashboard/announcements',
              ),
            );
          },
        );
      } else {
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
              content: ValidationDialog(
                type: 'error',
                text: announcementData.length > 1
                    ? 'Announcements Scheduling Failed.'
                    : 'Announcement Scheduling Failed.',
                desc: 'Please try again after some time.',
                route: '',
              ),
            );
          },
        );
      }
    } catch (e) {
      print(e);
      closeLoaderDialog(context);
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
                  "Confirm Announcements",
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
            width: 310.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('You are about to schedule Announcements for :'),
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
                    const Text('Announcements Title: '),
                    for (int i = 0; i < announcementData.length; i++) ...[
                      Text("${announcementData[i]['announcementTitle']}"),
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
                  submitAnnouncementData();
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

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SiteTheme.primaryBtnColor,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(2),
                        ),
                      ),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      await initializeAnnouncementData();
                    },
                    child: const Text('Add Row'),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 25,
            ),
            Container(
              padding: const EdgeInsets.all(0),
              margin: const EdgeInsets.all(0),
              width: double.infinity,
              height: (announcementData.length * 110) + 55,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        iconTheme: const IconThemeData(
                          color: Colors.black, // Set your desired color here
                        ),
                        scrollbarTheme: ScrollbarThemeData(
                          thumbColor:
                              WidgetStateProperty.all<Color>(Colors.grey),
                          thickness: WidgetStateProperty.all(10),
                        ),
                      ),
                      child: FocusTraversalGroup(
                        child: DataTable2(
                          isHorizontalScrollBarVisible: true,
                          horizontalScrollController: horizontalController,
                          minWidth: 3000,
                          columnSpacing: 15,
                          sortAscending: true,
                          headingRowHeight: 50,
                          dataRowHeight: 110,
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
                              fixedWidth: 300,
                              label: Container(
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                child: const Text(
                                  'Select Districts',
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
                              fixedWidth: 300,
                              label: Container(
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                child: const Text(
                                  'Announcement Title',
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
                              fixedWidth: 300,
                              label: Container(
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                child: const Text(
                                  'Announcement Text',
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
                              fixedWidth: 300,
                              label: Container(
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                child: const Text(
                                  'URL',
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
                          rows: announcementData.mapIndexed(
                            (i, item) {
                              debugPrint('');
                              return DataRow(
                                cells: [
                                  DataCell(
                                    SizedBox(
                                      width: 300,
                                      child: districtsList.isEmpty
                                          ? MultiDropdown(
                                              items: districtsList,
                                              enabled: districtsList.isNotEmpty,
                                              searchEnabled: true,
                                              fieldDecoration: FieldDecoration(
                                                hintText: 'Select Districts',
                                                borderRadius: 2,
                                                hintStyle: const TextStyle(
                                                  color: Colors.black87,
                                                ),
                                                showClearIcon: false,
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  borderSide: const BorderSide(
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  borderSide: const BorderSide(
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : MultiDropdown(
                                              items: districtsList,
                                              enabled: districtsList.isNotEmpty,
                                              controller: announcementData[i][
                                                  'districtsMultiDropdownController'],
                                              searchEnabled: true,
                                              chipDecoration: ChipDecoration(
                                                backgroundColor:
                                                    SiteTheme.primaryBtnColor,
                                                wrap: false,
                                                runSpacing: 2,
                                                spacing: 10,
                                                labelStyle: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                                deleteIcon: const Icon(
                                                  Icons.close,
                                                  color: Colors.white,
                                                  size: 14,
                                                ),
                                              ),
                                              fieldDecoration: FieldDecoration(
                                                hintText: 'Select Districts',
                                                borderRadius: 2,
                                                hintStyle: const TextStyle(
                                                  color: Colors.black87,
                                                ),
                                                showClearIcon: false,
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  borderSide: const BorderSide(
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  borderSide: const BorderSide(
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              ),
                                              dropdownDecoration:
                                                  DropdownDecoration(
                                                elevation: 3,
                                                maxHeight: 350,
                                                header: CheckboxListTile(
                                                  tileColor: announcementData[i]
                                                          [
                                                          'districtSelectAllCheckedValue']
                                                      ? Colors.grey.shade400
                                                      : Colors.white,
                                                  dense: true,
                                                  overlayColor: WidgetStateColor
                                                      .transparent,
                                                  side: const BorderSide(
                                                      color:
                                                          Colors.transparent),
                                                  activeColor:
                                                      Colors.transparent,
                                                  fillColor: WidgetStateColor
                                                      .resolveWith((states) {
                                                    if (states.contains(
                                                        WidgetState.selected)) {
                                                      return SiteTheme
                                                          .primaryBtnColor;
                                                    }
                                                    return Colors.transparent;
                                                  }),
                                                  title: const Text(
                                                    "Select All",
                                                    style:
                                                        TextStyle(fontSize: 14),
                                                  ),
                                                  value: announcementData[i][
                                                      'districtSelectAllCheckedValue'],
                                                  contentPadding:
                                                      const EdgeInsets.only(
                                                          left: 18, right: 20),
                                                  onChanged: (newValue) {
                                                    debugPrint('');
                                                    setState(() {
                                                      announcementData[i][
                                                              'districtSelectAllCheckedValue'] =
                                                          newValue!;
                                                    });
                                                    if (announcementData[i][
                                                        'districtSelectAllCheckedValue']) {
                                                      announcementData[i][
                                                              'districtsMultiDropdownController']
                                                          .selectAll();
                                                    } else {
                                                      announcementData[i][
                                                              'districtsMultiDropdownController']
                                                          .clearAll();
                                                    }
                                                  },
                                                  controlAffinity:
                                                      ListTileControlAffinity
                                                          .trailing,
                                                ),
                                                borderRadius:
                                                    const BorderRadius.all(
                                                        Radius.circular(5)),
                                              ),
                                              dropdownItemDecoration:
                                                  DropdownItemDecoration(
                                                textColor: Colors.black,
                                                backgroundColor: Colors.white,
                                                selectedBackgroundColor:
                                                    Colors.grey[400],
                                                selectedIcon: Icon(
                                                  Icons.check_box,
                                                  color:
                                                      SiteTheme.primaryBtnColor,
                                                ),
                                                disabledIcon: Icon(
                                                  Icons.lock,
                                                  color: Colors.grey.shade300,
                                                ),
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.isEmpty) {
                                                  return 'Please select a district';
                                                }
                                                return null;
                                              },
                                              onSelectionChange:
                                                  (selectedItems) {
                                                debugPrint(
                                                    "OnSelectionChange: $selectedItems");

                                                if (!announcementData[i][
                                                        'districtSelectAllCheckedValue'] &&
                                                    selectedItems.length ==
                                                        districtsList.length) {
                                                  setState(() {
                                                    announcementData[i][
                                                            'districtSelectAllCheckedValue'] =
                                                        false;
                                                  });
                                                } else if (announcementData[i][
                                                        'districtSelectAllCheckedValue'] &&
                                                    selectedItems.length <
                                                        districtsList.length) {
                                                  setState(() {
                                                    announcementData[i][
                                                            'districtSelectAllCheckedValue'] =
                                                        false;
                                                  });
                                                }
                                                setState(() {
                                                  announcementData[i][
                                                          'selectedDistrictsFromDropdown'] =
                                                      selectedItems;
                                                });
                                                print(
                                                    "announcementData[i][selectedDistrictsFromDropdown] ${announcementData[i]['selectedDistrictsFromDropdown']}");
                                              },
                                            ),
                                    ),
                                  ),
                                  DataCell(
                                    Padding(
                                      padding: EdgeInsets.only(
                                          top: _announcementTitle[i]
                                                      .text
                                                      .length <=
                                                  70
                                              ? 30.0
                                              : _announcementTitle[i]
                                                              .text
                                                              .length >
                                                          70 &&
                                                      _announcementTitle[i]
                                                              .text
                                                              .length <=
                                                          140
                                                  ? 20
                                                  : 5,
                                          bottom: 10),
                                      child: KeyboardListener(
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
                                          focusNode: focusNodes[i][0],
                                          controller: _announcementTitle[i],
                                          maxLines: null,
                                          keyboardType: TextInputType.multiline,
                                          maxLength:
                                              SiteConfig.textInputMaxLength,
                                          maxLengthEnforcement:
                                              MaxLengthEnforcement.enforced,
                                          decoration: const InputDecoration(
                                            hintText: 'Announcement Title',
                                            // counterText: '',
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
                                              return 'Please enter announcement title.';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              announcementData[i]
                                                  ['announcementTitle'] = value;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Padding(
                                      padding: EdgeInsets.only(
                                          top: _announcementText[i]
                                                      .text
                                                      .length <=
                                                  70
                                              ? 30.0
                                              : _announcementText[i]
                                                              .text
                                                              .length >
                                                          70 &&
                                                      _announcementText[i]
                                                              .text
                                                              .length <=
                                                          140
                                                  ? 20
                                                  : 5,
                                          bottom: 10),
                                      child: KeyboardListener(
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
                                          controller: _announcementText[i],
                                          maxLines: null,
                                          maxLength:
                                              SiteConfig.textInputMaxLength,
                                          keyboardType: TextInputType.multiline,
                                          decoration: const InputDecoration(
                                            hintText: 'Announcement Text',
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
                                              return 'Please enter announcement text.';
                                            } else if (value.length >
                                                SiteConfig.textInputMaxLength) {
                                              return 'Maximum length is ${SiteConfig.textInputMaxLength} characters';
                                            }
                                            return null;
                                          },
                                          onChanged: (value) {
                                            setState(() {
                                              announcementData[i]
                                                  ['announcementText'] = value;
                                            });
                                          },
                                        ),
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
                                        controller: _announcementUrl[i],
                                        maxLines: null,
                                        keyboardType: TextInputType.multiline,
                                        decoration: const InputDecoration(
                                          hintText: 'Announcement URL',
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
                                          contentPadding: EdgeInsets.symmetric(
                                              vertical: 12.0, horizontal: 10.0),
                                          filled: true,
                                          fillColor: Colors.white,
                                        ),
                                        style: const TextStyle(
                                            fontSize: 15.0,
                                            color: Colors.black),
                                        onChanged: (value) {
                                          setState(() {
                                            announcementData[i]
                                                ['announcementUrl'] = value;
                                          });
                                        },
                                        validator: (value) {
                                          if (value != '' &&
                                              !Uri.tryParse(value!)!
                                                  .isAbsolute) {
                                            return 'Please enter valid Url';
                                          }
                                          return null;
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
                                          _handleKeyPress(context, i, 3);
                                        }
                                      },
                                      child: DateTimeField(
                                        focusNode: focusNodes[i][3],
                                        controller: _announcementStartDate[i],
                                        decoration: const InputDecoration(
                                          hintText: 'Select From Date',
                                          focusedBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          border: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          focusedErrorBorder:
                                              OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          contentPadding: EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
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
                                            return 'Please select from date.';
                                          }
                                          return null;
                                        },
                                        onChanged: (value) =>
                                            _handleKeyPress(context, i, 3),
                                        format: format,
                                        onShowPicker:
                                            (context, currentValue) async {
                                          return await showDatePicker(
                                              helpText: 'Select From Date',
                                              context: context,
                                              firstDate: DateTime.now(),
                                              initialDate: currentValue ??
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
                                          _handleKeyPress(context, i, 4);
                                        }
                                      },
                                      child: DateTimeField(
                                        focusNode: focusNodes[i][4],
                                        controller: _announcementEndDate[i],
                                        decoration: const InputDecoration(
                                          hintText: 'Select To Date',
                                          focusedBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          border: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          focusedErrorBorder:
                                              OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.black),
                                          ),
                                          contentPadding: EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
                                          filled: true,
                                          fillColor: Colors.white,
                                          suffixIcon:
                                              Icon(Icons.calendar_month),
                                        ),
                                        style: const TextStyle(
                                            fontSize: 15.0,
                                            color: Colors.black),
                                        // validator: (value) {
                                        //   if (value == null) {
                                        //     return 'Please enter end date.';
                                        //   }
                                        //   return null;
                                        // },
                                        onChanged: (value) =>
                                            _handleKeyPress(context, i, 4),
                                        format: format,
                                        onShowPicker:
                                            (context, currentValue) async {
                                          return await showDatePicker(
                                              helpText: 'Select To Date',
                                              context: context,
                                              firstDate: DateTime.now(),
                                              initialDate: currentValue ??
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
                                              });
                                        },
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: announcementData[i]
                                                      ['documentName'] !=
                                                  null
                                              ? SiteTheme.primaryBtnColor
                                              : Colors.grey,
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(2),
                                            ),
                                          ),
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () async {
                                          await getImage(context, 'app', i);
                                        },
                                        child: Text(announcementData[i]
                                                ['documentName'] ??
                                            'Browse'),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Center(
                                      child: IconButton(
                                        onPressed: announcementData[i]
                                                    ['status'] ==
                                                'NEW'
                                            ? () async {
                                                await deleteAnnouncementDataByRow(
                                                    i);
                                              }
                                            : null,
                                        icon: Icon(
                                          announcementData[i]['status'] == 'NEW'
                                              ? Icons.delete_forever_outlined
                                              : announcementData[i]['status'] ==
                                                      'UPLOAD_ERROR'
                                                  ? Icons.error_rounded
                                                  : Icons.check_circle,
                                          color: announcementData[i]
                                                          ['status'] ==
                                                      'NEW' ||
                                                  announcementData[i]
                                                          ['status'] ==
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
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 45,
            ),
            Center(
              child: Container(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiteTheme.primaryBtnColor,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (_announcementTitle.isNotEmpty) {
                      setState(() {
                        if (_formKey.currentState!.validate()) {
                          confirmationDialog();
                        }
                      });
                    } else {
                      CommonHelpers.showToast("Add row to schedule",
                          gravity: ToastGravity.TOP);
                    }
                  },
                  child: const Text('Schedule'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
