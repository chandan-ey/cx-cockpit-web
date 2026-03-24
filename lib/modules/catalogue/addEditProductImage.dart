import 'dart:convert';
import 'dart:typed_data';

import 'package:crm_admin_portal/common/common_helpers.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/utils.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:universal_html/html.dart' as html;

import '../../common/validationDialogs.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import 'services/catalogueServices.dart';

class AddEditProductImage extends StatefulWidget {
  List? formData;
  String mode;
  AddEditProductImage({
    super.key,
    required this.formData,
    required this.mode,
  });

  @override
  State<AddEditProductImage> createState() => _AddEditProductImageState();
}

class _AddEditProductImageState extends State<AddEditProductImage> {
  final CatalogueServices _catalogueService =
      CatalogueServices(sl<WebStorage>(), sl<SclHttpClient>());
  final WebStorage webStorage = WebStorage();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<DropdownItem<String>> zonesList = [];
  List<DropdownItem<String>> statesList = [];
  List<DropdownItem<String>> regionsList = [];
  List<DropdownItem<String>> districtsList = [];
  List<DropdownItem<String>> productsList = [];
  List<DropdownItem<String>> productsAliasList = [];
  List<DropdownItem<String>> statusList = [
    DropdownItem(label: 'Active', value: 'Active'),
    DropdownItem(label: 'Inactive', value: 'Inactive')
  ];
  bool stateDropdownEnabled = true,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      productsDropdownEnabled = false,
      productAliasDropdownEnabled = false;
  List<String> selectedZones = [],
      selectedStates = [],
      selectedDistricts = [],
      selectedProduct = [],
      selectedProductAlias = [],
      selectedStatus = [];
  final _statesMultiDropdownController = MultiSelectController<String>();
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final _productsMultiDropdownController = MultiSelectController<String>();
  final _productAliasMultiDropdownController = MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();
  final TextEditingController _displayName = TextEditingController();
  bool zoneSelectAllCheckedValue = false,
      stateSelectAllCheckedValue = false,
      districtSelectAllCheckedValue = false,
      productSelectAllCheckedValue = false,
      productAliasSelectAllCheckedValue = false,
      checkForMedia = false;
  List<String> zoneSelectAll = [],
      stateSelectAll = [],
      districtSelectAll = [],
      productSelectAll = [],
      productAliasSelectAll = [];
  String? imageNameForProduct,
      mimeTypeForProduct,
      base64StringForProduct,
      typeForImage,
      subTypeForImage;
  Uint8List? fileReadStreamProduct;
  String? aliasPkForEdit;

  @override
  void initState() {
    super.initState();
    intializeData();
  }

  intializeData() async {
    Future.delayed(Duration.zero, () async {
      await getListOfZones();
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
      getListOfStatesBasedOnZones(selectedZones);
    });
  }

  getListOfStatesBasedOnZones(List<String> zones) async {
    final response = await _catalogueService.getListOfStatesBasedOnZones(zones);
    statesList.clear();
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
    await Future.delayed(const Duration(milliseconds: 1000), () async {
      if (widget.mode == 'edit') {
        if (widget.formData != null && widget.formData!.isNotEmpty) {
          setState(() {
            selectedStates = widget.formData![0]['state'];
            _statesMultiDropdownController.selectWhere((statesList) {
              return selectedStates.contains(statesList.value);
            });
            stateSelectAllCheckedValue =
                selectedStates.length == statesList.length;
            stateDropdownEnabled = false;
          });
          await getListOfDistrictsBasedOnZoneStates(
              selectedZones, selectedStates);
          setState(() {
            selectedDistricts = widget.formData![0]['district'];
            _districtsMultiDropdownController.selectWhere((districtsList) {
              return selectedDistricts.contains(districtsList.value);
            });
            districtSelectAllCheckedValue =
                selectedDistricts.length == districtsList.length;
          });
          await getListOfProductsBasedOnGeography(
              selectedZones, selectedStates, selectedDistricts);
          setState(() {
            selectedProduct = widget.formData![0]['products'];
            _productsMultiDropdownController.selectWhere((productsList) {
              return selectedProduct.contains(productsList.value);
            });
            productSelectAllCheckedValue =
                selectedProduct.length == productsList.length;
          });
          await getListOfProductAliasBasedOnProduct(
              selectedStates, selectedDistricts, selectedProduct);
          setState(() {
            print('productsAliasList $productsAliasList');
            selectedProductAlias = widget.formData![0]['productAlias'];
            _productAliasMultiDropdownController
                .selectWhere((productsAliasList) {
              return selectedProductAlias.contains(productsAliasList.value);
            });
            productAliasSelectAllCheckedValue =
                selectedProductAlias.length == productsAliasList.length;
            _displayName.text = widget.formData![0]['displayName'];
            selectedStatus = widget.formData![0]['status'];
            _statusMultiDropdownController.selectWhere((statusList) {
              return selectedStatus.contains(statusList.value);
            });
            aliasPkForEdit = widget.formData![0]['aliasPK'];
            stateDropdownEnabled = false;
            regionDropdownEnabled = false;
            districtDropdownEnabled = false;
            productsDropdownEnabled = false;
            productAliasDropdownEnabled = false;
          });
        }
        if (mounted) closeLoaderDialog(context);
      } else {
        if (mounted) closeLoaderDialog(context);
      }
    });
  }

  getListOfDistrictsBasedOnZoneStates(
      List<String> zones, List<String> states) async {
    showLoaderDialog(context);
    final response = await _catalogueService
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

  getListOfProductsBasedOnGeography(
      List<String> zones, List<String> states, List<String> distrits) async {
    showLoaderDialog(context);
    final response = await _catalogueService.getListOfProductsBasedOnGeography(
        states, distrits);
    productsList.clear();
    if (response != null) {
      var productsResponse = response['products'];
      if (productsResponse != null) {
        setState(() {
          for (int i = 0; i < productsResponse.length; i++) {
            productsList.add(
              DropdownItem(
                label:
                    "${productsResponse[i]['code']} - ${productsResponse[i]['name']}",
                value: "${productsResponse[i]['code']}",
              ),
            );
          }
          _productsMultiDropdownController.setItems(productsList);
        });
        await Future.delayed(const Duration(milliseconds: 1000));
        if (mounted) closeLoaderDialog(context);
      } else {
        await Future.delayed(const Duration(milliseconds: 1000));
        if (mounted) closeLoaderDialog(context);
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
                text: 'Products not found',
                desc: '',
                route: '',
              ),
            );
          },
        );
      }
    } else {
      setState(() {
        _productsMultiDropdownController.setItems(productsList);
      });
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) closeLoaderDialog(context);
    }
  }

  getListOfProductAliasBasedOnProduct(
      List<String> states, List<String> distrits, List<String> products) async {
    showLoaderDialog(context);
    final response = await _catalogueService
        .getListOfProductAliasBasedOnProduct(states, distrits, products);
    productsAliasList.clear();
    if (response != null && response is List && response.isNotEmpty) {
      setState(() {
        for (int i = 0; i < response.length; i++) {
          productsAliasList.add(
            DropdownItem(
              label: "${response[i]}",
              value: "${response[i]}",
            ),
          );
        }
        _productAliasMultiDropdownController.setItems(productsAliasList);
      });
    } else {
      setState(() {
        _productAliasMultiDropdownController.setItems(productsAliasList);
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));

    if (mounted) closeLoaderDialog(context);
  }

  Future getProductImage(context) async {
    double sizeKbs = 0;
    const int maxSizeKbs = 10240;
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
    final size = result.files.first.size;
    sizeKbs = size / 1024;
    if (sizeKbs > maxSizeKbs) {
      CommonHelpers.showToast("Media size should not exceed 10 MB",
          gravity: ToastGravity.TOP);
    } else {
      setState(() {
        imageNameForProduct = filePath;
        final mimeType = filePath != '' ? lookupMimeType(filePath) : null;
        final contentType = mimeType != null ? MediaType.parse(mimeType) : null;
        mimeTypeForProduct = contentType!.mimeType;
        typeForImage = contentType.type;
        subTypeForImage = contentType.subtype;
        fileReadStreamProduct = file.bytes;
        base64StringForProduct = base64Encode(file.bytes as List<int>);
      });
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
                  widget.mode == 'edit'
                      ? 'Are you sure, you want to Update this Product?'
                      : 'Are you sure, you want to Add this Product?',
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
                          semanticsLabel: 'submitProductImageNoButton',
                        ),
                      ),
                    ),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          submitImageForProduct(false);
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
                          semanticsLabel: 'submitProductImageYesButton',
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

  submitImageForProduct(forceUpate) async {
    Map requestBody = {};
    var response;
    showLoaderDialog(context);
    if (widget.mode == 'edit' && aliasPkForEdit != null) {
      requestBody = {
        "aliasPK": aliasPkForEdit,
        "displayName": _displayName.text,
        "action": "UPDATE",
        "status": selectedStatus[0],
        "customerId": await webStorage.getUserId(),
      };
    } else {
      requestBody = {
        "productAlias": selectedProductAlias,
        "products": selectedProduct,
        "displayName": _displayName.text,
        "action": "CREATE",
        "status": selectedStatus[0],
        "customerId": await webStorage.getUserId(),
        "state": selectedStates,
        "district": selectedDistricts,
        "forceCreate": forceUpate,
      };
    }
    if (base64StringForProduct != null) {
      response = await _catalogueService.submitImageForProduct(
          requestBody,
          imageNameForProduct,
          base64StringForProduct,
          subTypeForImage,
          typeForImage);
    } else {
      response =
          await _catalogueService.updateForProductWithoutMedia(requestBody);
    }
    if (response['isSuccess'] == true &&
        response['aliasMediaDataList'] == null) {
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
              text: response['message'],
              desc: '',
              isRefresh: true,
              route: '/catalogue-management',
            ),
          );
        },
      );
    } else if (response['isSuccess'] == false &&
        response['aliasMediaDataList'] != null) {
      List duplicateAliasList = response['aliasMediaDataList'];
      if (duplicateAliasList.isNotEmpty) {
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
              content: SizedBox(
                width: 480,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.only(bottom: 20, top: 5),
                      child: Image.asset('images/error_icon_dialog.png'),
                    ),
                    const Text(
                      'Duplicate Media Entry Found for Below Data',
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
                    if (duplicateAliasList.isNotEmpty) ...[
                      Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          duplicateAliasList
                              .map((item) =>
                                  '${item['productCode'].toString()} - ${item['aliasName'].toString()}')
                              .toList()
                              .join(', '),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: Color(0xff9FA1A4),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                    ],
                    const SizedBox(
                      height: 25,
                    ),
                    const Text(
                      'Click on Force Update button to update the product image.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Color(0xff9FA1A4),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      mainAxisSize: MainAxisSize.max,
                      children: [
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
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            submitImageForProduct(true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SiteTheme.primaryBtnColor,
                            side: BorderSide(
                              color: SiteTheme.primaryBtnColor,
                              width: 1,
                            ),
                          ),
                          child: const Text(
                            'Force Update',
                            style: TextStyle(
                              fontSize: 18,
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
            );
          },
        );
      }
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
              text: response['message'],
              desc: 'Please try again after some time.',
              isRefresh: true,
              route: '/catalogue-management',
            ),
          );
        },
      );
    }
  }

  @override
  void dispose() async {
    super.dispose();
    _statesMultiDropdownController.dispose();
    _districtsMultiDropdownController.dispose();
    _productsMultiDropdownController.dispose();
    _productAliasMultiDropdownController.dispose();
    _statusMultiDropdownController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Icon(
                    Icons.close,
                  )),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 30),
          child: Text(
            widget.mode == 'edit' ? 'Edit Product Image' : 'Add Product Image',
            style: TextStyle(
              color: SiteTheme.primaryBtnColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Form(
          key: _formKey,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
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
                          child: Row(
                            children: [
                              const Text(
                                'Upload Image ',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.15,
                                    color: Colors.black),
                              ),
                              const Text(
                                '*',
                                style: TextStyle(color: Colors.red),
                              ),
                              Tooltip(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                    color: Color.fromARGB(255, 98, 94, 150)),
                                richMessage: WidgetSpan(
                                  alignment: PlaceholderAlignment.baseline,
                                  baseline: TextBaseline.alphabetic,
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    constraints:
                                        const BoxConstraints(maxWidth: 300),
                                    child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.start,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Text(
                                          'Recommended Image Dimension:',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '\u2022 Width = 320 px',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '\u2022 Height = 320 px',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '\u2022 Width : Height = 1 : 1',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(
                                          height: 20,
                                        ),
                                        Text(
                                          'Recommended Image Formats:',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '\u2022 JPEG, JPG, PNG  or GIF',
                                          style: TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  child: const Icon(
                                    Icons.info,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: imageNameForProduct != null
                                        ? SiteTheme.primaryBtnColor
                                        : Colors.grey,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(2)),
                                    ),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () async {
                                    getProductImage(context);
                                  },
                                  child: Text(imageNameForProduct ?? 'Browse'),
                                ),
                              ),
                              if (imageNameForProduct != null) ...[
                                Center(
                                  child: SizedBox(
                                    width: 200,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8.0),
                                      child: Image.memory(
                                        fileReadStreamProduct!,
                                        fit: BoxFit.fill,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                              ],
                              Visibility(
                                visible: checkForMedia &&
                                    imageNameForProduct == null,
                                child: Text(
                                  'Please select image to upload',
                                  style: TextStyle(
                                    color: Colors.red[900],
                                    height: 2,
                                    fontSize: 11.5,
                                    letterSpacing: 0.5,
                                  ),
                                ).paddingOnly(left: 10),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 30,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: const Row(
                              children: [
                                Text(
                                  'States ',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.15,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  '*',
                                  style: TextStyle(
                                    color: Colors.red,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: MultiDropdown(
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
                                  color: widget.mode == 'edit'
                                      ? Colors.black
                                      : Colors.white,
                                ),
                                showDeleteIcon: widget.mode != 'edit',
                                deleteIcon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              fieldDecoration: FieldDecoration(
                                backgroundColor: Colors.white,
                                hintText: 'Select States',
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
                                  tileColor: stateSelectAllCheckedValue
                                      ? Colors.grey.shade400
                                      : Colors.white,
                                  dense: true,
                                  overlayColor: WidgetStateColor.transparent,
                                  side: const BorderSide(
                                    color: Colors.transparent,
                                  ),
                                  activeColor: Colors.transparent,
                                  fillColor:
                                      WidgetStateColor.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
                                      return SiteTheme.primaryBtnColor;
                                    }
                                    return Colors.transparent;
                                  }),
                                  title: const Text(
                                    "Select All",
                                    style: TextStyle(fontSize: 14),
                                  ),
                                  value: stateSelectAllCheckedValue,
                                  contentPadding: const EdgeInsets.only(
                                      left: 18, right: 20),
                                  onChanged: (newValue) {
                                    setState(() {
                                      stateSelectAllCheckedValue = newValue!;
                                    });
                                    if (stateSelectAllCheckedValue) {
                                      _statesMultiDropdownController
                                          .selectAll();
                                    } else {
                                      _statesMultiDropdownController.clearAll();
                                    }
                                  },
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                ),
                                borderRadius:
                                    const BorderRadius.all(Radius.circular(5)),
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
                                if (value == null || value.isEmpty) {
                                  return 'Please select state(s).';
                                }
                                return null;
                              },
                              onSelectionChange: widget.mode != 'edit'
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
                                        await getListOfDistrictsBasedOnZoneStates(
                                          selectedZones,
                                          selectedStates,
                                        );
                                        await getListOfProductsBasedOnGeography(
                                            selectedZones,
                                            selectedStates,
                                            selectedDistricts);
                                        setState(() {
                                          districtDropdownEnabled = true;
                                          productsDropdownEnabled = true;
                                        });
                                      } else {
                                        setState(() {
                                          _districtsMultiDropdownController
                                              .clearAll();
                                          districtDropdownEnabled = false;
                                          productsList.clear();
                                          productsDropdownEnabled = false;
                                          _productsMultiDropdownController
                                              .clearAll();
                                          productsAliasList.clear();
                                          productAliasDropdownEnabled = false;
                                          _productAliasMultiDropdownController
                                              .clearAll();
                                        });
                                      }
                                      _statesMultiDropdownController
                                          .closeDropdown();
                                    }
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 30,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: const Row(
                              children: [
                                Text(
                                  'Districts',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.15,
                                    color: Colors.black,
                                  ),
                                ),
                                // Text(
                                //   '*',
                                //   style: TextStyle(
                                //     color: Colors.red,
                                //   ),
                                // )
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: MultiDropdown(
                              items: districtsList,
                              enabled: districtDropdownEnabled,
                              controller: _districtsMultiDropdownController,
                              searchEnabled: true,
                              chipDecoration: ChipDecoration(
                                backgroundColor: SiteTheme.primaryBtnColor,
                                wrap: false,
                                runSpacing: 2,
                                spacing: 10,
                                labelStyle: TextStyle(
                                  color: widget.mode == 'edit'
                                      ? Colors.black
                                      : Colors.white,
                                ),
                                showDeleteIcon: widget.mode != 'edit',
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
                                  overlayColor: WidgetStateColor.transparent,
                                  side: const BorderSide(
                                      color: Colors.transparent),
                                  activeColor: Colors.transparent,
                                  fillColor:
                                      WidgetStateColor.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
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
                                      districtSelectAllCheckedValue = newValue!;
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
                              // validator: (value) {
                              //   if (value == null || value.isEmpty) {
                              //     return 'Please select district(s).';
                              //   }
                              //   return null;
                              // },
                              onSelectionChange: widget.mode != 'edit'
                                  ? (selectedItems) async {
                                      if (!districtSelectAllCheckedValue &&
                                          selectedItems.length ==
                                              districtsList.length) {
                                        setState(() {
                                          districtSelectAllCheckedValue = false;
                                        });
                                      } else if (districtSelectAllCheckedValue &&
                                          selectedItems.length <
                                              districtsList.length) {
                                        setState(() {
                                          districtSelectAllCheckedValue = false;
                                        });
                                      }
                                      setState(() {
                                        selectedDistricts =
                                            selectedItems.cast<String>();
                                      });

                                      if (selectedDistricts.isEmpty) {
                                        setState(() {
                                          productsList.clear();
                                          productsDropdownEnabled = false;
                                          _productsMultiDropdownController
                                              .clearAll();
                                          productsAliasList.clear();
                                          productAliasDropdownEnabled = false;
                                          _productAliasMultiDropdownController
                                              .clearAll();
                                        });
                                      } else {
                                        await getListOfProductsBasedOnGeography(
                                            selectedZones,
                                            selectedStates,
                                            selectedDistricts);
                                        setState(() {
                                          productsDropdownEnabled = true;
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
                      height: 30,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: const Row(
                              children: [
                                Flexible(
                                  flex: 3,
                                  child: Text(
                                    'Product Code - Description',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0.15,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    '*',
                                    style: TextStyle(
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: MultiDropdown(
                              items: productsList,
                              enabled: productsDropdownEnabled,
                              controller: _productsMultiDropdownController,
                              searchEnabled: true,
                              chipDecoration: ChipDecoration(
                                backgroundColor: SiteTheme.primaryBtnColor,
                                wrap: false,
                                runSpacing: 2,
                                spacing: 10,
                                labelStyle: TextStyle(
                                  color: widget.mode == 'edit'
                                      ? Colors.black
                                      : Colors.white,
                                ),
                                showDeleteIcon: widget.mode != 'edit',
                                deleteIcon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              fieldDecoration: FieldDecoration(
                                backgroundColor: Colors.white,
                                hintText: 'Select Product',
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
                                  tileColor: productSelectAllCheckedValue
                                      ? Colors.grey.shade400
                                      : Colors.white,
                                  dense: true,
                                  overlayColor: WidgetStateColor.transparent,
                                  side: const BorderSide(
                                      color: Colors.transparent),
                                  activeColor: Colors.transparent,
                                  fillColor:
                                      WidgetStateColor.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
                                      return SiteTheme.primaryBtnColor;
                                    }
                                    return Colors.transparent;
                                  }),
                                  title: const Text(
                                    "Select All",
                                    style: TextStyle(fontSize: 14),
                                  ),
                                  value: productSelectAllCheckedValue,
                                  contentPadding: const EdgeInsets.only(
                                      left: 18, right: 20),
                                  onChanged: (newValue) {
                                    setState(() {
                                      productSelectAllCheckedValue = newValue!;
                                    });
                                    if (productSelectAllCheckedValue) {
                                      _productsMultiDropdownController
                                          .selectAll();
                                    } else {
                                      _productsMultiDropdownController
                                          .clearAll();
                                    }
                                  },
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                ),
                                borderRadius:
                                    const BorderRadius.all(Radius.circular(5)),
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
                                if (value == null || value.isEmpty) {
                                  return 'Please select a product.';
                                }
                                return null;
                              },
                              onSelectionChange: widget.mode != 'edit'
                                  ? (selectedItems) async {
                                      if (!productSelectAllCheckedValue &&
                                          selectedItems.length ==
                                              productsList.length) {
                                        setState(() {
                                          productSelectAllCheckedValue = false;
                                        });
                                      } else if (productSelectAllCheckedValue &&
                                          selectedItems.length <
                                              productsList.length) {
                                        setState(() {
                                          productSelectAllCheckedValue = false;
                                        });
                                      }
                                      setState(() {
                                        selectedProduct =
                                            selectedItems.cast<String>();
                                      });
                                      if (selectedProduct.isNotEmpty) {
                                        await getListOfProductAliasBasedOnProduct(
                                            selectedStates,
                                            selectedDistricts,
                                            selectedProduct);
                                        setState(() {
                                          productAliasDropdownEnabled = true;
                                        });
                                      } else {
                                        setState(() {
                                          productsAliasList.clear();
                                          productAliasDropdownEnabled = false;
                                          _productAliasMultiDropdownController
                                              .clearAll();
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
                      height: 30,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: const Row(
                              children: [
                                Text(
                                  'Product Alias ',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.15,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  '*',
                                  style: TextStyle(
                                    color: Colors.red,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: MultiDropdown(
                              items: productsAliasList,
                              enabled: productAliasDropdownEnabled,
                              controller: _productAliasMultiDropdownController,
                              searchEnabled: true,
                              chipDecoration: ChipDecoration(
                                backgroundColor: SiteTheme.primaryBtnColor,
                                wrap: false,
                                runSpacing: 2,
                                spacing: 10,
                                labelStyle: TextStyle(
                                  color: widget.mode == 'edit'
                                      ? Colors.black
                                      : Colors.white,
                                ),
                                showDeleteIcon: widget.mode != 'edit',
                                deleteIcon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              fieldDecoration: FieldDecoration(
                                backgroundColor: Colors.white,
                                hintText: 'Select Product Alias',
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
                                maxHeight: 280,
                                header: CheckboxListTile(
                                  tileColor: productAliasSelectAllCheckedValue
                                      ? Colors.grey.shade400
                                      : Colors.white,
                                  dense: true,
                                  overlayColor: WidgetStateColor.transparent,
                                  side: const BorderSide(
                                      color: Colors.transparent),
                                  activeColor: Colors.transparent,
                                  fillColor:
                                      WidgetStateColor.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
                                      return SiteTheme.primaryBtnColor;
                                    }
                                    return Colors.transparent;
                                  }),
                                  title: const Text(
                                    "Select All",
                                    style: TextStyle(fontSize: 14),
                                  ),
                                  value: productAliasSelectAllCheckedValue,
                                  contentPadding: const EdgeInsets.only(
                                      left: 18, right: 20),
                                  onChanged: (newValue) {
                                    setState(() {
                                      productAliasSelectAllCheckedValue =
                                          newValue!;
                                    });
                                    if (productAliasSelectAllCheckedValue) {
                                      _productAliasMultiDropdownController
                                          .selectAll();
                                    } else {
                                      _productAliasMultiDropdownController
                                          .clearAll();
                                    }
                                  },
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                ),
                                borderRadius:
                                    const BorderRadius.all(Radius.circular(5)),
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
                                if (value == null || value.isEmpty) {
                                  return 'Please select product alias.';
                                }
                                return null;
                              },
                              onSelectionChange: widget.mode != 'edit'
                                  ? (selectedItems) {
                                      if (!productAliasSelectAllCheckedValue &&
                                          selectedItems.length ==
                                              productsAliasList.length) {
                                        setState(() {
                                          productAliasSelectAllCheckedValue =
                                              false;
                                        });
                                      } else if (productAliasSelectAllCheckedValue &&
                                          selectedItems.length <
                                              productsAliasList.length) {
                                        setState(() {
                                          productAliasSelectAllCheckedValue =
                                              false;
                                        });
                                      }
                                      setState(() {
                                        selectedProductAlias =
                                            selectedItems.cast<String>();
                                      });
                                    }
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // const SizedBox(
                    //   height: 30,
                    // ),
                    // Row(
                    //   crossAxisAlignment: CrossAxisAlignment.center,
                    //   mainAxisAlignment: MainAxisAlignment.start,
                    //   children: [
                    //     Expanded(
                    //       flex: 3,
                    //       child: Container(
                    //         padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                    //         child: const Row(
                    //           children: [
                    //             Text(
                    //               'Display Name ',
                    //               style: TextStyle(
                    //                 fontSize: 18,
                    //                 fontWeight: FontWeight.w400,
                    //                 letterSpacing: 0.15,
                    //                 color: Colors.black,
                    //               ),
                    //             ),
                    //           ],
                    //         ),
                    //       ),
                    //     ),
                    //     Expanded(
                    //       flex: 8,
                    //       child: TextFormField(
                    //         controller: _displayName,
                    //         decoration: const InputDecoration(
                    //           hintText: 'Enter Display Name',
                    //           focusedBorder: OutlineInputBorder(
                    //             borderSide: BorderSide(color: Colors.black),
                    //           ),
                    //           enabledBorder: OutlineInputBorder(
                    //             borderSide: BorderSide(color: Colors.black),
                    //           ),
                    //           border: OutlineInputBorder(
                    //             borderSide: BorderSide(color: Colors.black),
                    //           ),
                    //           focusedErrorBorder: OutlineInputBorder(
                    //             borderSide: BorderSide(color: Colors.black),
                    //           ),
                    //           errorBorder: OutlineInputBorder(
                    //             borderSide: BorderSide(color: Colors.black),
                    //           ),
                    //           contentPadding: EdgeInsets.symmetric(
                    //               vertical: 16.0, horizontal: 10.0),
                    //           filled: true,
                    //           fillColor: Colors.white,
                    //         ),
                    //         style: const TextStyle(
                    //             fontSize: 15.0, color: Colors.black),
                    //         // validator: (value) {
                    //         //   if (value == null ||
                    //         //       value.isEmpty) {
                    //         //     return 'Please enter Campaign Name.';
                    //         //   }
                    //         //   return null;
                    //         // },
                    //         onChanged: (value) {},
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    const SizedBox(
                      height: 30,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                            child: const Row(
                              children: [
                                Text(
                                  'Status ',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 0.15,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  '*',
                                  style: TextStyle(
                                    color: Colors.red,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 8,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: MultiDropdown(
                              singleSelect: true,
                              items: statusList,
                              enabled: true,
                              controller: _statusMultiDropdownController,
                              searchEnabled: false,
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
                                backgroundColor: Colors.white,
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
                      height: 30,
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
                            if (widget.mode != 'edit') {
                              checkForMedia = true;
                            }
                            if (_formKey.currentState!.validate()) {
                              if (widget.mode == 'edit') {
                                confirmationDialog();
                              } else if (imageNameForProduct != null &&
                                  _formKey.currentState!.validate()) {
                                confirmationDialog();
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please fill all the fields'),
                                ),
                              );
                            }
                          });
                        },
                        child: Text(widget.mode == 'edit'
                            ? 'Update Product Image'
                            : 'Add Product Image'),
                      ),
                    ),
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
