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

class CatalogueForm extends StatefulWidget {
  final List<String>? persona;
  final String? appName;
  List<String>? zones;
  List<String>? states;
  List<String>? regions;
  List<String>? districts;
  CatalogueForm(
      {required this.persona,
      required this.appName,
      required this.zones,
      required this.states,
      required this.regions,
      required this.districts,
      super.key});

  @override
  State<CatalogueForm> createState() => _CatalogueFormState();
}

class _CatalogueFormState extends State<CatalogueForm> {
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  final format = intl.DateFormat("dd-MM-yyyy");
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _catalogueTitle = [];
  final List<TextEditingController> _catalogueText = [];
  final List<TextEditingController> _catalogueStartDate = [];
  final List<TextEditingController> _catalogueEndDate = [];
  final horizontalController = ScrollController();
  List<dynamic> catalogueData = [];
  final WebStorage webStorage = WebStorage();
  List<DropdownItem<String>> districtsList = [];
  List<List<FocusNode>> focusNodes = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    initDistrictsDropdown();
    initializeCatalogueData();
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

  initializeCatalogueData() async {
    setState(() {
      _catalogueTitle.add(TextEditingController());
      _catalogueText.add(TextEditingController());
      _catalogueStartDate.add(TextEditingController());
      _catalogueEndDate.add(TextEditingController());
      catalogueData.add({
        "selectedDistrictsFromDropdown": <String>[],
        "districtsMultiDropdownController": MultiSelectController<String>(),
        "districtSelectAllCheckedValue": false,
        "catalogueTitle": '',
        "catalogueText": '',
        "catalogueStartDate": '',
        "catalogueEndDate": '',
        "documentName": null,
        "documentType": null,
        "documentSubType": null,
        "documentData": null,
        "status": 'NEW',
      });
      catalogueData[(catalogueData.length - 1)]
              ['districtsMultiDropdownController']
          .setItems(districtsList);
      focusNodes.add(List.generate(4, (_) => FocusNode()));
    });
  }

  deletecatalogueDataByRow(index) async {
    setState(() {
      _catalogueTitle[index].text = '';
      _catalogueText[index].text = '';
      _catalogueStartDate[index].text = '';
      _catalogueEndDate[index].text = '';
      _catalogueTitle.removeAt(index);
      _catalogueText.removeAt(index);
      _catalogueStartDate.removeAt(index);
      _catalogueEndDate.removeAt(index);
      catalogueData.removeAt(index);
    });
  }

  _handleKeyPress(BuildContext context, int row, int col) async {
    if (_isProcessing) return; // Prevent duplicate calls
    _isProcessing = true;
    int nextRow = row;
    int nextCol = col + 1;
    if (nextCol >= 4) {
      nextCol = 0;
      nextRow++;
    }
    if (context.mounted) {}
    Future.delayed(const Duration(milliseconds: 100), () {
      FocusScope.of(context).requestFocus(focusNodes[nextRow][nextCol]);
      _isProcessing = false;
    });
  }

  bool checkForMediaPresence() {
    return catalogueData.any((catalogue) => catalogue['documentName'] == null);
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
        catalogueData[index]['documentName'] = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        catalogueData[index]['documentType'] = contentType!.type;
        catalogueData[index]['documentSubType'] = contentType.subtype;
        //fileReadStreamApp = file.bytes;
        catalogueData[index]['documentData'] =
            base64Encode(file.bytes as List<int>);
      });
    }
  }

  submitCatalogueData() async {
    showLoaderDialog(context);
    try {
      int successCount = 0;
      int errorCount = 0;
      for (var i = 0; i < catalogueData.length; i++) {
        Map requestBody = {
          "action": "CREATE",
          "infoType": "CATALOGUE",
          "appName": widget.appName,
          'title': catalogueData[i]['catalogueTitle'],
          'messageText': catalogueData[i]['catalogueText'],
          "assignedBy": await webStorage.getUserId(),
          "activeFrom": _catalogueStartDate[i].text,
          "activeTo": _catalogueEndDate[i].text != ''
              ? _catalogueEndDate[i].text
              : "31-12-9999",
          "docType": catalogueData[i]['documentSubType'].toUpperCase(),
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
            "regionValue": catalogueData[i]['selectedDistrictsFromDropdown']
          }
        };
        bool resonse = await _infoDeskService.submitInfoDeskDataForApps(
            requestBody, catalogueData[i]);
        if (resonse && context.mounted) {
          setState(() {
            successCount = successCount + 1;
            catalogueData[i]['status'] = 'SUCCESS';
          });
        } else {
          errorCount = errorCount + 1;
          catalogueData[i]['status'] = 'UPLOAD_ERROR';
        }
      }
      if (successCount == catalogueData.length) {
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
                text: catalogueData.length > 1
                    ? 'Catalogues Scheduled Successfully.'
                    : 'Catalogue Scheduled Successfully.',
                desc: '',
                route: '/infodeskmgmt/dashboard/catalogue',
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
                text: catalogueData.length > 1
                    ? 'Catalogues Scheduling Failed.'
                    : 'Catalogue Scheduling Failed.',
                desc: 'Please try again after some time.',
                route: '',
              ),
            );
          },
        );
      }
    } catch (e) {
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
                  "Confirm Catalogue",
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
                const Text('You are about to schedule Catalogue for :'),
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
                    const Text('Catalogue Title: '),
                    for (int i = 0; i < catalogueData.length; i++) ...[
                      Text("${catalogueData[i]['catalogueTitle']}"),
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
                  submitCatalogueData();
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
                      await initializeCatalogueData();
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
              height: (catalogueData.length * 110) + 55,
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
                            fixedWidth: 350,
                            label: Container(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                              child: const Text(
                                'Catalogue Title',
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
                            fixedWidth: 350,
                            label: Container(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                              child: const Text(
                                'Catalogue Text',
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
                        rows: catalogueData.mapIndexed(
                          (i, item) {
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
                                              focusedBorder: OutlineInputBorder(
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
                                            controller: catalogueData[i][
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
                                              focusedBorder: OutlineInputBorder(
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
                                                tileColor: catalogueData[i][
                                                        'districtSelectAllCheckedValue']
                                                    ? Colors.grey.shade400
                                                    : Colors.white,
                                                dense: true,
                                                overlayColor: WidgetStateColor
                                                    .transparent,
                                                side: const BorderSide(
                                                    color: Colors.transparent),
                                                activeColor: Colors.transparent,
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
                                                value: catalogueData[i][
                                                    'districtSelectAllCheckedValue'],
                                                contentPadding:
                                                    const EdgeInsets.only(
                                                        left: 18, right: 20),
                                                onChanged: (newValue) {
                                                  debugPrint('');
                                                  setState(() {
                                                    catalogueData[i][
                                                            'districtSelectAllCheckedValue'] =
                                                        newValue!;
                                                  });
                                                  if (catalogueData[i][
                                                      'districtSelectAllCheckedValue']) {
                                                    catalogueData[i][
                                                            'districtsMultiDropdownController']
                                                        .selectAll();
                                                  } else {
                                                    catalogueData[i][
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
                                            onSelectionChange: (selectedItems) {
                                              debugPrint(
                                                  "OnSelectionChange: $selectedItems");

                                              if (!catalogueData[i][
                                                      'districtSelectAllCheckedValue'] &&
                                                  selectedItems.length ==
                                                      districtsList.length) {
                                                setState(() {
                                                  catalogueData[i][
                                                          'districtSelectAllCheckedValue'] =
                                                      false;
                                                });
                                              } else if (catalogueData[i][
                                                      'districtSelectAllCheckedValue'] &&
                                                  selectedItems.length <
                                                      districtsList.length) {
                                                setState(() {
                                                  catalogueData[i][
                                                          'districtSelectAllCheckedValue'] =
                                                      false;
                                                });
                                              }
                                              setState(() {
                                                catalogueData[i][
                                                        'selectedDistrictsFromDropdown'] =
                                                    selectedItems;
                                              });
                                              print(
                                                  "catalogueData[i][selectedDistrictsFromDropdown] ${catalogueData[i]['selectedDistrictsFromDropdown']}");
                                            },
                                          ),
                                  ),
                                ),
                                DataCell(
                                  Padding(
                                    padding: EdgeInsets.only(
                                        top: _catalogueTitle[i].text.length <=
                                                70
                                            ? 30.0
                                            : _catalogueTitle[i].text.length >
                                                        70 &&
                                                    _catalogueTitle[i]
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
                                          await _handleKeyPress(context, i, 0);
                                        }
                                      },
                                      child: TextFormField(
                                        focusNode: focusNodes[i][0],
                                        controller: _catalogueTitle[i],
                                        maxLines: null,
                                        maxLength:
                                            SiteConfig.textInputMaxLength,
                                        keyboardType: TextInputType.multiline,
                                        maxLengthEnforcement:
                                            MaxLengthEnforcement.enforced,
                                        decoration: const InputDecoration(
                                          // counterText: '',
                                          hintText: 'Catalogue Title',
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
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please enter catalogue title.';
                                          }
                                          return null;
                                        },
                                        onChanged: (value) {
                                          setState(() {
                                            catalogueData[i]['catalogueTitle'] =
                                                value;
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Padding(
                                    padding: EdgeInsets.only(
                                        top: _catalogueText[i].text.length <= 70
                                            ? 30.0
                                            : _catalogueText[i].text.length >
                                                        70 &&
                                                    _catalogueText[i]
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
                                        controller: _catalogueText[i],
                                        maxLines: null,
                                        maxLength:
                                            SiteConfig.textInputMaxLength,
                                        keyboardType: TextInputType.multiline,
                                        decoration: const InputDecoration(
                                          hintText: 'Catalogue Text',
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
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please enter catalogue text.';
                                          } else if (value.length >
                                              SiteConfig.textInputMaxLength) {
                                            return 'Maximum length is ${SiteConfig.textInputMaxLength} characters';
                                          }
                                          return null;
                                        },
                                        onChanged: (value) {
                                          setState(() {
                                            catalogueData[i]['catalogueText'] =
                                                value;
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
                                    child: DateTimeField(
                                      focusNode: focusNodes[i][2],
                                      controller: _catalogueStartDate[i],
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
                                        focusedErrorBorder: OutlineInputBorder(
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
                                        suffixIcon: Icon(Icons.calendar_month),
                                      ),
                                      style: const TextStyle(
                                          fontSize: 15.0, color: Colors.black),
                                      validator: (value) {
                                        if (value == null) {
                                          return 'Please select from date.';
                                        }
                                        return null;
                                      },
                                      onChanged: (value) =>
                                          _handleKeyPress(context, i, 2),
                                      format: format,
                                      onShowPicker:
                                          (context, currentValue) async {
                                        return await showDatePicker(
                                            helpText: 'Select From Date',
                                            context: context,
                                            firstDate: DateTime.now(),
                                            initialDate:
                                                currentValue ?? DateTime.now(),
                                            lastDate: DateTime(2100),
                                            builder: (c, a) {
                                              return Theme(
                                                data:
                                                    ThemeData.light().copyWith(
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
                                        _handleKeyPress(context, i, 3);
                                      }
                                    },
                                    child: DateTimeField(
                                      focusNode: focusNodes[i][3],
                                      controller: _catalogueEndDate[i],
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
                                        focusedErrorBorder: OutlineInputBorder(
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
                                        suffixIcon: Icon(Icons.calendar_month),
                                      ),
                                      style: const TextStyle(
                                          fontSize: 15.0, color: Colors.black),
                                      // validator: (value) {
                                      //   if (value == null) {
                                      //     return 'Please enter end date.';
                                      //   }
                                      //   return null;
                                      // },
                                      onChanged: (value) =>
                                          _handleKeyPress(context, i, 3),
                                      format: format,
                                      onShowPicker:
                                          (context, currentValue) async {
                                        return await showDatePicker(
                                            helpText: 'Select To Date',
                                            context: context,
                                            firstDate: DateTime.now(),
                                            initialDate:
                                                currentValue ?? DateTime.now(),
                                            lastDate: DateTime(2100),
                                            builder: (c, a) {
                                              return Theme(
                                                data:
                                                    ThemeData.light().copyWith(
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
                                        backgroundColor: catalogueData[i]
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
                                      child: Text(catalogueData[i]
                                              ['documentName'] ??
                                          'Browse'),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Center(
                                    child: IconButton(
                                      onPressed: catalogueData[i]['status'] ==
                                              'NEW'
                                          ? () async {
                                              await deletecatalogueDataByRow(i);
                                            }
                                          : null,
                                      icon: Icon(
                                        catalogueData[i]['status'] == 'NEW'
                                            ? Icons.delete_forever_outlined
                                            : catalogueData[i]['status'] ==
                                                    'UPLOAD_ERROR'
                                                ? Icons.error_rounded
                                                : Icons.check_circle,
                                        color: catalogueData[i]['status'] ==
                                                    'NEW' ||
                                                catalogueData[i]['status'] ==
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
                    if (_catalogueTitle.isNotEmpty) {
                      setState(() {
                        if (_formKey.currentState!.validate()) {
                          if (!checkForMediaPresence()) {
                            confirmationDialog();
                          } else {
                            CommonHelpers.showToast("Please select media",
                                gravity: ToastGravity.TOP);
                          }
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
