import 'dart:async';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/catalogue/epodDashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:universal_html/html.dart' as html;

import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/catalogueServices.dart';

class AddEditEPOD extends StatefulWidget {
  final EpodDataModel? formData;
  final String mode;
  final VoidCallback fetchData;

  const AddEditEPOD({
    super.key,
    required this.formData,
    required this.mode,
    required this.fetchData,
  });

  @override
  State<AddEditEPOD> createState() => _AddEditEPODState();
}

class _AddEditEPODState extends State<AddEditEPOD> {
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
  List<DropdownItem<String>> shortageCapturingList = [
    DropdownItem(label: 'Allowed', value: 'Allowed'),
    DropdownItem(label: 'Not Allowed', value: 'Not Allowed')
  ];
  bool stateDropdownEnabled = true,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      statusDropdownEnabled = true,
      shortageCapturingDropdownEnabled = true;
  List<String> selectedZones = [],
      selectedStates = [],
      selectedRegions = [],
      selectedDistricts = [],
      selectedStatus = [],
      selectedShortageCapturing = [];
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _regionsMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();
  final _shortageCapturingDropdownController = MultiSelectController<String>();

  final TextEditingController _plantDeactivateEPOD = TextEditingController();
  final TextEditingController _depotDeactivateEPOD = TextEditingController();

  bool zoneSelectAllCheckedValue = false,
      stateSelectAllCheckedValue = false,
      regionSelectAllCheckedValue = false,
      districtSelectAllCheckedValue = false;
  List<String> zoneSelectAll = [], stateSelectAll = [], districtSelectAll = [];
  String? imageNameForProduct,
      mimeTypeForProduct,
      base64StringForProduct,
      typeForImage,
      subTypeForImage;
  Uint8List? fileReadStreamProduct;
  String? aliasPkForEdit;
  bool _plantDeactivateEPODError = false,
      _depotDeactivateEPODError = false,
      _deactivationPlantPeriodError = false,
      _plantDeactivateZeroNotAllowedError = false,
      _depotDeactivateZeroNotAllowedError = false,
      _deactivationDepotPeriodError = false;
  int? deactivationPeriod;

  @override
  void initState() {
    super.initState();
    intializeData();
  }

  intializeData() async {
    Future.delayed(Duration.zero, () async {
      // await getListOfZones();
      await getOrderSettingsForApp();
      await getListOfAllStatesBasedOnZones();
    });
  }

  getOrderSettingsForApp() async {
    try {
      dynamic response = await _catalogueService.getAppSettings();
      if (response != "") {
        List data = response["dropdown"];
        for (var i = 0; i < data.length; i++) {
          setState(() {
            if (data[i]["code"] == "EPOD_DEACTIVATION_PERIOD_DAYS") {
              deactivationPeriod = int.parse(data[i]["name"].toString());
            }
          });
        }
      }
      return false;
    } catch (e) {
      return false;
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

  bool isOnlyZeros(String input) {
    return RegExp(r'^0+$').hasMatch(input);
  }

  validateFields() {
    if (widget.mode != 'UPDATE') {
      _formKey.currentState!.validate();
    }

    setState(() {
      _plantDeactivateEPODError = _plantDeactivateEPOD.text.isEmpty;
      _depotDeactivateEPODError = _depotDeactivateEPOD.text.isEmpty;
      _plantDeactivateZeroNotAllowedError =
          isOnlyZeros(_plantDeactivateEPOD.text);
      _depotDeactivateZeroNotAllowedError =
          isOnlyZeros(_depotDeactivateEPOD.text);
      if (_plantDeactivateEPOD.text.isNotEmpty) {
        _deactivationPlantPeriodError =
            !(int.parse(_plantDeactivateEPOD.text) <= deactivationPeriod!);
      }
      if (_depotDeactivateEPOD.text.isNotEmpty) {
        _deactivationDepotPeriodError =
            !(int.parse(_depotDeactivateEPOD.text) <= deactivationPeriod!);
      }
    });

    if (widget.mode != 'UPDATE') {
      if (_plantDeactivateEPOD.text.isNotEmpty &&
          _depotDeactivateEPOD.text.isNotEmpty &&
          _depotDeactivateEPOD.text != '0' &&
          _plantDeactivateEPOD.text != '0' &&
          !_deactivationPlantPeriodError &&
          !_deactivationDepotPeriodError &&
          _formKey.currentState!.validate()) {
        return true;
      } else {
        return false;
      }
    } else {
      if (_plantDeactivateEPOD.text.isNotEmpty &&
          _depotDeactivateEPOD.text.isNotEmpty &&
          _depotDeactivateEPOD.text != '0' &&
          _plantDeactivateEPOD.text != '0' &&
          !_deactivationPlantPeriodError &&
          !_deactivationDepotPeriodError) {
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
    // if ((widget.mode == 'CREATE' || widget.mode == 'UPDATE') &&
    //     widget.formData!.districtCode == 'DEFAULT') {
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
    // }
    await Future.delayed(const Duration(milliseconds: 1000), () async {
      if (widget.mode == 'UPDATE') {
        if (widget.formData!.districtCode == 'DEFAULT') {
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
            selectedShortageCapturing = [
              widget.formData!.shortageReporting == 'ALLOWED'
                  ? 'Allowed'
                  : 'Not Allowed'
            ];
            selectedStatus =
                widget.formData!.isActive ? ['Active'] : ['Inactive'];

            WidgetsBinding.instance.addPostFrameCallback((_) {
              _shortageCapturingDropdownController
                  .selectWhere((liftingMissedList) {
                return selectedShortageCapturing
                    .contains(liftingMissedList.value);
              });

              _statusMultiDropdownController.selectWhere((statusList) {
                return selectedStatus.contains(statusList.value);
              });
            });
            stateDropdownEnabled = false;
            regionDropdownEnabled = false;
            districtDropdownEnabled = false;

            _plantDeactivateEPOD.text =
                widget.formData!.plantDeactivateEpod.toString();
            _depotDeactivateEPOD.text =
                widget.formData!.depotDeactivateEpod.toString();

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
          debugPrint('');
          setState(() {
            selectedShortageCapturing = [
              widget.formData!.shortageReporting == 'ALLOWED'
                  ? 'Allowed'
                  : 'Not Allowed'
            ];
            selectedStatus =
                widget.formData!.isActive ? ['Active'] : ['Inactive'];
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _shortageCapturingDropdownController
                  .selectWhere((liftingMissedListDropdownValue) {
                return selectedShortageCapturing
                    .contains(liftingMissedListDropdownValue.value);
              });

              _statusMultiDropdownController
                  .selectWhere((statusListDropdownValue) {
                debugPrint('');
                return selectedStatus.contains(statusListDropdownValue.value);
              });
            });
            stateDropdownEnabled = false;
            regionDropdownEnabled = false;
            districtDropdownEnabled = false;

            _plantDeactivateEPOD.text =
                widget.formData!.plantDeactivateEpod.toString();
            _depotDeactivateEPOD.text =
                widget.formData!.depotDeactivateEpod.toString();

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
                      ? 'Are you sure, you want to update the ePOD Window?'
                      : 'Are you sure, you want to create the ePOD Window?',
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
                          semanticsLabel: 'submitEPODNoButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          submitEPOD();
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
                          semanticsLabel: 'submitEPODYesButton',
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

  validateGeographyForEPOD() async {
    showLoaderDialog(context);
    Map requestBody = {};
    try {
      if (widget.mode == 'CREATE') {
        final selectedStateItem = statesList.firstWhere(
          (item) => item.value == selectedStates[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );
        final selectedRegionItem = regionsList
            .where(
              (item) => selectedRegions.contains(item.value),
            )
            .toList();
        final selectedDistrictItems = districtsList
            .where(
              (item) => selectedDistricts.contains(item.value),
            )
            .toList();

        var regionsListForRequest = [];
        // if (selectedRegions.length == regionsList.length) {
        //   regionsListForRequest = [];
        // } else {
        regionsListForRequest = selectedRegionItem
            .map((item) => {
                  "isocode": item.value,
                  "name": item.label,
                })
            .toList();
        // }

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
          "regionList": regionsListForRequest,
          "action": "VALIDATE",
          "districtList": districtsListForRequest
        };
      }
      final response =
          await _catalogueService.validateGeographyForEPOD(requestBody);
      closeLoaderDialog(context);
      debugPrint('');
      if (response != null && response['isSuccessful'] == true) {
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
                        response['successMessage'] ?? 'Something went wrong',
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
      debugPrint('ePOD Window submit error: $e');
    }
  }

  submitEPOD() async {
    showLoaderDialog(context);
    Map requestBody = {};
    try {
      if (widget.mode == 'CREATE') {
        final selectedStateItem = statesList.firstWhere(
          (item) => item.value == selectedStates[0],
          orElse: () => DropdownItem(label: '', value: ''),
        );

        final selectedRegionItem = regionsList
            .where(
              (item) => selectedRegions.contains(item.value),
            )
            .toList();

        final selectedDistrictItems = districtsList
            .where(
              (item) => selectedDistricts.contains(item.value),
            )
            .toList();

        var regionsListForRequest = [];

        regionsListForRequest = selectedRegionItem
            .map((item) => {
                  "isocode": item.value,
                  "name": item.label,
                })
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
          // "region": selectedRegionItem.label,
          // "regionCode": selectedRegions[0],
          "regionList": regionsListForRequest,
          "deactivateEpodPlant": int.parse(_plantDeactivateEPOD.text),
          "deactivateEpodDepot": int.parse(_depotDeactivateEPOD.text),
          "shortage": (selectedShortageCapturing[0] == 'Allowed' ||
                  selectedShortageCapturing[0] == 'ALLOWED')
              ? "ALLOWED"
              : "NOT_ALLOWED",
          "action": "CREATE",
          "active":
              (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
                  ? true
                  : false,
          "districtList": districtsListForRequest
        };
      } else {
        requestBody = {
          "deactivateEpodPlant": int.parse(_plantDeactivateEPOD.text),
          "deactivateEpodDepot": int.parse(_depotDeactivateEPOD.text),
          "shortage": (selectedShortageCapturing[0] == 'Allowed' ||
                  selectedShortageCapturing[0] == 'ALLOWED')
              ? "ALLOWED"
              : "NOT_ALLOWED",
          "action": "UPDATE",
          "active":
              (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
                  ? true
                  : false,
          "pk": widget.formData!.pk
        };
      }
      debugPrint('');

      final response = await _catalogueService.addUpdateEPOD(requestBody);
      closeLoaderDialog(context);
      debugPrint('');
      if (response != null && response['isSuccessful'] == true) {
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
                      widget.mode == 'CREATE'
                          ? 'Created Successfully'
                          : 'Updated Successfully',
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
    _shortageCapturingDropdownController.dispose();
    _plantDeactivateEPOD.dispose();
    _depotDeactivateEPOD.dispose();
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
                      ? 'Edit ePOD Window'
                      : 'Add ePOD Window',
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
                    ? MediaQuery.of(context).size.height * 0.3
                    : MediaQuery.of(context).size.height * 0.42,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.only(right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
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
                              controller: _statesMultiDropdownController,
                              enabled: stateDropdownEnabled,
                              searchEnabled: true,
                              chipDecoration: ChipDecoration(
                                backgroundColor: SiteTheme.primaryBtnColor,
                                wrap: false,
                                runSpacing: 2,
                                spacing: 10,
                                labelStyle: TextStyle(
                                  color: widget.mode == 'UPDATE'
                                      ? Colors.black
                                      : Colors.white,
                                ),
                                showDeleteIcon: widget.mode != 'UPDATE',
                                deleteIcon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              fieldDecoration: FieldDecoration(
                                backgroundColor: Colors.white,
                                hintText: 'Select State',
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
                              validator: (value) {
                                debugPrint('');
                                if (widget.mode != 'UPDATE') {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select state.';
                                  }
                                }
                                return null;
                              },
                              onSelectionChange: widget.mode != 'UPDATE'
                                  ? (selectedItems) async {
                                      if (!stateSelectAllCheckedValue &&
                                          selectedItems.length ==
                                              statesList.length) {
                                        setState(() {
                                          stateSelectAllCheckedValue = false;
                                        });
                                      } else if (stateSelectAllCheckedValue &&
                                          selectedItems.length <
                                              statesList.length) {
                                        setState(() {
                                          stateSelectAllCheckedValue = false;
                                        });
                                      }
                                      setState(() {
                                        selectedStates =
                                            selectedItems.cast<String>();
                                      });

                                      if (selectedStates.isNotEmpty) {
                                        await getListOfAllManMadeRegions(
                                            selectedStates);
                                      } else {
                                        setState(() {
                                          _regionsMultiDropdownController
                                              .clearAll();
                                          regionDropdownEnabled = false;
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
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: Row(
                              children: [
                                Flexible(
                                  child: RichText(
                                    text: const TextSpan(
                                        text: 'Man-Made State (Region) ',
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
                                    hintText: 'Select Regions',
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
                                  // singleSelect: true,
                                  items: regionsList,
                                  enabled: regionDropdownEnabled,
                                  searchEnabled: true,
                                  controller: _regionsMultiDropdownController,
                                  chipDecoration: ChipDecoration(
                                    backgroundColor: SiteTheme.primaryBtnColor,
                                    wrap: false,
                                    runSpacing: 2,
                                    spacing: 10,
                                    labelStyle: TextStyle(
                                      color: widget.mode == 'UPDATE'
                                          ? Colors.black
                                          : Colors.white,
                                    ),
                                    showDeleteIcon: widget.mode != 'UPDATE',
                                    deleteIcon: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                  fieldDecoration: FieldDecoration(
                                    hintText: 'Select Regions',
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
                                  dropdownDecoration: DropdownDecoration(
                                    elevation: 3,
                                    maxHeight: 250,
                                    header: CheckboxListTile(
                                      tileColor: regionSelectAllCheckedValue
                                          ? Colors.grey.shade400
                                          : Colors.white,
                                      dense: true,
                                      overlayColor:
                                          WidgetStateColor.transparent,
                                      side: const BorderSide(
                                          color: Colors.transparent),
                                      activeColor: Colors.transparent,
                                      fillColor: WidgetStateColor.resolveWith(
                                          (states) {
                                        if (states
                                            .contains(WidgetState.selected)) {
                                          return SiteTheme.primaryBtnColor;
                                        }
                                        return Colors.transparent;
                                      }),
                                      title: const Text(
                                        "Select All",
                                        style: TextStyle(fontSize: 14),
                                      ),
                                      value: regionSelectAllCheckedValue,
                                      contentPadding: const EdgeInsets.only(
                                          left: 18, right: 20),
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
                                          ListTileControlAffinity.trailing,
                                    ),
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(5)),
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
                                  validator: (value) {
                                    debugPrint('');
                                    if (widget.mode != 'UPDATE') {
                                      if (value == null || value.isEmpty) {
                                        return 'Please select a region(s).';
                                      }
                                    }
                                    return null;
                                  },
                                  onSelectionChange: widget.mode != 'UPDATE'
                                      ? (selectedItems) async {
                                          debugPrint(
                                              "OnSelectionChange: $selectedItems");
                                          if (!regionSelectAllCheckedValue &&
                                              selectedItems.length ==
                                                  regionsList.length) {
                                            setState(() {
                                              regionSelectAllCheckedValue =
                                                  false;
                                            });
                                          } else if (regionSelectAllCheckedValue &&
                                              selectedItems.length <
                                                  regionsList.length) {
                                            setState(() {
                                              regionSelectAllCheckedValue =
                                                  false;
                                            });
                                          }
                                          selectedRegions =
                                              selectedItems.cast<String>();

                                          if (selectedRegions.isNotEmpty) {
                                            await getListOfDistrictsBasedOnState(
                                                selectedStates,
                                                selectedRegions);
                                            _regionsMultiDropdownController
                                                .closeDropdown();
                                          } else {
                                            setState(() {
                                              _districtsMultiDropdownController
                                                  .clearAll();
                                              districtDropdownEnabled = false;
                                            });
                                          }
                                          if (selectedDistricts.isEmpty) {
                                            setState(() {
                                              showCompleteForm = false;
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
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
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
                                      showDeleteIcon: widget.mode != 'UPDATE',
                                      deleteIcon: const Icon(
                                        Icons.close,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                    fieldDecoration: FieldDecoration(
                                      backgroundColor: Colors.white,
                                      hintText: 'Select Districts',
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
                                    dropdownDecoration: DropdownDecoration(
                                      elevation: 3,
                                      maxHeight: 350,
                                      header: CheckboxListTile(
                                        tileColor: districtSelectAllCheckedValue
                                            ? Colors.grey.shade400
                                            : Colors.white,
                                        dense: true,
                                        overlayColor:
                                            WidgetStateColor.transparent,
                                        side: const BorderSide(
                                            color: Colors.transparent),
                                        activeColor: Colors.transparent,
                                        fillColor: WidgetStateColor.resolveWith(
                                            (states) {
                                          if (states
                                              .contains(WidgetState.selected)) {
                                            return SiteTheme.primaryBtnColor;
                                          }
                                          return Colors.transparent;
                                        }),
                                        title: const Text(
                                          "Select All",
                                          style: TextStyle(fontSize: 14),
                                        ),
                                        value: districtSelectAllCheckedValue,
                                        contentPadding: const EdgeInsets.only(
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
                                            ListTileControlAffinity.trailing,
                                      ),
                                      borderRadius: const BorderRadius.all(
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
                                    validator: (value) {
                                      if (widget.mode != 'UPDATE') {
                                        if (value == null || value.isEmpty) {
                                          return 'Please select district(s).';
                                        }
                                      }
                                      return null;
                                    },
                                    onSelectionChange: widget.mode != 'UPDATE'
                                        ? (selectedItems) async {
                                            debugPrint('');
                                            if (!districtSelectAllCheckedValue &&
                                                selectedItems.length ==
                                                    districtsList.length) {
                                              setState(() {
                                                districtSelectAllCheckedValue =
                                                    false;
                                              });
                                            } else if (districtSelectAllCheckedValue &&
                                                selectedItems.length <
                                                    districtsList.length) {
                                              setState(() {
                                                districtSelectAllCheckedValue =
                                                    false;
                                              });
                                            }
                                            setState(() {
                                              selectedDistricts =
                                                  selectedItems.cast<String>();
                                            });
                                            if (selectedDistricts.isEmpty) {
                                              setState(() {
                                                showCompleteForm = false;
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
                                validateGeographyForEPOD();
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
                    if (showCompleteForm) ...[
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
                                                    'Days Allowed for \nePOD (Plant) ',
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
                                        maxLength: 4,
                                        controller: _plantDeactivateEPOD,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                          decimal: true,
                                          signed: false,
                                        ),
                                        decoration: InputDecoration(
                                          errorText: _plantDeactivateEPODError
                                              ? 'Please enter value'
                                              : _plantDeactivateZeroNotAllowedError
                                                  ? 'Zero not allowed'
                                                  : _deactivationPlantPeriodError
                                                      ? 'Cannot exceed \n$deactivationPeriod days'
                                                      : null,
                                          counterText: '',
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
                                              _plantDeactivateEPODError = false;
                                            });
                                          } else {
                                            setState(() {});
                                          }
                                        },
                                      ),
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
                                                    'Days Allowed for \nePOD (Depot) ',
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
                                        maxLength: 4,
                                        controller: _depotDeactivateEPOD,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                          decimal: true,
                                          signed: false,
                                        ),
                                        decoration: InputDecoration(
                                          errorText: _depotDeactivateEPODError
                                              ? 'Please enter value'
                                              : _depotDeactivateZeroNotAllowedError
                                                  ? 'Zero not allowed'
                                                  : _deactivationDepotPeriodError
                                                      ? 'Cannot exceed \n$deactivationPeriod days'
                                                      : null,
                                          counterText: '',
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
                                              _depotDeactivateEPODError = false;
                                            });
                                          } else {
                                            setState(() {});
                                          }
                                        },
                                      ),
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
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                              child: Row(
                                children: [
                                  Flexible(
                                    child: RichText(
                                      text: const TextSpan(
                                          text: 'Allow Shortage \nReporting? ',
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
                              child: shortageCapturingList.isEmpty
                                  ? MultiDropdown(
                                      items: shortageCapturingList,
                                      enabled: shortageCapturingDropdownEnabled,
                                      searchEnabled: true,
                                      fieldDecoration: FieldDecoration(
                                        hintText: 'Default Shortage Capturing',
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
                                      items: shortageCapturingList,
                                      enabled: shortageCapturingDropdownEnabled,
                                      controller:
                                          _shortageCapturingDropdownController,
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
                                        hintText: 'Select Shortage Capturing',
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
                                          return 'Please select a shortage capturing';
                                        }
                                        return null;
                                      },
                                      onSelectionChange: (selectedItems) async {
                                        setState(() {
                                          selectedShortageCapturing =
                                              selectedItems;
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
                                      text: const TextSpan(
                                          text: 'Status ',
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
                                        backgroundColor: Colors.white,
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
                          width: 200,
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
                                ? 'Update ePOD Window'
                                : 'Add ePOD Window'),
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
