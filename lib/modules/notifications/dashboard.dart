import 'dart:async';
import 'dart:html' as html;

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/infodesk/infoDeskDashboard.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';

import '../../common/bottomBar.dart';
import '../../common/common_helpers.dart';
import '../../common/navigation/appbar.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());

  Timer? _debounce;

  final bool _sortAscending = true;
  int? _sortColumnIndex;
  int _currentPage = 0, totalDataCount = 0;
  List<DataModel> _data = [];
  bool _isLoading = true,
      stateDropdownEnabled = false,
      districtDropdownEnabled = false,
      personaDropdownEnabled = false,
      clearAllFilterButtonEnabled = false;
  List dataList = [];
  int listLength = 99999;
  String filterString = '';
  final horizontalController = ScrollController();
  List<String>? selectedZones,
      selectedStates,
      selectedDistricts,
      selectedPersona,
      selectedApp,
      selectedStatus;
  List<String> selectedCommunicationType = [], selectedTypeForDownload = [];
  final PaginatorController _controller = PaginatorController();
  final TextEditingController _startDateTime = TextEditingController();
  final TextEditingController _campaignName = TextEditingController();

  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> districtsList = [];
  List<DropdownItem<String>> personasList = [];
  List<DropdownItem<String>> appList = [];
  List<DropdownItem<String>> communicationTypeList = [];
  List<DropdownItem<String>> statusList = [];
  String? userRoleCode;
  final _zonesMultiDropdownController = MultiSelectController<String>();
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _personaMultiDropdownController = MultiSelectController<String>();
  final _appMultiDropdownController = MultiSelectController<String>();
  final _downloadTypeMultiDropdownController = MultiSelectController<String>();
  final _communicationTypeMultiDropdownController =
      MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();

  final format = intl.DateFormat("dd-MM-yyyy");
  var items = [
    DropdownItem(label: 'Nepal', value: 'Nepal'),
    DropdownItem(label: 'Australia', value: 'Australia'),
    DropdownItem(label: 'India', value: 'India'),
    DropdownItem(label: 'China', value: 'China'),
    DropdownItem(label: 'USA', value: 'USA'),
    DropdownItem(label: 'UK', value: 'UK'),
    DropdownItem(label: 'Germany', value: 'Germany'),
    DropdownItem(label: 'France', value: 'France')
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initializeData();
    });

    // html.window.history.pushState(null, '', html.window.location.href);
    // html.window.onPopState.listen((_) {
    //   // Re-push the state to restrict back navigation
    //   html.window.history.pushState(null, '', html.window.location.href);
    //   showLogoutAlert();
    // });
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      showLoaderDialog(context);
      await getListOfZones();
      await getAppName();
      await getCommunicationType();
      await getStatus();
      await getUserRoleCode();
      await disableBackNavigation();
      Future.delayed(const Duration(milliseconds: 1000));
      closeLoaderDialog(context);
      await fetchData(_currentPage, listLength);
    }
    // remove bannerDataObj and hpaiDataObj
    await webStorage.deleteDataByKey('bannerDataObj');
    await webStorage.deleteDataByKey('hpaiDataObj');
    await webStorage.deleteDataByKey('hpaiCodeObj');
    await webStorage.deleteDataByKey('popUpDataObj');
    await webStorage.deleteDataByKey('pushDataObj');
    await webStorage.deleteDataByKey('confirmationsObj');
  }

  getUserRoleCode() async {
    String roleCode = await webStorage.getUserRoleCode();
    setState(() {
      userRoleCode = roleCode;
    });
  }

  showLogoutAlert() {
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
          content: Container(
            width: 340,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Are you sure, you want to logout?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff4F4F4F),
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(
                  height: 25,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          await webStorage.removeTokens();
                          context.go('/login');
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
                          semanticsLabel: 'logoutYesButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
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
                          semanticsLabel: 'logoutNoButton',
                        ),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  resetFilter() {
    setState(() {
      selectedZones = null;
      selectedStates = null;
      selectedDistricts = null;
      selectedApp = null;
      selectedPersona = null;
      // selectedCommunicationType = [];
      selectedStatus = null;
      _campaignName.text = '';
      _startDateTime.text = '';
      filterString = '';
      _zonesMultiDropdownController.unselectWhere((item) => true);
      _statesMultiDropdownController.unselectWhere((item) => true);
      _districtsMultiDropdownController.unselectWhere((item) => true);
      _appMultiDropdownController.unselectWhere((item) => true);
      _personaMultiDropdownController.unselectWhere((item) => true);
      _communicationTypeMultiDropdownController.unselectWhere((item) => true);
      _statusMultiDropdownController.unselectWhere((item) => true);
      // _statusMultiDropdownController.unselectWhere((item) => true);
    });
  }

  checkFilterApplied() {
    if ((_zonesMultiDropdownController.selectedItems.isNotEmpty &&
            selectedZones != null) ||
        (_statesMultiDropdownController.selectedItems.isNotEmpty &&
            selectedStates != null) ||
        (_districtsMultiDropdownController.selectedItems.isNotEmpty &&
            selectedDistricts != null) ||
        (_appMultiDropdownController.selectedItems.isNotEmpty &&
            selectedApp != null) ||
        (_personaMultiDropdownController.selectedItems.isNotEmpty &&
            selectedPersona != null) ||
        (_communicationTypeMultiDropdownController.selectedItems.isNotEmpty) ||
        (_statusMultiDropdownController.selectedItems.isNotEmpty &&
            selectedStatus != null) ||
        _campaignName.text != "" ||
        _startDateTime.text != "") {
      setState(() {
        clearAllFilterButtonEnabled = true;
      });
    } else {
      setState(() {
        clearAllFilterButtonEnabled = false;
      });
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

  getAppName() async {
    var response = await _communicationService.getStatusAndAppName('AppEnum');
    setState(() {
      if (response != null && response['dropdown'] != null) {
        response['dropdown'].map((app) {
          if (app['code'] != 'UDAAN_CONNECT_WEB') {
            appList.addAll([
              DropdownItem(
                  label: app['name'].toString().replaceAll('_', " "),
                  value: app['code'])
            ]);
          }
        }).toList();
        _appMultiDropdownController.setItems(appList);
      }
    });
  }

  getCommunicationType() async {
    var response = await _communicationService.getCommunicationType();
    if (response != null && response['dropdown'] != null) {
      List<dynamic> sortedDropdown = List.from(response['dropdown'])
        ..sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));

      sortedDropdown.map((communicationType) {
        // if (communicationType['code'] != 'PUSH_NOTIFICATION') {
        communicationTypeList.addAll([
          DropdownItem(
              label: communicationType['name'].toString().replaceAll('_', " "),
              value: communicationType['code'])
        ]);
        // }
      }).toList();
      _communicationTypeMultiDropdownController.setItems(communicationTypeList);
      _statusMultiDropdownController.setItems(communicationTypeList);
      setState(() {});
      if (communicationTypeList.isNotEmpty) {
        for (int i = 0; i < communicationTypeList.length; i++) {
          if (communicationTypeList[i].value !=
              'HIGH_PRIORITY_ACTION_ITEMS_CODE_LEVEL') {
            selectedCommunicationType.add(communicationTypeList[i].value);
          }
        }
        setState(() {});
      }
    }
  }

  getStatus() async {
    var response =
        await _communicationService.getStatusAndAppName('UserMsgStatusEnum');
    if (response != null && response['dropdown'] != null) {
      response['dropdown']
          .map((status) => statusList.addAll([
                DropdownItem(
                    label: status['name'].toString().replaceAll('_', " "),
                    value: status['code'])
              ]))
          .toList();
      _statusMultiDropdownController.setItems(statusList);
      setState(() {});
    }
  }

  getListOfPersona(String appName) async {
    showLoaderDialog(context);
    var response =
        await _communicationService.getListOfPersonas(appName: appName);
    personasList.clear();
    List dataList = response['dropdown'];
    if (response != null &&
        response['dropdown'] != null &&
        dataList.isNotEmpty) {
      setState(() {
        for (int i = 0; i < dataList.length; i++) {
          if (dataList[i]['name'] != null && dataList[i]['code'] != null) {
            personasList.add(
              DropdownItem(
                  disabled: dataList[i]['code'] == 'INFLUENCER',
                  label: dataList[i]['name'].toString().replaceAll('_', " "),
                  value: dataList[i]['code']),
            );
          }
        }
        _personaMultiDropdownController.setItems(personasList);
        personaDropdownEnabled = true;
      });
    } else {
      personasList = [];
      _personaMultiDropdownController.clearAll();
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    closeLoaderDialog(context);
  }

  Future<void> getListOfZones() async {
    final response = await _communicationService.getListOfZones();
    if (response != null) {
      setState(() {
        if (response != null && response['zoneList'] != null) {
          response['zoneList']
              .map((zone) =>
                  zonesList.addAll([DropdownItem(label: zone, value: zone)]))
              .toList();
        }
      });
    }
  }

  getListOfStatesBasedOnZones(List<String> zones) async {
    showLoaderDialog(context);
    final response =
        await _communicationService.getListOfStatesBasedOnZones(zones);
    statesList.clear();
    if (response != null) {
      setState(() {
        if (response['stateList'] != null) {
          response['stateList']
              .map((state) =>
                  statesList.addAll([DropdownItem(label: state, value: state)]))
              .toList();
          _statesMultiDropdownController.setItems(statesList);
          stateDropdownEnabled = true;
        }
      });
    } else {
      setState(() {
        _statesMultiDropdownController.setItems(statesList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    closeLoaderDialog(context);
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
        districtDropdownEnabled = true;
      });
    } else {
      setState(() {
        _districtsMultiDropdownController.setItems(districtsList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    closeLoaderDialog(context);
  }

  pagerCallBack(currentPageNo) async {
    setState(() {
      _currentPage = currentPageNo;
    });
    await fetchData(_currentPage, listLength);
  }

  fetchData(currentPage, listLength) async {
    setState(() {
      dataList = [];
      _data = [];
      _isLoading = true;
    });
    var responseBody = await _communicationService.getAllUserCommunications(
        appName: selectedApp,
        zone: selectedZones,
        state: selectedStates,
        district: selectedDistricts,
        persona: selectedPersona,
        communicationType: selectedCommunicationType,
        status: selectedStatus,
        campaignName: filterString,
        startDate: _startDateTime.text,
        currentPage: currentPage,
        listLength: listLength);
    List<DataModel> newData = [];
    setState(() {});
    if (responseBody != null) {
      totalDataCount = responseBody['totalCount'] ?? 0;
      if (responseBody['userCommunication'] != null &&
          responseBody['userCommunication'].isNotEmpty) {
        setState(() {
          for (int i = 0; i < responseBody['userCommunication'].length; i++) {
            List answerListBtnList = [];
            var userCommunication = responseBody['userCommunication'][i];
            if (userCommunication['notificationType'] == 'User Communication') {
              if (userCommunication['message'] != null &&
                  userCommunication['message'][0]['userSurvey'] != null &&
                  userCommunication['message'][0]['userSurvey']
                          ['surveyQuestionDetails'] !=
                      null &&
                  userCommunication['message'][0]['userSurvey']
                          ['surveyQuestionDetails'][0]['answerOptions'] !=
                      null) {
                if (userCommunication['message'][0]['userSurvey']
                            ['surveyQuestionDetails'][0]['answerOptions']
                        ['entry'] !=
                    null) {
                  List answerEntryList = userCommunication['message'][0]
                          ['userSurvey']['surveyQuestionDetails'][0]
                      ['answerOptions']['entry'];
                  for (int i = 0; i < answerEntryList.length; i++) {
                    answerListBtnList.add(
                        'Button 0${i + 1}: ${answerEntryList[i]['value']}');
                  }
                }
              }
              debugPrint('');
              dataList.add({
                "zones": userCommunication['districtRegion'] != null
                    ? (userCommunication['zoneRegion'] as Map)['regionValue']
                    : [],
                "states": userCommunication['districtRegion'] != null
                    ? (userCommunication['stateRegion'] as Map)['regionValue']
                    : [],
                "districts": userCommunication['districtRegion'] != null
                    ? (userCommunication['districtRegion']
                        as Map)['regionValue']
                    : [],
                "personas": userCommunication['persona'] ??
                    ['${userCommunication['hpaiRecordCount']} Users'],
                "fromDate": userCommunication['activeFrom'] != null
                    ? userCommunication['activeFrom'].toString()
                    : '',
                "toDate": userCommunication['activeTo'] != null
                    ? userCommunication['activeTo'].toString()
                    : '',
                "campaignName": userCommunication['message'] != null
                    ? userCommunication['message'][0]['eventName']
                    : userCommunication['hpaiCampaignName'] ?? '',
                "communicationType": userCommunication['message'] != null &&
                        userCommunication['message'][0]['messageType'] != null
                    ? userCommunication['message'][0]['messageType']
                        .toString()
                        .replaceAll("_", " ")
                    : userCommunication['messageType'] ?? '',
                "bannerImage": (userCommunication['message'] != null
                        ? (userCommunication['message'] as List)
                        : [])
                    .map((message) => message['imageContentValue'] != null
                        ? '${SiteConfig.appURL}${message['imageContentValue']}'
                        : "")
                    .toList(),
                "headerText": userCommunication['message'] != null &&
                        userCommunication['message'][0]['userSurvey'] != null
                    ? userCommunication['message'][0]['userSurvey']
                            ['surveyTitle'] ??
                        ''
                    : userCommunication['message'] != null &&
                            userCommunication['message'][0]['messageTitle'] !=
                                null
                        ? userCommunication['message'][0]['messageTitle']
                        : '',
                "text": userCommunication['message'] != null &&
                        userCommunication['message'][0]['messageType'] !=
                            'Pop-Up Survey'
                    ? userCommunication['message'][0]['messageText'] != null
                        ? userCommunication['message'][0]['messageText']
                            .toString()
                            .replaceAll('_', " ")
                        : ''
                    : userCommunication['message'] != null &&
                            userCommunication['message'][0]['userSurvey'] !=
                                null
                        ? userCommunication['message'][0]['userSurvey']
                                    ['surveyQuestionDetails'] !=
                                null
                            ? '${userCommunication['message'][0]['userSurvey']['surveyQuestionDetails'][0]['questionText']}\n${answerListBtnList.join('\n')}'
                            : ''
                        : '',
                "URL": (userCommunication['message'] != null
                        ? (userCommunication['message'] as List)
                        : [])
                    .map((message) => (message['landingUrl'] != null &&
                            message['messageType'] != 'Pop-Up Survey')
                        ? '${message['landingUrl']}'
                        : "")
                    .toList(),
                "excelFileUrl": (userCommunication['messageType'] ==
                            'High Priority Action Items Code Level' ||
                        userCommunication['messageType'] == 'Confirmations' ||
                        (userCommunication['message'][0]['messageType'] ==
                                'Pop-Up Survey' &&
                            userCommunication['status'] == 'LIVE'))
                    ? userCommunication['uid']
                    : '',
                "createdBy": userCommunication['assignedBy'],
                "creationDateTime":
                    userCommunication['creationDateTime'].toString(),
                "status": userCommunication['status'],
                // "action": "Delete",
                "deletionDateTime":
                    userCommunication['deletedTimeStamp'] != null
                        ? userCommunication['deletedTimeStamp'].toString()
                        : '',
                "deletedBy": userCommunication['deletedBy'] != null
                    ? userCommunication['deletedBy'].toString()
                    : '',
                "id": userCommunication['uid'],
              });
            }
          }
          List liveList = [],
              scheduledList = [],
              expiredList = [],
              deletedList = [];
          for (var i = 0; i < dataList.length; i++) {
            if (dataList[i]['status'] == 'LIVE') {
              liveList.add(dataList[i]);
            } else if (dataList[i]['status'] == 'SCHEDULED') {
              scheduledList.add(dataList[i]);
            } else if (dataList[i]['status'] == 'EXPIRED') {
              expiredList.add(dataList[i]);
            } else if (dataList[i]['status'] == 'DELETED') {
              deletedList.add(dataList[i]);
            }
          }
          debugPrint('');

          // Separate Confirmations entries
          List whiteGoodsLive = liveList
              .where((item) => item['communicationType'] == 'Confirmations')
              .toList();
          List whiteGoodsScheduled = scheduledList
              .where((item) => item['communicationType'] == 'Confirmations')
              .toList();
          List whiteGoodsExpired = expiredList
              .where((item) => item['communicationType'] == 'Confirmations')
              .toList();
          List whiteGoodsDeleted = deletedList
              .where((item) => item['communicationType'] == 'Confirmations')
              .toList();
          debugPrint('');

          // Filter out Confirmations before sorting
          liveList = liveList
              .where((item) => item['communicationType'] != 'Confirmations')
              .toList();
          scheduledList = scheduledList
              .where((item) => item['communicationType'] != 'Confirmations')
              .toList();
          expiredList = expiredList
              .where((item) => item['communicationType'] != 'Confirmations')
              .toList();
          deletedList = deletedList
              .where((item) => item['communicationType'] != 'Confirmations')
              .toList();

          debugPrint('');

          liveList.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['toDate'])
              .compareTo(
                  intl.DateFormat("dd-MM-yyyy hh:mm a").parse(a['toDate'])));

          scheduledList.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['toDate'])
              .compareTo(
                  intl.DateFormat("dd-MM-yyyy hh:mm a").parse(a['toDate'])));

          expiredList.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['toDate'])
              .compareTo(
                  intl.DateFormat("dd-MM-yyyy hh:mm a").parse(a['toDate'])));

          deletedList.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['toDate'])
              .compareTo(
                  intl.DateFormat("dd-MM-yyyy hh:mm a").parse(a['toDate'])));

          debugPrint('');

          // Sort Confirmations lists by creationDateTime
          whiteGoodsLive.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['creationDateTime'])
              .compareTo(intl.DateFormat("dd-MM-yyyy hh:mm a")
                  .parse(a['creationDateTime'])));
          whiteGoodsScheduled.sort((a, b) =>
              intl.DateFormat("dd-MM-yyyy hh:mm a")
                  .parse(b['creationDateTime'])
                  .compareTo(intl.DateFormat("dd-MM-yyyy hh:mm a")
                      .parse(a['creationDateTime'])));
          whiteGoodsExpired.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['creationDateTime'])
              .compareTo(intl.DateFormat("dd-MM-yyyy hh:mm a")
                  .parse(a['creationDateTime'])));
          whiteGoodsDeleted.sort((a, b) => intl.DateFormat("dd-MM-yyyy hh:mm a")
              .parse(b['creationDateTime'])
              .compareTo(intl.DateFormat("dd-MM-yyyy hh:mm a")
                  .parse(a['creationDateTime'])));

          // Add Confirmations entries back (at the end)
          liveList.addAll(whiteGoodsLive);
          scheduledList.addAll(whiteGoodsScheduled);
          expiredList.addAll(whiteGoodsExpired);
          deletedList.addAll(whiteGoodsDeleted);

          debugPrint('');

          dataList = liveList + scheduledList + expiredList + deletedList;
          debugPrint('');

          if (dataList.isNotEmpty) {
            newData = dataList.map((item) {
              return DataModel.fromJson(item);
            }).toList();
          }
          _data.addAll(newData);
          _isLoading = false;
          debugPrint('');
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  filterListByString(value) async {
    // List<DataModel> newData = [];
    // setState(() {
    //   _isLoading = true;
    //   _data = [];
    // });
    // var filteredList = dataList
    //     .where((product) =>
    //         product['campaignName'].toLowerCase().contains(value.toLowerCase()))
    //     .toList();
    // setState(() {
    //   newData = filteredList.map((item) => DataModel.fromJson(item)).toList();
    //   _data.addAll(newData);
    //   _isLoading = false;
    // });
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      await fetchData(_currentPage, listLength);
    });
  }

  removeNotification(String userCommunicationID, String campaignName,
      String communicationType) async {
    Navigator.pop(context);
    showLoaderDialog(context);
    final response =
        await _communicationService.removeNotification(userCommunicationID);
    await Future.delayed(const Duration(milliseconds: 1000));
    closeLoaderDialog(context);
    if (response != null) {
      if (response['result'] == true) {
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
              content: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.only(bottom: 20, top: 5),
                    child: Image.asset('images/tick_circle_green.png'),
                  ),
                  Text(
                    'Campaign $campaignName Deleted Successfully.',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                      await fetchData(_currentPage, listLength);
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
                ],
              ),
            );
          },
        );
      } else {
        if (communicationType == 'Confirmations') {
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
                content: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.only(bottom: 20, top: 5),
                      child: Image.asset('images/error_icon_dialog.png'),
                    ),
                    const Text(
                      'Deletion is disabled because this confirmation already has responses.',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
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
                  ],
                ),
              );
            },
          );
        } else {
          Navigator.pop(context);
        }
      }
    }
  }

  disableBackNavigation() async {
    html.window.history.pushState(null, '', html.window.location.href);
    html.window.onPopState.listen((event) {
      html.window.history.pushState(null, '', html.window.location.href);
    });
  }

  downloadExcelFromUid(String userCommunicationID) async {
    // var response =
    //     await _communicationService.downloadExcelFromUid(userCommunicationID);

    //print('response $response');
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/ExcelExportHPAICodeLevel?uid=$userCommunicationID'));
  }

  downloadToExcelForMenu(String menuType) async {
    final String currentDate =
        intl.DateFormat('dd-MM-yyyy_HH-mm').format(DateTime.now());
    var userID = await webStorage.getUserId();
    debugPrint('');
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/downloadExcelFileForUserCommunication?uid=$userID&menu=$menuType&date=$currentDate&notificationType=USER_COMMUNICATION'));
    setState(() {
      selectedTypeForDownload = [];
      _downloadTypeMultiDropdownController.unselectWhere((item) => true);
    });
  }

  downloadBannerAnalyticsFromUid(
      String campaignName, String userCommunicationID) async {
    final String currentDate =
        intl.DateFormat('dd/MM/yyyy_HH-mm').format(DateTime.now());
    var userID = await webStorage.getUserId();
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/ExcelExportBannerAnalytics?campaignName=$campaignName&communicationId=$userCommunicationID&currentDate=$currentDate&userId=$userID'));
  }

  downloadPopUpSurveyFromUid(String userCommunicationID) async {
    final String currentDate =
        intl.DateFormat('dd-MM-yyyy_HH-mm').format(DateTime.now());
    var userID = await webStorage.getUserId();
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/ExcelExportUserSurvey?date=$currentDate&uid=$userCommunicationID'));
  }

  downloadConfirmationFromUid(String userCommunicationID, String type) async {
    final String currentDate =
        intl.DateFormat('dd-MM-yyyy_HH-mm').format(DateTime.now());
    var userID = await webStorage.getUserId();
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/excelExportGiftConfirmation?downloadDate=$currentDate&type=$type&uid=$userCommunicationID'));
  }

  showNotificationDeleteAlert(String userCommunicationID,
      String communicationType, String campaignName) {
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
          content: Container(
            width: 340,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Are you sure, you want to delete $communicationType of $campaignName?',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff4F4F4F),
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(
                  height: 25,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          removeNotification(userCommunicationID, campaignName,
                              communicationType);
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
                          semanticsLabel: 'logoutYesButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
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
                          semanticsLabel: 'logoutNoButton',
                        ),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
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
              content: Container(
                width: 340,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Are you sure, you want to logout?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xff4F4F4F),
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(
                      height: 25,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Flexible(
                          child: ElevatedButton(
                            onPressed: () async {
                              await webStorage.removeTokens();
                              context.go('/login');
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
                              semanticsLabel: 'logoutYesButton',
                            ),
                          ),
                        ),
                        Flexible(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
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
                              semanticsLabel: 'logoutNoButton',
                            ),
                          ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
      child: Scaffold(
        bottomNavigationBar: const BottomBar(),
        appBar: ShreeAppBar(
          title: 'Notifications Dashboard',
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 5, 24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(15),
                  margin: const EdgeInsets.only(right: 18),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey, width: 2),
                    borderRadius: const BorderRadius.all(Radius.circular(5.0)),
                    color: Colors.white,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        flex: 1,
                        child: Text('Filter'),
                      ),
                      Expanded(
                        flex: 2,
                        child: zonesList.isEmpty
                            ? MultiDropdown(
                                items: zonesList,
                                enabled: true,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Zones',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: zonesList,
                                enabled: true,
                                controller: _zonesMultiDropdownController,
                                searchEnabled: true,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'Zones',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _zonesMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  selectedZones = selectedItems;
                                  if (selectedZones!.isNotEmpty) {
                                    _currentPage = 0;
                                    await fetchData(_currentPage, listLength);
                                    getListOfStatesBasedOnZones(selectedZones!);
                                  } else {
                                    if (selectedZones!.isEmpty) {
                                      selectedZones = null;
                                    }
                                    await fetchData(_currentPage, listLength);
                                    setState(() {
                                      _currentPage = 0;
                                      _statesMultiDropdownController.clearAll();
                                      stateDropdownEnabled = false;
                                    });
                                  }
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 2,
                        child: statesList.isEmpty
                            ? MultiDropdown(
                                items: statesList,
                                enabled: stateDropdownEnabled,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'States',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: statesList,
                                enabled: stateDropdownEnabled,
                                searchEnabled: true,
                                controller: _statesMultiDropdownController,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'States',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _statesMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");

                                  selectedStates = selectedItems;

                                  if (selectedStates!.isNotEmpty) {
                                    _currentPage = 0;
                                    getListOfDistrictsBasedOnState(
                                        selectedZones!, selectedStates!);
                                    await fetchData(_currentPage, listLength);
                                  } else {
                                    setState(() {
                                      _currentPage = 0;
                                      _districtsMultiDropdownController
                                          .clearAll();
                                      districtDropdownEnabled = false;
                                    });
                                  }
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 2,
                        child: districtsList.isEmpty
                            ? MultiDropdown(
                                items: districtsList,
                                enabled: districtDropdownEnabled,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Districts',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: districtsList,
                                enabled: districtDropdownEnabled,
                                searchEnabled: true,
                                controller: _districtsMultiDropdownController,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'Districts',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _districtsMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  selectedDistricts = selectedItems;

                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  await fetchData(_currentPage, listLength);
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 2,
                        child: appList.isEmpty
                            ? MultiDropdown(
                                items: appList,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'App',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: appList,
                                enabled: true,
                                singleSelect: true,
                                controller: _appMultiDropdownController,
                                searchEnabled: true,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'App',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  selectedApp = selectedItems;
                                  if (selectedApp!.isNotEmpty) {
                                    _currentPage = 0;
                                    await fetchData(_currentPage, listLength);
                                    getListOfPersona(selectedApp![0]);
                                  } else {
                                    await fetchData(_currentPage, listLength);
                                    _personaMultiDropdownController.clearAll();
                                    setState(() {
                                      _currentPage = 0;
                                      personaDropdownEnabled = false;
                                    });
                                  }
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 2,
                        child: personasList.isEmpty
                            ? MultiDropdown(
                                items: personasList,
                                enabled: personaDropdownEnabled,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Persona',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: personasList,
                                enabled: personaDropdownEnabled,
                                controller: _personaMultiDropdownController,
                                searchEnabled: true,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'Persona',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: null,
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _personaMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  selectedPersona = selectedItems;
                                  _currentPage = 0;
                                  await fetchData(_currentPage, listLength);
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 3,
                        child: communicationTypeList.isEmpty
                            ? MultiDropdown(
                                items: communicationTypeList,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Communication Type',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: communicationTypeList,
                                enabled: true,
                                searchEnabled: true,
                                controller:
                                    _communicationTypeMultiDropdownController,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'Communication Type',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 330,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _communicationTypeMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  selectedCommunicationType = selectedItems;
                                  await fetchData(_currentPage, listLength);
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      Expanded(
                        flex: 2,
                        child: statusList.isEmpty
                            ? MultiDropdown(
                                items: statusList,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Status',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                            : MultiDropdown(
                                items: statusList,
                                enabled: true,
                                controller: _statusMultiDropdownController,
                                searchEnabled: true,
                                chipDecoration: ChipDecoration(
                                  backgroundColor: SiteTheme.primaryBtnColor,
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
                                  hintText: 'Status',
                                  borderRadius: 2,
                                  hintStyle: const TextStyle(
                                    color: Colors.black87,
                                  ),
                                  showClearIcon: false,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(5),
                                    borderSide: const BorderSide(
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                dropdownDecoration: const DropdownDecoration(
                                  elevation: 3,
                                  maxHeight: 250,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(5)),
                                ),
                                dropdownItemDecoration: DropdownItemDecoration(
                                  textColor: Colors.black,
                                  backgroundColor: Colors.white,
                                  selectedBackgroundColor: Colors.grey[400],
                                  selectedIcon: Icon(
                                    Icons.check_box,
                                    color: SiteTheme.primaryBtnColor,
                                  ),
                                  disabledIcon: Icon(
                                    Icons.lock,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                // selectedItemBuilder: (item) {
                                //   return Container(
                                //     padding: const EdgeInsets.symmetric(
                                //         vertical: 6, horizontal: 8),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(13),
                                //       color: SiteTheme.primaryBtnColor,
                                //     ),
                                //     child: Row(
                                //       mainAxisAlignment:
                                //           MainAxisAlignment.spaceBetween,
                                //       crossAxisAlignment:
                                //           CrossAxisAlignment.center,
                                //       mainAxisSize: MainAxisSize.min,
                                //       children: [
                                //         Flexible(
                                //           child: Text(
                                //             item.label,
                                //             softWrap: true,
                                //             style: const TextStyle(
                                //                 color: Colors.white,
                                //                 fontSize: 13),
                                //           ),
                                //         ),
                                //         const SizedBox(
                                //           width: 4,
                                //         ),
                                //         MouseRegion(
                                //           cursor: SystemMouseCursors.click,
                                //           child: GestureDetector(
                                //             onTap: () {
                                //               _statusMultiDropdownController
                                //                   .unselectWhere((selectedItem) {
                                //                 if (selectedItem.value ==
                                //                     item.value) {
                                //                   return true;
                                //                 } else {
                                //                   return false;
                                //                 }
                                //               });
                                //             },
                                //             child: const Icon(
                                //               Icons.close,
                                //               size: 15,
                                //               color: Colors.white,
                                //             ),
                                //           ),
                                //         )
                                //       ],
                                //     ),
                                //   );
                                // },
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  selectedStatus = selectedItems;
                                  await fetchData(_currentPage, listLength);
                                  checkFilterApplied();
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 25,
                ),
                Container(
                  padding: const EdgeInsets.all(0),
                  margin: const EdgeInsets.only(right: 18),
                  // decoration: BoxDecoration(
                  //   border: Border.all(color: Colors.grey, width: 2),
                  //   borderRadius: const BorderRadius.all(Radius.circular(5.0)),
                  //   color: Colors.white,
                  // ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 180,
                            child: DateTimeField(
                              controller: _startDateTime,
                              decoration: const InputDecoration(
                                hintText: 'Start Date',
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                focusedErrorBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                    vertical: 14.0, horizontal: 10.0),
                                filled: true,
                                fillColor: Colors.white,
                                suffixIcon: Icon(Icons.calendar_month),
                              ),
                              style: const TextStyle(
                                fontSize: 15.0,
                                color: Colors.black,
                              ),
                              format: format,
                              onShowPicker: (context, currentValue) async {
                                return await showDatePicker(
                                    context: context,
                                    firstDate: DateTime(1900),
                                    initialDate: currentValue ?? DateTime.now(),
                                    lastDate: DateTime(2100),
                                    builder: (c, a) {
                                      return Theme(
                                        data: ThemeData.light().copyWith(
                                          colorScheme: ColorScheme.light(
                                            primary: SiteTheme.primaryBtnColor,
                                          ),
                                        ),
                                        child: a!,
                                      );
                                    }).then((DateTime? date) async {
                                  if (date != null) {
                                    return date;
                                  } else {
                                    return currentValue;
                                  }
                                });
                              },
                              onChanged: (value) async {
                                setState(() {
                                  _currentPage = 0;
                                  _startDateTime.text =
                                      intl.DateFormat('dd/MM/yyyy')
                                          .format(value!);
                                });
                                await fetchData(_currentPage, listLength);
                                checkFilterApplied();
                              },
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          _startDateTime.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () async {
                                    _currentPage = 0;
                                    _startDateTime.clear();
                                    await fetchData(_currentPage, listLength);
                                    checkFilterApplied();
                                  },
                                  child: Image.asset("images/close_vector.png",
                                      width: 20,
                                      height: 20,
                                      color: SiteTheme.primaryBtnColor),
                                )
                              : const SizedBox(),
                          const SizedBox(
                            width: 20,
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
                            onPressed: clearAllFilterButtonEnabled
                                ? () {
                                    resetFilter();
                                  }
                                : null,
                            child: const Text('Clear All Filters'),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          SizedBox(
                            width: 240,
                            child: communicationTypeList.isEmpty
                                ? MultiDropdown(
                                    items: communicationTypeList,
                                    searchEnabled: true,
                                    fieldDecoration: FieldDecoration(
                                      suffixIcon: const Icon(
                                        Icons.arrow_drop_down,
                                        color: Colors.white,
                                      ),
                                      hintText: 'Download To Excel',
                                      borderRadius: 2,
                                      backgroundColor:
                                          SiteTheme.primaryBtnColor,
                                      hintStyle: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      showClearIcon: false,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                      ),
                                    ),
                                  )
                                : MultiDropdown(
                                    items: communicationTypeList,
                                    enabled: true,
                                    searchEnabled: false,
                                    singleSelect: true,
                                    controller:
                                        _downloadTypeMultiDropdownController,
                                    fieldDecoration: FieldDecoration(
                                      suffixIcon: const Icon(
                                        Icons.arrow_drop_down,
                                        color: Colors.white,
                                      ),
                                      hintText: 'Download To Excel',
                                      borderRadius: 2,
                                      backgroundColor:
                                          SiteTheme.primaryBtnColor,
                                      hintStyle: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      showClearIcon: false,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                      ),
                                    ),
                                    dropdownDecoration:
                                        const DropdownDecoration(
                                      elevation: 3,
                                      maxHeight: 250,
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(5),
                                      ),
                                    ),
                                    dropdownItemDecoration:
                                        DropdownItemDecoration(
                                      textColor: Colors.black,
                                      backgroundColor: Colors.white,
                                      selectedBackgroundColor: Colors.grey[400],
                                      selectedIcon: Icon(
                                        Icons.check_box,
                                        color: SiteTheme.primaryBtnColor,
                                      ),
                                      disabledIcon: Icon(
                                        Icons.lock,
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    onSelectionChange: (selectedItems) async {
                                      selectedTypeForDownload = selectedItems;
                                      if (selectedTypeForDownload.isNotEmpty) {
                                        await downloadToExcelForMenu(
                                            selectedTypeForDownload[0]);
                                      }
                                    },
                                  ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          SizedBox(
                            width: 240,
                            child: TextFormField(
                              controller: _campaignName,
                              decoration: InputDecoration(
                                hintText: 'Search Campaign Name',
                                focusedBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                enabledBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                border: const OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                focusedErrorBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                errorBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 14.0, horizontal: 10.0),
                                filled: true,
                                fillColor: Colors.white,
                                suffixIcon: filterString == ''
                                    ? const Icon(Icons.search)
                                    : IconButton(
                                        onPressed: () async {
                                          setState(() {
                                            _currentPage = 0;
                                            _campaignName.text = '';
                                            filterString = '';
                                          });
                                          await fetchData(
                                              _currentPage, listLength);
                                          checkFilterApplied();
                                        },
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                              onChanged: (value) {
                                _currentPage = 0;
                                filterString = value;
                                filterListByString(filterString);
                                checkFilterApplied();
                              },
                              style: const TextStyle(
                                fontSize: 14.0,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 25,
                ),
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: !_isLoading
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Theme(
                              data: Theme.of(context).copyWith(
                                iconTheme: const IconThemeData(
                                  color: Colors
                                      .black, // Set your desired color here
                                ),
                                scrollbarTheme: ScrollbarThemeData(
                                  thumbColor: WidgetStateProperty.all<Color>(
                                      Colors.grey),
                                  thickness: WidgetStateProperty.all(10),
                                ),
                              ),
                              child: PaginatedDataTable2(
                                isVerticalScrollBarVisible: true,
                                isHorizontalScrollBarVisible: true,
                                fixedTopRows: 1,
                                rowsPerPage: !_isLoading
                                    ? _data.isNotEmpty
                                        ? 10 //_data.length
                                        : 10
                                    : 10,
                                showFirstLastButtons: true,
                                sortArrowAlwaysVisible: false,
                                headingRowColor:
                                    WidgetStateColor.resolveWith((states) {
                                  return SiteTheme.primaryBtnColor;
                                }),
                                dividerThickness: 2,
                                dataRowHeight: 104,
                                horizontalScrollController:
                                    horizontalController,
                                dragStartBehavior: DragStartBehavior.start,
                                showCheckboxColumn: false,
                                checkboxHorizontalMargin: 12,
                                columnSpacing: 20,
                                wrapInCard: false,
                                minWidth: 4000,
                                border: TableBorder(
                                  top: BorderSide(
                                      color: SiteTheme.primaryBtnColor),
                                  bottom: BorderSide(
                                      color: SiteTheme.primaryBtnColor),
                                  left: BorderSide(
                                      color: SiteTheme.primaryBtnColor),
                                  right: BorderSide(
                                      color: SiteTheme.primaryBtnColor),
                                  verticalInside: BorderSide(
                                      color: SiteTheme.primaryBtnColor),
                                  horizontalInside: BorderSide(
                                      color: SiteTheme.primaryBtnColor,
                                      width: 1),
                                ),
                                onPageChanged: (value) {
                                  // Future.delayed(
                                  //     const Duration(milliseconds: 1),
                                  //     () async {
                                  //   setState(() {
                                  //     _currentPage =
                                  //         (value / listLength) as int;
                                  //   });
                                  //   await fetchData(_currentPage, listLength);
                                  // });
                                },
                                sortColumnIndex: _sortColumnIndex,
                                sortAscending: _sortAscending,
                                sortArrowIcon: Icons.keyboard_arrow_up,
                                sortArrowAnimationDuration:
                                    const Duration(milliseconds: 0),
                                controller: _controller,
                                hidePaginator: false,
                                columns: _columns,
                                empty: Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(20),
                                    color: Colors.grey[200],
                                    child: const Text('No data'),
                                  ),
                                ),
                                source: DessertDataSource(context,
                                    dataSource: _data,
                                    totalDataLength: totalDataCount,
                                    userRoleCode: userRoleCode,
                                    showNotificationDeleteAlert:
                                        showNotificationDeleteAlert,
                                    downloadExcelFromUid: downloadExcelFromUid,
                                    downloadBannerAnalyticsFromUid:
                                        downloadBannerAnalyticsFromUid,
                                    downloadPopUpSurveyFromUid:
                                        downloadPopUpSurveyFromUid,
                                    downloadConfirmationFromUid:
                                        downloadConfirmationFromUid),
                              ),
                            ),
                          ],
                        )
                      : SizedBox(
                          height: 300,
                          child: Shimmer.fromColors(
                            baseColor: Colors.grey[300] as Color,
                            highlightColor: Colors.grey[100] as Color,
                            child: ListView.builder(
                              itemBuilder: (_, __) => Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(
                                      child: Container(
                                        //width: 90.0,
                                        height: 40.0,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 1.0),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        //width: 90.0,
                                        height: 40.0,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 1.0),
                                    ),
                                    Expanded(
                                      child: Container(
                                        //width: 90.0,
                                        height: 40.0,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 1.0),
                                    ),
                                    Expanded(
                                      child: Container(
                                        //width: 90.0,
                                        height: 40.0,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 1.0),
                                    ),
                                  ],
                                ),
                              ),
                              itemCount: 9,
                            ),
                          ),
                        ),
                ),
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.end,
                //   children: [
                //     CustomPager(totalDataCount, _currentPage, listLength,
                //         _controller, pagerCallBack),
                //   ],
                // )
              ],
            ),
          ),
        ),
      ),
    );
  }

  // void sort(
  //   int columnIndex,
  //   bool ascending,
  // ) {
  //   setState(() {
  //     _sortColumnIndex = columnIndex;
  //     _sortAscending = ascending;
  //   });
  // }

  List<DataColumn2> get _columns {
    return [
      const DataColumn2(
        label: Text(
          'Zone',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'State',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'District',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Persona',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'From',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'To',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Campaign Name',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Communication Type',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 300,
        label: Text(
          'Image',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 300,
        label: Text(
          'Header',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 300,
        label: Text(
          'Text',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 300,
        label: Text(
          'URL',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 150,
        label: Text(
          'Excel    (Uploaded)',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        fixedWidth: 150,
        label: Text(
          'Excel          (Report)',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Created By',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Creation Date & Time',
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Status',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Action',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Deleted By',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Deletion Date & Time',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Unique Identifier',
          softWrap: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
    ];
  }
}

class RestorableDessertSelections extends RestorableProperty<Set<int>> {
  Set<int> dessertSelections = {};

  bool isSelected(int index) => dessertSelections.contains(index);

  @override
  Set<int> createDefaultValue() => dessertSelections;

  @override
  Set<int> fromPrimitives(Object? data) {
    final selectedItemIndices = data as List<dynamic>;
    dessertSelections = {
      ...selectedItemIndices.map<int>((dynamic id) => id as int),
    };
    return dessertSelections;
  }

  @override
  void initWithValue(Set<int> value) {
    dessertSelections = value;
  }

  @override
  Object toPrimitives() => dessertSelections.toList();
}

class DessertDataSource extends DataTableSource {
  DessertDataSource(
    this.context, {
    required List<DataModel> dataSource,
    required int totalDataLength,
    required String? userRoleCode,
    required final Function(String, String, String) showNotificationDeleteAlert,
    required final Function(String) downloadExcelFromUid,
    required final Function(String, String) downloadBannerAnalyticsFromUid,
    required final Function(String) downloadPopUpSurveyFromUid,
    required final Function(String, String) downloadConfirmationFromUid,
  })  : desserts = dataSource,
        userRoleCodeTable = userRoleCode,
        showNotificationDeleteAlertFunc = showNotificationDeleteAlert,
        totalDataCount = totalDataLength,
        downloadExcelFromUidFunc = downloadExcelFromUid,
        downloadBannerAnalytics = downloadBannerAnalyticsFromUid,
        downloadPopUpSurveyFunc = downloadPopUpSurveyFromUid,
        downloadConfirmationFunc = downloadConfirmationFromUid;
  final BuildContext context;
  String? pathParameterVal, userRoleCodeTable;
  late List<DataModel> desserts;
  int selectedCount = 0;
  bool hasRowTaps = false;
  bool hasRowHeightOverrides = false;
  bool hasZebraStripes = false;
  int totalDataCount = 0;
  Function showNotificationDeleteAlertFunc;
  Function downloadExcelFromUidFunc;
  Function downloadBannerAnalytics;
  Function downloadPopUpSurveyFunc;
  Function downloadConfirmationFunc;

  Future<void> launchExcelFile(String url, {bool isNewTab = true}) async {
    await launchUrl(
      Uri.parse(url),
      webOnlyWindowName: isNewTab ? '_blank' : '_self',
    );
  }

  Future<void> launchMobilePreview(String url, {bool isNewTab = true}) async {
    await launchUrl(
      Uri.parse(url),
      webOnlyWindowName: isNewTab ? '_blank' : '_self',
    );
  }

  @override
  DataRow2 getRow(int index, [Color? color]) {
    assert(index >= 0);
    if (index >= desserts.length) throw 'index > desserts.length';
    debugPrint('Row count: ${desserts.length}');
    final item = desserts[index];
    return DataRow2.byIndex(
      index: index,
      color: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return SiteTheme.primaryBtnColor.withOpacity(0.4);
        }
        return null; // Use the default value.
      }),
      cells: [
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.zones.join(', ')),
            ),
          ),
        ),
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.states.join(', ')),
            ),
          ),
        ),
        DataCell(
          SingleChildScrollView(
              child: SizedBox(child: Text(item.districts.join(', ')))),
        ),
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.personas.join(', ')),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.fromDate),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.toDate),
          ),
        ),
        DataCell(
          SingleChildScrollView(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Tooltip(
                message: 'Click to copy to clipboard',
                child: GestureDetector(
                  onTap: () async {
                    Clipboard.setData(
                      ClipboardData(
                        text: item.campaignName.toString(),
                      ),
                    ).then((_) {
                      CommonHelpers.showToast("Copied to your clipboard !",
                          gravity: ToastGravity.TOP);
                    });
                  },
                  child: SizedBox(
                    child: Text(item.campaignName),
                  ),
                ),
              ),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(
                item.communicationType != null ? item.communicationType! : ''),
          ),
        ),
        DataCell(
          (item.bannerImage != null &&
                  item.bannerImage != [] &&
                  item.bannerImage!.isNotEmpty)
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(8.0, 4, 8.0, 4),
                  child: Column(
                    children: [
                      if (item.bannerImage![0] != '') ...[
                        InkWell(
                          onTap: () {
                            launchMobilePreview(
                                item.bannerImage!.length == 1
                                    ? item.bannerImage![0]
                                    : item.bannerImage![1],
                                isNewTab: true);
                          },
                          child: Tooltip(
                            message: 'Click for app image preview.',
                            child: Image.network(
                              item.bannerImage!.length == 1
                                  ? item.bannerImage![0]
                                  : item.bannerImage![1],
                              width: 150,
                              height: 70,
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 2,
                        ),
                        item.bannerImage!.length > 1
                            ? InkWell(
                                onTap: () {
                                  launchMobilePreview(item.bannerImage![0],
                                      isNewTab: true);
                                },
                                child: const Text(
                                  'Click for web image preview.',
                                  style: TextStyle(
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              )
                            : const SizedBox()
                      ]
                    ],
                  ),
                )
              : const SizedBox(),
        ),
        DataCell(
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Tooltip(
              message: 'Click to copy to clipboard',
              child: GestureDetector(
                onTap: () async {
                  Clipboard.setData(
                    ClipboardData(
                      text: item.headerText.toString(),
                    ),
                  ).then((_) {
                    CommonHelpers.showToast("Copied to your clipboard !",
                        gravity: ToastGravity.TOP);
                  });
                },
                child: SizedBox(
                  child: Text(item.headerText),
                ),
              ),
            ),
          ),
        ),
        DataCell(
          SingleChildScrollView(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Tooltip(
                message: 'Click to copy to clipboard',
                child: GestureDetector(
                  onTap: () async {
                    Clipboard.setData(
                      ClipboardData(
                        text: item.text.toString(),
                      ),
                    ).then((_) {
                      CommonHelpers.showToast("Copied to your clipboard !",
                          gravity: ToastGravity.TOP);
                    });
                  },
                  child: SizedBox(
                    child: item.text != null
                        ? item.text!.length > 80
                            ? Tooltip(
                                message: item.text,
                                child: Text(item.text!),
                              )
                            : Text(item.text!)
                        : const Text(''),
                  ),
                ),
              ),
            ),
          ),
        ),
        DataCell((item.url != [])
            ? SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Tooltip(
                    message: 'Click to copy to clipboard',
                    child: GestureDetector(
                      onTap: () async {
                        Clipboard.setData(
                          ClipboardData(
                            text: item.url.toString(),
                          ),
                        ).then((_) {
                          CommonHelpers.showToast("Copied to your clipboard !",
                              gravity: ToastGravity.TOP);
                        });
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: item.url!
                            .map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: SizedBox(
                                      child: item.length > 80
                                          ? Tooltip(
                                              message: item, child: Text(item))
                                          : Text(item)),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox()),
        DataCell((item.communicationType ==
                'High Priority Action Items Code Level')
            ? Center(
                child: SizedBox(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Tooltip(
                      message: 'Click to download SuccessReport excel.',
                      child: GestureDetector(
                        onTap: () async {
                          downloadExcelFromUidFunc(item.excelFileUrl);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset('images/excel_file.png', width: 75),
                            const SizedBox(
                              height: 5,
                            ),
                            const Text(
                              "HPAI C",
                              style: TextStyle(fontSize: 10),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : (item.communicationType == 'Confirmations')
                ? Center(
                    child: SizedBox(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Tooltip(
                          message: 'Click to download Confirmation excel',
                          child: GestureDetector(
                            onTap: () async {
                              downloadConfirmationFunc(item.id, 'UPLOADED');
                            },
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset('images/excel_file.png', width: 75),
                                const SizedBox(
                                  height: 5,
                                ),
                                const Text(
                                  "Confirmation List",
                                  style: TextStyle(fontSize: 10),
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox()),
        DataCell(
          (item.communicationType == 'Banner' &&
                  (item.status == 'LIVE' ||
                      item.status == 'EXPIRED' ||
                      item.status == 'DELETED'))
              ? Center(
                  child: SizedBox(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: Tooltip(
                        message: 'Click to download Banner Analytics excel',
                        child: GestureDetector(
                          onTap: () async {
                            downloadBannerAnalytics(item.campaignName, item.id);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset('images/excel_file.png', width: 75),
                              const SizedBox(
                                height: 5,
                              ),
                              const Text(
                                "Banner",
                                style: TextStyle(fontSize: 10),
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : (item.communicationType == 'Pop-Up Survey' &&
                      (item.status == 'LIVE' ||
                          item.status == 'EXPIRED' ||
                          item.status == 'DELETED'))
                  ? Center(
                      child: SizedBox(
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: Tooltip(
                            message: 'Click to download Pop Up Survey report',
                            child: GestureDetector(
                              onTap: () async {
                                downloadPopUpSurveyFunc(item.id);
                              },
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset('images/excel_file.png',
                                      width: 75),
                                  const SizedBox(
                                    height: 5,
                                  ),
                                  const Text(
                                    "Pop-Up Survey",
                                    style: TextStyle(fontSize: 10),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : (item.communicationType == 'Confirmations')
                      ? Center(
                          child: SizedBox(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Tooltip(
                                message: 'Click to download Confirmation excel',
                                child: GestureDetector(
                                  onTap: () async {
                                    downloadConfirmationFunc(item.id, 'REPORT');
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset('images/excel_file.png',
                                          width: 75),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      const Text(
                                        "Confirmation Report",
                                        style: TextStyle(fontSize: 10),
                                      )
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(),
        ),
        DataCell(
          SizedBox(
            child: Text(item.createdBy),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.creationDateTime),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.status),
          ),
        ),
        DataCell(
          userRoleCodeTable != 'DASHBOARD'
              ? SizedBox(
                  child: (item.status == 'LIVE' || item.status == 'SCHEDULED')
                      ? MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: Tooltip(
                            message: 'Delete Communication',
                            child: GestureDetector(
                              onTap: () {
                                showNotificationDeleteAlertFunc(item.id,
                                    item.communicationType!, item.campaignName);
                              },
                              child: Center(
                                child: Image.asset(
                                  "images/delete.png",
                                  width: 20,
                                  height: 20,
                                ),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(),
                )
              : const SizedBox(),
        ),
        DataCell(
          SizedBox(
            child: Text(item.deletedBy),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.deletionDateTime),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.id),
          ),
        ),
      ],
    );
  }

  @override
  int get rowCount => desserts.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => selectedCount;
}

class DataModel {
  final List zones;
  final List states;
  final List districts;
  final List personas;
  final String fromDate;
  final String toDate;
  final String campaignName;
  final String? communicationType;
  final List<String>? bannerImage;
  final String headerText;
  final String? text;
  final List<String>? url;
  final String excelFileUrl;
  final String createdBy;
  final String creationDateTime;
  final String status;
  final String action;
  final String deletionDateTime;
  final String deletedBy;
  final String id;

  DataModel({
    required this.zones,
    required this.states,
    required this.districts,
    required this.personas,
    required this.fromDate,
    required this.toDate,
    required this.campaignName,
    required this.communicationType,
    required this.bannerImage,
    required this.headerText,
    required this.text,
    required this.url,
    required this.excelFileUrl,
    required this.createdBy,
    required this.creationDateTime,
    required this.status,
    required this.action,
    required this.deletionDateTime,
    required this.deletedBy,
    required this.id,
  });

  factory DataModel.fromJson(Map<String, dynamic> json) {
    return DataModel(
      zones: json['zones'] ?? [],
      states: json['states'] ?? [],
      districts: json['districts'] ?? [],
      personas: json['personas'] ?? [],
      fromDate: json['fromDate'] != ''
          ? intl.DateFormat('dd-MMM-yyyy hh:mm a').format(
              intl.DateFormat('dd-MM-yyyy hh:mm a').parse(json['fromDate']))
          : "",
      toDate: json['toDate'] != ''
          ? intl.DateFormat('dd-MMM-yyyy hh:mm a').format(
              intl.DateFormat('dd-MM-yyyy hh:mm a').parse(json['toDate']))
          : "",
      campaignName: json['campaignName'] ?? "",
      communicationType: json['communicationType'] ?? "",
      bannerImage: json['bannerImage'] ?? "",
      headerText: json['headerText'] ?? "",
      text: json['text'] ?? "",
      url: json['URL'] ?? "",
      excelFileUrl: json['excelFileUrl'] ?? "",
      createdBy: json['createdBy'] ?? "",
      creationDateTime: json['creationDateTime'] != ''
          ? intl.DateFormat('dd-MMM-yyyy hh:mm a').format(
              intl.DateFormat('dd-MM-yyyy hh:mm a')
                  .parse(json['creationDateTime']))
          : "",
      status: json['status'] ?? "",
      action: json['action'] ?? "",
      deletionDateTime:
          json['deletionDateTime'] != null && json['deletionDateTime'] != ''
              ? intl.DateFormat('dd-MMM-yyyy hh:mm a').format(
                  intl.DateFormat('dd-MM-yyyy hh:mm a')
                      .parse(json['deletionDateTime']))
              : '',
      deletedBy: json['deletedBy'] ?? "",
      id: json['id'] ?? "",
    );
  }
}
