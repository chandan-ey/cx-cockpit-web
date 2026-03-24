import 'dart:convert';
import 'dart:developer';

import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Key;
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart' as intl;
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mime/mime.dart';

import '../../common/bottomBar.dart';
import '../../common/navigation/appbar.dart';
import '../../common/preview/popup_mobile_preview.dart';
import '../../common/preview/popup_web_preview.dart';
import '../../common/services/webStorage.dart';
import '../../common/validationDialogs.dart';
import '../../main.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';

class SurveyPopUpForm extends StatefulWidget {
  const SurveyPopUpForm({super.key});

  @override
  State<SurveyPopUpForm> createState() => SurveyPopUpFormState();
}

class SurveyPopUpFormState extends State<SurveyPopUpForm> {
  final format = intl.DateFormat("dd-MM-yyyy hh:mm a");
  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());
  String? imageNameForApp,
      imageNameForWeb,
      mimeTypeForApp,
      mimeTypeForWeb,
      base64StringForApp,
      base64StringForWeb;
  final _geographyScrollController = ScrollController();
  final _personaScrollController = ScrollController();
  List<String> selectedZones = [], selectedStates = [], selectedDistricts = [];
  bool personaSelectedFlag = false,
      stateDropdownEnabled = false,
      districtDropdownEnabled = false;
  String qparams = '';
  Uint8List? fileReadStreamApp, fileReadStreamWeb;
  int delayTimeInMinutes = 0;
  List<DropdownItem<String>> zonesList = [],
      statesList = [],
      districtsList = [];
  final _zonesMultiDropdownController = MultiSelectController<String>(),
      _statesMultiDropdownController = MultiSelectController<String>(),
      _districtsMultiDropdownController = MultiSelectController<String>();
  List personaList = [];
  int _noOfButtons = 1;
  int totalNumberOfButtons = 4;
  List<DropdownMenuItem<int>> noOfButtonsList = [];
  final WebStorage webStorage = WebStorage();
  final TextEditingController _campaignName = TextEditingController();
  final TextEditingController _startDateTime = TextEditingController();
  final TextEditingController _endDateTime = TextEditingController();
  final TextEditingController _popUpText = TextEditingController();
  final TextEditingController _popUpTitle = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<TextEditingController> _buttonTexts = [];
  List buttonsList = [];
  bool _campaignNameError = false,
      _startDateError = false,
      _endDateError = false,
      _popUpTextError = false,
      _popUpTitleError = false;
  List<bool> _buttonTextError = [];

  bool zoneSelectAllCheckedValue = false,
      stateSelectAllCheckedValue = false,
      districtSelectAllCheckedValue = false;

  List<String> zoneSelectAll = [], stateSelectAll = [], districtSelectAll = [];

  DateTime? startDateAndTime, endDateAndTime;

  Future getImage(context, type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'png',
      ],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      throw Exception('No files picked or file picker was canceled');
    }

    final file = result.files.first;
    final filePath = file.name;
    setState(() {
      if (type == 'app') {
        imageNameForApp = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        mimeTypeForApp = contentType!.mimeType;
        fileReadStreamApp = file.bytes;
        base64StringForApp = base64Encode(file.bytes as List<int>);
        log('fileReadStreamApp $fileReadStreamApp');
      } else {
        imageNameForWeb = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        mimeTypeForWeb = contentType!.mimeType;
        fileReadStreamWeb = file.bytes;
        base64StringForWeb = base64Encode(file.bytes as List<int>);
        log('fileReadStreamWeb $fileReadStreamWeb');
      }
    });
  }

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
    personaList.clear();
    _zonesMultiDropdownController.dispose();
    _statesMultiDropdownController.dispose();
    _districtsMultiDropdownController.dispose();
    _geographyScrollController.dispose();
    _personaScrollController.dispose();
  }

  validateFields() {
    _formKey.currentState!.validate();
    _buttonTextError = [];
    setState(() {
      _campaignNameError = _campaignName.text.isEmpty;
      _startDateError = _startDateTime.text.isEmpty;
      _endDateError = _endDateTime.text.isEmpty;
      _popUpTextError = _popUpText.text.isEmpty ||
          _popUpText.text.length > SiteConfig.textInputMaxLength;
      _popUpTitleError = _popUpTitle.text.isEmpty;
      if (_buttonTexts.isNotEmpty) {
        for (var i = 0; i < _buttonTexts.length; i++) {
          _buttonTextError.add(_buttonTexts[i].text.isEmpty);
        }
      }
    });
    if (_campaignName.text.isNotEmpty &&
        _startDateTime.text.isNotEmpty &&
        _endDateTime.text.isNotEmpty &&
        _popUpText.text.isNotEmpty &&
        _popUpTitle.text.isNotEmpty &&
        _buttonTextError.every((element) => element == false) &&
        _formKey.currentState!.validate()) {
      return true;
    } else {
      return false;
    }
  }

  initializeData() async {
    for (var i = 0; i < _noOfButtons; i++) {
      buttonsList.add('');
      _buttonTexts.add(TextEditingController());
      _buttonTextError.add(false);
    }
    var userID = await webStorage.getUserId();
    if (userID != null) {
      await resetData();
      if (mounted) showLoaderDialog(context);
      await getOrderSettingsForApp();
      await getListOfZones();
      await getListOfPersona();
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) closeLoaderDialog(context);
      await prePopulateFromSF();
      setState(() {
        for (var i = 1; i <= totalNumberOfButtons; i++) {
          noOfButtonsList.add(DropdownMenuItem<int>(
            value: i,
            child: Text(
              i.toString(),
            ),
          ));
        }
      });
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
            if (data[i]["code"] == "POPUP_SURVEY_OPTIONS") {
              totalNumberOfButtons = int.parse(data[i]["name"].toString());
              print('totalNumberOfButtons $totalNumberOfButtons');
            }
          });
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  getListOfPersona() async {
    String appName =
        qparams.contains('udaanconnect') ? 'UDAAN_CONNECT' : 'UDAAN_PRO';
    var response =
        await _communicationService.getListOfPersonas(appName: appName);
    List dataList = response['dropdown'];
    if (dataList.isNotEmpty) {
      for (int i = 0; i < dataList.length; i++) {
        if (dataList[i]['name'] != null && dataList[i]['code'] != null) {
          personaList.add({
            'personaName':
                personaCapitalize(dataList[i]['name'].replaceAll('_', " ")),
            'personaVal': dataList[i]['code'],
            'personaFlag': false
          });
        }
      }
    }
    setState(() {});
  }

  String personaCapitalize(String s) {
    if (s.isNotEmpty) {
      return s[0].toUpperCase() + s.substring(1);
    } else {
      return s;
    }
  }

  Future<void> getListOfZones() async {
    final response = await _communicationService.getListOfZones();
    if (response != null) {
      if (response != null && response['zoneList'] != null) {
        setState(() {
          response['zoneList']
              .map((zone) =>
                  zonesList.add(DropdownItem(label: zone, value: zone)))
              .toList();
          _zonesMultiDropdownController.setItems(zonesList);
        });
      }
    }
  }

  getListOfStatesBasedOnZones(List<String> zones) async {
    showLoaderDialog(context);

    final response =
        await _communicationService.getListOfStatesBasedOnZones(zones);
    statesList.clear();
    if (response != null && response['stateList'] != null) {
      setState(() {
        response['stateList']
            .map((state) =>
                statesList.add(DropdownItem(label: state, value: state)))
            .toList();
        _statesMultiDropdownController.setItems(statesList);
      });
    } else {
      setState(() {
        _statesMultiDropdownController.setItems(statesList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) closeLoaderDialog(context);
  }

  getListOfDistrictsBasedOnState(
      List<String> zones, List<String> states) async {
    showLoaderDialog(context);
    final response = await _communicationService
        .getListOfDistrictBasedOnZonesStates(zones, states);
    districtsList.clear();
    if (response != null || response.isNotEmpty) {
      setState(() {
        for (int i = 0; i < response.length; i++) {
          districtsList
              .add(DropdownItem(label: response[i], value: response[i]));
        }
        _districtsMultiDropdownController.setItems(districtsList);
      });
    } else {
      setState(() {
        _districtsMultiDropdownController.setItems(districtsList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));

    if (mounted) closeLoaderDialog(context);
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
      selectedZones = [];
      selectedStates = [];
      selectedDistricts = [];
      _zonesMultiDropdownController.unselectWhere((selectedItems) => true);
      _statesMultiDropdownController.unselectWhere((selectedItems) => true);
      _districtsMultiDropdownController.unselectWhere((selectedItems) => true);
      for (var persona in personaList) {
        if (persona['personaFlag'] == true) {
          persona['personaFlag'] = false;
        }
      }
      _campaignName.text = '';
      _startDateTime.text = '';
      _endDateTime.text = '';
      startDateAndTime = null;
      endDateAndTime = null;
      imageNameForApp = null;
      imageNameForWeb = null;
      fileReadStreamApp = null;
      fileReadStreamWeb = null;
      _popUpTitle.text = '';
      _popUpText.text = '';
      buttonsList.clear();
      if (_buttonTexts.isNotEmpty) {
        for (var i = 0; i < _buttonTexts.length; i++) {
          _buttonTexts[i].text = '';
          buttonsList.add('');
        }
      }
    });
  }

  savePopUpInfo() async {
    if (selectedZones.isNotEmpty ||
        selectedStates.isNotEmpty ||
        selectedDistricts.isNotEmpty ||
        _campaignName.text != '' ||
        _startDateTime.text != '' ||
        _endDateTime.text != '' ||
        _popUpTitle.text != '' ||
        _popUpText.text != '' ||
        fileReadStreamApp != null ||
        _noOfButtons != 0 ||
        _buttonTexts.every((v) => v.text != '') ||
        buttonsList.isNotEmpty ||
        fileReadStreamWeb != null) {
      showLoaderDialog(context);
      Map popUpDataObj = {
        'selectedZones': selectedZones,
        'selectedStates': selectedStates,
        'selectedDistricts': selectedDistricts,
        'personaList': personaList,
        'campaignName': _campaignName.text,
        'startDateTime': _startDateTime.text,
        'endDateTime': _endDateTime.text,
        'popUpTitle': _popUpTitle.text,
        'popUpText': _popUpText.text,
        'noOfButtons': _noOfButtons,
        'buttonTexts': _buttonTexts.map((v) => v.text).toList(),
        'buttonList': buttonsList,
        'mobileAppImage': {
          'imageBytes': fileReadStreamApp,
          'imageNameForApp': imageNameForApp,
          'landingUrl': _popUpText.text,
        },
        'webAppImage': {
          'imageBytes': fileReadStreamWeb,
          'imageNameForWeb': imageNameForWeb,
        },
      };
      await webStorage.setCommunicationFromData(
          data: json.encode(popUpDataObj), name: "popUpDataObj");
      if (mounted) closeLoaderDialog(context);
    }
  }

  prePopulateFromSF() async {
    var storedData = await webStorage.getCommunicationFromData('popUpDataObj');
    Map popUpDataObj = {};
    if (storedData != null && storedData != '') {
      popUpDataObj = json.decode(storedData);
    }
    if (popUpDataObj.isNotEmpty) {
      final inputFormat = DateFormat("dd-MM-yyyy hh:mm a");
      await addZonesFromSF(popUpDataObj["selectedZones"]);

      await addStatesFromSF(popUpDataObj["selectedStates"]);

      await addDistrictsFromSF(popUpDataObj["selectedDistricts"]);
      setState(() {
        personaList = popUpDataObj["personaList"];
        _campaignName.text = popUpDataObj["campaignName"];
        _startDateTime.text = popUpDataObj["startDateTime"];
        _endDateTime.text = popUpDataObj["endDateTime"];

        if (popUpDataObj["startDateTime"] != "") {
          startDateAndTime = inputFormat.parse(popUpDataObj["startDateTime"]);
        }
        if (popUpDataObj["endDateTime"] != "") {
          endDateAndTime = inputFormat.parse(popUpDataObj["endDateTime"]);
        }

        _popUpTitle.text = popUpDataObj["popUpTitle"];
        _popUpText.text = popUpDataObj["popUpText"];
        _noOfButtons = popUpDataObj["noOfButtons"];
        buttonsList.clear();
        buttonsList.addAll(popUpDataObj["buttonList"]);
        _buttonTexts.clear();
        _buttonTextError.clear();
        for (var i = 0; i < _noOfButtons; i++) {
          _buttonTexts
              .add(TextEditingController(text: popUpDataObj["buttonTexts"][i]));
          _buttonTextError.add(false);
        }
        if (popUpDataObj["mobileAppImage"] != null) {
          if (popUpDataObj["mobileAppImage"]["imageBytes"] != null) {
            fileReadStreamApp =
                _getImageBinary(popUpDataObj["mobileAppImage"]["imageBytes"]);
            // base64StringForApp =
            //     base64Encode(popUpDataObj["mobileAppImage"]["imageBytes"]);
          }
          imageNameForApp = popUpDataObj["mobileAppImage"]["imageNameForApp"];
          // _popUpText.text = popUpDataObj["mobileAppImage"]["landingUrl"] ?? '';
        }
        if (popUpDataObj["webAppImage"] != null) {
          if (popUpDataObj["webAppImage"]["imageBytes"] != null) {
            fileReadStreamWeb =
                _getImageBinary(popUpDataObj["webAppImage"]["imageBytes"]);
            // base64StringForWeb =
            //     base64Encode(popUpDataObj["webAppImage"]["imageBytes"]);
          }
          imageNameForWeb = popUpDataObj["webAppImage"]["imageNameForWeb"];
        }
      });
    }
  }

  addZonesFromSF(selectedZonesFromSF) async {
    for (int i = 0; i < selectedZonesFromSF.length; i++) {
      selectedZones.add(selectedZonesFromSF[i]);
    }
    if (selectedZones.isNotEmpty) {
      _zonesMultiDropdownController.selectWhere((zonesList) {
        for (int i = 0; i < selectedZonesFromSF.length; i++) {
          if (zonesList.value == selectedZonesFromSF[i]) {
            return true;
          }
        }
        return false;
      });

      if (selectedZones.length == zonesList.length) {
        zoneSelectAllCheckedValue = true;
      } else {
        zoneSelectAllCheckedValue = false;
      }
      await getListOfStatesBasedOnZones(selectedZones);
      stateDropdownEnabled = true;
    }
  }

  addStatesFromSF(selectedStatesFromSF) async {
    for (int i = 0; i < selectedStatesFromSF.length; i++) {
      selectedStates.add(selectedStatesFromSF[i]);
    }

    if (selectedStates.isNotEmpty) {
      _statesMultiDropdownController.selectWhere((statesList) {
        for (int i = 0; i < selectedStatesFromSF.length; i++) {
          if (statesList.value == selectedStatesFromSF[i]) {
            return true;
          }
        }
        return false;
      });
      if (selectedStates.length == statesList.length) {
        stateSelectAllCheckedValue = true;
      } else {
        stateSelectAllCheckedValue = false;
      }
      await getListOfDistrictsBasedOnState(selectedZones, selectedStates);
      districtDropdownEnabled = true;
    }
  }

  addDistrictsFromSF(selectedDistrictsFromSF) async {
    for (int i = 0; i < selectedDistrictsFromSF.length; i++) {
      selectedDistricts.add(selectedDistrictsFromSF[i]);
    }
    if (selectedDistricts.isNotEmpty) {
      _districtsMultiDropdownController.selectWhere((districtsList) {
        for (int i = 0; i < selectedDistrictsFromSF.length; i++) {
          if (districtsList.value == selectedDistrictsFromSF[i]) {
            return true;
          }
        }
        return false;
      });
      if (selectedDistricts.length == districtsList.length) {
        districtSelectAllCheckedValue = true;
      } else {
        districtSelectAllCheckedValue = false;
      }
    }
  }

  Uint8List _getImageBinary(dynamicList) {
    List<int> intList =
        dynamicList.cast<int>().toList(); //This is the magical line.
    Uint8List data = Uint8List.fromList(intList);
    return data;
  }

  confirmationDialog() async {
    List personaSelectedList =
        personaList.where((element) => element['personaFlag'] == true).toList();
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
                  "Confirm Campaign",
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
                const Text('You are about to schedule a Pop Up Surveys for :'),
                const SizedBox(
                  height: 20,
                ),
                Text('Campaign : ${_campaignName.text}'),
                const SizedBox(
                  height: 10,
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Persona : '),
                  Expanded(
                    child: Text(
                      personaSelectedList
                          .map((e) => e['personaName'] as String)
                          .join(', '),
                      softWrap: true,
                    ),
                  ),
                ]),
                const SizedBox(
                  height: 20,
                ),
                if (selectedZones.isNotEmpty) ...[
                  Row(
                    children: [
                      const Text('Zone : '),
                      if (selectedZones.length == 1) ...[
                        Text(selectedZones.join('')),
                      ] else ...[
                        const Text('Multiple'),
                      ]
                    ],
                  ),
                ],
                const SizedBox(
                  height: 10,
                ),
                if (selectedStates.isNotEmpty) ...[
                  Row(
                    children: [
                      const Text('State : '),
                      if (selectedStates.length == 1) ...[
                        Text(selectedStates.join('')),
                      ] else ...[
                        const Text('Multiple'),
                      ]
                    ],
                  ),
                ],
                const SizedBox(
                  height: 10,
                ),
                if (selectedDistricts.isNotEmpty) ...[
                  Row(
                    children: [
                      const Text('District : '),
                      if (selectedDistricts.length == 1) ...[
                        Text(selectedDistricts.join('')),
                      ] else ...[
                        const Text('Multiple'),
                      ]
                    ],
                  ),
                ],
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
                  submitSurveyPopUpDetails();
                  await webStorage.deleteDataByKey('popUpDataObj');
                },
                child: const Text('Confirm'),
              ),
            ),
          ],
        );
      },
    );
  }

  submitSurveyPopUpDetails() async {
    closeLoaderDialog(context);
    showLoaderDialog(context);
    List personaSelectedList = [];
    List tempPersonaList =
        personaList.where((element) => element['personaFlag'] == true).toList();
    for (var i = 0; i < tempPersonaList.length; i++) {
      personaSelectedList.add(tempPersonaList[i]['personaVal']);
    }
    Map requestBody = {};
    Map answersList = {};
    for (int i = 0; i < _noOfButtons; i++) {
      answersList['o${i + 1}'] = _buttonTexts[i].text;
    }
    print('answersList $answersList');
    if (qparams.contains('udaanconnect')) {
      requestBody = {
        "message": [
          {
            "eventName": _campaignName.text,
            "messageType": "POP_UP_SURVEYS",
            "informationType": "POP_UP_SURVEYS",
            "imageContentValue": base64StringForApp,
            "mediaType": mimeTypeForApp,
            //"messageText": _popUpText.text != '' ? _popUpText.text : null,
            "appName": "UDAAN_CONNECT",
            "userSurvey": {
              "surveyTitle": _popUpTitle.text,
              "surveyQuestionDetails": [
                {
                  "questionText": _popUpText.text,
                  "answerOptions": answersList,
                }
              ]
            },
          }
        ],
        "notificationType": "User_Communication",
        "persona": personaSelectedList,
        "assignedBy": await webStorage.getUserId(),
        "zoneRegion": {
          "regionName": "ZONE_LEVEL",
          "regionValue": selectedZones,
        },
        "stateRegion": {
          "regionName": "STATE_LEVEL",
          "regionValue": selectedStates,
        },
        "districtRegion": {
          "regionName": "DISTRICT_LEVEL",
          "regionValue": selectedDistricts,
        },
        "activeFrom": _startDateTime.text,
        "activeTo": _endDateTime.text
      };
    } else {
      requestBody = {
        "message": [
          {
            "eventName": _campaignName.text,
            "messageType": "POP_UP_SURVEYS",
            "informationType": "POP_UP_SURVEYS",
            "imageContentValue": base64StringForApp,
            "mediaType": mimeTypeForApp,
            //"messageText": _popUpText.text != '' ? _popUpText.text : null,
            "appName": "UDAAN_PRO",
            "userSurvey": {
              "surveyTitle": _popUpTitle.text,
              "surveyQuestionDetails": [
                {
                  "questionText": _popUpText.text,
                  "answerOptions": answersList,
                }
              ]
            },
          }
        ],
        "notificationType": "User_Communication",
        "persona": personaSelectedList,
        "assignedBy": await webStorage.getUserId(),
        "zoneRegion": {
          "regionName": "ZONE_LEVEL",
          "regionValue": selectedZones,
        },
        "stateRegion": {
          "regionName": "STATE_LEVEL",
          "regionValue": selectedStates,
        },
        "districtRegion": {
          "regionName": "DISTRICT_LEVEL",
          "regionValue": selectedDistricts,
        },
        "activeFrom": _startDateTime.text,
        "activeTo": _endDateTime.text
      };
    }
    if (requestBody.isNotEmpty) {
      log('requestBody ${jsonEncode(requestBody)}');
      bool resonse =
          await _communicationService.submitCommunicationForApps(requestBody);
      if (resonse && context.mounted) {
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
                  type: 'success',
                  text: 'Pop Up Survey Scheduled Successfully.',
                  desc: '',
                  route: '/notifications/dashboard',
                ),
              );
            },
          );
        }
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
                  text: 'Pop Up Survey Scheduling Failed.',
                  desc: 'Please try again after some time.',
                  route: '',
                ),
              );
            },
          );
        }
      }
    }
  }

  checkForMediaPresence() {
    if (qparams.contains('udaanconnect')) {
      if (base64StringForWeb == null && base64StringForApp == null) {
        return false;
      } else {
        return true;
      }
    } else {
      if (base64StringForApp == null) {
        return false;
      } else {
        return true;
      }
    }
  }

  timeValidation() {
    DateTime now = DateTime.now();
    intl.DateFormat format = intl.DateFormat("dd-MM-yyyy hh:mm a");
    String formattedCurrentDateTime = format.format(now);
    DateTime startDateTime =
        intl.DateFormat('dd-MM-yyyy hh:mm a').parse(_startDateTime.text);
    String formattedStartDateTime = format.format(startDateTime);
    DateTime date1 = format.parse(formattedCurrentDateTime);
    DateTime date2 = format.parse(formattedStartDateTime);
    Duration difference = date2.difference(date1);
    int minutesDifference = difference.inMinutes;
    if (minutesDifference <= delayTimeInMinutes) {
      return false;
    } else {
      return true;
    }
  }

  final Map<String, String> parentMap = {
    'DEALER_STAFF': 'DEALER',
    'SP_STAFF': 'SP',
  };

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
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.max,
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
                                foregroundColor: Colors.grey[300],
                              ),
                              onPressed: () async {
                                await savePopUpInfo();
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
                                await savePopUpInfo();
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
                                await savePopUpInfo();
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
                                    'Pop Up',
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
                                    Icons.wysiwyg_rounded,
                                    size: 30,
                                    color: SiteTheme.primaryBtnColor,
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
                                await savePopUpInfo();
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
                                await savePopUpInfo();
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
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: Colors.grey, width: 2),
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(5.0)),
                                color: Colors.white,
                              ),
                              child: Scrollbar(
                                thickness: 3,
                                controller:
                                    _geographyScrollController, // <---- Here, the controller
                                thumbVisibility: true, // <---- Required
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 300,
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        child: const Text('Geography'),
                                      ),
                                      Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        width: 300,
                                        child: zonesList.isEmpty
                                            ? MultiDropdown(
                                                items: zonesList,
                                                enabled: true,
                                                searchEnabled: true,
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select States',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : MultiDropdown(
                                                items: zonesList,
                                                controller:
                                                    _zonesMultiDropdownController,
                                                enabled: true,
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
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select Zones',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                                dropdownDecoration:
                                                    DropdownDecoration(
                                                  elevation: 3,
                                                  maxHeight: 350,
                                                  header: CheckboxListTile(
                                                    tileColor:
                                                        zoneSelectAllCheckedValue
                                                            ? Colors
                                                                .grey.shade400
                                                            : Colors.white,
                                                    dense: true,
                                                    overlayColor:
                                                        WidgetStateColor
                                                            .transparent,
                                                    side: const BorderSide(
                                                        color:
                                                            Colors.transparent),
                                                    activeColor:
                                                        Colors.transparent,
                                                    fillColor: WidgetStateColor
                                                        .resolveWith((states) {
                                                      if (states.contains(
                                                          WidgetState
                                                              .selected)) {
                                                        return SiteTheme
                                                            .primaryBtnColor;
                                                      }
                                                      return Colors.transparent;
                                                    }),
                                                    title: const Text(
                                                      "Select All",
                                                      style: TextStyle(
                                                          fontSize: 14),
                                                    ),
                                                    value:
                                                        zoneSelectAllCheckedValue,
                                                    contentPadding:
                                                        const EdgeInsets.only(
                                                            left: 18,
                                                            right: 20),
                                                    onChanged: (newValue) {
                                                      setState(() {
                                                        zoneSelectAllCheckedValue =
                                                            newValue!;
                                                      });
                                                      if (zoneSelectAllCheckedValue) {
                                                        _zonesMultiDropdownController
                                                            .selectAll();
                                                      } else {
                                                        _zonesMultiDropdownController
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
                                                    color: SiteTheme
                                                        .primaryBtnColor,
                                                  ),
                                                  disabledIcon: Icon(
                                                    Icons.lock,
                                                    color: Colors.grey.shade300,
                                                  ),
                                                ),
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.isEmpty) {
                                                    return 'Please select a zone';
                                                  }
                                                  if (selectedZones
                                                      .isNotEmpty) {
                                                    return null;
                                                  }
                                                  return null;
                                                },
                                                onSelectionChange:
                                                    (selectedItems) {
                                                  debugPrint(
                                                      "OnZoneSelectionChange: $selectedItems");
                                                  _formKey.currentState!
                                                      .validate();
                                                  if (!zoneSelectAllCheckedValue &&
                                                      selectedItems.length ==
                                                          zonesList.length) {
                                                    setState(() {
                                                      zoneSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  } else if (zoneSelectAllCheckedValue &&
                                                      selectedItems.length <
                                                          zonesList.length) {
                                                    setState(() {
                                                      zoneSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  }
                                                  selectedZones = selectedItems;
                                                  if (selectedZones
                                                      .isNotEmpty) {
                                                    getListOfStatesBasedOnZones(
                                                        selectedZones);
                                                    stateDropdownEnabled = true;
                                                  } else {
                                                    setState(() {
                                                      _statesMultiDropdownController
                                                          .clearAll();
                                                      stateDropdownEnabled =
                                                          false;
                                                    });
                                                  }
                                                },
                                              ),
                                      ),
                                      const SizedBox(
                                        width: 60,
                                      ),
                                      Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        width: 300,
                                        child: statesList.isEmpty
                                            ? MultiDropdown(
                                                items: statesList,
                                                enabled: stateDropdownEnabled,
                                                searchEnabled: true,
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select States',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : MultiDropdown(
                                                items: statesList,
                                                controller:
                                                    _statesMultiDropdownController,
                                                enabled: stateDropdownEnabled,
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
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select States',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                                dropdownDecoration:
                                                    DropdownDecoration(
                                                  elevation: 3,
                                                  maxHeight: 350,
                                                  header: CheckboxListTile(
                                                    tileColor:
                                                        stateSelectAllCheckedValue
                                                            ? Colors
                                                                .grey.shade400
                                                            : Colors.white,
                                                    dense: true,
                                                    overlayColor:
                                                        WidgetStateColor
                                                            .transparent,
                                                    side: const BorderSide(
                                                        color:
                                                            Colors.transparent),
                                                    activeColor:
                                                        Colors.transparent,
                                                    fillColor: WidgetStateColor
                                                        .resolveWith((states) {
                                                      if (states.contains(
                                                          WidgetState
                                                              .selected)) {
                                                        return SiteTheme
                                                            .primaryBtnColor;
                                                      }
                                                      return Colors.transparent;
                                                    }),
                                                    title: const Text(
                                                      "Select All",
                                                      style: TextStyle(
                                                          fontSize: 14),
                                                    ),
                                                    value:
                                                        stateSelectAllCheckedValue,
                                                    contentPadding:
                                                        const EdgeInsets.only(
                                                            left: 18,
                                                            right: 20),
                                                    onChanged: (newValue) {
                                                      setState(() {
                                                        stateSelectAllCheckedValue =
                                                            newValue!;
                                                      });
                                                      debugPrint('');
                                                      if (stateSelectAllCheckedValue) {
                                                        _statesMultiDropdownController
                                                            .selectAll();
                                                      } else {
                                                        _statesMultiDropdownController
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
                                                    color: SiteTheme
                                                        .primaryBtnColor,
                                                  ),
                                                  disabledIcon: Icon(
                                                    Icons.lock,
                                                    color: Colors.grey.shade300,
                                                  ),
                                                ),
                                                validator: (value) {
                                                  if (value == null ||
                                                      value.isEmpty) {
                                                    return 'Please select a state';
                                                  }
                                                  return null;
                                                },
                                                onSelectionChange:
                                                    (selectedItems) async {
                                                  _formKey.currentState!
                                                      .validate();
                                                  debugPrint(
                                                      "OnStateSelectionChange: $selectedItems");
                                                  debugPrint('');
                                                  if (!stateSelectAllCheckedValue &&
                                                      selectedItems.length ==
                                                          statesList.length) {
                                                    setState(() {
                                                      stateSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  } else if (stateSelectAllCheckedValue &&
                                                      selectedItems.length <
                                                          statesList.length) {
                                                    setState(() {
                                                      stateSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  }
                                                  debugPrint('');
                                                  selectedStates =
                                                      selectedItems;
                                                  debugPrint('');
                                                  if (selectedStates
                                                      .isNotEmpty) {
                                                    await getListOfDistrictsBasedOnState(
                                                        selectedZones,
                                                        selectedStates);
                                                    districtDropdownEnabled =
                                                        true;
                                                  } else {
                                                    setState(() {
                                                      _districtsMultiDropdownController
                                                          .clearAll();
                                                      districtDropdownEnabled =
                                                          false;
                                                    });
                                                  }
                                                },
                                              ),
                                      ),
                                      const SizedBox(
                                        width: 60,
                                      ),
                                      Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        width: 300,
                                        child: districtsList.isEmpty
                                            ? MultiDropdown(
                                                items: districtsList,
                                                enabled:
                                                    districtDropdownEnabled,
                                                searchEnabled: true,
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select Districts',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : MultiDropdown(
                                                items: districtsList,
                                                enabled:
                                                    districtDropdownEnabled,
                                                controller:
                                                    _districtsMultiDropdownController,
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
                                                fieldDecoration:
                                                    FieldDecoration(
                                                  hintText: 'Select Districts',
                                                  borderRadius: 2,
                                                  hintStyle: const TextStyle(
                                                    color: Colors.black87,
                                                  ),
                                                  showClearIcon: false,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                                dropdownDecoration:
                                                    DropdownDecoration(
                                                  elevation: 3,
                                                  maxHeight: 350,
                                                  header: CheckboxListTile(
                                                    tileColor:
                                                        districtSelectAllCheckedValue
                                                            ? Colors
                                                                .grey.shade400
                                                            : Colors.white,
                                                    dense: true,
                                                    overlayColor:
                                                        WidgetStateColor
                                                            .transparent,
                                                    side: const BorderSide(
                                                        color:
                                                            Colors.transparent),
                                                    activeColor:
                                                        Colors.transparent,
                                                    fillColor: WidgetStateColor
                                                        .resolveWith((states) {
                                                      if (states.contains(
                                                          WidgetState
                                                              .selected)) {
                                                        return SiteTheme
                                                            .primaryBtnColor;
                                                      }
                                                      return Colors.transparent;
                                                    }),
                                                    title: const Text(
                                                      "Select All",
                                                      style: TextStyle(
                                                          fontSize: 14),
                                                    ),
                                                    value:
                                                        districtSelectAllCheckedValue,
                                                    contentPadding:
                                                        const EdgeInsets.only(
                                                            left: 18,
                                                            right: 20),
                                                    onChanged: (newValue) {
                                                      setState(() {
                                                        districtSelectAllCheckedValue =
                                                            newValue!;
                                                      });
                                                      if (districtSelectAllCheckedValue) {
                                                        _districtsMultiDropdownController
                                                            .selectAll();
                                                      } else {
                                                        _districtsMultiDropdownController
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
                                                    color: SiteTheme
                                                        .primaryBtnColor,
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
                                                  _formKey.currentState!
                                                      .validate();
                                                  debugPrint(
                                                      "OnSelectionChange: $selectedItems");

                                                  if (!districtSelectAllCheckedValue &&
                                                      selectedItems.length ==
                                                          districtsList
                                                              .length) {
                                                    setState(() {
                                                      districtSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  } else if (districtSelectAllCheckedValue &&
                                                      selectedItems.length <
                                                          districtsList
                                                              .length) {
                                                    setState(() {
                                                      districtSelectAllCheckedValue =
                                                          false;
                                                    });
                                                  }
                                                  selectedDistricts =
                                                      selectedItems;
                                                },
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 25,
                            ),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: Colors.grey, width: 2),
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(5.0)),
                                color: Colors.white,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (personaList.isNotEmpty)
                                    Scrollbar(
                                      thickness: 3,
                                      controller:
                                          _personaScrollController, // <---- Here, the controller
                                      thumbVisibility: true, // <---- Required
                                      child: SizedBox(
                                        // SingleChildScrollView(
                                        //   scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            Container(
                                              margin: const EdgeInsets.only(
                                                  bottom: 10),
                                              width: 300,
                                              child: const Text('Persona'),
                                            ),
                                            Expanded(
                                              child: Wrap(
                                                spacing: 60.0,
                                                runSpacing: 8.0,
                                                children: [
                                                  for (var i = 0;
                                                      i < personaList.length;
                                                      i++) ...[
                                                    Container(
                                                      margin:
                                                          const EdgeInsets.only(
                                                              bottom: 10),
                                                      width: 300,
                                                      decoration: BoxDecoration(
                                                        border: Border.all(
                                                          color: Colors.grey,
                                                          width: 1,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(5),
                                                      ),
                                                      child: CheckboxListTile(
                                                        activeColor: SiteTheme
                                                            .primaryBtnColor,
                                                        title: Text(personaList[
                                                            i]['personaName']),
                                                        value: personaList[i]
                                                            ['personaFlag'],
                                                        controlAffinity:
                                                            ListTileControlAffinity
                                                                .leading,
                                                        onChanged: personaList[
                                                                        i][
                                                                    'personaVal'] ==
                                                                'INFLUENCER'
                                                            ? null
                                                            : (bool? newValue) {
                                                                if (newValue ==
                                                                    null)
                                                                  return;

                                                                setState(() {
                                                                  personaSelectedFlag =
                                                                      false;

                                                                  final currentPersona =
                                                                      personaList[
                                                                              i]
                                                                          [
                                                                          'personaVal'];
                                                                  personaList[i]
                                                                          [
                                                                          'personaFlag'] =
                                                                      newValue;

                                                                  // ✅ If STAFF is selected → auto select its PARENT
                                                                  if (newValue ==
                                                                          true &&
                                                                      parentMap
                                                                          .containsKey(
                                                                              currentPersona)) {
                                                                    final parentVal =
                                                                        parentMap[
                                                                            currentPersona];

                                                                    final parentIndex =
                                                                        personaList
                                                                            .indexWhere(
                                                                      (e) =>
                                                                          e['personaVal'] ==
                                                                          parentVal,
                                                                    );

                                                                    if (parentIndex !=
                                                                        -1) {
                                                                      personaList[parentIndex]
                                                                              [
                                                                              'personaFlag'] =
                                                                          true;
                                                                    }
                                                                  }

                                                                  // ✅ If PARENT is unchecked → auto uncheck its STAFF
                                                                  if (newValue ==
                                                                      false) {
                                                                    parentMap.forEach(
                                                                        (staff,
                                                                            parent) {
                                                                      if (parent ==
                                                                          currentPersona) {
                                                                        final staffIndex =
                                                                            personaList.indexWhere(
                                                                          (e) =>
                                                                              e['personaVal'] ==
                                                                              staff,
                                                                        );

                                                                        if (staffIndex !=
                                                                            -1) {
                                                                          personaList[staffIndex]['personaFlag'] =
                                                                              false;
                                                                        }
                                                                      }
                                                                    });
                                                                  }
                                                                });
                                                              },
                                                      ),
                                                    )
                                                  ]
                                                ],
                                              ),
                                            )
                                          ],
                                        ),
                                      ),
                                    ),
                                  Visibility(
                                    visible: personaSelectedFlag,
                                    child: Column(
                                      children: [
                                        const SizedBox(
                                          height: 10,
                                        ),
                                        Text(
                                          'Please select atleast one or more persona',
                                          style: TextStyle(
                                            color: Colors.red[900],
                                            height: 2,
                                            fontSize: 11.5,
                                            letterSpacing: 0.5,
                                          ),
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
                                                    color: Colors.red),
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Container(
                                  width:
                                      MediaQuery.of(context).size.width * 0.45,
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Colors.grey, width: 2),
                                    borderRadius: const BorderRadius.all(
                                      Radius.circular(5.0),
                                    ),
                                    color: Colors.white,
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(
                                            0, 10, 0, 10),
                                        child: Row(
                                          children: [
                                            const Expanded(
                                              flex: 3,
                                              child: Row(
                                                children: [
                                                  Text(
                                                    'Pop Up Title  ',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      letterSpacing: 0.15,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                  Text(
                                                    '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: 60,
                                            ),
                                            Expanded(
                                              flex: 5,
                                              child: TextFormField(
                                                controller: _popUpTitle,
                                                maxLines: 2,
                                                maxLength: 80,
                                                decoration: InputDecoration(
                                                  errorText: _popUpTitleError
                                                      ? 'Please enter pop up title.'
                                                      : null,
                                                  disabledBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  border:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  focusedErrorBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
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
                                                  errorBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                          vertical: 16.0,
                                                          horizontal: 10.0),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                  hintText: '',
                                                ),
                                                style: const TextStyle(
                                                    fontSize: 18.0,
                                                    color: Colors.black),
                                                // validator: (value) {
                                                //   if (value!.isEmpty) {
                                                //     return 'Please enter pop up title.';
                                                //   }
                                                //   return null;
                                                // },
                                                onChanged: (value) {
                                                  if (value.isNotEmpty) {
                                                    setState(() {
                                                      _popUpTitleError = false;
                                                    });
                                                  }
                                                },
                                              ),
                                            ),
                                            // Expanded(
                                            //   flex: 5,
                                            //   child: ElevatedButton(
                                            //     style: ElevatedButton.styleFrom(
                                            //       backgroundColor:
                                            //           imageNameForApp != null
                                            //               ? SiteTheme
                                            //                   .primaryBtnColor
                                            //               : Colors.grey,
                                            //       shape:
                                            //           const RoundedRectangleBorder(
                                            //         borderRadius:
                                            //             BorderRadius.all(
                                            //           Radius.circular(2),
                                            //         ),
                                            //       ),
                                            //       foregroundColor: Colors.white,
                                            //     ),
                                            //     onPressed: () async {
                                            //       getImage(context, 'app');
                                            //     },
                                            //     child: Text(imageNameForApp ??
                                            //         'Browse'),
                                            //   ),
                                            // ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(
                                            0, 10, 0, 10),
                                        child: Row(
                                          children: [
                                            const Expanded(
                                              flex: 3,
                                              child: Row(
                                                children: [
                                                  Text(
                                                    'Pop Up Text  ',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      letterSpacing: 0.15,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                  Text(
                                                    '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: 60,
                                            ),
                                            Expanded(
                                              flex: 5,
                                              child: TextFormField(
                                                controller: _popUpText,
                                                maxLines: 2,
                                                maxLength: SiteConfig
                                                    .textInputMaxLength,
                                                decoration: InputDecoration(
                                                  errorText: _popUpTextError
                                                      ? _popUpText.text.length >
                                                              SiteConfig
                                                                  .textInputMaxLength
                                                          ? 'Maximum length is ${SiteConfig.textInputMaxLength} characters'
                                                          : 'Please enter pop up text.'
                                                      : null,
                                                  disabledBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  border:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  focusedErrorBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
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
                                                  errorBorder:
                                                      const OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                          vertical: 16.0,
                                                          horizontal: 10.0),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                  hintText: '',
                                                ),
                                                style: const TextStyle(
                                                    fontSize: 18.0,
                                                    color: Colors.black),
                                                // validator: (value) {
                                                //   if (value!.isEmpty) {
                                                //     return 'Please enter pop up text.';
                                                //   }
                                                //   return null;
                                                // },
                                                onChanged: (value) {
                                                  if (value.isNotEmpty) {
                                                    setState(() {
                                                      _popUpTextError = false;
                                                    });
                                                  }
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(
                                            0, 10, 0, 10),
                                        child: Row(
                                          children: [
                                            const Expanded(
                                              flex: 3,
                                              child: Row(
                                                children: [
                                                  Text(
                                                    'No. Of Buttons',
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
                                              width: 60,
                                            ),
                                            Expanded(
                                              flex: 5,
                                              child:
                                                  DropdownButtonFormField<int>(
                                                value: _noOfButtons,
                                                items: noOfButtonsList,
                                                onChanged: (int? value) {
                                                  setState(() {
                                                    _noOfButtons = 0;
                                                    buttonsList = [];
                                                    _buttonTexts = [];
                                                    _buttonTextError = [];
                                                  });
                                                  setState(() {
                                                    _noOfButtons = value!;
                                                    for (var i = 0;
                                                        i < _noOfButtons;
                                                        i++) {
                                                      buttonsList.add('');
                                                      _buttonTexts.add(
                                                          TextEditingController());
                                                      _buttonTextError
                                                          .add(false);
                                                    }
                                                  });
                                                },
                                                decoration:
                                                    const InputDecoration(
                                                  disabledBorder:
                                                      OutlineInputBorder(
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
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                        color: Colors.black),
                                                  ),
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                          vertical: 16.0,
                                                          horizontal: 10.0),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                  hintText: '',
                                                ),
                                                style: const TextStyle(
                                                    fontSize: 18.0,
                                                    color: Colors.black),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.fromLTRB(
                                            0, 10, 0, 10),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Row(
                                                children: [
                                                  const Text(
                                                    'Upload Image ',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      letterSpacing: 0.15,
                                                      color: Colors.black,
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
                                                                maxWidth: 300),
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
                                                              'Recommended Image Dimension:',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            Text(
                                                              '\u2022 Width: 500 px',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            Text(
                                                              '\u2022 Height: 500 px',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            Text(
                                                              '\u2022 Width : Height = 1:1',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            SizedBox(
                                                              height: 20,
                                                            ),
                                                            Text(
                                                              'Recommended Image Formats:',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            Text(
                                                              '\u2022 JPEG, JPG, PNG  or GIF',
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
                                              width: 60,
                                            ),
                                            Expanded(
                                              flex: 5,
                                              child: ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      imageNameForApp != null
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
                                                  getImage(context, 'app');
                                                },
                                                child: Text(imageNameForApp ??
                                                    'Browse'),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_noOfButtons != 0)
                                  Container(
                                    width: MediaQuery.of(context).size.width *
                                        0.45,
                                    padding: const EdgeInsets.all(15),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey, width: 2),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(5.0),
                                      ),
                                      color: Colors.white,
                                    ),
                                    child: Column(
                                      children: [
                                        for (var i = 0;
                                            i < _noOfButtons;
                                            i++) ...[
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(
                                                0, 10, 0, 10),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  flex: 3,
                                                  child: Row(
                                                    children: [
                                                      Text(
                                                        'Button ${i + 1} Text ',
                                                        style: const TextStyle(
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
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: 60,
                                                ),
                                                Expanded(
                                                  flex: 5,
                                                  child: TextFormField(
                                                    controller: _buttonTexts[i],
                                                    maxLength: SiteConfig
                                                        .textInputMaxLength,
                                                    maxLengthEnforcement:
                                                        MaxLengthEnforcement
                                                            .enforced,
                                                    decoration: InputDecoration(
                                                      counterText: '',
                                                      errorText: _buttonTextError[
                                                              i]
                                                          ? 'Please enter button text.'
                                                          : null,
                                                      disabledBorder:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      border:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      focusedErrorBorder:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      focusedBorder:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      enabledBorder:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      errorBorder:
                                                          const OutlineInputBorder(
                                                        borderSide: BorderSide(
                                                            color:
                                                                Colors.black),
                                                      ),
                                                      contentPadding:
                                                          const EdgeInsets
                                                              .symmetric(
                                                              vertical: 16.0,
                                                              horizontal: 10.0),
                                                      filled: true,
                                                      fillColor: Colors.white,
                                                      hintText: '',
                                                    ),
                                                    style: const TextStyle(
                                                        fontSize: 18.0,
                                                        color: Colors.black),
                                                    onChanged: (value) {
                                                      setState(() {
                                                        buttonsList[i] = '';
                                                        _buttonTextError[i] =
                                                            false;
                                                        buttonsList[i] = value;
                                                      });
                                                    },
                                                    // validator: (value) {
                                                    //   if (value == '') {
                                                    //     return 'Please enter button text.';
                                                    //   }
                                                    //   return null;
                                                    // },
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(
                              width: 100,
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
                            //       setState(() {
                            //         // _formKey.currentState!.reset();
                            //         resetData();
                            //       });
                            //     },
                            //     child: const Text('Clear'),
                            //   ),
                            // ),
                            // const SizedBox(
                            //   height: 45,
                            // ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                PopUpMobilePreview(
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                  popUpTitle: _popUpTitle.text,
                                  imagePreview: fileReadStreamApp,
                                  popUpText: _popUpText.text,
                                  buttons: buttonsList,
                                ),
                                if (qparams.contains('udaanconnect'))
                                  PopUpWebPreview(
                                    popUpTitle: _popUpTitle.text,
                                    imagePreview: fileReadStreamApp,
                                    popUpText: _popUpText.text,
                                    buttons: buttonsList,
                                  )
                              ],
                            ),
                            const SizedBox(
                              height: 45,
                            ),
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
                                    setState(() {
                                      // _formKey.currentState!.reset();
                                      resetData();
                                    });
                                  },
                                  child: const Text('Clear'),
                                ),
                                const SizedBox(width: 45),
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
                                      personaSelectedFlag = personaList
                                          .where((element) =>
                                              element['personaFlag'] == true)
                                          .isEmpty;
                                      if (validateFields()) {
                                        if (!personaSelectedFlag) {
                                          // if (checkForMediaPresence()) {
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
                                          // } else {
                                          //   CommonHelpers.showToast(
                                          //       "Please select media before scheduling the communication.",
                                          //       gravity: ToastGravity.TOP);
                                          // }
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
