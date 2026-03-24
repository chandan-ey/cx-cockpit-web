import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:html' hide VoidCallback;

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:datetime_picker_formfield_new/datetime_picker_formfield.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';

import '../../common/bottomBar.dart';
import '../../common/customPager.dart';
import '../../common/navigation/appbar.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/infoDeskServices.dart';

final WebStorage webStorage = WebStorage();
List selectedDataRow = [];
final InfoDeskService infoDeskService =
    InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());

class InfoDeskDashboardPage extends StatefulWidget {
  final String? pathParameter;
  const InfoDeskDashboardPage(this.pathParameter, {super.key});

  @override
  State<InfoDeskDashboardPage> createState() => InfoDeskDashboardPageState();
}

class InfoDeskDashboardPageState extends State<InfoDeskDashboardPage> {
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  Timer? _debounce;

  final bool _sortAscending = true;
  int? _sortColumnIndex;
  int _currentPage = 0, totalDataCount = 0;
  List<DataModel> _data = [];
  bool _isLoading = true,
      stateDropdownEnabled = false,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      personaDropdownEnabled = false,
      clearAllFilterButtonEnabled = false;
  List dataList = [], sortedList = [];
  int listLength = 99999;
  String filterString = '';
  final horizontalController = ScrollController();
  List<String>? selectedZones,
      selectedStates,
      selectedRegions,
      selectedDistricts,
      selectedPersona,
      selectedApp,
      selectedStatus;
  List<String> selectedMenuType = [];
  List<String> menuValueMap = [];
  List selectedSchemes = [];
  final TextEditingController _startDateTime = TextEditingController();
  final TextEditingController _campaignName = TextEditingController();
  String? userRoleCode;
  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> regionsList = [];
  List<DropdownItem<String>> districtsList = [];
  List<DropdownItem<String>> personasList = [];
  List<DropdownItem<String>> appList = [];
  List<DropdownItem<String>> menuTypeList = [];
  List<DropdownItem<String>> statusList = [];
  bool enableDuplicatorNav = false;
  final _zonesMultiDropdownController = MultiSelectController<String>();
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _regionsMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _personaMultiDropdownController = MultiSelectController<String>();
  final _appMultiDropdownController = MultiSelectController<String>();
  final PaginatorController _controller = PaginatorController();
  final _menuTypeMultiDropdownController = MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();
  bool is150PercentScale = false;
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
  List selectedSchemesDataForDuplicator = [];

  @override
  void initState() {
    super.initState();
    // _controller.addListener(() {
    //   setState(() {});
    // });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initializeData();
    });
  }

  disableBackNavigation() async {
    html.window.history.pushState(null, '', html.window.location.href);
    html.window.onPopState.listen((event) {
      html.window.history.pushState(null, '', html.window.location.href);
    });
  }

  @override
  void dispose() {
    super.dispose();
    // resetFilter();
    setState(() {
      selectedMenuType = [];
    });
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      if (mounted) {
        showLoaderDialog(context);

        final screenScale = MediaQuery.of(context).devicePixelRatio;

        print('is150PercentScale $is150PercentScale');
        setState(() {
          is150PercentScale = screenScale > 1.45 && screenScale < 1.55;
          if (widget.pathParameter != null) {
            selectedMenuType.add(widget.pathParameter.toString());
          }
        });
      }
      print('selectedMenuType $selectedMenuType');
      await disableBackNavigation();
      await getListOfZones();
      await getAppName();
      await getCommunicationType();
      await getStatus();
      await getUserRoleCode();
      Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) {
        closeLoaderDialog(context);
      }
      selectedDataRow = [];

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

  downloadToExcelForMenu(String menuType) async {
    final String currentDate =
        intl.DateFormat('dd-MM-yyyy').format(DateTime.now());
    var userID = await webStorage.getUserId();
    launchUrl(Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/downloadExcelFileForUserCommunication?uid=$userID&menu=$menuType&date=$currentDate&notificationType=INFORMATION_DESK'));
  }

  getUserRoleCode() async {
    String roleCode = await webStorage.getUserRoleCode();
    setState(() {
      userRoleCode = roleCode;
    });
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
    var response = await _infoDeskService
        .getCommunicationTypeAndStatusAndAppName('AppEnum');
    print('responseAPpName $response');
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
    var response = await _infoDeskService
        .getCommunicationTypeAndStatusAndAppName('InfoTypeMenuEnum');
    if (response != null && response['dropdown'] != null) {
      List responseObj = response['dropdown'];
      menuTypeList.clear();
      if (responseObj.isNotEmpty) {
        setState(() {
          for (int i = 0; i < responseObj.length; i++) {
            if (responseObj[i]['code'] != 'POP_UP_SURVEYS' &&
                responseObj[i]['code'] != 'User_Communication') {
              menuTypeList.add(
                (DropdownItem(
                    label: responseObj[i]['name'],
                    value: responseObj[i]['code'])),
              );
              menuValueMap.add(responseObj[i]['code']);
            }
          }
        });
      }
    }
    setState(() {
      _menuTypeMultiDropdownController.setItems(menuTypeList);
    });
    for (int i = 0; i < selectedMenuType.length; i++) {
      int index = menuValueMap.indexOf(selectedMenuType[i]);
      setState(() {
        _menuTypeMultiDropdownController.selectAtIndex(index);
      });
    }
  }

  getStatus() async {
    var response = await _infoDeskService
        .getCommunicationTypeAndStatusAndAppName('UserMsgStatusEnum');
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
    var response = await _infoDeskService.getListOfPersonas(appName: appName);
    personasList.clear();
    List dataList = response['dropdown'];
    if (response != null &&
        response['dropdown'] != null &&
        dataList.isNotEmpty) {
      setState(() {
        for (int i = 0; i < dataList.length; i++) {
          if (dataList[i]['name'] != null && dataList[i]['code'] != null) {
            if (dataList[i]['code'] != 'DEALER_STAFF' &&
                dataList[i]['code'] != 'SP_STAFF') {
              personasList.add(
                DropdownItem(
                    disabled: dataList[i]['code'] == 'INFLUENCER',
                    label: dataList[i]['name'].toString().replaceAll('_', " "),
                    value: dataList[i]['code']),
              );
            }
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
    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  Future<void> getListOfZones() async {
    final response = await _infoDeskService.getListOfZones();
    if (response != null) {
      if (response != null && response['zoneList'] != null) {
        setState(() {
          response['zoneList']
              .map((zone) =>
                  zonesList.addAll([DropdownItem(label: zone, value: zone)]))
              .toList();
        });
      }
    }
  }

  getListOfStatesBasedOnZones(List<String> zones) async {
    showLoaderDialog(context);
    final response = await _infoDeskService.getListOfStatesBasedOnZones(zones);
    statesList.clear();
    if (response != null && response['stateList'] != null) {
      setState(() {
        response['stateList']
            .map((state) =>
                statesList.addAll([DropdownItem(label: state, value: state)]))
            .toList();

        _statesMultiDropdownController.setItems(statesList);
        stateDropdownEnabled = true;
      });
    } else {
      setState(() {
        _statesMultiDropdownController.setItems(statesList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  getListOfRegionsBasedOnState(List<String> zones, List<String> states) async {
    showLoaderDialog(context);
    final postResponse =
        await _infoDeskService.getListOfRegionBasedOnZonesStates(zones, states);
    regionsList.clear();
    if (postResponse != null) {
      var response = postResponse['regionList'];
      if (response != null ||
          response.isNotEmpty && postResponse['regionList'] != null) {
        setState(() {
          for (int i = 0; i < response.length; i++) {
            regionsList
                .add(DropdownItem(label: response[i], value: response[i]));
          }
          _regionsMultiDropdownController.setItems(regionsList);
          regionDropdownEnabled = true;
        });
      } else {
        setState(() {
          _regionsMultiDropdownController.setItems(regionsList);
        });
      }
    }
    await Future.delayed(const Duration(milliseconds: 1000));

    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  getListOfDistrictsBasedOnState(
      List<String> zones, List<String> states, List<String> regions) async {
    showLoaderDialog(context);
    final response = await _infoDeskService.getListOfDistrictBasedOnZonesStates(
        zones, states, regions);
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

    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  pagerCallBack(currentPageNo) async {
    setState(() {
      _currentPage = currentPageNo;
    });
    await fetchData(_currentPage, listLength);
  }

  fetchData(currentPage, listLength) async {
    print('fetchData called');
    setState(() {
      dataList = [];
      sortedList = [];
      _data = [];
      _isLoading = true;
    });

    final response = await _infoDeskService.getAllInformationDesk(
        appName: selectedApp,
        zone: selectedZones,
        region: selectedRegions,
        state: selectedStates,
        district: selectedDistricts,
        persona: selectedPersona,
        menuType: selectedMenuType,
        status: selectedStatus,
        campaignName: filterString,
        startDate: _startDateTime.text,
        currentPage: currentPage,
        listLength: listLength);
    if (response != null && response.isNotEmpty) {
      setState(() {
        totalDataCount = response['totalCount'] ?? 0;
      });
      if (response['infoDesk'] != null && response['infoDesk'].isNotEmpty) {
        List<DataModel> newData = [];
        for (int i = 0; i < response['infoDesk'].length; i++) {
          var infoDesk = response['infoDesk'][i];
          var thumbUrl = '';
          dataList.add({
            "id": infoDesk['userCommunicationId'],
            "zones": infoDesk['zoneRegion'] != null
                ? (infoDesk['zoneRegion'] as Map)['regionValue']
                : [],
            "states": infoDesk['stateRegion'] != null
                ? (infoDesk['stateRegion'] as Map)['regionValue']
                : [],
            "regions": infoDesk['region'] != null
                ? (infoDesk['region'] as Map)['regionValue']
                : [],
            "districts": infoDesk['districtRegion'] != null
                ? (infoDesk['districtRegion'] as Map)['regionValue']
                : [],
            "personas": infoDesk['persona'],
            "appName": infoDesk['appName'],
            "fromDate": infoDesk['activeFrom'].toString(),
            "toDate": infoDesk['activeTo'].toString() != '31-12-9999'
                ? infoDesk['activeTo'].toString()
                : '31-12-9999',
            "menuItem": infoDesk['infoType'],
            "name": infoDesk['eventName'],
            "schemeName": infoDesk['schemeName'] ?? '',
            "internalSchemeNo": infoDesk['schemeInternalNo'] ?? '',
            "schemeNo": infoDesk['schemeNo'] ?? '',
            "productGradeText": infoDesk['productGradeText'] ?? '',
            "schemePeriod": infoDesk['schemePeriod'] ?? '',
            "documentType": infoDesk['docType'],
            "documentName": infoDesk['documentName'],
            "media": infoDesk['redirectUrl'] != null
                ? '${SiteConfig.appURL}${infoDesk['redirectUrl']}'
                : "",
            "text": infoDesk['messageText'] != null
                ? infoDesk['messageText'].toString()
                : '',
            "URL": infoDesk['videoUrl'],
            "thumbnailUrl": thumbUrl,
            "createdBy": infoDesk['assignedBy'],
            "creationDateTime": infoDesk['creationDateTime'],
            "status": infoDesk['status'],
            "deletionDateTime": infoDesk['deletedTimeStamp'],
            "deletedBy": infoDesk['deletedBy'],
            "expiredBy": infoDesk['expiredBy'],
          });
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

        debugPrint("");

        liveList.sort((a, b) => intl.DateFormat("dd-MM-yyyy")
            .parse(b['toDate'])
            .compareTo(intl.DateFormat("dd-MM-yyyy").parse(a['toDate'])));

        scheduledList.sort((a, b) => intl.DateFormat("dd-MM-yyyy")
            .parse(b['toDate'])
            .compareTo(intl.DateFormat("dd-MM-yyyy").parse(a['toDate'])));

        expiredList.sort((a, b) => intl.DateFormat("dd-MM-yyyy")
            .parse(b['toDate'])
            .compareTo(intl.DateFormat("dd-MM-yyyy").parse(a['toDate'])));

        deletedList.sort((a, b) => intl.DateFormat("dd-MM-yyyy")
            .parse(b['toDate'])
            .compareTo(intl.DateFormat("dd-MM-yyyy").parse(a['toDate'])));

        debugPrint('');
        sortedList = liveList + scheduledList + expiredList + deletedList;
        debugPrint('');
        if (sortedList.isNotEmpty) {
          newData = sortedList.map((item) {
            return DataModel.fromJson(item);
          }).toList();
          dataList.clear();
          sortedList.clear();
        }
        setState(() {
          print('newData length ${newData.length}');
          _data.addAll(newData);
          newData.clear();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
      await checkIfDuplicatorObjExists();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future checkIfDuplicatorObjExists() async {
    var storedData =
        await webStorage.getCommunicationFromData('selectedSchemesData');
    Map storedDataMap = {};
    if (selectedDataRow.isNotEmpty) {
      if (storedData != null && storedData != '') {
        storedDataMap = json.decode(storedData);
        if (storedDataMap.isNotEmpty) {
          setState(() {
            selectedSchemesDataForDuplicator =
                storedDataMap['selectedSchemesData'];
          });
        }
      }
      if (selectedSchemesDataForDuplicator.isNotEmpty) {
        setState(() {
          enableDuplicatorNav = true;
        });
      } else {
        setState(() {
          enableDuplicatorNav = false;
        });
      }
    } else {
      setState(() {
        enableDuplicatorNav = false;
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

  removeNotification(String userCommunicationID, String eventName) async {
    Navigator.pop(context);
    showLoaderDialog(context);
    final response =
        await _infoDeskService.removeNotification(userCommunicationID);
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      closeLoaderDialog(context);
    }
    if (response != null) {
      if (mounted) {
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
                      'Event $eventName Deleted Successfully.',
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
          Navigator.pop(context);
        }
      }
    }
  }

  resetFilter() async {
    // var url = window.location.pathname;
    // print('url $url');
    // Uri uri = Uri.parse(url!);
    // String path = uri.path;
    // print('path $path');
    // context.go(path);
    window.location.reload();
    // setState(() {
    //   selectedZones = null;
    //   selectedStates = null;
    //   selectedRegions = null;
    //   selectedDistricts = null;
    //   selectedApp = null;
    //   selectedPersona = null;
    //   selectedStatus = null;
    //   _campaignName.text = '';
    //   _startDateTime.text = '';
    //   _zonesMultiDropdownController.unselectWhere((item) => true);
    //   _statesMultiDropdownController.unselectWhere((item) => true);
    //   _regionsMultiDropdownController.unselectWhere((item) => true);
    //   _districtsMultiDropdownController.unselectWhere((item) => true);
    //   _appMultiDropdownController.unselectWhere((item) => true);
    //   _personaMultiDropdownController.unselectWhere((item) => true);
    //   _statusMultiDropdownController.unselectWhere((item) => true);
    // });
    // await fetchData(0, 10);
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

  showNotificationDeleteAlert(String userCommunicationID, String eventName) {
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
                  'Are you sure, you want to delete $eventName?',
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
                          removeNotification(userCommunicationID, eventName);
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

  String capitalize(String s) {
    if (s.isNotEmpty) {
      return s[0].toUpperCase() + s.substring(1).toLowerCase();
    } else {
      return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        bottomNavigationBar: const BottomBar(),
        appBar: ShreeAppBar(
          title:
              '${capitalize(widget.pathParameter!.replaceAll('_', ' '))} Dashboard',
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  selectedZones = selectedItems;

                                  if (selectedZones!.isNotEmpty) {
                                    _currentPage = 0;
                                    await fetchData(_currentPage, listLength);
                                    getListOfStatesBasedOnZones(selectedZones!);
                                  } else {
                                    // if (selectedStates!.isEmpty) {
                                    await fetchData(_currentPage, listLength);
                                    setState(() {
                                      _currentPage = 0;
                                      _statesMultiDropdownController.clearAll();
                                      stateDropdownEnabled = false;
                                    });
                                    // } else {
                                    //   setState(() {
                                    //     _statesMultiDropdownController.clearAll();
                                    //     stateDropdownEnabled = false;
                                    //   });
                                    // }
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  selectedStates = selectedItems;

                                  if (selectedStates!.isNotEmpty) {
                                    _currentPage = 0;
                                    getListOfRegionsBasedOnState(
                                        selectedZones!, selectedStates!);
                                    await fetchData(_currentPage, listLength);
                                  } else {
                                    setState(() {
                                      _currentPage = 0;
                                      _regionsMultiDropdownController
                                          .clearAll();
                                      regionDropdownEnabled = false;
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
                        child: regionsList.isEmpty
                            ? MultiDropdown(
                                items: regionsList,
                                enabled: regionDropdownEnabled,
                                searchEnabled: true,
                                fieldDecoration: FieldDecoration(
                                  hintText: 'Regions',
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
                                items: regionsList,
                                enabled: regionDropdownEnabled,
                                searchEnabled: true,
                                controller: _regionsMultiDropdownController,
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
                                  hintText: 'Regions',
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
                                  selectedRegions = selectedItems;

                                  if (selectedRegions!.isNotEmpty) {
                                    _currentPage = 0;
                                    getListOfDistrictsBasedOnState(
                                        selectedZones!,
                                        selectedStates!,
                                        selectedRegions!);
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  setState(() {
                                    _currentPage = 0;
                                    selectedDistricts = selectedItems;
                                  });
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
                                // controller: _personaMultiDropdownController,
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  selectedPersona = selectedItems;
                                  await fetchData(_currentPage, listLength);
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      // const SizedBox(
                      //   width: 20,
                      // ),
                      // Expanded(
                      //   flex: 3,
                      //   child: menuTypeList.isEmpty
                      //       ? MultiDropdown(
                      //           items: menuTypeList,
                      //           fieldDecoration: FieldDecoration(
                      //             hintText: 'Menu Type',
                      //             borderRadius: 2,
                      //             hintStyle: const TextStyle(
                      //               color: Colors.black87,
                      //             ),
                      //             showClearIcon: false,
                      //             border: OutlineInputBorder(
                      //               borderRadius: BorderRadius.circular(5),
                      //               borderSide: const BorderSide(
                      //                 color: Colors.grey,
                      //               ),
                      //             ),
                      //             focusedBorder: OutlineInputBorder(
                      //               borderRadius: BorderRadius.circular(5),
                      //               borderSide: const BorderSide(
                      //                 color: Colors.black87,
                      //               ),
                      //             ),
                      //           ),
                      //         )
                      //       : MultiDropdown(
                      //           items: menuTypeList,
                      //           enabled: true,
                      //           searchEnabled: true,
                      //           controller: _menuTypeMultiDropdownController,
                      //           chipDecoration: ChipDecoration(
                      //             backgroundColor: SiteTheme.primaryBtnColor,
                      //             wrap: true,
                      //             runSpacing: 2,
                      //             spacing: 10,
                      //             labelStyle: const TextStyle(
                      //               color: Colors.white,
                      //             ),
                      //             deleteIcon: const Icon(
                      //               Icons.close,
                      //               color: Colors.white,
                      //               size: 14,
                      //             ),
                      //           ),
                      //           fieldDecoration: FieldDecoration(
                      //             hintText: 'Menu Type',
                      //             borderRadius: 2,
                      //             hintStyle: const TextStyle(
                      //               color: Colors.black87,
                      //             ),
                      //             showClearIcon: false,
                      //             border: OutlineInputBorder(
                      //               borderRadius: BorderRadius.circular(5),
                      //               borderSide: const BorderSide(
                      //                 color: Colors.grey,
                      //               ),
                      //             ),
                      //             focusedBorder: OutlineInputBorder(
                      //               borderRadius: BorderRadius.circular(5),
                      //               borderSide: const BorderSide(
                      //                 color: Colors.black87,
                      //               ),
                      //             ),
                      //           ),
                      //           dropdownDecoration: const DropdownDecoration(
                      //             elevation: 3,
                      //             maxHeight: 250,
                      //             borderRadius:
                      //                 BorderRadius.all(Radius.circular(5)),
                      //           ),
                      //           dropdownItemDecoration: DropdownItemDecoration(
                      //             textColor: Colors.black,
                      //             backgroundColor: Colors.white,
                      //             selectedBackgroundColor: Colors.grey[400],
                      //             selectedIcon: Icon(
                      //               Icons.check_box,
                      //               color: SiteTheme.primaryBtnColor,
                      //             ),
                      //             disabledIcon: Icon(
                      //               Icons.lock,
                      //               color: Colors.grey.shade300,
                      //             ),
                      //           ),
                      //           onSelectionChange: (selectedItems) async {
                      //             debugPrint("OnSelectionChange: $selectedItems");
                      //             setState(() {
                      //               selectedMenuType = selectedItems;
                      //             });
                      //             await fetchData(_currentPage, listLength);
                      //           },
                      //         ),
                      // ),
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  setState(() {
                                    _currentPage = 0;
                                    selectedStatus = selectedItems;
                                  });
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
                          Row(
                            children: [
                              SizedBox(
                                width: 180,
                                child: DateTimeField(
                                  controller: _startDateTime,
                                  decoration: const InputDecoration(
                                    hintText: 'Start Date',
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
                                        initialDate:
                                            currentValue ?? DateTime.now(),
                                        lastDate: DateTime(2100),
                                        builder: (c, a) {
                                          return Theme(
                                            data: ThemeData.light().copyWith(
                                              colorScheme: ColorScheme.light(
                                                primary:
                                                    SiteTheme.primaryBtnColor,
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
                                          intl.DateFormat('dd/MM/yyy')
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
                                        await fetchData(
                                            _currentPage, listLength);
                                        checkFilterApplied();
                                      },
                                      child: Image.asset(
                                          "images/close_vector.png",
                                          width: 20,
                                          height: 20,
                                          color: SiteTheme.primaryBtnColor),
                                    )
                                  : const SizedBox(),
                              const SizedBox(
                                width: 20,
                              ),
                              SizedBox(
                                width:
                                    widget.pathParameter.toString() == 'SCHEMES'
                                        ? 375
                                        : 240,
                                child: TextFormField(
                                  controller: _campaignName,
                                  decoration: InputDecoration(
                                    hintText: widget.pathParameter.toString() ==
                                            'SCHEMES'
                                        ? 'Search Campaign Name/Internal Scheme Number'
                                        : 'Search Campaign Name',
                                    focusedBorder: const OutlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.black),
                                    ),
                                    enabledBorder: const OutlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.black),
                                    ),
                                    border: const OutlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.black),
                                    ),
                                    focusedErrorBorder:
                                        const OutlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.black),
                                    ),
                                    errorBorder: const OutlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.black),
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
                                    setState(() {
                                      _currentPage = 0;
                                      filterString = value;
                                      filterListByString(filterString);
                                      checkFilterApplied();
                                    });
                                  },
                                  style: const TextStyle(
                                    fontSize: 14.0,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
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
                                    ? () async {
                                        await resetFilter();
                                      }
                                    : null,
                                child: const Text('Clear All Filters'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Visibility(
                            visible:
                                (widget.pathParameter.toString() == 'SCHEMES' &&
                                    userRoleCode != 'DASHBOARD'),
                            child: ElevatedButton(
                              onPressed: enableDuplicatorNav
                                  ? () async {
                                      await checkIfDuplicatorObjExists();
                                      List schemesData = [];
                                      for (int i = 0;
                                          i <
                                              selectedSchemesDataForDuplicator
                                                  .length;
                                          i++) {
                                        schemesData.add({
                                          "ucId":
                                              selectedSchemesDataForDuplicator[
                                                  i]['ucId'],
                                          "zones":
                                              selectedSchemesDataForDuplicator[
                                                  i]['zones'],
                                          "states":
                                              selectedSchemesDataForDuplicator[
                                                  i]['states'],
                                          "regions":
                                              selectedSchemesDataForDuplicator[
                                                  i]['regions'],
                                          "districts":
                                              selectedSchemesDataForDuplicator[
                                                  i]['districts'],
                                          "appName":
                                              selectedSchemesDataForDuplicator[
                                                  i]['appName'],
                                          "personas":
                                              selectedSchemesDataForDuplicator[
                                                  i]['personas'],
                                          "schemeNo":
                                              selectedSchemesDataForDuplicator[
                                                  i]['schemeNo'],
                                          "schemeName":
                                              selectedSchemesDataForDuplicator[
                                                  i]['schemeName'],
                                          "productGradeText":
                                              selectedSchemesDataForDuplicator[
                                                  i]['productGradeText'],
                                          "schemePeriod":
                                              selectedSchemesDataForDuplicator[
                                                  i]['schemePeriod'],
                                          "schemeStartDate":
                                              selectedSchemesDataForDuplicator[
                                                  i]['fromDate'],
                                          "schemeEndDate":
                                              selectedSchemesDataForDuplicator[
                                                  i]['toDate'],
                                          "documentType":
                                              selectedSchemesDataForDuplicator[
                                                  i]['documentType'],
                                          "documentName":
                                              selectedSchemesDataForDuplicator[
                                                  i]['documentName'],
                                          "media":
                                              selectedSchemesDataForDuplicator[
                                                  i]['media']
                                        });
                                      }
                                      if (context.mounted) {
                                        context.go(
                                            '/infodeskmgmt/schemes/duplicator',
                                            extra: {
                                              'selectedSchemesData':
                                                  selectedSchemesDataForDuplicator
                                            });
                                      }
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SiteTheme.primaryBtnColor,
                                shape: const RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(2)),
                                ),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text(
                                'Duplicate to Scheduler',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 30,
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              await downloadToExcelForMenu(
                                  widget.pathParameter.toString());
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SiteTheme.primaryBtnColor,
                              shape: const RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(2)),
                              ),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text(
                              'Download to Excel',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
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
                  height: !is150PercentScale
                      ? MediaQuery.of(context).size.height * 0.6
                      : MediaQuery.of(context).size.height * 0.48,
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
                                dataRowHeight: 86.5,
                                horizontalScrollController:
                                    horizontalController,
                                dragStartBehavior: DragStartBehavior.start,
                                showCheckboxColumn:
                                    (widget.pathParameter.toString() ==
                                            'SCHEMES' &&
                                        userRoleCode != 'DASHBOARD'),
                                headingCheckboxTheme: const CheckboxThemeData(
                                    side: BorderSide(
                                        color: Colors.white, width: 2.0)),
                                checkboxHorizontalMargin: 12,
                                columnSpacing: 20,
                                wrapInCard: false,
                                minWidth: 3100,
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
                                source: DessertDataSource(
                                  context,
                                  pathParameter: widget.pathParameter,
                                  userRoleCode: userRoleCode,
                                  dataSource: _data,
                                  totalDataLength: totalDataCount,
                                  showNotificationDeleteAlert:
                                      showNotificationDeleteAlert,
                                  checkForDuplicatorData:
                                      checkIfDuplicatorObjExists,
                                ),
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

  List<DataColumn> get _columns {
    return [
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
        label: Text(
          'Region',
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
        label: Text(
          'Name (Derived)',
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
      if (widget.pathParameter.toString() == 'SCHEMES')
        const DataColumn(
          label: Text(
            'Internal scheme number',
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
      const DataColumn(
        label: Text(
          'Media',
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
        label: Text(
          'Creation Date',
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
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
      const DataColumn(
        label: Text(
          'Deletion Date',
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
      // const DataColumn(
      //   label: Text(
      //     'Expired By',
      //     softWrap: true,
      //     textAlign: TextAlign.center,
      //     style: TextStyle(
      //       color: Colors.white,
      //       fontWeight: FontWeight.w500,
      //       fontSize: 16,
      //     ),
      //   ),
      //   //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      // ),
      const DataColumn(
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
  Set<int> _dessertSelections = {};

  /// Returns whether or not a dessert row is selected by index.
  bool isSelected(int index) => _dessertSelections.contains(index);

  /// Takes a list of [Dessert]s and saves the row indices of selected rows
  /// into a [Set].
  void setDessertSelections(List<DataModel> desserts) {
    final updatedSet = <int>{};
    for (var i = 0; i < desserts.length; i += 1) {
      var dessert = desserts[i];
      if (dessert.selected) {
        updatedSet.add(i);
      }
    }
    _dessertSelections = updatedSet;
    notifyListeners();
  }

  @override
  Set<int> createDefaultValue() => _dessertSelections;

  @override
  Set<int> fromPrimitives(Object? data) {
    final selectedItemIndices = data as List<dynamic>;
    _dessertSelections = {
      ...selectedItemIndices.map<int>((dynamic id) => id as int),
    };
    return _dessertSelections;
  }

  @override
  void initWithValue(Set<int> value) {
    _dessertSelections = value;
  }

  @override
  Object toPrimitives() => _dessertSelections.toList();
}

class DessertDataSource extends DataTableSource {
  DessertDataSource(
    this.context, {
    required pathParameter,
    required String? userRoleCode,
    required List<DataModel> dataSource,
    required int totalDataLength,
    required Function(String userCommunicationID, String eventName)
        showNotificationDeleteAlert,
    required Function() checkForDuplicatorData,
  })  : pathParameterVal = pathParameter,
        desserts = dataSource,
        userRoleCodeTable = userRoleCode,
        showNotificationDeleteAlertFunc = showNotificationDeleteAlert,
        checkForDuplicatorDataFunc = checkForDuplicatorData,
        totalDataCount = totalDataLength;
  final BuildContext context;
  String? pathParameterVal, userRoleCodeTable;
  late List<DataModel> desserts;
  int _selectedCount = 0;
  // Add row tap handlers and show snackbar
  bool hasRowTaps = false;
  // Override height values for certain rows
  bool hasRowHeightOverrides = false;
  // Color each Row by index's parity
  bool hasZebraStripes = false;

  int totalDataCount = 0;

  Function showNotificationDeleteAlertFunc;
  VoidCallback checkForDuplicatorDataFunc;

  Future<void> launchPDF(String url, {bool isNewTab = true}) async {
    await launchUrl(
      Uri.parse(url),
      webOnlyWindowName: isNewTab ? '_blank' : '_self',
    );
  }

  Future<void> launchImagePreview(String url, {bool isNewTab = true}) async {
    await launchUrl(
      Uri.parse(url),
      webOnlyWindowName: isNewTab ? '_blank' : '_self',
    );
  }

  void updateSelectedDesserts(RestorableDessertSelections selectedRows) {
    _selectedCount = 0;
    for (var i = 0; i < desserts.length; i += 1) {
      var dessert = desserts[i];
      if (selectedRows.isSelected(i)) {
        dessert.selected = true;
        _selectedCount += 1;
      } else {
        dessert.selected = false;
      }
    }
    notifyListeners();
  }

  @override
  DataRow2 getRow(int index, [Color? color]) {
    assert(index >= 0);
    if (index >= desserts.length) throw 'index > desserts.length';
    final item = desserts[index];
    return DataRow2.byIndex(
      index: index,
      color: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return SiteTheme.primaryBtnColor.withOpacity(0.4);
        }
        return null; // Use the default value.
      }),
      selected: selectedDataRow.any((element) => element['ucId'] == item.id),
      onSelectChanged: (pathParameterVal.toString() == 'SCHEMES' &&
              userRoleCodeTable != 'DASHBOARD')
          ? (value) async {
              if (value as bool) {
                selectedDataRow.add({
                  "ucId": item.id,
                  "zones": item.zones,
                  "states": item.states,
                  "regions": item.regions,
                  "districts": item.districts,
                  "appName": item.appName,
                  "personas": item.personas,
                  "schemeNo": item.schemeNo,
                  "schemeName": item.schemeName,
                  "internalSchemeNo": item.internalSchemeNo,
                  "productGradeText": item.productGradeText,
                  "schemePeriod": item.schemePeriod,
                  "schemeStartDate": item.fromDate,
                  "schemeEndDate": item.toDate,
                  "documentType": item.documentType,
                  "documentName": item.documentName,
                  "media": item.media
                });
                Map selectedSchemesData = {
                  'selectedSchemesData': selectedDataRow
                };
                await webStorage.setSelectedSchemesData(
                    data: json.encode(selectedSchemesData),
                    name: 'selectedSchemesData');
                checkForDuplicatorDataFunc();
              } else {
                if (selectedDataRow
                    .any((element) => element['ucId'] == item.id)) {
                  int index = selectedDataRow
                      .indexWhere((element) => element["ucId"] == item.id);
                  selectedDataRow.removeAt(index);

                  Map selectedSchemesData = {
                    'selectedSchemesData': selectedDataRow
                  };
                  if (selectedDataRow.isNotEmpty) {
                    await webStorage.setSelectedSchemesData(
                        data: json.encode(selectedSchemesData),
                        name: 'selectedSchemesData');
                  } else {
                    for (var dessert in desserts) {
                      dessert.selected = false;
                    }

                    await webStorage.deleteDataByKey('selectedSchemesData');
                  }
                }
                checkForDuplicatorDataFunc();
              }
              if (item.selected != value) {
                _selectedCount += value ? 1 : -1;
                assert(_selectedCount >= 0);
                item.selected = value;
                notifyListeners();
              }
            }
          : null,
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
            child: SizedBox(
              child: Text(item.regions.join(', ')),
            ),
          ),
        ),
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.districts.join(', ')),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.personas.join(', ')),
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
            child: SizedBox(
              child: Text(item.name),
            ),
          ),
        ),
        if (pathParameterVal == 'SCHEMES')
          DataCell(SingleChildScrollView(
            child: SizedBox(
              child: Text(item.internalSchemeNo),
            ),
          )),
        DataCell(
          Center(
            child: Container(
              padding: const EdgeInsets.all(10),
              child: (item.media != null && item.media != "")
                  ? item.documentType == 'PDF'
                      ? Tooltip(
                          message: 'Click to open in new tab.',
                          child: GestureDetector(
                            onTap: () {
                              launchPDF(item.media!, isNewTab: true);
                            },
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.picture_as_pdf,
                                    color: Colors.red,
                                    size: 30,
                                  ),
                                  const SizedBox(
                                    height: 6,
                                  ),
                                  Text(item.documentName)
                                ],
                              ),
                            ),
                          ),
                        )
                      : InkWell(
                          onTap: () {
                            launchImagePreview(item.media!, isNewTab: true);
                          },
                          child: Tooltip(
                              message: 'Click for image preview.',
                              child: Image.network(item.media!)))
                  : const SizedBox(),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.text != null ? item.text! : ''),
          ),
        ),
        DataCell(
          SizedBox(
            //padding: const EdgeInsets.all(12),
            height: 80,
            child: SingleChildScrollView(
              child: Tooltip(
                message: 'Click to open in new tab.',
                child: GestureDetector(
                  onTap: item.url != ''
                      ? () async {
                          launchPDF(item.url, isNewTab: true);
                          // Clipboard.setData(ClipboardData(text: item.url)).then((_) {
                          //   Fluttertoast.showToast(
                          //     msg: 'Copied to your clipboard !',
                          //   );
                          // });
                        }
                      : null,
                  child: Column(
                    children: [
                      // if (item.thumbnailUrl != '')
                      //   Image.network(item.thumbnailUrl),
                      Text(
                        item.url,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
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
                                showNotificationDeleteAlertFunc(
                                    item.id, item.name);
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
        // DataCell(
        //   SizedBox(
        //     child: Text(item.expiredBy),
        //   ),
        // ),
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
  int get selectedRowCount => _selectedCount;

  void selectAll(bool? checked) {
    for (final dessert in desserts) {
      dessert.selected = checked ?? false;
    }
    _selectedCount = (checked ?? false) ? desserts.length : 0;
    notifyListeners();
  }
}

class DataModel {
  final List zones;
  final List states;
  final List regions;
  final List districts;
  final List personas;
  final String appName;
  final String fromDate;
  final String toDate;
  final String menuItem;
  final String name;
  final String schemeName;
  final String schemeNo;
  final String internalSchemeNo;
  final String productGradeText;
  final String schemePeriod;
  final String documentType;
  final String documentName;
  final String? media;
  final String? text;
  final String url;
  final String thumbnailUrl;
  final String createdBy;
  final String creationDateTime;
  final String status;
  final String deletionDateTime;
  final String deletedBy;
  final String expiredBy;
  final String id;
  bool selected;

  DataModel({
    required this.zones,
    required this.states,
    required this.regions,
    required this.districts,
    required this.personas,
    required this.appName,
    required this.fromDate,
    required this.toDate,
    required this.menuItem,
    required this.name,
    required this.schemeName,
    required this.schemeNo,
    required this.internalSchemeNo,
    required this.productGradeText,
    required this.schemePeriod,
    required this.documentType,
    required this.documentName,
    required this.media,
    required this.text,
    required this.url,
    required this.thumbnailUrl,
    required this.createdBy,
    required this.creationDateTime,
    required this.status,
    required this.deletionDateTime,
    required this.deletedBy,
    required this.expiredBy,
    required this.id,
    required this.selected,
  });

  factory DataModel.fromJson(Map<String, dynamic> json) {
    return DataModel(
      selected: false,
      zones: json['zones'] ?? [],
      states: json['states'] ?? [],
      regions: json['regions'] ?? [],
      districts: json['districts'] ?? [],
      appName: json['appName'] ?? '',
      personas: json['personas'] ?? [],
      fromDate: json['fromDate'] != null && json['fromDate'] != ''
          ? intl.DateFormat('dd-MMM-yyyy')
              .format(intl.DateFormat('dd-MM-yyyy').parse(json['fromDate']))
          : "",
      toDate: json['toDate'] != null && json['toDate'] != ''
          ? intl.DateFormat('dd-MMM-yyyy')
              .format(intl.DateFormat('dd-MM-yyyy').parse(json['toDate']))
          : "",
      menuItem: json['menuItem'] ?? "",
      name: json['name'] ?? "",
      schemeName: json['schemeName'] ?? "",
      schemeNo: json['schemeNo'] ?? "",
      internalSchemeNo: json['internalSchemeNo'] ?? "",
      productGradeText: json['productGradeText'] ?? '',
      schemePeriod: json['schemePeriod'] ?? '',
      documentType: json['documentType'] ?? '',
      documentName: json['documentName'] ?? '',
      media: json['media'] ?? "",
      text: json['text'] ?? "",
      url: json['URL'] ?? "",
      thumbnailUrl: json['thumbnailUrl'] ?? "",
      createdBy: json['createdBy'] ?? "",
      creationDateTime:
          json['creationDateTime'] != '' && json['creationDateTime'] != null
              ? intl.DateFormat('dd-MMM-yyyy').format(
                  intl.DateFormat('dd-MM-yyyy').parse(json['creationDateTime']))
              : "",
      deletionDateTime:
          json['deletionDateTime'] != null && json['deletionDateTime'] != ''
              ? intl.DateFormat('dd-MMM-yyyy').format(
                  intl.DateFormat('dd-MM-yyyy').parse(json['deletionDateTime']))
              : '',
      deletedBy: json['deletedBy'] ?? "",
      expiredBy: json['expiredBy'] ?? "",
      status: json['status'] ?? "",
      id: json['id'] ?? "",
    );
  }
}
