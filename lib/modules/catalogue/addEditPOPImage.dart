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

class AddEditPOPImage extends StatefulWidget {
  List? formData;
  String mode;

  AddEditPOPImage({
    super.key,
    required this.formData,
    required this.mode,
  });

  @override
  State<AddEditPOPImage> createState() => _AddEditPOPImageState();
}

class _AddEditPOPImageState extends State<AddEditPOPImage> {
  final CatalogueServices _catalogueService =
      CatalogueServices(sl<WebStorage>(), sl<SclHttpClient>());
  final WebStorage webStorage = WebStorage();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<DropdownItem<String>> statusList = [
    DropdownItem(label: 'Active', value: 'Active'),
    DropdownItem(label: 'Inactive', value: 'Inactive')
  ];
  final _statusMultiDropdownController = MultiSelectController<String>();
  bool checkForMedia = false;

  String? imageNameForProduct,
      mimeTypeForProduct,
      base64StringForProduct,
      typeForImage,
      subTypeForImage;
  Uint8List? fileReadStreamProduct;

  @override
  void initState() {
    super.initState();
    initCalls();
  }

  initCalls() async {
    _imageCategoryController.text = 'POP Item';
    if(widget.mode == 'edit'){
      _itemNameController.text = widget.formData![0]['displayName'];
      selectedStatus = widget.formData![0]['status'];
      aliasPkForEdit = widget.formData![0]['aliasPK'];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _statusMultiDropdownController.setItems(statusList);
        _statusMultiDropdownController.selectWhere((status) {
          return selectedStatus.contains(status.value);
        });
        setState(() {});
      });
    }
    else{
      selectedStatus = ['Active'];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _statusMultiDropdownController.setItems(statusList);
        _statusMultiDropdownController.selectWhere((status) {
          return selectedStatus.contains(status.value);
        });
        setState(() {});
      });
    }
    print(selectedStatus);
    print(_statusMultiDropdownController.items);
    print(_statusMultiDropdownController.selectedItems);
    setState(() {});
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

    print(result?.files.length);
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
                          submitImageForProduct();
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

  String? aliasPkForEdit;
  List<String> selectedStatus = [];

  submitImageForProduct() async {
    Map requestBody = {};
    var response;
    showLoaderDialog(context);
    if (widget.mode == 'edit') {
      if (base64StringForProduct != null) {
        requestBody = {
          "pk": aliasPkForEdit,
          "status": selectedStatus[0],
          "action": "UPDATE"
        };
        response = await _catalogueService.submitImageForPOPProduct(
            requestBody,
            imageNameForProduct,
            base64StringForProduct,
            subTypeForImage,
            typeForImage);
      } else {
        requestBody = {
          "pk": aliasPkForEdit,
          "status": selectedStatus[0],
          "action": "UPDATE"
        };
        response =
        await _catalogueService.updateForPOPProductWithoutMedia(requestBody);
      }
      // else{
      //   CommonHelpers.showErrorToast("Please Select The Product image.");
      //   return;
      // }
    } else {
      requestBody = {
        "name": _itemNameController.text,
        "createdBy": await webStorage.getUserId(),
        "status": selectedStatus[0],
        "action": "CREATE"
      };
      if (base64StringForProduct != null) {
        response = await _catalogueService.submitImageForPOPProduct(
            requestBody,
            imageNameForProduct,
            base64StringForProduct,
            subTypeForImage,
            typeForImage);
      } else {
        CommonHelpers.showErrorToast("Please Select The Product image.");
        return;
      }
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
              route: '/pop-catalogue-management',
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
              text: response['message'],
              desc: 'Please try again after some time.',
              isRefresh: true,
              route: '/pop-catalogue-management',
            ),
          );
        },
      );
    }
  }

  @override
  void dispose() async {
    super.dispose();
    _statusMultiDropdownController.dispose();
  }

  final TextEditingController _imageCategoryController =
      TextEditingController();
  final TextEditingController _itemNameController = TextEditingController();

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
            widget.mode == 'edit' ? 'Edit POP Item' : 'Add POP Item',
            style: TextStyle(
              color: SiteTheme.primaryBtnColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Form(
          key: _formKey,
          child: Container(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7),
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
                    // const SizedBox(
                    //   height: 25,
                    // ),
                    // labeledTextField(
                    //   label: "Image Category",
                    //   isRequired: true,
                    //   hintText: "Image Category",
                    //   controller: _imageCategoryController,
                    //   readOnly: true,
                    // ),
                    const SizedBox(
                      height: 25,
                    ),
                    labeledTextField(
                      label: "POP Item Name",
                      isRequired: true,
                      hintText: "Enter Name",
                      controller: _itemNameController,
                      readOnly: widget.mode == 'edit',
                    ),
                    const SizedBox(
                      height: 25,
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
                      height: 25,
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
                            if (_formKey.currentState!.validate()) {
                              if (widget.mode != 'edit' /*|| selectedStatus[0].toString().toUpperCase() == 'ACTIVE'*/) {
                                checkForMedia = true;
                              }
                              if (widget.mode == 'edit' /*&& selectedStatus[0].toString().toUpperCase() == 'INACTIVE'*/) {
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
                            ? 'Update POP Item'
                            : 'Add POP Item'),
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

  Widget labeledTextField({
    required String label,
    bool isRequired = false,
    required String hintText,
    required TextEditingController controller,
    bool readOnly = false,
  }) {
    final borderColor = readOnly ? Colors.grey : Colors.black;
    final bgColor = readOnly ? Colors.grey[200] : Colors.white;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Label
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.15,
                    color: Colors.black,
                  ),
                ),
                if (isRequired)
                  const Text(
                    ' *',
                    style: TextStyle(
                      color: Colors.red,
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Input field
        Expanded(
          flex: 8,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
              controller: controller,
              readOnly: readOnly,
              decoration: InputDecoration(
                hintText: hintText,
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: borderColor),
                ),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: borderColor),
                ),
                errorBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: borderColor),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 14.0,
                  horizontal: 10.0,
                ),
                filled: true,
                fillColor: bgColor,
              ),
              validator: (value){
                if(value == null || value.toString().trim().isEmpty){
                  return 'Product Name is Required';
                }
                return null;
              },
              style: const TextStyle(
                fontSize: 14.0,
                color: Colors.black,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
