import 'dart:async';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/catalogue/retailerLiftingDashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:universal_html/html.dart' as html;

import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/catalogueServices.dart';

class AddEditRetailerLifting extends StatefulWidget {
  final DataModel? formData;
  final String mode;
  final VoidCallback fetchData;
  final bool isDefaultRow;

  const AddEditRetailerLifting(
      {super.key,
      required this.formData,
      required this.mode,
      required this.fetchData,
      required this.isDefaultRow});

  @override
  State<AddEditRetailerLifting> createState() => _AddEditRetailerLiftingState();
}

class _AddEditRetailerLiftingState extends State<AddEditRetailerLifting> {
  final CatalogueServices _catalogueService =
      CatalogueServices(sl<WebStorage>(), sl<SclHttpClient>());
  final WebStorage webStorage = WebStorage();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> regionsList = [];
  List<DropdownItem<String>> districtsList = [];
  List<DropdownItem<String>> statusList = [
    DropdownItem(label: 'Active', value: 'Active'),
    DropdownItem(label: 'Inactive', value: 'Inactive')
  ];
  List<DropdownItem<String>> liftingMissedList = [
    DropdownItem(label: 'Auto-Approve', value: 'Auto-Approve'),
    DropdownItem(label: 'Auto-Decline', value: 'Auto-Decline')
  ];
  bool stateDropdownEnabled = true,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      statusDropdownEnabled = true,
      liftingMissedDropdownEnabled = true;
  List<String> selectedZones = [],
      selectedStates = [],
      selectedRegions = [],
      selectedDistricts = [],
      selectedStatus = [],
      selectedLiftingMissed = [];
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _regionsMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();
  final _liftingMissedDropdownController = MultiSelectController<String>();

  final TextEditingController _retailerLiftingDOTSMApprove =
      TextEditingController();
  final TextEditingController _retailerLiftingRHApprove =
      TextEditingController();
  final TextEditingController _rollingPeriodDays = TextEditingController();
  final TextEditingController _monthCutOverDate = TextEditingController();
  final TextEditingController _daysAllowedDOTSMApprove =
      TextEditingController();
  final TextEditingController _daysAllowedRHApprove = TextEditingController();
  bool zoneSelectAllCheckedValue = false,
      stateSelectAllCheckedValue = false,
      regionSelectAllCheckedValue = false,
      districtSelectAllCheckedValue = false,
      checkForMedia = false;
  List<String> zoneSelectAll = [], stateSelectAll = [], districtSelectAll = [];
  String? imageNameForProduct,
      mimeTypeForProduct,
      base64StringForProduct,
      typeForImage,
      subTypeForImage;
  Uint8List? fileReadStreamProduct;
  String? aliasPkForEdit;
  bool _retailerLiftingDOTSMApproveError = false,
      _retailerLiftingRHApproveError = false,
      _rollingPeriodDaysError = false,
      _monthCutOverDateError = false,
      _daysAllowedDOTSMApproveError = false,
      _daysAllowedRHApproveError = false,
      _retailerLiftingDOTSMZeroNotAllowedError = false,
      _retailerLiftingRHZeroNotAllowedError = false;

  bool _retailerLiftingDOTSMBagsShow = false,
      _retailerLiftingRHBagsShow = false;

  @override
  void initState() {
    super.initState();
    intializeData();
  }

  intializeData() async {
    Future.delayed(Duration.zero, () async {
      // await getListOfZones();
      await getListOfAllStatesBasedOnZones();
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

  mtToBagsCalculation(String value) {
    if (value != '') {
      double mtValue = double.parse(value);
      double bagsValue = mtValue * 20;
      return bagsValue.toStringAsFixed(0);
    } else {
      return '';
    }
  }

  closeLoaderDialog(context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  validateFields() {
    if (widget.mode != 'UPDATE') {
      _formKey.currentState!.validate();
    }

    setState(() {
      _retailerLiftingDOTSMApproveError =
          _retailerLiftingDOTSMApprove.text.isEmpty;
      _retailerLiftingRHApproveError = _retailerLiftingRHApprove.text.isEmpty;
      _rollingPeriodDaysError = _rollingPeriodDays.text.isEmpty;
      _monthCutOverDateError = _monthCutOverDate.text.isEmpty;
      _daysAllowedDOTSMApproveError = _daysAllowedDOTSMApprove.text.isEmpty;
      _daysAllowedRHApproveError = _daysAllowedRHApprove.text.isEmpty;
      _retailerLiftingDOTSMZeroNotAllowedError =
          _retailerLiftingDOTSMApprove.text == '0';
      _retailerLiftingRHZeroNotAllowedError =
          _retailerLiftingRHApprove.text == '0';
    });

    if (widget.mode != 'UPDATE') {
      if (_retailerLiftingDOTSMApprove.text.isNotEmpty &&
          _retailerLiftingRHApprove.text.isNotEmpty &&
          _rollingPeriodDays.text.isNotEmpty &&
          _monthCutOverDate.text.isNotEmpty &&
          _daysAllowedDOTSMApprove.text.isNotEmpty &&
          _daysAllowedRHApprove.text.isNotEmpty &&
          _retailerLiftingDOTSMApprove.text != '0' &&
          _retailerLiftingRHApprove.text != '0' &&
          _formKey.currentState!.validate()) {
        return true;
      } else {
        return false;
      }
    } else {
      if (_retailerLiftingDOTSMApprove.text.isNotEmpty &&
          _retailerLiftingRHApprove.text.isNotEmpty &&
          _rollingPeriodDays.text.isNotEmpty &&
          _monthCutOverDate.text.isNotEmpty &&
          _daysAllowedDOTSMApprove.text.isNotEmpty &&
          _daysAllowedRHApprove.text.isNotEmpty &&
          _retailerLiftingDOTSMApprove.text != '0' &&
          _retailerLiftingRHApprove.text != '0') {
        return true;
      } else {
        return false;
      }
    }
  }

  Future<void> getListOfZones() async {
    showLoaderDialog(context);
    final response = await _catalogueService.getListOfZones();
    if (response != null) {
      selectedZones.clear();
      setState(() {
        for (var i = 0; i < response['zoneList'].length; i++) {
          selectedZones.add(response['zoneList'][i]);
        }
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000), () {
      getListOfAllStatesBasedOnZones();
    });
  }

  getListOfAllStatesBasedOnZones() async {
    showLoaderDialog(context);
    final response = await _catalogueService.getListOfAllStates();
    statesList.clear();
    regionsList.clear();
    districtsList.clear();
    if (response != null && response['states'] != null) {
      setState(() {
        response['states']
            .map((state) => statesList.add(DropdownItem(
                label: state['stateName'], value: state['stateCode'])))
            .toList();
        _statesMultiDropdownController.setItems(statesList);
      });
    } else {
      setState(() {
        _statesMultiDropdownController.setItems(statesList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000), () async {
      if (widget.mode == 'UPDATE') {
        if (widget.isDefaultRow) {
          debugPrint('');
          statesList.clear();
          regionsList.clear();
          districtsList.clear();

          statesList.add(DropdownItem(label: 'DEFAULT', value: 'DEFAULT'));
          regionsList.add(DropdownItem(label: 'DEFAULT', value: 'DEFAULT'));
          districtsList.add(DropdownItem(label: 'DEFAULT', value: 'DEFAULT'));

          _statesMultiDropdownController.setItems(statesList);
          _regionsMultiDropdownController.setItems(regionsList);
          _districtsMultiDropdownController.setItems(districtsList);

          selectedStates = ['DEFAULT'];
          selectedRegions = ['DEFAULT'];
          selectedDistricts = ['DEFAULT'];

          WidgetsBinding.instance.addPostFrameCallback((_) {
            _statesMultiDropdownController.selectWhere((item) {
              return selectedStates.contains(item.value);
            });

            _regionsMultiDropdownController.selectWhere((item) {
              return selectedRegions.contains(item.value);
            });

            _districtsMultiDropdownController.selectWhere((item) {
              return selectedDistricts.contains(item.value);
            });
          });

          setState(() {
            selectedLiftingMissed = [
              widget.formData!.defaultLiftingAction == 'AUTO_APPROVE'
                  ? 'Auto-Approve'
                  : 'Auto-Decline'
            ];
            selectedStatus =
                widget.formData!.isActive ? ['Active'] : ['Active'];

            WidgetsBinding.instance.addPostFrameCallback((_) {
              _liftingMissedDropdownController.selectWhere((liftingMissedList) {
                return selectedLiftingMissed.contains(liftingMissedList.value);
              });

              _statusMultiDropdownController.selectWhere((statusList) {
                return selectedStatus.contains(statusList.value);
              });
            });
            stateDropdownEnabled = false;
            regionDropdownEnabled = false;
            districtDropdownEnabled = false;

            statusDropdownEnabled = false;

            _retailerLiftingDOTSMApprove.text =
                widget.formData!.liftingThresholdForDoAndTsm.toString();
            _retailerLiftingRHApprove.text =
                widget.formData!.liftingThresholdForRh.toString();
            _rollingPeriodDays.text =
                widget.formData!.rollingPeriodDays.toString();
            _monthCutOverDate.text =
                widget.formData!.monthCutoverDate.toString();
            _daysAllowedDOTSMApprove.text =
                widget.formData!.allowedDaysForDoAndTsm.toString();
            _daysAllowedRHApprove.text =
                widget.formData!.allowedDaysForRh.toString();

            _retailerLiftingDOTSMBagsShow = true;
            _retailerLiftingRHBagsShow = true;
            showCompleteForm = true;
          });
          if (mounted) closeLoaderDialog(context);
        } else {
          setState(() {
            selectedStates = [widget.formData!.stateCode];
            _statesMultiDropdownController.selectWhere((statesList) {
              return selectedStates.contains(statesList.value);
            });
            stateSelectAllCheckedValue =
                selectedStates.length == statesList.length;
          });
          await getListOfAllManMadeRegions([widget.formData!.stateCode]);
          await getListOfDistrictsBasedOnState(
              [widget.formData!.stateCode], [widget.formData!.regionCode]);
          setState(() {
            selectedRegions = [widget.formData!.regionCode];
            _regionsMultiDropdownController.selectWhere((regionsList) {
              return selectedRegions.contains(regionsList.value);
            });
            debugPrint('');
            if (widget.formData!.districtCode != null &&
                widget.formData!.districtCode != "") {
              selectedDistricts = [widget.formData!.districtCode!];
              _districtsMultiDropdownController.selectWhere((districtsList) {
                return selectedDistricts.contains(districtsList.value);
              });
            } else {
              _districtsMultiDropdownController.selectAll();
            }

            regionSelectAllCheckedValue =
                selectedRegions.length == regionsList.length;
            districtSelectAllCheckedValue =
                selectedDistricts.length == districtsList.length;
          });

          setState(() {
            selectedLiftingMissed = [
              widget.formData!.defaultLiftingAction == 'AUTO_APPROVE'
                  ? 'Auto-Approve'
                  : 'Auto-Decline'
            ];
            selectedStatus =
                widget.formData!.isActive ? ['Active'] : ['Inactive'];

            WidgetsBinding.instance.addPostFrameCallback((_) {
              _liftingMissedDropdownController.selectWhere((liftingMissedList) {
                return selectedLiftingMissed.contains(liftingMissedList.value);
              });

              _statusMultiDropdownController.selectWhere((statusList) {
                return selectedStatus.contains(statusList.value);
              });
            });
            stateDropdownEnabled = false;
            regionDropdownEnabled = false;
            districtDropdownEnabled = false;

            if (widget.isDefaultRow) {
              statusDropdownEnabled = false;
            }

            _retailerLiftingDOTSMApprove.text =
                widget.formData!.liftingThresholdForDoAndTsm.toString();
            _retailerLiftingRHApprove.text =
                widget.formData!.liftingThresholdForRh.toString();
            _rollingPeriodDays.text =
                widget.formData!.rollingPeriodDays.toString();
            _monthCutOverDate.text =
                widget.formData!.monthCutoverDate.toString();
            _daysAllowedDOTSMApprove.text =
                widget.formData!.allowedDaysForDoAndTsm.toString();
            _daysAllowedRHApprove.text =
                widget.formData!.allowedDaysForRh.toString();

            _retailerLiftingDOTSMBagsShow = true;
            _retailerLiftingRHBagsShow = true;
            showCompleteForm = true;
          });
          // }
          if (mounted) closeLoaderDialog(context);
        }
      } else {
        if (mounted) closeLoaderDialog(context);
      }
    });
  }

  getListOfAllManMadeRegions(List<String> states) async {
    showLoaderDialog(context);
    final postResponse =
        await _catalogueService.getListOfAllManMadeRegions(states);
    regionsList.clear();
    if (postResponse != null) {
      var response = postResponse['manMadeRegions'];
      if (response != null && response.isNotEmpty) {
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

  confirmationDialog() {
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
                  widget.mode == 'UPDATE'
                      ? widget.isDefaultRow
                          ? 'Are you sure, you want to update DEFAULT Entries'
                          : 'Are you sure, you want to update Retailer Lifting?'
                      : 'Are you sure, you want to create Retailer Lifting?',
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
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(2)),
                          ),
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
                          semanticsLabel: 'submitRetailerLiftingNoButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          submitRetailerLifting();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SiteTheme.primaryBtnColor,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(2)),
                          ),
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
                          semanticsLabel: 'submitRetailerLiftingYesButton',
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  bool showCompleteForm = false;

  validateGeographyForRetailerLiftingThreshold() async {
    showLoaderDialog(context);
    Map requestBody = {};
    try {
      if (widget.mode == 'CREATE') {
        final selectedStateItem = statesList.firstWhere(
          (item) => item.value == selectedStates[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );
        final selectedRegionItem = regionsList.firstWhere(
          (item) => item.value == selectedRegions[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );
        final selectedDistrictItems = districtsList
            .where(
              (item) => selectedDistricts.contains(item.value),
            )
            .toList();

        var districtsListForRequest = [];
        if (selectedDistricts.length == districtsList.length) {
          districtsListForRequest = [];
        } else {
          districtsListForRequest = selectedDistrictItems
              .map((item) => {
                    "isocode": item.value,
                    "name": item.label,
                  })
              .toList();
        }
        requestBody = {
          "state": selectedStateItem.label,
          "stateCode": selectedStates[0],
          "region": selectedRegionItem.label,
          "regionCode": selectedRegions[0],
          "action": "VALIDATE",
          "districtsList": districtsListForRequest
        };
      }
      final response = await _catalogueService
          .validateGeographyForRetailerLiftingThreshold(requestBody);
      closeLoaderDialog(context);
      debugPrint('');
      if (response != null && response['isSuccess'] == true) {
        if (mounted) {
          setState(() {
            showCompleteForm = true;
          });
        } else {
          if (mounted) {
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
                      Text(
                        response['message'] ?? 'Something went wrong',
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
                          // html.window.location.reload();
                          Navigator.pop(context);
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
          }
        }
      } else {
        if (mounted) {
          // closeLoaderDialog(context);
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
                    Text(
                      response['error'][0] ?? 'Something went wrong',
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
                        Navigator.pop(context);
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
        }
      }
    } catch (e) {
      debugPrint('retailer lifting submit error: $e');
    }
  }

  submitRetailerLifting() async {
    showLoaderDialog(context);
    Map requestBody = {};
    try {
      if (widget.mode == 'CREATE') {
        final selectedStateItem = statesList.firstWhere(
          (item) => item.value == selectedStates[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );

        final selectedRegionItem = regionsList.firstWhere(
          (item) => item.value == selectedRegions[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );

        final selectedDistrictItems = districtsList
            .where(
              (item) => selectedDistricts.contains(item.value),
            )
            .toList();

        var districtsListForRequest = [];

        if (selectedDistricts.length == districtsList.length) {
          districtsListForRequest = [];
        } else {
          districtsListForRequest = selectedDistrictItems
              .map((item) => {
                    "isocode": item.value,
                    "name": item.label,
                  })
              .toList();
        }

        debugPrint('');
        requestBody = {
          "state": selectedStateItem.label,
          "stateCode": selectedStates[0],
          "region": selectedRegionItem.label,
          "regionCode": selectedRegions[0],
          "liftingThresholdForDoAndTsm": _retailerLiftingDOTSMApprove.text,
          "liftingThresholdForRh": _retailerLiftingRHApprove.text,
          "rollingPeriodDays": _rollingPeriodDays.text,
          "monthCutoverDate": _monthCutOverDate.text,
          "allowedDaysForDoAndTsm": _daysAllowedDOTSMApprove.text,
          "allowedDaysForRh": _daysAllowedRHApprove.text,
          "defaultLiftingAction": (selectedLiftingMissed[0] == 'Auto-Approve' ||
                  selectedLiftingMissed[0] == 'AUTO-APPROVE')
              ? "AUTO_APPROVE"
              : "AUTO_DECLINE",
          "action": "CREATE",
          "isActive":
              (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
                  ? true
                  : false,
          "districtsList": districtsListForRequest
        };
      } else {
        requestBody = {
          "liftingThresholdForDoAndTsm": _retailerLiftingDOTSMApprove.text,
          "liftingThresholdForRh": _retailerLiftingRHApprove.text,
          "rollingPeriodDays": _rollingPeriodDays.text,
          "monthCutoverDate": _monthCutOverDate.text,
          "allowedDaysForDoAndTsm": _daysAllowedDOTSMApprove.text,
          "allowedDaysForRh": _daysAllowedRHApprove.text,
          "defaultLiftingAction": (selectedLiftingMissed[0] == 'Auto-Approve' ||
                  selectedLiftingMissed[0] == 'AUTO-APPROVE')
              ? "AUTO_APPROVE"
              : "AUTO_DECLINE",
          "action": "UPDATE",
          "isActive":
              (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
                  ? true
                  : false,
          "pk": widget.formData!.pk
        };
      }
      debugPrint('');

      final response = await _catalogueService
          .addUpdateRetailerLiftingThreshold(requestBody);
      closeLoaderDialog(context);
      debugPrint('');
      if (response != null && response['isSuccess'] == true) {
        if (mounted) {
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
                      response['successMessage'],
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
                        html.window.location.reload();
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
          if (mounted) {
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
                      Text(
                        response['message'] ?? 'Something went wrong',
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
                          // html.window.location.reload();
                          Navigator.pop(context);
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
          }
        }
      } else {
        if (mounted) {
          // closeLoaderDialog(context);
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
                    Text(
                      response['error'][0] ?? 'Something went wrong',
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
                        Navigator.pop(context);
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
        }
      }
    } catch (e) {
      debugPrint('retailer lifting submit error: $e');
    }
  }

  @override
  void dispose() async {
    super.dispose();
    _statesMultiDropdownController.dispose();
    _districtsMultiDropdownController.dispose();
    _regionsMultiDropdownController.dispose();
    _statusMultiDropdownController.dispose();
    _liftingMissedDropdownController.dispose();
    _retailerLiftingDOTSMApprove.dispose();
    _retailerLiftingRHApprove.dispose();
    _rollingPeriodDays.dispose();
    _monthCutOverDate.dispose();
    _daysAllowedDOTSMApprove.dispose();
    _daysAllowedRHApprove.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  widget.mode == 'UPDATE'
                      ? widget.isDefaultRow
                          ? 'Update DEFAULT Retailer Lifting Thresholds'
                          : 'Update Retailer Lifting Thresholds'
                      : 'Add Retailer Lifting Thresholds',
                  style: TextStyle(
                    color: SiteTheme.primaryBtnColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                },
                child: const Icon(
                  Icons.close,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(
          height: 20,
        ),
        Form(
          key: _formKey,
          child: SizedBox(
            height: showCompleteForm
                ? MediaQuery.of(context).size.height * 0.71
                : widget.mode == 'UPDATE'
                    ? widget.isDefaultRow
                        ? MediaQuery.of(context).size.height * 0.71
                        : MediaQuery.of(context).size.height * 0.3
                    : MediaQuery.of(context).size.height * 0.42,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.only(right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    (!widget.isDefaultRow &&
                            (widget.mode == 'UPDATE' ||
                                widget.mode == 'CREATE'))
                        ? Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                          0, 10, 0, 10),
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: RichText(
                                              text: const TextSpan(
                                                  text: 'State ',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: '*',
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ]),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 530,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: MultiDropdown(
                                        singleSelect: true,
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
                                          labelStyle: TextStyle(
                                            color: widget.mode == 'UPDATE'
                                                ? Colors.black
                                                : Colors.white,
                                          ),
                                          showDeleteIcon:
                                              widget.mode != 'UPDATE',
                                          deleteIcon: const Icon(
                                            Icons.close,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                        fieldDecoration: FieldDecoration(
                                          // backgroundColor: Colors.white,
                                          hintText: 'Select State',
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
                                          maxHeight: 350,
                                          // header: CheckboxListTile(
                                          //   tileColor: stateSelectAllCheckedValue
                                          //       ? Colors.grey.shade400
                                          //       : Colors.white,
                                          //   dense: true,
                                          //   overlayColor: WidgetStateColor.transparent,
                                          //   side: const BorderSide(
                                          //     color: Colors.transparent,
                                          //   ),
                                          //   activeColor: Colors.transparent,
                                          //   fillColor:
                                          //       WidgetStateColor.resolveWith((states) {
                                          //     if (states.contains(WidgetState.selected)) {
                                          //       return SiteTheme.primaryBtnColor;
                                          //     }
                                          //     return Colors.transparent;
                                          //   }),
                                          //   title: const Text(
                                          //     "Select All",
                                          //     style: TextStyle(fontSize: 14),
                                          //   ),
                                          //   value: stateSelectAllCheckedValue,
                                          //   contentPadding: const EdgeInsets.only(
                                          //       left: 18, right: 20),
                                          //   onChanged: (newValue) {
                                          //     setState(() {
                                          //       stateSelectAllCheckedValue = newValue!;
                                          //     });
                                          //     if (stateSelectAllCheckedValue) {
                                          //       _statesMultiDropdownController
                                          //           .selectAll();
                                          //     } else {
                                          //       _statesMultiDropdownController.clearAll();
                                          //     }
                                          //   },
                                          //   controlAffinity:
                                          //       ListTileControlAffinity.trailing,
                                          // ),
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
                                            color: SiteTheme.primaryBtnColor,
                                          ),
                                          disabledIcon: Icon(
                                            Icons.lock,
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please select state.';
                                          }
                                          return null;
                                        },
                                        onSelectionChange: widget.mode !=
                                                'UPDATE'
                                            ? (selectedItems) async {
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
                                                setState(() {
                                                  selectedStates = selectedItems
                                                      .cast<String>();
                                                });

                                                if (selectedStates.isNotEmpty) {
                                                  await getListOfAllManMadeRegions(
                                                      selectedStates);
                                                } else {
                                                  setState(() {
                                                    _regionsMultiDropdownController
                                                        .clearAll();
                                                    regionDropdownEnabled =
                                                        false;
                                                  });
                                                }
                                                _statesMultiDropdownController
                                                    .closeDropdown();
                                                if (selectedDistricts.isEmpty) {
                                                  setState(() {
                                                    showCompleteForm = false;
                                                  });
                                                }
                                              }
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          0, 10, 0, 10),
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: RichText(
                                              text: const TextSpan(
                                                  text:
                                                      'Man-Made State (Region) ',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: '*',
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ]),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 530,
                                    child: regionsList.isEmpty
                                        ? MultiDropdown(
                                            items: regionsList,
                                            enabled: regionDropdownEnabled,
                                            searchEnabled: true,
                                            fieldDecoration: FieldDecoration(
                                              hintText:
                                                  'Select Man-Made State (Region)',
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
                                            singleSelect: true,
                                            items: regionsList,
                                            enabled: regionDropdownEnabled,
                                            searchEnabled: true,
                                            controller:
                                                _regionsMultiDropdownController,
                                            chipDecoration: ChipDecoration(
                                              backgroundColor:
                                                  SiteTheme.primaryBtnColor,
                                              wrap: false,
                                              runSpacing: 2,
                                              spacing: 10,
                                              labelStyle: TextStyle(
                                                color: widget.mode == 'UPDATE'
                                                    ? Colors.black
                                                    : Colors.white,
                                              ),
                                              deleteIcon: const Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 14,
                                              ),
                                            ),
                                            fieldDecoration: FieldDecoration(
                                              hintText:
                                                  'Select Man-Made State (Region)',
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
                                                return 'Please select a region';
                                              }
                                              return null;
                                            },
                                            onSelectionChange:
                                                widget.mode != 'UPDATE'
                                                    ? (selectedItems) async {
                                                        debugPrint(
                                                            "OnSelectionChange: $selectedItems");
                                                        selectedRegions =
                                                            selectedItems
                                                                .cast<String>();

                                                        if (selectedRegions
                                                            .isNotEmpty) {
                                                          await getListOfDistrictsBasedOnState(
                                                              selectedStates,
                                                              selectedRegions);
                                                          _regionsMultiDropdownController
                                                              .closeDropdown();
                                                        } else {
                                                          setState(() {
                                                            _districtsMultiDropdownController
                                                                .clearAll();
                                                            districtDropdownEnabled =
                                                                false;
                                                          });
                                                        }
                                                        if (selectedDistricts
                                                            .isEmpty) {
                                                          setState(() {
                                                            showCompleteForm =
                                                                false;
                                                          });
                                                        }
                                                      }
                                                    : null,
                                          ),
                                  )
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                          0, 10, 0, 10),
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: RichText(
                                              text: const TextSpan(
                                                  text: 'District ',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w400,
                                                    letterSpacing: 0.15,
                                                    color: Colors.black,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text: '*',
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ]),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 530,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: districtsList.isEmpty
                                          ? MultiDropdown(
                                              items: districtsList,
                                              enabled: districtDropdownEnabled,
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
                                              enabled: districtDropdownEnabled,
                                              controller:
                                                  _districtsMultiDropdownController,
                                              searchEnabled: true,
                                              chipDecoration: ChipDecoration(
                                                backgroundColor:
                                                    SiteTheme.primaryBtnColor,
                                                wrap: false,
                                                runSpacing: 2,
                                                spacing: 10,
                                                labelStyle: TextStyle(
                                                  color: widget.mode == 'UPDATE'
                                                      ? Colors.black
                                                      : Colors.white,
                                                ),
                                                showDeleteIcon:
                                                    widget.mode != 'UPDATE',
                                                deleteIcon: const Icon(
                                                  Icons.close,
                                                  color: Colors.white,
                                                  size: 14,
                                                ),
                                              ),
                                              fieldDecoration: FieldDecoration(
                                                // backgroundColor: Colors.white,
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
                                                  tileColor:
                                                      districtSelectAllCheckedValue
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
                                                  value:
                                                      districtSelectAllCheckedValue,
                                                  contentPadding:
                                                      const EdgeInsets.only(
                                                          left: 18, right: 20),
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
                                                  Radius.circular(5),
                                                ),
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
                                                  return 'Please select district(s).';
                                                }
                                                return null;
                                              },
                                              onSelectionChange: widget.mode !=
                                                      'UPDATE'
                                                  ? (selectedItems) async {
                                                      debugPrint('');
                                                      if (!districtSelectAllCheckedValue &&
                                                          selectedItems
                                                                  .length ==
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
                                                      setState(() {
                                                        selectedDistricts =
                                                            selectedItems
                                                                .cast<String>();
                                                      });
                                                      if (selectedDistricts
                                                          .isEmpty) {
                                                        setState(() {
                                                          showCompleteForm =
                                                              false;
                                                        });
                                                      } else {
                                                        setState(() {
                                                          _districtsMultiDropdownController
                                                              .closeDropdown();
                                                        });
                                                      }
                                                    }
                                                  : null,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                            ],
                          )
                        : const SizedBox(),
                    if (showCompleteForm == false &&
                        widget.mode == 'CREATE') ...[
                      Center(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SiteTheme.primaryBtnColor,
                              shape: const RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(2)),
                              ),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              if (selectedStates.isNotEmpty &&
                                  selectedDistricts.isNotEmpty &&
                                  selectedRegions.isNotEmpty) {
                                validateGeographyForRetailerLiftingThreshold();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Please fill all the fields'),
                                  ),
                                );
                              }
                            },
                            child: const Text('Check if value exists'),
                          ),
                        ),
                      ),
                    ],
                    if (showCompleteForm || widget.mode == 'UPDATE') ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text:
                                                    'Retailer Lifting threshold (MT)\nDO/TSM Approval ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    children: [
                                      TextFormField(
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(RegExp(
                                              r'^\d+\.?[0-9]{0,1}[0,5]{0,1}')),
                                        ],
                                        controller:
                                            _retailerLiftingDOTSMApprove,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                          decimal: true,
                                          signed: false,
                                        ),
                                        decoration: InputDecoration(
                                          errorText:
                                              _retailerLiftingDOTSMApproveError
                                                  ? 'Please enter value'
                                                  : _retailerLiftingDOTSMZeroNotAllowedError
                                                      ? 'Zero not allowed'
                                                      : null,
                                          hintText: '',
                                          focusedBorder:
                                              const OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.grey),
                                          ),
                                          enabledBorder:
                                              const OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.grey),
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
                                        //   if (value == null || value.isEmpty) {
                                        //     return 'Please enter value';
                                        //   }
                                        //   return null;
                                        // },
                                        onChanged: (value) {
                                          if (value.isNotEmpty) {
                                            setState(() {
                                              _retailerLiftingDOTSMApproveError =
                                                  false;
                                              _retailerLiftingDOTSMBagsShow =
                                                  true;
                                            });
                                          } else {
                                            setState(() {
                                              _retailerLiftingDOTSMBagsShow =
                                                  false;
                                            });
                                          }
                                        },
                                      ),
                                      _retailerLiftingDOTSMBagsShow
                                          ? SizedBox(
                                              width: 450,
                                              child: Text(
                                                '${mtToBagsCalculation(_retailerLiftingDOTSMApprove.text)} Bags',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    fontStyle:
                                                        FontStyle.italic),
                                              ))
                                          : const SizedBox()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text:
                                                    'Retailer Lifting threshold (MT)\nRH Approval ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    children: [
                                      TextFormField(
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(RegExp(
                                              r'^\d+\.?[0-9]{0,1}[0,5]{0,1}')),
                                        ],
                                        controller: _retailerLiftingRHApprove,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                          decimal: true,
                                          signed: false,
                                        ),
                                        decoration: InputDecoration(
                                          errorText: _retailerLiftingRHApproveError
                                              ? 'Please enter value'
                                              : _retailerLiftingRHZeroNotAllowedError
                                                  ? 'Zero not allowed'
                                                  : null,
                                          hintText: '',
                                          focusedBorder:
                                              const OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.grey),
                                          ),
                                          enabledBorder:
                                              const OutlineInputBorder(
                                            borderSide:
                                                BorderSide(color: Colors.grey),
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
                                          if (value.isNotEmpty) {
                                            setState(() {
                                              _retailerLiftingRHApproveError =
                                                  false;
                                              _retailerLiftingRHBagsShow = true;
                                            });
                                          } else {
                                            setState(() {
                                              _retailerLiftingRHBagsShow =
                                                  false;
                                            });
                                          }
                                        },
                                      ),
                                      _retailerLiftingRHBagsShow
                                          ? SizedBox(
                                              width: 450,
                                              child: Text(
                                                '${mtToBagsCalculation(_retailerLiftingRHApprove.text)} Bags',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    fontStyle:
                                                        FontStyle.italic),
                                              ))
                                          : const SizedBox()
                                    ],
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text: 'Rolling Period Days ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                        Tooltip(
                                          padding: const EdgeInsets.all(5),
                                          decoration: const BoxDecoration(
                                              color: Color.fromARGB(
                                                  255, 98, 94, 150)),
                                          richMessage: WidgetSpan(
                                            alignment:
                                                PlaceholderAlignment.baseline,
                                            baseline: TextBaseline.alphabetic,
                                            child: Container(
                                              padding: const EdgeInsets.all(10),
                                              constraints: const BoxConstraints(
                                                  maxWidth: 300),
                                              child: const Text(
                                                'Defines the number of days for which the invoices can be selected by the dealer to allocate to retailer.',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            child: Icon(
                                              Icons.info,
                                              color: SiteTheme.themeColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: TextFormField(
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    controller: _rollingPeriodDays,
                                    decoration: InputDecoration(
                                      errorText: _rollingPeriodDaysError
                                          ? 'Please enter value'
                                          : null,
                                      hintText: '',
                                      focusedBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
                                      ),
                                      enabledBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
                                      filled: true,
                                      fillColor: Colors.white,
                                    ),
                                    style: const TextStyle(
                                        fontSize: 15.0, color: Colors.black),
                                    // validator: (value) {
                                    //   if (value == null ||
                                    //       value.isEmpty) {
                                    //     return 'Please enter Campaign Name.';
                                    //   }
                                    //   return null;
                                    // },
                                    onChanged: (value) {
                                      if (value.isNotEmpty) {
                                        setState(() {
                                          _rollingPeriodDaysError = false;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text: 'Month Cutover Date ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                        Tooltip(
                                          padding: const EdgeInsets.all(5),
                                          decoration: const BoxDecoration(
                                              color: Color.fromARGB(
                                                  255, 98, 94, 150)),
                                          richMessage: WidgetSpan(
                                            alignment:
                                                PlaceholderAlignment.baseline,
                                            baseline: TextBaseline.alphabetic,
                                            child: Container(
                                              padding: const EdgeInsets.all(10),
                                              constraints: const BoxConstraints(
                                                  maxWidth: 300),
                                              child: const Text(
                                                'Defines date in current month till which previous month\'s invoices can be selected by the dealer to allocate to retailer. This supersedes Rolling Period Days.',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            child: Icon(
                                              Icons.info,
                                              color: SiteTheme.themeColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: TextFormField(
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    controller: _monthCutOverDate,
                                    decoration: InputDecoration(
                                      errorText: _monthCutOverDateError
                                          ? 'Please enter value'
                                          : null,
                                      hintText: '',
                                      focusedBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
                                      ),
                                      enabledBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
                                      filled: true,
                                      fillColor: Colors.white,
                                    ),
                                    style: const TextStyle(
                                        fontSize: 15.0, color: Colors.black),
                                    // validator: (value) {
                                    //   if (value == null ||
                                    //       value.isEmpty) {
                                    //     return 'Please enter Campaign Name.';
                                    //   }
                                    //   return null;
                                    // },
                                    onChanged: (value) {
                                      if (value.isNotEmpty) {
                                        setState(() {
                                          _monthCutOverDateError = false;
                                        });
                                      }
                                    },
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text:
                                                    'Days Allowed for\nDO/TSM to Approve ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: TextFormField(
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    controller: _daysAllowedDOTSMApprove,
                                    decoration: InputDecoration(
                                      errorText: _daysAllowedDOTSMApproveError
                                          ? 'Please enter value'
                                          : null,
                                      hintText: '',
                                      focusedBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
                                      ),
                                      enabledBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
                                      filled: true,
                                      fillColor: Colors.white,
                                    ),
                                    style: const TextStyle(
                                        fontSize: 15.0, color: Colors.black),
                                    // validator: (value) {
                                    //   if (value == null ||
                                    //       value.isEmpty) {
                                    //     return 'Please enter Campaign Name.';
                                    //   }
                                    //   return null;
                                    // },
                                    onChanged: (value) {
                                      if (value.isNotEmpty) {
                                        setState(() {
                                          _daysAllowedDOTSMApproveError = false;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(
                            width: 20,
                          ),
                          Expanded(
                            flex: 3,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 10),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: RichText(
                                            text: const TextSpan(
                                                text:
                                                    'Days Allowed for\nRH to Approve ',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w400,
                                                  letterSpacing: 0.15,
                                                  color: Colors.black,
                                                ),
                                                children: [
                                                  TextSpan(
                                                    text: '*',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: TextFormField(
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    controller: _daysAllowedRHApprove,
                                    decoration: InputDecoration(
                                      errorText: _daysAllowedRHApproveError
                                          ? 'Please enter value'
                                          : null,
                                      hintText: '',
                                      focusedBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
                                      ),
                                      enabledBorder: const OutlineInputBorder(
                                        borderSide:
                                            BorderSide(color: Colors.grey),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 16.0, horizontal: 10.0),
                                      filled: true,
                                      fillColor: Colors.white,
                                    ),
                                    style: const TextStyle(
                                        fontSize: 15.0, color: Colors.black),
                                    // validator: (value) {
                                    //   if (value == null ||
                                    //       value.isEmpty) {
                                    //     return 'Please enter Campaign Name.';
                                    //   }
                                    //   return null;
                                    // },
                                    onChanged: (value) {
                                      if (value.isNotEmpty) {
                                        setState(() {
                                          _daysAllowedRHApproveError = false;
                                        });
                                      }
                                    },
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                              child: Row(
                                children: [
                                  Flexible(
                                    child: RichText(
                                      text: const TextSpan(
                                          text:
                                              'Lifting if missed by\nDO/TSM/RH ',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 0.15,
                                            color: Colors.black,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: '*',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ]),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 530,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: liftingMissedList.isEmpty
                                  ? MultiDropdown(
                                      items: liftingMissedList,
                                      enabled: liftingMissedDropdownEnabled,
                                      searchEnabled: true,
                                      fieldDecoration: FieldDecoration(
                                        hintText: 'Default Lifting Action',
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
                                      singleSelect: true,
                                      items: liftingMissedList,
                                      enabled: liftingMissedDropdownEnabled,
                                      controller:
                                          _liftingMissedDropdownController,
                                      searchEnabled: false,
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
                                        backgroundColor: Colors.white,
                                        hintText: 'Default Lifting Action',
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
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                        disabledIcon: Icon(
                                          Icons.lock,
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please select a default lifting action';
                                        }
                                        return null;
                                      },
                                      onSelectionChange: (selectedItems) async {
                                        setState(() {
                                          selectedLiftingMissed = selectedItems;
                                        });
                                      },
                                    ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                              child: Row(
                                children: [
                                  Flexible(
                                    child: RichText(
                                      text: TextSpan(
                                          text: 'Status ',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 0.15,
                                            color: Colors.black,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: widget.isDefaultRow
                                                  ? ''
                                                  : '*',
                                              style: const TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ]),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 530,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: statusList.isEmpty
                                  ? MultiDropdown(
                                      items: statusList,
                                      enabled: statusDropdownEnabled,
                                      searchEnabled: true,
                                      fieldDecoration: FieldDecoration(
                                        hintText: 'Status',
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
                                      singleSelect: true,
                                      items: statusList,
                                      enabled: statusDropdownEnabled,
                                      controller:
                                          _statusMultiDropdownController,
                                      searchEnabled: false,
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
                                        // backgroundColor: Colors.white,
                                        hintText: 'Status',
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
                                          color: SiteTheme.primaryBtnColor,
                                        ),
                                        disabledIcon: Icon(
                                          Icons.lock,
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please select a status';
                                        }
                                        return null;
                                      },
                                      onSelectionChange: (selectedItems) async {
                                        setState(() {
                                          selectedStatus = selectedItems;
                                        });
                                      },
                                    ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      Center(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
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
                                  confirmationDialog();
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Please fill all the fields'),
                                    ),
                                  );
                                }
                              });
                            },
                            child: Text(widget.mode == 'UPDATE'
                                ? widget.isDefaultRow
                                    ? 'Update DEFAULT Entries'
                                    : 'Update Retailer Lifting Thresholds'
                                : 'Add Retailer Lifting Thresholds'),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
