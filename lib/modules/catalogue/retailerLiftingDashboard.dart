import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/catalogue/addEditRetailerLifting.dart';
import 'package:crm_admin_portal/modules/catalogue/services/catalogueServices.dart';
import 'package:crm_admin_portal/modules/catalogue/updateMultipleRetailerLifting.dart';
import 'package:crm_admin_portal/modules/infodesk/infoDeskDashboard.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:excel/excel.dart' as excelPackage;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';

import '../../common/bottomBar.dart';
import '../../common/navigation/appbar.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';

class RetailerLiftingDashboard extends StatefulWidget {
  const RetailerLiftingDashboard({super.key});

  @override
  State<RetailerLiftingDashboard> createState() =>
      _RetailerLiftingDashboardState();
}

class _RetailerLiftingDashboardState extends State<RetailerLiftingDashboard> {
  final CatalogueServices _catalogueService =
      CatalogueServices(sl<WebStorage>(), sl<SclHttpClient>());

  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());

  Timer? _debounce;
  final dateFormat = intl.DateFormat("dd-MM-yyyy hh:mm a");
  final bool _sortAscending = true;
  int? _sortColumnIndex;
  int _currentPage = 0, totalDataCount = 0;
  List<DataModel> _data = [], masterData = [];
  bool _isLoading = true,
      stateDropdownEnabled = false,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      personaDropdownEnabled = false,
      clearAllFilterButtonEnabled = false,
      enableUpdateMultipleBtn = false;
  // applyFilterButtonEnabled = false;
  List dataList = [];
  int listLength = 99999;
  final horizontalController = ScrollController();
  List<String> selectedZones = [],
      selectedStates = [],
      selectedRegions = [],
      selectedDistricts = [],
      selectedStatus = [];
  List<String> selectedCommunicationType = [], selectedTypeForDownload = [];
  final PaginatorController _controller = PaginatorController();
  final TextEditingController _startDateTime = TextEditingController();
  final TextEditingController _campaignName = TextEditingController();

  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> districtsList = [];
  List<DropdownItem<String>> regionsList = [];
  List<DropdownItem<String>> personasList = [];
  List<DropdownItem<String>> appList = [];
  List<DropdownItem<String>> communicationTypeList = [];
  // List<DropdownItem<String>> statusList = [];
  String? userRoleCode;
  final _zonesMultiDropdownController = MultiSelectController<String>();
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _regionsMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _appMultiDropdownController = MultiSelectController<String>();
  final _downloadTypeMultiDropdownController = MultiSelectController<String>();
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
  List<DropdownItem<String>> statusList = [
    DropdownItem(label: 'Active', value: 'Active'),
    DropdownItem(label: 'Inactive', value: 'Inactive')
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
      // await getListOfZones();
      await getListOfStatesBasedOnZones();
      // await getStatus();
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

  addOrEditRetailerLifting(DataModel? data, String mode) async {
    debugPrint('');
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
          content: StatefulBuilder(builder: (context, setStateA) {
            return SizedBox(
              width: 800,
              child: AddEditRetailerLifting(
                formData: data,
                mode: mode,
                fetchData: () => fetchData(_currentPage, listLength),
                isDefaultRow:
                    mode == 'CREATE' ? false : data!.districtCode == 'DEFAULT',
              ),
            );
          }),
        );
      },
    );
  }

  final Set<String> selectedUserIds = <String>{};
  void onRowSelectionChanged(String pk, bool selected) {
    setState(() {
      if (selected) {
        selectedUserIds.add(pk);
      } else {
        selectedUserIds.remove(pk);
      }
      // Enable only if 2 or more selected
      enableUpdateMultipleBtn = selectedUserIds.length >= 2;
    });
  }

  updateMultipleRetailerLifting(data, mode, selectedIds) async {
    debugPrint('');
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
          content: StatefulBuilder(builder: (context, setStateA) {
            return SizedBox(
              width: 800,
              child: UpdateMultipleRetailerLifting(
                formData: data,
                mode: mode,
                fetchData: () => fetchData(_currentPage, listLength),
                selectedRetailerLiftingPks: selectedIds,
              ),
            );
          }),
        );
      },
    );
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
      selectedZones = [];
      selectedStates = [];
      selectedDistricts = [];
      selectedRegions = [];
      selectedStatus = [];
      _zonesMultiDropdownController.unselectWhere((item) => true);
      _statesMultiDropdownController.unselectWhere((item) => true);
      _regionsMultiDropdownController.unselectWhere((item) => true);
      _districtsMultiDropdownController.unselectWhere((item) => true);
      _statusMultiDropdownController.unselectWhere((item) => true);
      _data = masterData;
    });
  }

  checkFilterApplied() {
    if ((_zonesMultiDropdownController.selectedItems.isNotEmpty) ||
        (_statesMultiDropdownController.selectedItems.isNotEmpty) ||
        (_districtsMultiDropdownController.selectedItems.isNotEmpty) ||
        (_appMultiDropdownController.selectedItems.isNotEmpty) ||
        (_statusMultiDropdownController.selectedItems.isNotEmpty)) {
      setState(() {
        clearAllFilterButtonEnabled = true;
        // applyFilterButtonEnabled = true;
      });
    } else {
      setState(() {
        clearAllFilterButtonEnabled = false;
        // applyFilterButtonEnabled = false;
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

  // getStatus() async {
  //   var response =
  //       await _catalogueService.getStatusAndAppName('UserMsgStatusEnum');
  //   if (response != null && response['dropdown'] != null) {
  //     response['dropdown']
  //         .map((status) => statusList.addAll([
  //               DropdownItem(
  //                   label: status['name'].toString().replaceAll('_', " "),
  //                   value: status['code'])
  //             ]))
  //         .toList();
  //     _statusMultiDropdownController.setItems(statusList);
  //     setState(() {});
  //   }
  // }

  // getListOfPersona(String appName) async {
  //   showLoaderDialog(context);
  //   var response =
  //       await _communicationService.getListOfPersonas(appName: appName);
  //   personasList.clear();
  //   List dataList = response['dropdown'];
  //   if (response != null &&
  //       response['dropdown'] != null &&
  //       dataList.isNotEmpty) {
  //     setState(() {
  //       for (int i = 0; i < dataList.length; i++) {
  //         if (dataList[i]['name'] != null && dataList[i]['code'] != null) {
  //           personasList.add(
  //             DropdownItem(
  //                 label: dataList[i]['name'].toString().replaceAll('_', " "),
  //                 value: dataList[i]['code']),
  //           );
  //         }
  //       }
  //       _personaMultiDropdownController.setItems(personasList);
  //       personaDropdownEnabled = true;
  //     });
  //   } else {
  //     personasList = [];
  //     _personaMultiDropdownController.clearAll();
  //   }
  //   await Future.delayed(const Duration(milliseconds: 1000));
  //   closeLoaderDialog(context);
  // }

  Future<void> getListOfZones() async {
    final response = await _catalogueService.getListOfZones();
    if (response != null) {
      selectedZones.clear();
      setState(() {
        if (response != null && response['zoneList'] != null) {
          for (var i = 0; i < response['zoneList'].length; i++) {
            selectedZones.add(response['zoneList'][i]);
          }
        }
      });
      await Future.delayed(const Duration(milliseconds: 1000), () {
        getListOfStatesBasedOnZones();
      });
      debugPrint('');
    }
  }

  getListOfStatesBasedOnZones() async {
    showLoaderDialog(context);
    final response = await _catalogueService.getListOfAllStates();
    statesList.clear();
    if (response != null) {
      setState(() {
        if (response['states'] != null) {
          response['states']
              .map((state) => statesList.addAll([
                    DropdownItem(
                        label: state['stateName'], value: state['stateCode'])
                  ]))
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

  getListOfRegionsBasedOnState(List<String> states) async {
    showLoaderDialog(context);
    final postResponse =
        await _catalogueService.getListOfAllManMadeRegions(states);
    regionsList.clear();
    if (postResponse != null) {
      var response = postResponse['manMadeRegions'];
      if (response != null || response.isNotEmpty) {
        setState(() {
          for (var region in response) {
            regionsList.add(
              DropdownItem(
                label: region['regionName'],
                value: region['regionCode'],
              ),
            );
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
      List<String> states, List<String> regions) async {
    showLoaderDialog(context);
    final response =
        await _catalogueService.getDistrictsByStateAndRegion(states, regions);
    districtsList.clear();
    if (response != null &&
        response['districts'] != null &&
        response['districts'].isNotEmpty) {
      setState(() {
        for (var district in response['districts']) {
          districtsList.add(
            DropdownItem(
              label: district['districtName'],
              value: district['districtCode'],
            ),
          );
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

  Future<int> getRetailerLiftingThresholdCount(
      String stateCode, String regionCode) async {
    try {
      final response = await _catalogueService.getRetailerLiftingThresholdCount(
          stateCode, regionCode);
      debugPrint('');
      if (response != null && response['count'] != null) {
        totalDataCount = response['count'] as int;
        return totalDataCount;
      } else {
        return 0;
      }
    } catch (e) {
      debugPrint('getRetailerLiftingThresholdCount exception $e');
      return 0;
    }
  }

  void applyFilter() {
    List<DataModel> filtered = masterData.where((item) {
      debugPrint('');
      final stateMatch = selectedStates.isEmpty
          ? true
          : selectedStates.contains(item.stateCode);

      final regionMatch = selectedRegions.isEmpty
          ? true
          : selectedRegions.contains(item.regionCode);

      final districtMatch = selectedDistricts.isEmpty
          ? true
          : selectedDistricts.contains(item.districtCode);

      debugPrint('');
      final statusMatch =
          selectedStatus.isEmpty ? true : selectedStatus.contains(item.status);
      debugPrint('');

      return stateMatch && regionMatch && districtMatch && statusMatch;
    }).toList();

    setState(() {
      _data = filtered;
    });

    debugPrint("Filtered Data Count: ${_data.length}");
  }

  Future fetchData(currentPage, listLength) async {
    setState(() {
      dataList = [];
      masterData = [];
      _data = [];
      _isLoading = true;
    });
    var responseBody = await _catalogueService.getRetailerLiftingThreshold();
    debugPrint('');
    List<DataModel> newData = [];
    setState(() {});
    if (responseBody != null) {
      if (responseBody != null && responseBody.isNotEmpty) {
        for (int i = 0; i < responseBody.length; i++) {
          var retailerLifting = responseBody[i];
          if (retailerLifting['district'] != null) {
            debugPrint('');
            var row = {
              "state": retailerLifting['state'] ?? "",
              "stateCode": retailerLifting['stateCode'] ?? "",
              "region": retailerLifting['region'] ?? "",
              "regionCode": retailerLifting['regionCode'] ?? "",
              "district": retailerLifting['district'] ?? '',
              "districtCode": retailerLifting['districtCode'] ?? '',
              "liftingThresholdForDoAndTsm":
                  retailerLifting['liftingThresholdForDoAndTsm'] ?? 0,
              "liftingThresholdForRh":
                  retailerLifting['liftingThresholdForRh'] ?? 0,
              "rollingPeriodDays": retailerLifting['rollingPeriodDays'] ?? 0,
              "monthCutoverDate": retailerLifting['monthCutoverDate'] ?? 0,
              "allowedDaysForDoAndTsm":
                  retailerLifting['allowedDaysForDoAndTsm'] ?? 0,
              "allowedDaysForRh": retailerLifting['allowedDaysForRh'] ?? 0,
              "defaultLiftingAction":
                  retailerLifting['defaultLiftingAction'] ?? "",
              "isActive": retailerLifting['isActive'],
              "updatedBy": retailerLifting['updatedBy'] ?? "",
              "status":
                  retailerLifting['isActive'] == true ? 'Active' : 'Inactive',
              "updateDateAndTime": retailerLifting['updatedByDate'] != null
                  ? retailerLifting['updatedByDate'].toString()
                  : '',
              "pk": retailerLifting['pk'],
            };

            if (retailerLifting['district'] == 'DEFAULT') {
              dataList.insert(0, row);
            } else {
              dataList.add(row);
            }
          } else {
            debugPrint('');
            final retailerLiftingThresholdCount =
                await getRetailerLiftingThresholdCount(
                    retailerLifting['stateCode'],
                    retailerLifting['regionCode']);
            dataList.add({
              "state": retailerLifting['state'] ?? "",
              "stateCode": retailerLifting['stateCode'] ?? "",
              "region": retailerLifting['region'] ?? "",
              "regionCode": retailerLifting['regionCode'] ?? "",
              "district": retailerLiftingThresholdCount == 1
                  ? 'ALL'
                  : retailerLiftingThresholdCount > 1
                      ? 'MULTIPLE'
                      : '',
              "districtCode": retailerLifting['districtCode'] ?? '',
              "liftingThresholdForDoAndTsm":
                  retailerLifting['liftingThresholdForDoAndTsm'] ?? 0,
              "liftingThresholdForRh":
                  retailerLifting['liftingThresholdForRh'] ?? 0,
              "rollingPeriodDays": retailerLifting['rollingPeriodDays'] ?? 0,
              "monthCutoverDate": retailerLifting['monthCutoverDate'] ?? 0,
              "allowedDaysForDoAndTsm":
                  retailerLifting['allowedDaysForDoAndTsm'] ?? 0,
              "allowedDaysForRh": retailerLifting['allowedDaysForRh'] ?? 0,
              "defaultLiftingAction":
                  retailerLifting['defaultLiftingAction'] ?? "",
              "isActive": retailerLifting['isActive'],
              "updatedBy": retailerLifting['updatedBy'] ?? "",
              "status":
                  retailerLifting['isActive'] == true ? 'Active' : 'Inactive',
              "updateDateAndTime": retailerLifting['updatedByDate'] != null
                  ? retailerLifting['updatedByDate'].toString()
                  : '',
              "pk": retailerLifting['pk'],
            });
          }
        }
        setState(() {
          bool hasDefault = dataList.first['district'] == 'DEFAULT';
          if (hasDefault && dataList.length > 1) {
            var defaultRow = dataList.first;
            var otherRows = dataList.sublist(1);

            otherRows.sort((a, b) {
              final dateA = a["updateDateAndTime"];
              final dateB = b["updateDateAndTime"];
              if (dateA == null || dateA.toString().isEmpty) return 1;
              if (dateB == null || dateB.toString().isEmpty) return -1;

              try {
                final parsedA = dateFormat.parse(dateA);
                final parsedB = dateFormat.parse(dateB);
                return parsedB.compareTo(parsedA);
              } catch (e) {
                return 0;
              }
            });

            dataList = [defaultRow, ...otherRows];
          } else {
            dataList.sort((a, b) {
              final dateA = a["updateDateAndTime"];
              final dateB = b["updateDateAndTime"];
              if (dateA == null || dateA.toString().isEmpty) return 1;
              if (dateB == null || dateB.toString().isEmpty) return -1;

              try {
                final parsedA = dateFormat.parse(dateA);
                final parsedB = dateFormat.parse(dateB);
                return parsedB.compareTo(parsedA);
              } catch (e) {
                return 0;
              }
            });
          }
        });
        debugPrint('');
        if (dataList.isNotEmpty) {
          newData = dataList.map((item) {
            return DataModel.fromJson(item);
          }).toList();
        }
        _data.addAll(newData);
        masterData = _data;
        _isLoading = false;
        setState(() {});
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

  void downloadExcelWeb(List<List<String>> tableData) async {
    final now = DateTime.now();
    final userId = await webStorage.getUserId();
    String fileName =
        "${userId}_Retailer_Lifting_Threshold_${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}_${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}";
    final excel = excelPackage.Excel.createExcel(); // Create a new Excel file
    final sheet = excel['Sheet1'];

    // Add table headers
    sheet.appendRow(
      tableData.first.map((e) => excelPackage.TextCellValue(e)).toList(),
    );

    // Add table rows
    for (var i = 1; i < tableData.length; i++) {
      sheet.appendRow(
        tableData[i].map((e) => excelPackage.TextCellValue(e)).toList(),
      );
    }

    // Convert Excel file to bytes
    final fileBytes = excel.encode();
    if (fileBytes == null) return;

    // Convert bytes to base64 string
    final base64 = base64Encode(fileBytes);

    // Create a link element to download the file
    final anchor = html.AnchorElement(
      href:
          "data:application/vnd.openxmlformats-officedocument.spreadsheetml.sheet;base64,$base64",
    )
      ..setAttribute("download", "$fileName.xlsx")
      ..click();

    html.Url.revokeObjectUrl(anchor.href!);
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
          title: 'Retailer Lifting Threshold',
        ),
        body: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 5, 24),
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
                      // Expanded(
                      //   flex: 2,
                      //   child: zonesList.isEmpty
                      //       ? MultiDropdown(
                      //           items: zonesList,
                      //           enabled: true,
                      //           searchEnabled: true,
                      //           fieldDecoration: FieldDecoration(
                      //             hintText: 'Zones',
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
                      //           items: zonesList,
                      //           enabled: true,
                      //           controller: _zonesMultiDropdownController,
                      //           searchEnabled: true,
                      //           chipDecoration: ChipDecoration(
                      //             backgroundColor: SiteTheme.primaryBtnColor,
                      //             wrap: false,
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
                      //             hintText: 'Zones',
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
                      //             debugPrint(
                      //                 "OnSelectionChange: $selectedItems");
                      //             selectedZones = selectedItems;
                      //             if (selectedZones!.isNotEmpty) {
                      //               _currentPage = 0;
                      //               await fetchData(_currentPage, listLength);
                      //               getListOfStatesBasedOnZones(selectedZones!);
                      //             } else {
                      //               if (selectedZones!.isEmpty) {
                      //                 selectedZones = null;
                      //               }
                      //               await fetchData(_currentPage, listLength);
                      //               setState(() {
                      //                 _currentPage = 0;
                      //                 _statesMultiDropdownController.clearAll();
                      //                 stateDropdownEnabled = false;
                      //               });
                      //             }
                      //             checkFilterApplied();
                      //           },
                      //         ),
                      // ),
                      // const SizedBox(
                      //   width: 20,
                      // ),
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

                                  if (selectedStates.isNotEmpty) {
                                    _currentPage = 0;
                                    getListOfRegionsBasedOnState(
                                        selectedStates);
                                    // await fetchData(_currentPage, listLength);
                                  } else {
                                    setState(() {
                                      _currentPage = 0;
                                      _regionsMultiDropdownController
                                          .clearAll();
                                      regionDropdownEnabled = false;
                                    });
                                  }
                                  applyFilter();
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

                                  if (selectedRegions.isNotEmpty) {
                                    _currentPage = 0;
                                    getListOfDistrictsBasedOnState(
                                        selectedStates, selectedRegions);
                                    // await fetchData(_currentPage, listLength);
                                  } else {
                                    setState(() {
                                      _currentPage = 0;
                                      _districtsMultiDropdownController
                                          .clearAll();
                                      districtDropdownEnabled = false;
                                    });
                                  }
                                  applyFilter();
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
                                  selectedDistricts = selectedItems;

                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  // await fetchData(_currentPage, listLength);
                                  applyFilter();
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
                                onSelectionChange: (selectedItems) async {
                                  debugPrint(
                                      "OnSelectionChange: $selectedItems");
                                  _currentPage = 0;
                                  selectedStatus = selectedItems;
                                  // await fetchData(_currentPage, listLength);
                                  applyFilter();
                                  checkFilterApplied();
                                },
                              ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SiteTheme.primaryBtnColor,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(2)),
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
                      // ElevatedButton(
                      //   onPressed: () {
                      //     applyFilter();
                      //   },
                      //   style: ElevatedButton.styleFrom(
                      //     backgroundColor: SiteTheme.primaryBtnColor,
                      //     shape: const RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.all(Radius.circular(2)),
                      //     ),
                      //     foregroundColor: Colors.white,
                      //   ),
                      //   child: const Text(
                      //     'Apply Filter',
                      //     style: TextStyle(
                      //       fontSize: 16,
                      //       color: Colors.white,
                      //       fontWeight: FontWeight.w500,
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 20,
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
                    // crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    // mainAxisSize: MainAxisSize.max,
                    children: [
                      ElevatedButton(
                        onPressed: enableUpdateMultipleBtn
                            ? () async {
                                final ids =
                                    selectedUserIds.toList(growable: false);
                                debugPrint('');
                                updateMultipleRetailerLifting(
                                    null, 'CREATE', ids);
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SiteTheme.primaryBtnColor,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(2)),
                          ),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text(
                          'Update Multiple',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      // Row(
                      //   children: [
                      //     // _startDateTime.text.isNotEmpty
                      //     //     ? GestureDetector(
                      //     //         onTap: () async {
                      //     //           _currentPage = 0;
                      //     //           _startDateTime.clear();
                      //     //           await fetchData(_currentPage, listLength);
                      //     //           checkFilterApplied();
                      //     //         },
                      //     //         child: Image.asset("images/close_vector.png",
                      //     //             width: 20,
                      //     //             height: 20,
                      //     //             color: SiteTheme.primaryBtnColor),
                      //     //       )
                      //     //     : const SizedBox(),
                      //     // const SizedBox(
                      //     //   width: 20,
                      //     // ),
                      //     ElevatedButton(
                      //       style: ElevatedButton.styleFrom(
                      //         backgroundColor: SiteTheme.primaryBtnColor,
                      //         shape: const RoundedRectangleBorder(
                      //           borderRadius:
                      //               BorderRadius.all(Radius.circular(2)),
                      //         ),
                      //         foregroundColor: Colors.white,
                      //       ),
                      //       onPressed: clearAllFilterButtonEnabled
                      //           ? () {
                      //               resetFilter();
                      //             }
                      //           : null,
                      //       child: const Text('Clear All Filters'),
                      //     ),
                      //   ],
                      // ),
                      Row(
                        // mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                            onPressed: () async {
                              List<String> headers = [
                                'State',
                                'Man-Made State (Region)',
                                'District',
                                'Retailer Lifting threshold (MT) DO/TSM Approval',
                                'Retailer Lifting threshold (MT) RH Approval',
                                'Rolling Period Days',
                                'Month Cutover Date',
                                'Days Allowed for DO/TSM to Approve',
                                'Days Allowed for RH to Approve',
                                'Lifting if missed by DO/TSM/RH',
                                'Status',
                                'Updated By',
                                'Update Date & Time',
                                'Unique Identifier',
                              ];
                              List<List<String>> data = [];
                              data.add(headers);
                              for (var i = 0; i < _data.length; i++) {
                                List<String> data2 = [];
                                var retailerLifting = _data[i];
                                data2.add(retailerLifting.state);
                                data2.add(retailerLifting.region);
                                data2.add(retailerLifting.district!);
                                data2.add(retailerLifting
                                    .liftingThresholdForDoAndTsm
                                    .toString());
                                data2.add(retailerLifting.liftingThresholdForRh
                                    .toString());
                                data2.add(retailerLifting.rollingPeriodDays
                                    .toString());
                                data2.add(retailerLifting.monthCutoverDate
                                    .toString());
                                data2.add(retailerLifting.allowedDaysForDoAndTsm
                                    .toString());
                                data2.add(retailerLifting.allowedDaysForRh
                                    .toString());
                                data2.add(retailerLifting.defaultLiftingAction);
                                data2.add(retailerLifting.isActive
                                    ? 'Active'
                                    : 'Inactive');
                                data2.add(retailerLifting.updatedBy);
                                data2.add(retailerLifting.updateDateAndTime);
                                data2.add(retailerLifting.pk);
                                data.add(data2);
                              }
                              downloadExcelWeb(data);
                              debugPrint('');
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
                          const SizedBox(
                            width: 20,
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              addOrEditRetailerLifting(null, 'CREATE');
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
                              'Add New Row',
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
                  height: 20,
                ),
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.67,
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
                                headingRowHeight: 80,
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
                                dataRowHeight: 60,
                                horizontalScrollController:
                                    horizontalController,
                                dragStartBehavior: DragStartBehavior.start,
                                showCheckboxColumn: true,
                                headingCheckboxTheme: const CheckboxThemeData(
                                    side: BorderSide(
                                        color: Colors.white, width: 2.0)),
                                checkboxHorizontalMargin: 12,
                                columnSpacing: 20,
                                wrapInCard: false,
                                minWidth: 2500,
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
                                  dataSource: _data,
                                  totalDataLength: totalDataCount,
                                  userRoleCode: userRoleCode,
                                  showNotificationDeleteAlert:
                                      showNotificationDeleteAlert,
                                  addOrEditRetailerLifting:
                                      addOrEditRetailerLifting,
                                  onRowSelectionChanged: onRowSelectionChanged,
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

  List<DataColumn2> get _columns {
    return [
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
          'Man-Made State (Region)',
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
          'Retailer Lifting threshold (MT)\nDO/TSM Approval',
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
          'Retailer Lifting threshold (MT)\nRH Approval',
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
      DataColumn2(
        // fixedWidth: 215,
        label: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rolling Period \nDays',
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Tooltip(
                decoration: const BoxDecoration(
                    color: Color.fromARGB(255, 98, 94, 150)),
                richMessage: WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: const Text(
                      'Defines the number of days for which the invoices can be selected by the dealer to allocate to retailer.',
                      style: TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.info,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      DataColumn2(
        fixedWidth: 170,
        label: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Month Cutover \nDate',
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Tooltip(
                decoration: const BoxDecoration(
                    color: Color.fromARGB(255, 98, 94, 150)),
                richMessage: WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: const Text(
                      'Defines date in current month till which previous month\'s invoices can be selected by the dealer to allocate to retailer. This supersedes Rolling Period Days.',
                      style: TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.info,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        //onSort: (columnIndex, ascending) => sort(columnIndex, ascending),
      ),
      const DataColumn2(
        label: Text(
          'Days Allowed for\nDO/TSM to Approve',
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
          'Days Allowed for\nRH to Approve',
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
          'Lifting if missed by\nDO/TSM/RH',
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
        fixedWidth: 130,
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
        fixedWidth: 130,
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
          'Updated By',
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
          'Update Date & Time',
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
  Set<int> _dessertSelections = {};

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
    required List<DataModel> dataSource,
    required int totalDataLength,
    required String? userRoleCode,
    required final Function(String, String, String) showNotificationDeleteAlert,
    required final Function(DataModel, String) addOrEditRetailerLifting,
    required final Function(String, bool) onRowSelectionChanged,
  })  : desserts = dataSource,
        userRoleCodeTable = userRoleCode,
        showNotificationDeleteAlertFunc = showNotificationDeleteAlert,
        totalDataCount = totalDataLength,
        addOrEditRetailerLiftingFunc = addOrEditRetailerLifting,
        onRowSelectionChangedFunc = onRowSelectionChanged;
  final BuildContext context;
  String? pathParameterVal, userRoleCodeTable;
  late List<DataModel> desserts;
  int _selectedCount = 0;
  bool hasRowTaps = false;
  bool hasRowHeightOverrides = false;
  bool hasZebraStripes = false;
  int totalDataCount = 0;
  Function showNotificationDeleteAlertFunc;
  Function addOrEditRetailerLiftingFunc;
  Function onRowSelectionChangedFunc;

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

  List<String> getSelectedPks() {
    return desserts
        .where((d) => d.selected)
        .map((d) => d.pk)
        .toList(growable: false);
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
      selected: item.selected,
      onSelectChanged: (value) {
        debugPrint('');
        if (value == null) return;
        debugPrint('');
        if (item.selected != value) {
          _selectedCount += value ? 1 : -1;
          // assert(_selectedCount >= 0);
          item.selected = value;
          debugPrint('');
          if (value) {
            // add if not present
            final exists = selectedDataRow.any((e) => e['pk'] == item.pk);
            if (!exists) {
              selectedDataRow.add({'pk': item.pk});
              debugPrint('');
            }
          } else {
            // remove if present
            selectedDataRow.removeWhere((e) => e['pk'] == item.pk);
            debugPrint('');
          }
          onRowSelectionChangedFunc(item.pk, value);
          debugPrint('');
          notifyListeners();
        }
      },
      cells: [
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.state),
            ),
          ),
        ),
        DataCell(
          SingleChildScrollView(child: SizedBox(child: Text(item.region))),
        ),
        DataCell(
          SingleChildScrollView(
            child: SizedBox(
              child: Text(item.district!),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.liftingThresholdForDoAndTsm.toString()),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.liftingThresholdForRh.toString()),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.rollingPeriodDays.toString()),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.monthCutoverDate.toString()),
          ),
        ),
        DataCell(SizedBox(child: Text(item.allowedDaysForDoAndTsm.toString()))),
        DataCell(
          SizedBox(
            child: Text(item.allowedDaysForRh.toString()),
          ),
        ),
        DataCell(
          SizedBox(
              child: Text(item.defaultLiftingAction == 'AUTO_APPROVE'
                  ? 'Auto-Approve'
                  : 'Auto-Decline')),
        ),
        DataCell(SizedBox(child: Text(item.isActive ? 'Active' : 'Inactive'))),
        DataCell(
          Center(
            child: Tooltip(
              message: 'Edit Retailer Lifting',
              child: GestureDetector(
                onTap: () async {
                  await addOrEditRetailerLiftingFunc(item, 'UPDATE');
                },
                child: Image.asset(
                  "images/editProfile.png",
                  color: Colors.black,
                  width: 20,
                  height: 20,
                ),
              ),
            ),
          ),
        ),
        DataCell(SizedBox(child: Text(item.updatedBy))),
        DataCell(SizedBox(child: Text(item.updateDateAndTime))),
        DataCell(
          SizedBox(child: Text(item.pk)),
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
    final select = checked ?? false;
    for (final dessert in desserts) {
      dessert.selected = select;
      onRowSelectionChangedFunc(dessert.pk, select);
    }
    _selectedCount = (checked ?? false) ? desserts.length : 0;
    notifyListeners();
  }
}

class DataModel {
  final String state;
  final String stateCode;
  final String region;
  final String regionCode;
  final String? district;
  final String? districtCode;
  final double liftingThresholdForDoAndTsm;
  final double liftingThresholdForRh;
  final int rollingPeriodDays;
  final int monthCutoverDate;
  final int allowedDaysForDoAndTsm;
  final int allowedDaysForRh;
  final String defaultLiftingAction;
  final String pk;
  final bool isActive;
  final String status;
  final String updatedBy;
  final String updateDateAndTime;
  bool selected;

  DataModel({
    required this.state,
    required this.stateCode,
    required this.region,
    required this.regionCode,
    required this.district,
    required this.districtCode,
    required this.liftingThresholdForDoAndTsm,
    required this.liftingThresholdForRh,
    required this.rollingPeriodDays,
    required this.monthCutoverDate,
    required this.allowedDaysForDoAndTsm,
    required this.allowedDaysForRh,
    required this.defaultLiftingAction,
    required this.pk,
    required this.isActive,
    required this.status,
    required this.updatedBy,
    required this.updateDateAndTime,
    required this.selected,
  });

  factory DataModel.fromJson(Map<String, dynamic> json) {
    return DataModel(
      selected: false,
      state: json['state'] ?? "",
      stateCode: json['stateCode'] ?? "",
      region: json['region'] ?? "",
      regionCode: json['regionCode'] ?? "",
      district: json['district'] ?? "",
      districtCode: json['districtCode'] ?? "",
      liftingThresholdForDoAndTsm: json['liftingThresholdForDoAndTsm'] ?? 0.0,
      liftingThresholdForRh: json['liftingThresholdForRh'] ?? 0.0,
      rollingPeriodDays: json['rollingPeriodDays'] ?? 0,
      monthCutoverDate: json['monthCutoverDate'] ?? 0,
      allowedDaysForDoAndTsm: json['allowedDaysForDoAndTsm'] ?? 0,
      allowedDaysForRh: json['allowedDaysForRh'] ?? 0,
      defaultLiftingAction: json['defaultLiftingAction'] ?? "",
      pk: json['pk'] ?? "",
      isActive: json['isActive'] ?? "",
      status: json['status'] ?? "",
      updatedBy: json['updatedBy'] ?? "",
      updateDateAndTime:
          json['updateDateAndTime'] != '' && json['updateDateAndTime'] != null
              ? intl.DateFormat('dd-MMM-yyyy hh:mm a').format(
                  intl.DateFormat('dd-MM-yyyy hh:mm a')
                      .parse(json['updateDateAndTime']))
              : "",
    );
  }
}
