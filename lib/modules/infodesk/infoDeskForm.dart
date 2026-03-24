import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/infodesk/announcementForm.dart';
import 'package:crm_admin_portal/modules/infodesk/brandListForm.dart';
import 'package:crm_admin_portal/modules/infodesk/catalogueForm.dart';
import 'package:crm_admin_portal/modules/infodesk/howToUseAppForm.dart';
import 'package:crm_admin_portal/modules/infodesk/otherDocumentForm.dart';
import 'package:crm_admin_portal/modules/infodesk/schemeForm.dart';
import 'package:flutter/material.dart' hide Key;
import 'package:go_router/go_router.dart';

import '../../common/bottomBar.dart';
import '../../common/navigation/appbar.dart';
import '../../common/services/webStorage.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/infoDeskServices.dart';

class InfoDeskForm extends StatefulWidget {
  const InfoDeskForm({super.key});

  @override
  State<InfoDeskForm> createState() => InfoDeskFormState();
}

class InfoDeskFormState extends State<InfoDeskForm> {
  final InfoDeskService _infoDeskService =
      InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  bool personaSelectedFlag = false,
      stateDropdownEnabled = false,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false;
  String? hpaiTextForPreview;
  List<String> selectedPersona = [];
  List<String> selectedZones = [],
      selectedStates = [],
      selectedRegions = [],
      selectedDistricts = [],
      selectedMenus = [];
  String qparams = '';
  final _geographyScrollController = ScrollController();
  final _personaScrollController = ScrollController();
  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> regionsList = [];
  List<DropdownItem<String>> districtsList = [];
  List<String> districtsListForTable = [];
  List<DropdownItem<String>> infoDeskMenus = [];
  final _zonesMultiDropdownController = MultiSelectController<String>();
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _regionsMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _infoMenuMultiDropdownController = MultiSelectController<String>();
  List personaList = [];
  List zones = [];
  final WebStorage webStorage = WebStorage();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool schemesMenuEnabled = false,
      catalogueMenuEnabled = false,
      announcementMenuEnabled = false,
      brandsMenuEnabled = false,
      howToUseAppMenuEnabled = false,
      otherDocumentsMenuEnabled = false;
  bool zoneSelectAllCheckedValue = false,
      stateSelectAllCheckedValue = false,
      regionSelectAllCheckedValue = false,
      districtSelectAllCheckedValue = false;
  List<String> zoneSelectAll = [],
      stateSelectAll = [],
      regionSelectAll = [],
      districtSelectAll = [];

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      initializeData();
    });
  }

  @override
  void dispose() async {
    super.dispose();
    _zonesMultiDropdownController.dispose();
    _statesMultiDropdownController.dispose();
    _districtsMultiDropdownController.dispose();
    _infoMenuMultiDropdownController.dispose();
    _geographyScrollController.dispose();
    _personaScrollController.dispose();
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      showLoaderDialog(context);
      await getListOfZones();
      await getListOfPersona();
      await Future.delayed(const Duration(milliseconds: 1000));
      closeLoaderDialog(context);
    }
    // remove bannerDataObj and hpaiDataObj
    await webStorage.deleteDataByKey('bannerDataObj');
    await webStorage.deleteDataByKey('hpaiDataObj');
    await webStorage.deleteDataByKey('hpaiCodeObj');
    await webStorage.deleteDataByKey('popUpDataObj');
    await webStorage.deleteDataByKey('pushDataObj');
    await webStorage.deleteDataByKey('confirmationsObj');
  }

  getListOfPersona() async {
    String appName =
        qparams.contains('udaanconnect') ? 'UDAAN_CONNECT' : 'UDAAN_PRO';
    var response = await _infoDeskService.getListOfPersonas(appName: appName);
    List dataList = response['dropdown'];
    if (dataList.isNotEmpty) {
      for (int i = 0; i < dataList.length; i++) {
        if (dataList[i]['name'] != null && dataList[i]['code'] != null) {
          if (dataList[i]['code'] != 'DEALER_STAFF' && dataList[i]['code'] != 'SP_STAFF') {
            personaList.add({
              'personaName':
                  personaCapitalize(dataList[i]['name'].replaceAll('_', " ")),
              'personaVal': dataList[i]['code'],
              'personaFlag': false
            });
          }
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
    final response = await _infoDeskService.getListOfZones();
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
    final response = await _infoDeskService.getListOfStatesBasedOnZones(zones);
    statesList.clear();
    districtsListForTable.clear();
    districtsList.clear();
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

  getListOfRegionsBasedOnState(List<String> zones, List<String> states) async {
    showLoaderDialog(context);
    final postResponse =
        await _infoDeskService.getListOfRegionBasedOnZonesStates(zones, states);
    regionsList.clear();
    districtsListForTable.clear();
    districtsList.clear();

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
        });
      } else {
        setState(() {
          _regionsMultiDropdownController.setItems(regionsList);
        });
      }
    }

    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) closeLoaderDialog(context);
  }

  getListOfDistrictsBasedOnRegion(
      List<String> zones, List<String> states, List<String> regions) async {
    showLoaderDialog(context);
    final response = await _infoDeskService.getListOfDistrictBasedOnZonesStates(
        zones, states, regions);
    districtsListForTable.clear();
    districtsList.clear();
    if (response != null || response.isNotEmpty) {
      setState(() {
        for (int i = 0; i < response.length; i++) {
          districtsList
              .add(DropdownItem(label: response[i], value: response[i]));
          districtsListForTable.add(response[i]);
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

  getInfoDeskMenusForPersonaAndApp() async {
    showLoaderDialog(context);
    String appName =
        qparams.contains('udaanconnect') ? 'UDAAN_CONNECT' : 'UDAAN_PRO';
    List tempPersonaList =
        personaList.where((element) => element['personaFlag'] == true).toList();
    selectedPersona.clear();
    for (var personaList in tempPersonaList) {
      selectedPersona.add(personaList['personaVal']);
    }
    final response = await _infoDeskService.getListOfMenusForPersonaAndApp(
        appName, selectedPersona);
    if (response['dropdown'] != null) {
      List responseObj = response['dropdown'];
      infoDeskMenus.clear();
      if (responseObj.isNotEmpty) {
        setState(() {
          for (int i = 0; i < responseObj.length; i++) {
            if (responseObj[i]['code'] != 'POP_UP_SURVEYS') {
              infoDeskMenus.add(DropdownItem(
                  label: responseObj[i]['name'],
                  value: responseObj[i]['code']));
            }
          }
        });
        _infoMenuMultiDropdownController.setItems(infoDeskMenus);
      }
    }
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

  loadMenuItemsForSelectedMenu(value) async {
    setState(() {
      schemesMenuEnabled = false;
      catalogueMenuEnabled = false;
      announcementMenuEnabled = false;
      brandsMenuEnabled = false;
      howToUseAppMenuEnabled = false;
      otherDocumentsMenuEnabled = false;
    });
    switch (value) {
      case 'SCHEMES':
        setState(() {
          schemesMenuEnabled = true;
        });
        break;
      case 'CATALOGUE':
        setState(() {
          catalogueMenuEnabled = true;
        });
        break;
      case 'ANNOUNCEMENTS':
        setState(() {
          announcementMenuEnabled = true;
        });
        break;
      case 'BRAND_APPROVAL_LIST':
        setState(() {
          brandsMenuEnabled = true;
        });
        break;
      case 'HOW_TO_USE_THE_APP':
        setState(() {
          howToUseAppMenuEnabled = true;
        });
        break;
      case 'OTHER_DOCUMENTS':
        setState(() {
          otherDocumentsMenuEnabled = true;
        });
        break;
    }
  }

  resetData() async {
    setState(() {
      selectedZones = [];
      selectedStates = [];
      selectedRegions = [];
      selectedDistricts = [];
      selectedMenus = [];
      infoDeskMenus.clear();
      _zonesMultiDropdownController.clearAll();
      _statesMultiDropdownController.clearAll();
      _regionsMultiDropdownController.clearAll();
      _districtsMultiDropdownController.clearAll();
      _infoMenuMultiDropdownController.clearAll();
      for (var persona in personaList) {
        if (persona['personaFlag'] == true) {
          persona['personaFlag'] = false;
        }
      }
      schemesMenuEnabled = false;
      catalogueMenuEnabled = false;
      announcementMenuEnabled = false;
      brandsMenuEnabled = false;
      howToUseAppMenuEnabled = false;
      otherDocumentsMenuEnabled = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    qparams = GoRouterState.of(context).uri.path;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        context.go('/infodeskmgmt/dashboard');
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
                    Container(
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
                              child: Form(
                                key: _formKey,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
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
                                          width: 300,
                                          margin:
                                              const EdgeInsets.only(bottom: 10),
                                          child: zonesList.isEmpty
                                              ? MultiDropdown(
                                                  items: zonesList,
                                                  enabled: true,
                                                  searchEnabled: true,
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
                                                )
                                              : MultiDropdown(
                                                  items: zonesList,
                                                  controller:
                                                      _zonesMultiDropdownController,
                                                  enabled: true,
                                                  searchEnabled: true,
                                                  chipDecoration:
                                                      ChipDecoration(
                                                    backgroundColor: SiteTheme
                                                        .primaryBtnColor,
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
                                                          color: Colors
                                                              .transparent),
                                                      activeColor:
                                                          Colors.transparent,
                                                      fillColor:
                                                          WidgetStateColor
                                                              .resolveWith(
                                                                  (states) {
                                                        if (states.contains(
                                                            WidgetState
                                                                .selected)) {
                                                          return SiteTheme
                                                              .primaryBtnColor;
                                                        }
                                                        return Colors
                                                            .transparent;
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
                                                    backgroundColor:
                                                        Colors.white,
                                                    selectedBackgroundColor:
                                                        Colors.grey[400],
                                                    selectedIcon: Icon(
                                                      Icons.check_box,
                                                      color: SiteTheme
                                                          .primaryBtnColor,
                                                    ),
                                                    disabledIcon: Icon(
                                                      Icons.lock,
                                                      color:
                                                          Colors.grey.shade300,
                                                    ),
                                                  ),
                                                  validator: (value) {
                                                    if (value == null ||
                                                        value.isEmpty) {
                                                      return 'Please select a zone';
                                                    }
                                                    return null;
                                                  },
                                                  onSelectionChange:
                                                      (selectedItems) {
                                                    debugPrint(
                                                        "OnZoneSelectionChange: $selectedItems");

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
                                                    selectedZones =
                                                        selectedItems;
                                                    if (selectedZones
                                                        .isNotEmpty) {
                                                      getListOfStatesBasedOnZones(
                                                          selectedZones);
                                                      stateDropdownEnabled =
                                                          true;
                                                    } else {
                                                      setState(() {
                                                        _statesMultiDropdownController
                                                            .clearAll();
                                                        stateDropdownEnabled =
                                                            false;

                                                        selectedMenus = [];
                                                        schemesMenuEnabled =
                                                            false;
                                                        catalogueMenuEnabled =
                                                            false;
                                                        announcementMenuEnabled =
                                                            false;
                                                        brandsMenuEnabled =
                                                            false;
                                                        howToUseAppMenuEnabled =
                                                            false;
                                                        otherDocumentsMenuEnabled =
                                                            false;

                                                        selectedMenus = [];
                                                        infoDeskMenus.clear();
                                                        _infoMenuMultiDropdownController
                                                            .clearAll();
                                                        for (var persona
                                                            in personaList) {
                                                          if (persona[
                                                                  'personaFlag'] ==
                                                              true) {
                                                            persona['personaFlag'] =
                                                                false;
                                                          }
                                                        }
                                                      });
                                                    }
                                                  },
                                                ),
                                        ),
                                        const SizedBox(
                                          width: 60,
                                        ),
                                        Container(
                                          width: 300,
                                          margin:
                                              const EdgeInsets.only(bottom: 10),
                                          child: statesList.isEmpty
                                              ? MultiDropdown(
                                                  items: regionsList,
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
                                                  chipDecoration:
                                                      ChipDecoration(
                                                    backgroundColor: SiteTheme
                                                        .primaryBtnColor,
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
                                                          color: Colors
                                                              .transparent),
                                                      activeColor:
                                                          Colors.transparent,
                                                      fillColor:
                                                          WidgetStateColor
                                                              .resolveWith(
                                                                  (states) {
                                                        if (states.contains(
                                                            WidgetState
                                                                .selected)) {
                                                          return SiteTheme
                                                              .primaryBtnColor;
                                                        }
                                                        return Colors
                                                            .transparent;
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
                                                    backgroundColor:
                                                        Colors.white,
                                                    selectedBackgroundColor:
                                                        Colors.grey[400],
                                                    selectedIcon: Icon(
                                                      Icons.check_box,
                                                      color: SiteTheme
                                                          .primaryBtnColor,
                                                    ),
                                                    disabledIcon: Icon(
                                                      Icons.lock,
                                                      color:
                                                          Colors.grey.shade300,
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
                                                      await getListOfRegionsBasedOnState(
                                                        selectedZones,
                                                        selectedStates,
                                                      );
                                                      regionDropdownEnabled =
                                                          true;
                                                    } else {
                                                      setState(() {
                                                        _regionsMultiDropdownController
                                                            .clearAll();
                                                        regionDropdownEnabled =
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
                                          width: 300,
                                          margin:
                                              const EdgeInsets.only(bottom: 10),
                                          child: statesList.isEmpty
                                              ? MultiDropdown(
                                                  items: statesList,
                                                  enabled:
                                                      regionDropdownEnabled,
                                                  searchEnabled: true,
                                                  fieldDecoration:
                                                      FieldDecoration(
                                                    hintText: 'Select Regions',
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
                                                  items: regionsList,
                                                  enabled:
                                                      regionDropdownEnabled,
                                                  controller:
                                                      _regionsMultiDropdownController,
                                                  searchEnabled: true,
                                                  chipDecoration:
                                                      ChipDecoration(
                                                    backgroundColor: SiteTheme
                                                        .primaryBtnColor,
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
                                                    hintText: 'Select Regions',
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
                                                          regionSelectAllCheckedValue
                                                              ? Colors
                                                                  .grey.shade400
                                                              : Colors.white,
                                                      dense: true,
                                                      overlayColor:
                                                          WidgetStateColor
                                                              .transparent,
                                                      side: const BorderSide(
                                                          color: Colors
                                                              .transparent),
                                                      activeColor:
                                                          Colors.transparent,
                                                      fillColor:
                                                          WidgetStateColor
                                                              .resolveWith(
                                                                  (states) {
                                                        if (states.contains(
                                                            WidgetState
                                                                .selected)) {
                                                          return SiteTheme
                                                              .primaryBtnColor;
                                                        }
                                                        return Colors
                                                            .transparent;
                                                      }),
                                                      title: const Text(
                                                        "Select All",
                                                        style: TextStyle(
                                                            fontSize: 14),
                                                      ),
                                                      value:
                                                          regionSelectAllCheckedValue,
                                                      contentPadding:
                                                          const EdgeInsets.only(
                                                              left: 18,
                                                              right: 20),
                                                      onChanged: (newValue) {
                                                        setState(() {
                                                          regionSelectAllCheckedValue =
                                                              newValue!;
                                                        });
                                                        if (regionSelectAllCheckedValue) {
                                                          _regionsMultiDropdownController
                                                              .selectAll();
                                                        } else {
                                                          _regionsMultiDropdownController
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
                                                    backgroundColor:
                                                        Colors.white,
                                                    selectedBackgroundColor:
                                                        Colors.grey[400],
                                                    selectedIcon: Icon(
                                                      Icons.check_box,
                                                      color: SiteTheme
                                                          .primaryBtnColor,
                                                    ),
                                                    disabledIcon: Icon(
                                                      Icons.lock,
                                                      color:
                                                          Colors.grey.shade300,
                                                    ),
                                                  ),
                                                  validator: (value) {
                                                    if (value == null ||
                                                        value.isEmpty) {
                                                      return 'Please select a region';
                                                    }
                                                    return null;
                                                  },
                                                  onSelectionChange:
                                                      (selectedItems) {
                                                    debugPrint(
                                                        "OnSelectionChange: $selectedItems");

                                                    if (!regionSelectAllCheckedValue &&
                                                        selectedItems.length ==
                                                            regionsList
                                                                .length) {
                                                      setState(() {
                                                        regionSelectAllCheckedValue =
                                                            false;
                                                      });
                                                    } else if (regionSelectAllCheckedValue &&
                                                        selectedItems.length <
                                                            regionsList
                                                                .length) {
                                                      setState(() {
                                                        regionSelectAllCheckedValue =
                                                            false;
                                                      });
                                                    }
                                                    selectedRegions =
                                                        selectedItems;

                                                    if (selectedRegions
                                                        .isNotEmpty) {
                                                      getListOfDistrictsBasedOnRegion(
                                                          selectedZones,
                                                          selectedStates,
                                                          selectedRegions);
                                                      districtDropdownEnabled =
                                                          true;
                                                    } else {
                                                      setState(() {
                                                        _districtsMultiDropdownController
                                                            .clearAll();
                                                        districtDropdownEnabled =
                                                            false;
                                                        districtsListForTable
                                                            .clear();
                                                        districtsList.clear();
                                                      });
                                                    }
                                                  },
                                                ),
                                        ),
                                        // const SizedBox(
                                        //   width: 60,
                                        // ),
                                        // Container(
                                        //   width: 300,
                                        //   margin:
                                        //       const EdgeInsets.only(bottom: 10),
                                        //   child: districtsList.isEmpty
                                        //       ? MultiDropdown(
                                        //           items: districtsList,
                                        //           enabled:
                                        //               districtDropdownEnabled,
                                        //           searchEnabled: true,
                                        //           fieldDecoration:
                                        //               FieldDecoration(
                                        //             hintText:
                                        //                 'Select Districts',
                                        //             borderRadius: 2,
                                        //             hintStyle: const TextStyle(
                                        //               color: Colors.black87,
                                        //             ),
                                        //             showClearIcon: false,
                                        //             border: OutlineInputBorder(
                                        //               borderRadius:
                                        //                   BorderRadius.circular(
                                        //                       5),
                                        //               borderSide:
                                        //                   const BorderSide(
                                        //                 color: Colors.grey,
                                        //               ),
                                        //             ),
                                        //             focusedBorder:
                                        //                 OutlineInputBorder(
                                        //               borderRadius:
                                        //                   BorderRadius.circular(
                                        //                       5),
                                        //               borderSide:
                                        //                   const BorderSide(
                                        //                 color: Colors.black87,
                                        //               ),
                                        //             ),
                                        //           ),
                                        //         )
                                        //       : MultiDropdown(
                                        //           items: districtsList,
                                        //           enabled:
                                        //               districtDropdownEnabled,
                                        //           controller:
                                        //               _districtsMultiDropdownController,
                                        //           searchEnabled: true,
                                        //           chipDecoration:
                                        //               ChipDecoration(
                                        //             backgroundColor: SiteTheme
                                        //                 .primaryBtnColor,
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
                                        //           fieldDecoration:
                                        //               FieldDecoration(
                                        //             hintText:
                                        //                 'Select Districts',
                                        //             borderRadius: 2,
                                        //             hintStyle: const TextStyle(
                                        //               color: Colors.black87,
                                        //             ),
                                        //             showClearIcon: false,
                                        //             border: OutlineInputBorder(
                                        //               borderRadius:
                                        //                   BorderRadius.circular(
                                        //                       5),
                                        //               borderSide:
                                        //                   const BorderSide(
                                        //                 color: Colors.grey,
                                        //               ),
                                        //             ),
                                        //             focusedBorder:
                                        //                 OutlineInputBorder(
                                        //               borderRadius:
                                        //                   BorderRadius.circular(
                                        //                       5),
                                        //               borderSide:
                                        //                   const BorderSide(
                                        //                 color: Colors.black87,
                                        //               ),
                                        //             ),
                                        //           ),
                                        //           dropdownDecoration:
                                        //               DropdownDecoration(
                                        //             elevation: 3,
                                        //             maxHeight: 350,
                                        //             header: CheckboxListTile(
                                        //               tileColor:
                                        //                   districtSelectAllCheckedValue
                                        //                       ? Colors
                                        //                           .grey.shade400
                                        //                       : Colors.white,
                                        //               dense: true,
                                        //               overlayColor:
                                        //                   WidgetStateColor
                                        //                       .transparent,
                                        //               side: const BorderSide(
                                        //                   color: Colors
                                        //                       .transparent),
                                        //               activeColor:
                                        //                   Colors.transparent,
                                        //               fillColor:
                                        //                   WidgetStateColor
                                        //                       .resolveWith(
                                        //                           (states) {
                                        //                 if (states.contains(
                                        //                     WidgetState
                                        //                         .selected)) {
                                        //                   return SiteTheme
                                        //                       .primaryBtnColor;
                                        //                 }
                                        //                 return Colors
                                        //                     .transparent;
                                        //               }),
                                        //               title: const Text(
                                        //                 "Select All",
                                        //                 style: TextStyle(
                                        //                     fontSize: 14),
                                        //               ),
                                        //               value:
                                        //                   districtSelectAllCheckedValue,
                                        //               contentPadding:
                                        //                   const EdgeInsets.only(
                                        //                       left: 18,
                                        //                       right: 20),
                                        //               onChanged: (newValue) {
                                        //                 setState(() {
                                        //                   districtSelectAllCheckedValue =
                                        //                       newValue!;
                                        //                 });
                                        //                 if (districtSelectAllCheckedValue) {
                                        //                   _districtsMultiDropdownController
                                        //                       .selectAll();
                                        //                 } else {
                                        //                   _districtsMultiDropdownController
                                        //                       .clearAll();
                                        //                 }
                                        //               },
                                        //               controlAffinity:
                                        //                   ListTileControlAffinity
                                        //                       .trailing,
                                        //             ),
                                        //             borderRadius:
                                        //                 const BorderRadius.all(
                                        //                     Radius.circular(5)),
                                        //           ),
                                        //           dropdownItemDecoration:
                                        //               DropdownItemDecoration(
                                        //             textColor: Colors.black,
                                        //             backgroundColor:
                                        //                 Colors.white,
                                        //             selectedBackgroundColor:
                                        //                 Colors.grey[400],
                                        //             selectedIcon: Icon(
                                        //               Icons.check_box,
                                        //               color: SiteTheme
                                        //                   .primaryBtnColor,
                                        //             ),
                                        //             disabledIcon: Icon(
                                        //               Icons.lock,
                                        //               color:
                                        //                   Colors.grey.shade300,
                                        //             ),
                                        //           ),
                                        //           validator: (value) {
                                        //             if (value == null ||
                                        //                 value.isEmpty) {
                                        //               return 'Please select a district';
                                        //             }
                                        //             return null;
                                        //           },
                                        //           onSelectionChange:
                                        //               (selectedItems) {
                                        //             debugPrint(
                                        //                 "OnSelectionChange: $selectedItems");

                                        //             if (!districtSelectAllCheckedValue &&
                                        //                 selectedItems.length ==
                                        //                     districtsList
                                        //                         .length) {
                                        //               setState(() {
                                        //                 districtSelectAllCheckedValue =
                                        //                     false;
                                        //               });
                                        //             } else if (districtSelectAllCheckedValue &&
                                        //                 selectedItems.length <
                                        //                     districtsList
                                        //                         .length) {
                                        //               setState(() {
                                        //                 districtSelectAllCheckedValue =
                                        //                     false;
                                        //               });
                                        //             }
                                        //             setState(() {
                                        //               selectedDistricts =
                                        //                   selectedItems;
                                        //             });
                                        //           },
                                        //         ),
                                        // ),
                                      ],
                                    ),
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
                                        //scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 300,
                                              margin: const EdgeInsets.only(
                                                  bottom: 10),
                                              child: const Text('Persona'),
                                            ),
                                            Expanded(
                                              child: Wrap(
                                                spacing: 60.0,
                                                runSpacing: 8.0,
                                                children: [
                                                  if (personaList.isNotEmpty)
                                                    for (var i = 0;
                                                        i < personaList.length;
                                                        i++) ...[
                                                      Container(
                                                        width: 300,
                                                        margin: const EdgeInsets
                                                            .only(bottom: 10),
                                                        decoration:
                                                            BoxDecoration(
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
                                                                  i]
                                                              ['personaName']),
                                                          value: personaList[i]
                                                              ['personaFlag'],
                                                          onChanged:personaList[i]['personaVal'] == 'INFLUENCER'
                                                              ? null
                                                              : (newValue) async {
                                                            String appName = qparams
                                                                    .contains(
                                                                        'udaanconnect')
                                                                ? 'UDAAN_CONNECT'
                                                                : 'UDAAN_PRO';
                                                            if (_formKey
                                                                .currentState!
                                                                .validate()) {
                                                              setState(() {
                                                                selectedMenus =
                                                                    [];
                                                                schemesMenuEnabled =
                                                                    false;
                                                                catalogueMenuEnabled =
                                                                    false;
                                                                announcementMenuEnabled =
                                                                    false;
                                                                brandsMenuEnabled =
                                                                    false;
                                                                howToUseAppMenuEnabled =
                                                                    false;
                                                                otherDocumentsMenuEnabled =
                                                                    false;

                                                                debugPrint('');
                                                                // if (appName ==
                                                                //     'UDAAN_PRO') {
                                                                //   int doIndex = personaList.indexWhere(
                                                                //       (element) =>
                                                                //           element[
                                                                //               'personaVal'] ==
                                                                //           'SO');

                                                                //   int tsmIndex =
                                                                //       personaList.indexWhere((element) =>
                                                                //           element[
                                                                //               'personaVal'] ==
                                                                //           'TSM');

                                                                //   int rhIndex = personaList.indexWhere(
                                                                //       (element) =>
                                                                //           element[
                                                                //               'personaVal'] ==
                                                                //           'RH');
                                                                //   int tsoIndex =
                                                                //       personaList.indexWhere((element) =>
                                                                //           element[
                                                                //               'personaVal'] ==
                                                                //           'TSO');
                                                                //   if (personaList[
                                                                //               i]
                                                                //           [
                                                                //           'personaVal'] ==
                                                                //       'TSO') {
                                                                //     debugPrint(
                                                                //         '');
                                                                //     if (personaList[i]
                                                                //             [
                                                                //             'personaFlag'] ==
                                                                //         false) {
                                                                //       debugPrint(
                                                                //           '');
                                                                //       setState(
                                                                //           () {
                                                                //         personaList[i]['personaFlag'] =
                                                                //             newValue;

                                                                //         personaList[tsmIndex]['personaFlag'] =
                                                                //             false;

                                                                //         personaList[doIndex]['personaFlag'] =
                                                                //             false;

                                                                //         personaList[rhIndex]['personaFlag'] =
                                                                //             false;
                                                                //       });
                                                                //     } else {
                                                                //       setState(
                                                                //           () {
                                                                //         personaList[i]['personaFlag'] =
                                                                //             newValue;
                                                                //       });
                                                                //     }
                                                                //   } else {
                                                                //     setState(
                                                                //         () {
                                                                //       personaList[i]
                                                                //               [
                                                                //               'personaFlag'] =
                                                                //           newValue;

                                                                //       personaList[tsoIndex]
                                                                //               [
                                                                //               'personaFlag'] =
                                                                //           false;
                                                                //     });
                                                                //   }
                                                                // } else {
                                                                // personaList.map(
                                                                //     (item) {
                                                                //   if (item[
                                                                //           'personaFlag'] ==
                                                                //       true) {
                                                                //     item['personaFlag'] =
                                                                //         false;
                                                                //   }
                                                                // }).toList();

                                                                personaList[i][
                                                                        'personaFlag'] =
                                                                    newValue;
                                                                // }
                                                              });
                                                              debugPrint(
                                                                  'personaList $personaList');

                                                              if (personaList.any(
                                                                  (persona) =>
                                                                      persona[
                                                                          'personaFlag'] ==
                                                                      true)) {
                                                                await getInfoDeskMenusForPersonaAndApp();
                                                              } else {
                                                                _infoMenuMultiDropdownController
                                                                    .clearAll();
                                                                infoDeskMenus
                                                                    .clear();
                                                                selectedMenus =
                                                                    [];
                                                                return;
                                                              }
                                                            }
                                                          },
                                                          controlAffinity:
                                                              ListTileControlAffinity
                                                                  .leading, //  <-- leading Checkbox
                                                        ),
                                                      ),
                                                    ],
                                                ],
                                              ),
                                            ),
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
                                          'Please Select atleast one or more Persona.',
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
                                  const SizedBox(
                                    width: 300,
                                    child: Text('Menu'),
                                  ),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        SizedBox(
                                          width: 300,
                                          child: MultiDropdown(
                                            singleSelect: true,
                                            items: infoDeskMenus,
                                            controller:
                                                _infoMenuMultiDropdownController,
                                            enabled: infoDeskMenus.isNotEmpty,
                                            searchEnabled: false,
                                            chipDecoration: ChipDecoration(
                                              backgroundColor:
                                                  SiteTheme.primaryBtnColor,
                                              wrap: true,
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
                                              hintText: 'Select Menu',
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
                                                const DropdownDecoration(
                                              elevation: 3,
                                              maxHeight: 250,
                                              borderRadius: BorderRadius.all(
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
                                                return 'Please select Menu';
                                              }
                                              return null;
                                            },
                                            onSelectionChange:
                                                (selectedItems) async {
                                              debugPrint(
                                                  "OnSelectionChange: $selectedItems");
                                              setState(() {
                                                selectedMenus = selectedItems;
                                              });
                                              if (selectedMenus.isNotEmpty) {
                                                await loadMenuItemsForSelectedMenu(
                                                    selectedMenus[0]);
                                              }
                                            },
                                          ),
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
                                            resetData();
                                          },
                                          child: const Text('Clear Filters'),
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
                            if (districtsListForTable.isNotEmpty &&
                                (schemesMenuEnabled ||
                                    announcementMenuEnabled ||
                                    brandsMenuEnabled ||
                                    catalogueMenuEnabled ||
                                    howToUseAppMenuEnabled ||
                                    otherDocumentsMenuEnabled)) ...[
                              Visibility(
                                visible: schemesMenuEnabled,
                                child: SchemeForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                              Visibility(
                                visible: announcementMenuEnabled,
                                child: AnnouncementForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                              Visibility(
                                visible: brandsMenuEnabled,
                                child: BrandListForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                              Visibility(
                                visible: howToUseAppMenuEnabled,
                                child: HowToUseAppForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                              Visibility(
                                visible: otherDocumentsMenuEnabled,
                                child: OtherDocumentForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                              Visibility(
                                visible: catalogueMenuEnabled,
                                child: CatalogueForm(
                                  zones: selectedZones,
                                  states: selectedStates,
                                  regions: selectedRegions,
                                  districts: districtsListForTable,
                                  persona: selectedPersona,
                                  appName: qparams.contains('udaanconnect')
                                      ? 'UDAAN_CONNECT'
                                      : 'UDAAN_PRO',
                                ),
                              ),
                            ] else if (schemesMenuEnabled ||
                                announcementMenuEnabled ||
                                brandsMenuEnabled ||
                                catalogueMenuEnabled ||
                                howToUseAppMenuEnabled ||
                                otherDocumentsMenuEnabled) ...[
                              const SizedBox(
                                height: 25,
                              ),
                              Center(
                                child: Text(
                                  'Select Zone(s), State(s) & Region(s) to continue.',
                                  style: TextStyle(
                                    color: Colors.red[900],
                                    height: 2,
                                    fontSize: 11.5,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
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
