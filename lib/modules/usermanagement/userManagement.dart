import 'dart:async';

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/customPager.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/common/validationDialogs.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:crm_admin_portal/modules/usermanagement/services/userManagementServices.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../common/bottomBar.dart';
import '../../common/common_helpers.dart';
import '../../common/navigation/appbar.dart';
import '../../main.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';

class UserManagement extends StatefulWidget {
  const UserManagement({super.key});

  @override
  State<UserManagement> createState() => _UserManagementState();
}

class _UserManagementState extends State<UserManagement> {
  final CommunicationService _communicationService =
      CommunicationService(sl<WebStorage>(), sl<SclHttpClient>());
  final UserManagementService _userManagementService =
      UserManagementService(sl<WebStorage>(), sl<SclHttpClient>());
  final WebStorage webStorage = WebStorage();
  Timer? _debounce;
  List dataList = [];
  List<DataModel> _data = [];
  bool showLoader = true;
  bool zoneSelectAllCheckedValue = false;
  bool _userEmailIdError = false, _userNameError = false;
  final TextEditingController _userEmailId = TextEditingController(),
      _userName = TextEditingController(),
      searchUserName = TextEditingController();

  String moduleForUserRole = '', filterString = '';

  final _zonesMultiDropdownController = MultiSelectController<String>();
  final _statusMultiDropdownController = MultiSelectController<String>();
  final _rolesMultiDropdownController = MultiSelectController<String>();

  final PaginatorController _controller = PaginatorController();
  final horizontalController = ScrollController();

  final bool _sortAscending = true;
  int? _sortColumnIndex;
  int _currentPage = 0, listLength = 10, totalDataCount = 0;

  List<DropdownItem<String>> zonesList = [],
      statusList = [
        DropdownItem(label: 'Active', value: 'ACTIVE'),
        DropdownItem(label: 'Inactive', value: 'IN_ACTIVE')
      ],
      rolesList = [];
  List<String> selectedZones = [], selectedRole = [], selectedStatus = [];
  final _formKey = GlobalKey<FormState>();
  RegExp regex = RegExp(r'@shreecement\.com$', caseSensitive: false);

  @override
  void initState() {
    super.initState();
    initializeData();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  initializeData() async {
    var userID = await webStorage.getUserId();
    if (userID != null) {
      if (permissions.any((item) => item['code'] == 'USER_MANAGEMENT')) {
        await _getAllUserDetails(_currentPage, listLength);
      } else {
        if (mounted) {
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
                  text: 'Access is Denied !!!',
                  desc: 'Please contact your administrator for Access.',
                  route: '/notifications/dashboard',
                ),
              );
            },
          );
        }
      }
    }
    // remove bannerDataObj and hpaiDataObj
    await webStorage.deleteDataByKey('bannerDataObj');
    await webStorage.deleteDataByKey('hpaiDataObj');
    await webStorage.deleteDataByKey('hpaiCodeObj');
    await webStorage.deleteDataByKey('popUpDataObj');
    await webStorage.deleteDataByKey('pushDataObj');
    await webStorage.deleteDataByKey('confirmationsObj');
  }

  validateFields(setState, operation) {
    _formKey.currentState!.validate();

    setState(() {
      if (operation == 'Add') {
        _userEmailIdError = _userEmailId.text.isEmpty;
      }

      _userNameError = _userName.text.isEmpty;
    });
    if (operation == 'Add') {
      if (_userEmailId.text.isNotEmpty &&
          _userName.text.isNotEmpty &&
          _formKey.currentState!.validate()) {
        return true;
      } else {
        return false;
      }
    } else {
      if (_userName.text.isNotEmpty && _formKey.currentState!.validate()) {
        return true;
      } else {
        return false;
      }
    }
  }

  pagerCallBack(currentPageNo) async {
    setState(() {
      _currentPage = currentPageNo;
    });
    await _getAllUserDetails(_currentPage, listLength);
  }

  _getAllUserDetails(currentPage, listLength) async {
    setState(() {
      dataList = [];
      _data = [];
      showLoader = true;
    });
    try {
      var response = await _communicationService.getAllUserDetails(
          currentPage: currentPage,
          listLength: listLength,
          searchTerm: filterString);
      if (response != null) {
        totalDataCount = response['totalCount'] ?? 0;
        setState(() {
          for (int i = 0; i < response['userSpecificZones'].length; i++) {
            dataList.addAll({
              {
                "srNo": ((i + 1) + currentPage * 10).toString(),
                "userName": response['userSpecificZones'][i]['userName'],
                "userEmailId": response['userSpecificZones'][i]['user'],
                "role": response['userSpecificZones'][i]['role']
                    .toString()
                    .replaceAll('_', " "),
                "zone": response['userSpecificZones'][i]['zone'].join(', '),
                "status": response['userSpecificZones'][i]['isActive'] == true
                    ? 'Active'
                    : 'Inactive'
              }
            });
          }
          setState(() {
            showLoader = false;
          });

          _data.addAll(
              dataList.map((item) => DataModel.fromJson(item)).toList());
        });
      } else {
        setState(() {
          showLoader = false;
        });
      }
    } finally {
      setState(() {
        showLoader = false;
      });
    }
  }

  showUserAddAlert() {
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
                  'Do you want to add ${_userEmailId.text} as a User ?',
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
                          Navigator.pop(context);
                          await addUser();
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
                          semanticsLabel: 'addUserYesButton',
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
                          semanticsLabel: 'addUserNoButton',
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

  showUserEditAlert(String userEmailId) {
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
                  'Are you sure, you want to edit $userEmailId details ?',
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
                          Navigator.pop(context);
                          await editUser(userEmailId);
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
                          semanticsLabel: 'editUserYesButton',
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
                          semanticsLabel: 'editUserNoButton',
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

  showUserDeleteAlert(String userName, String userEmailId) {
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
                  'Are you sure, you want to delete $userEmailId ?',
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
                          removeUser(userEmailId);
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
                          semanticsLabel: 'deleteUserYesButton',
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
                          semanticsLabel: 'deleteUserNoButton',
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

  Future<void> getListOfZones() async {
    showLoaderDialog(context);
    final response = await _communicationService.getListOfZones();
    if (response != null) {
      zonesList.clear();
      setState(() {
        if (response != null && response['zoneList'] != null) {
          response['zoneList']
              .map((zone) =>
                  zonesList.addAll([DropdownItem(label: zone, value: zone)]))
              .toList();
        }
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  Future<void> getListOfRoles() async {
    showLoaderDialog(context);
    final response = await _communicationService.getListOfRoles();
    if (response != null) {
      rolesList.clear();
      setState(() {
        if (response != null && response['dropdown'] != null) {
          List roles = response['dropdown'];
          for (int i = 0; i < roles.length; i++) {
            if (roles[i]['code'] != 'SUPER_ADMIN') {
              rolesList.add(DropdownItem(
                  label: roles[i]['name'], value: roles[i]['code']));
            }
          }
        }
      });
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      closeLoaderDialog(context);
    }
  }

  isEmailValid() {
    if (regex.hasMatch(_userEmailId.text)) {
      return true;
    }
    return false;
  }

  setUserDetails(DataModel? item) async {
    if (item != null) {
      _userName.text = item.userName.toString();
      _userEmailId.text = item.userEmailId.toString();

      setState(() {
        selectedRole.add(item.role.toString());
        selectedStatus.add(item.status.toString());
        selectedZones.addAll(item.zones
            .toString()
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList());
        // });

        _rolesMultiDropdownController.selectWhere((rolesList) {
          if (rolesList.value.replaceAll('_', ' ') == item.role.toString()) {
            return true;
          }
          return false;
        });

        if (selectedZones.isNotEmpty) {
          _zonesMultiDropdownController.selectWhere((zonesList) {
            for (int i = 0; i < selectedZones.length; i++) {
              if (zonesList.value == selectedZones[i]) {
                return true;
              }
            }
            return false;
          });

          if (selectedZones.length == zonesList.length) {
            setState(() {
              zoneSelectAllCheckedValue = true;
            });
          } else {
            setState(() {
              zoneSelectAllCheckedValue = false;
            });
          }
        }

        _statusMultiDropdownController.selectWhere((statusList) {
          if (statusList.label == item.status.toString()) {
            return true;
          }
          return false;
        });
      });
    }
  }

  addUserPopUp(DataModel? item, String operation) async {
    setState(() {
      zoneSelectAllCheckedValue = false;
      selectedRole.clear();
      selectedZones.clear();
      selectedStatus.clear();
      _rolesMultiDropdownController.clearAll();
      _zonesMultiDropdownController.clearAll();
      _statusMultiDropdownController.clearAll();

      moduleForUserRole = '';
      if (_userEmailIdError == true) {
        _userEmailIdError = false;
      }
      if (_userNameError == true) {
        _userNameError = false;
      }
    });
    _userEmailId.text = '';
    _userName.text = '';

    await getListOfZones();
    await getListOfRoles();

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
              content: StatefulBuilder(builder: (context, setStateA) {
                return SizedBox(
                  width: 700,
                  height: item == null ? 500 : 400,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

                        Text(
                          item != null ? 'Edit User' : 'Add New User',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SiteTheme.primaryBtnColor,
                          ),
                        ),
                        // const SizedBox(
                        //   height: 15,
                        // ),
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('User Name'),
                                SizedBox(
                                  width: 450,
                                  child: TextFormField(
                                    controller: _userName,
                                    decoration: InputDecoration(
                                      errorText: _userNameError
                                          ? 'Please enter user name'
                                          : null,
                                      hintText: 'Enter User Name',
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
                                        setStateA(() {
                                          _userNameError = false;
                                        });
                                      }
                                      // _formKey.currentState!.validate();
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 15,
                            ),
                            item == null
                                ? Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('User Email ID'),
                                      SizedBox(
                                        width: 450,
                                        child: TextFormField(
                                          controller: _userEmailId,
                                          decoration: InputDecoration(
                                            errorText: _userEmailIdError
                                                ? 'Please enter email ID'
                                                : null,
                                            hintText: 'Enter Email ID',
                                            focusedBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.grey),
                                            ),
                                            enabledBorder:
                                                const OutlineInputBorder(
                                              borderSide: BorderSide(
                                                  color: Colors.grey),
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
                                            if (value.isNotEmpty) {
                                              _userEmailId.value =
                                                  _userEmailId.value.copyWith(
                                                text: value.toLowerCase(),
                                                selection:
                                                    TextSelection.collapsed(
                                                        offset: value.length),
                                              );
                                              setStateA(() {
                                                _userEmailIdError = false;
                                              });
                                            }
                                            // _formKey.currentState!.validate();
                                          },
                                        ),
                                      ),
                                    ],
                                  )
                                : const SizedBox(),
                            item == null
                                ? const SizedBox(
                                    height: 15,
                                  )
                                : const SizedBox(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Role'),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    SizedBox(
                                      width: 450,
                                      child: rolesList.isEmpty
                                          ? MultiDropdown(
                                              items: rolesList,
                                              enabled: true,
                                              searchEnabled: true,
                                              controller:
                                                  _rolesMultiDropdownController,
                                              fieldDecoration: FieldDecoration(
                                                hintText: 'Role',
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
                                              singleSelect: true,
                                              items: rolesList,
                                              enabled: true,
                                              controller:
                                                  _rolesMultiDropdownController,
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
                                                hintText: 'Role',
                                                borderRadius: 2,
                                                backgroundColor: Colors.white,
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
                                                  return 'Please select a role';
                                                }
                                                return null;
                                              },
                                              onSelectionChange:
                                                  (selectedItems) async {
                                                debugPrint(
                                                    "OnRoleSelectionChange: $selectedItems");

                                                // setStateA(() {
                                                selectedRole = selectedItems;
                                                // });
                                                if (selectedRole.isNotEmpty) {
                                                  getModulesListforUserRole(
                                                      selectedRole[0],
                                                      setStateA);
                                                }
                                                if (_formKey.currentState !=
                                                    null) {
                                                  _formKey.currentState!
                                                      .validate();
                                                }
                                              },
                                            ),
                                    ),
                                    moduleForUserRole != ''
                                        ? SizedBox(
                                            width: 450,
                                            child: Text(
                                              moduleForUserRole,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  fontStyle: FontStyle.italic),
                                            ))
                                        : const SizedBox()
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 15,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Zone'),
                                SizedBox(
                                  width: 450,
                                  child: zonesList.isEmpty
                                      ? MultiDropdown(
                                          items: zonesList,
                                          enabled: true,
                                          searchEnabled: true,
                                          controller:
                                              _zonesMultiDropdownController,
                                          fieldDecoration: FieldDecoration(
                                            hintText: 'Zones',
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
                                          items: zonesList,
                                          enabled: true,
                                          controller:
                                              _zonesMultiDropdownController,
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
                                            hintText: 'Zones',
                                            borderRadius: 2,
                                            backgroundColor: Colors.white,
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
                                              tileColor:
                                                  zoneSelectAllCheckedValue
                                                      ? Colors.grey.shade400
                                                      : Colors.white,
                                              dense: true,
                                              overlayColor:
                                                  WidgetStateColor.transparent,
                                              side: const BorderSide(
                                                  color: Colors.transparent),
                                              activeColor: Colors.transparent,
                                              fillColor:
                                                  WidgetStateColor.resolveWith(
                                                      (states) {
                                                if (states.contains(
                                                    WidgetState.selected)) {
                                                  return SiteTheme
                                                      .primaryBtnColor;
                                                }
                                                return Colors.transparent;
                                              }),
                                              title: const Text(
                                                "Select All",
                                                style: TextStyle(fontSize: 14),
                                              ),
                                              value: zoneSelectAllCheckedValue,
                                              contentPadding:
                                                  const EdgeInsets.only(
                                                      left: 18, right: 20),
                                              onChanged: (newValue) {
                                                setStateA(() {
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
                                              color: SiteTheme.primaryBtnColor,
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
                                            return null;
                                          },
                                          onSelectionChange:
                                              (selectedItems) async {
                                            debugPrint(
                                                "OnZoneSelectionChange: $selectedItems");

                                            // setStateA(() {
                                            selectedZones = selectedItems;
                                            // });
                                            if (!zoneSelectAllCheckedValue &&
                                                selectedItems.length ==
                                                    zonesList.length) {
                                              setStateA(() {
                                                zoneSelectAllCheckedValue =
                                                    false;
                                              });
                                            } else if (zoneSelectAllCheckedValue &&
                                                selectedItems.length <
                                                    zonesList.length) {
                                              setStateA(() {
                                                zoneSelectAllCheckedValue =
                                                    false;
                                              });
                                            }
                                            if (_formKey.currentState != null) {
                                              _formKey.currentState!.validate();
                                            }
                                          },
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 15,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Status'),
                                SizedBox(
                                  width: 450,
                                  child: statusList.isEmpty
                                      ? MultiDropdown(
                                          items: statusList,
                                          enabled: true,
                                          searchEnabled: true,
                                          controller:
                                              _statusMultiDropdownController,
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
                                          enabled: true,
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
                                            hintText: 'Status',
                                            borderRadius: 2,
                                            backgroundColor: Colors.white,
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
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Please select a status';
                                            }
                                            return null;
                                          },
                                          onSelectionChange:
                                              (selectedItems) async {
                                            debugPrint(
                                                "OnStatusSelectionChange: $selectedItems");
                                            // setStateA(() {
                                            selectedStatus = selectedItems;
                                            // });
                                            if (_formKey.currentState != null) {
                                              _formKey.currentState!.validate();
                                            }
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // const SizedBox(
                        //   height: 20,
                        // ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: SiteTheme.primaryBtnColor,
                              shape: const RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(2)),
                              ),
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 50)),
                          onPressed: () {
                            if (validateFields(setStateA, operation)) {
                              if (operation == 'Edit') {
                                showUserEditAlert(item!.userEmailId);
                              } else {
                                if (isEmailValid()) {
                                  showUserAddAlert();
                                } else {
                                  showDialog(
                                      barrierDismissible: false,
                                      context: context,
                                      builder: (BuildContext context) {
                                        return AlertDialog(
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(4.0),
                                            ),
                                          ),
                                          content: SizedBox(
                                            width: 300,
                                            height: 100,
                                            child: Column(
                                              children: [
                                                Align(
                                                  alignment: Alignment.topRight,
                                                  child: GestureDetector(
                                                    onTap: () async {
                                                      Navigator.pop(context);
                                                    },
                                                    child: Image.asset(
                                                        "images/close_vector.png",
                                                        width: 15,
                                                        height: 15,
                                                        color: SiteTheme
                                                            .primaryBtnColor),
                                                  ),
                                                ),
                                                Text(
                                                  'Invalid ID',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: SiteTheme
                                                        .primaryBtnColor,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 15,
                                                ),
                                                const Text(
                                                    'This Email ID is not valid. The ID must be from shreecement.com domain.')
                                              ],
                                            ),
                                          ),
                                        );
                                      });
                                }
                              }
                            }
                          },
                          child: Text(
                            item != null ? 'Edit User' : 'Add User',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );
          });
    }
    if (item != null) {
      await Future.delayed(const Duration(milliseconds: 500));
      await setUserDetails(item);
    }
  }

  addUser() async {
    Navigator.pop(context);
    showLoaderDialog(context);
    final response = await _userManagementService.addUser(
        userEmailID: _userEmailId.text,
        userName: _userName.text,
        role: selectedRole[0],
        zone: selectedZones,
        active: (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
            ? true
            : false);
    if (response != null && response['success'] == true) {
      String message = removeUnderscores(response['message']);
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) {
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
              content: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.only(bottom: 20, top: 5),
                    child: Image.asset('images/tick_circle_green.png'),
                  ),
                  Text(
                    message,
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
                      await _getAllUserDetails(_currentPage, listLength);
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
    } else {
      if (mounted) {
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
  }

  String removeUnderscores(String message) {
    RegExp rolePattern = RegExp(r'role ([A-Z_]+)');
    Match? match = rolePattern.firstMatch(message);
    if (match != null) {
      String roleName = match.group(1)!;
      String formattedRoleName = roleName.replaceAll('_', ' ');
      message = message.replaceAll(roleName, formattedRoleName);
    }
    return message;
  }

  removeUser(userEmailId) async {
    Navigator.pop(context);
    showLoaderDialog(context);
    final response =
        await _userManagementService.removeUser(userEmailID: userEmailId);
    if (response != null && response['success']) {
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) {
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
              content: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.only(bottom: 20, top: 5),
                    child: Image.asset('images/tick_circle_green.png'),
                  ),
                  Text(
                    response['message'],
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
                      await _getAllUserDetails(_currentPage, listLength);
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
    } else {
      if (mounted) {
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
  }

  editUser(String userEmailId) async {
    Navigator.pop(context);
    showLoaderDialog(context);
    final response = await _userManagementService.editUser(
        userEmailID: userEmailId,
        userName: _userName.text,
        role: selectedRole[0],
        zone: selectedZones,
        active: (selectedStatus[0] == 'Active' || selectedStatus[0] == 'ACTIVE')
            ? true
            : false);
    if (response != null && response['success']) {
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) {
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
              content: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.only(bottom: 20, top: 5),
                    child: Image.asset('images/tick_circle_green.png'),
                  ),
                  Text(
                    response['message'],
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
                      await _getAllUserDetails(_currentPage, listLength);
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
    } else {
      if (mounted) {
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
  }

  getModulesListforUserRole(String selectedUserRole, setStateA) async {
    showLoaderDialog(context);

    final response = await _userManagementService
        .getModulesListForUserRole(selectedUserRole);

    if (response != null) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        closeLoaderDialog(context);
      }
      if (response['dropdown'] != null) {
        setStateA(() {
          moduleForUserRole = response['dropdown']
                  .map((obj) => obj['name'])
                  .where((name) => name != null)
                  .join(', ') ??
              '';
        });
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const BottomBar(),
      appBar: ShreeAppBar(
        title: 'User Management',
      ),
      body: Container(
        padding: const EdgeInsets.all(0),
        margin: const EdgeInsets.all(0),
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xffffffff),
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(5.0),
                      topRight: Radius.circular(5.0),
                      bottomLeft: Radius.circular(5.0),
                      bottomRight: Radius.circular(5.0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      spreadRadius: 0,
                      blurRadius: 6,
                      offset: const Offset(0, 0), // changes position of shadow
                    ),
                  ],
                ),
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                padding: const EdgeInsets.fromLTRB(5, 10, 5, 0),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                          // width: double.infinity,
                          child: Text(
                            'Users List',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: SiteTheme.primaryBtnColor,
                            ),
                          ),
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
                          onPressed: () async {
                            await addUserPopUp(null, 'Add');
                          },
                          child: const Text(
                            'Add New User',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 25),
                        width: 240,
                        child: TextFormField(
                          controller: searchUserName,
                          decoration: InputDecoration(
                            hintText: 'Search User Name/Email Id',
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
                                        searchUserName.text = '';
                                        filterString = '';
                                      });
                                      if (_debounce?.isActive ?? false)
                                        _debounce?.cancel();
                                      _debounce = Timer(
                                          const Duration(milliseconds: 500),
                                          () async {
                                        await _getAllUserDetails(
                                            _currentPage, listLength);
                                      });
                                    },
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                          onChanged: (value) async {
                            setState(() {
                              _currentPage = 0;
                              filterString = value;
                            });
                            if (_debounce?.isActive ?? false)
                              _debounce?.cancel();
                            _debounce = Timer(const Duration(milliseconds: 500),
                                () async {
                              await _getAllUserDetails(
                                  _currentPage, listLength);
                            });
                          },
                          style: const TextStyle(
                            fontSize: 14.0,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    if (showLoader) ...[
                      SizedBox(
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
                    ] else ...[
                      Expanded(
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height * 0.45,
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              iconTheme: const IconThemeData(
                                color:
                                    Colors.white, // Set your desired color here
                              ),
                              scrollbarTheme: ScrollbarThemeData(
                                thickness: WidgetStateProperty.all(10),
                              ),
                            ),
                            child: PaginatedDataTable2(
                              isVerticalScrollBarVisible: true,
                              isHorizontalScrollBarVisible: true,
                              fixedTopRows: 1,
                              rowsPerPage: showLoader
                                  ? 10
                                  : _data.isNotEmpty
                                      ? _data.length
                                      : 10,
                              showFirstLastButtons: true,
                              sortArrowAlwaysVisible: false,
                              headingRowColor:
                                  WidgetStateColor.resolveWith((states) {
                                return SiteTheme.primaryBtnColor;
                              }),
                              dividerThickness: 2,
                              dataRowHeight: 80,
                              horizontalScrollController: horizontalController,
                              dragStartBehavior: DragStartBehavior.start,
                              showCheckboxColumn: false,
                              checkboxHorizontalMargin: 12,
                              columnSpacing: 20,
                              wrapInCard: false,
                              minWidth: 1860,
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
                                    color: SiteTheme.primaryBtnColor, width: 1),
                              ),
                              onPageChanged: (value) {
                                Future.delayed(const Duration(milliseconds: 1),
                                    () async {
                                  setState(() {
                                    _currentPage = (value / listLength) as int;
                                  });
                                  await _getAllUserDetails(
                                      _currentPage, listLength);
                                });
                              },
                              sortColumnIndex: _sortColumnIndex,
                              sortAscending: _sortAscending,
                              sortArrowIcon: Icons.keyboard_arrow_up,
                              sortArrowAnimationDuration:
                                  const Duration(milliseconds: 0),
                              controller: _controller,
                              hidePaginator: true,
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
                                  // getListOfZones: getListOfZones,
                                  addUserPopUp: addUserPopUp,
                                  showUserDeleteAlert: showUserDeleteAlert),
                              columns: [
                                DataColumn2(
                                  fixedWidth: 60,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Sr. No.',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 350,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'User Name',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 350,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'User Email Id',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 250,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Role',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 400,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Zone',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 200,
                                  label: Container(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Status',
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
                                  size: ColumnSize.L,
                                  fixedWidth: 200,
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

                              // rows: dataList.map((item) {
                              //   return
                              // }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ],
                    // Visibility(
                    //   //replacement: const Text(''),
                    //   visible: (dataList.isEmpty && showLoader == false),
                    //   child: const Expanded(
                    //     child: Text(
                    //       'No Data Found',
                    //       style: TextStyle(
                    //           fontSize: 15, fontWeight: FontWeight.bold),
                    //     ),
                    //   ),
                    // )
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CustomPager(totalDataCount, _currentPage, listLength,
                    _controller, pagerCallBack),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class RestorableDessertSelections extends RestorableProperty<Set<int>> {
  Set<int> _dessertSelections = {};

  bool isSelected(int index) => _dessertSelections.contains(index);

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
  DessertDataSource(this.context,
      {required List<DataModel> dataSource,
      required int totalDataLength,
      // required final Function getListOfZones,
      required final Function(DataModel, String) addUserPopUp,
      required final Function(String, String) showUserDeleteAlert})
      : desserts = dataSource,
        totalDataCount = totalDataLength,
        // getListOfZonesFunc = getListOfZones,
        addUserPopUpFunc = addUserPopUp,
        showUserDeleteAlertFunc = showUserDeleteAlert;
  final BuildContext context;
  String? pathParameterVal;
  late List<DataModel> desserts;
  final int _selectedCount = 0;
  bool hasRowTaps = false;
  bool hasRowHeightOverrides = false;
  bool hasZebraStripes = false;
  int totalDataCount = 0;
  // Function getListOfZonesFunc;
  Function addUserPopUpFunc;
  Function showUserDeleteAlertFunc;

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
      cells: [
        DataCell(Text(item.srNo.toString())),
        DataCell(
          Text(
            item.userName.toString(),
            style: TextStyle(
              letterSpacing: 1,
              height: 1,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SiteTheme.primaryBtnColor,
            ),
          ),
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
                      text: item.userEmailId.toString(),
                    ),
                  ).then((_) {
                    CommonHelpers.showToast("Copied to your clipboard !",
                        gravity: ToastGravity.TOP);
                  });
                },
                child: Text(
                  item.userEmailId.toString(),
                ),
              ),
            ),
          ),
        ),
        DataCell(Center(child: Text(item.role.toString()))),
        DataCell(Container(
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
            child: Text(item.zones.toString()))),
        DataCell(
          Center(
            child: Text(
              item.status.toString(),
            ),
          ),
        ),
        DataCell(Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Tooltip(
                  message: 'Edit User',
                  child: GestureDetector(
                    onTap: () async {
                      await addUserPopUpFunc(item, 'Edit');
                    },
                    child: Image.asset(
                      "images/editProfile.png",
                      color: Colors.black,
                      width: 20,
                      height: 20,
                    ),
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                if (item.role != 'SUPER ADMIN')
                  Tooltip(
                    message: 'Delete User',
                    child: GestureDetector(
                      onTap: () {
                        showUserDeleteAlertFunc(item.userName.toString(),
                            item.userEmailId.toString());
                      },
                      child: Image.asset(
                        "images/delete.png",
                        width: 20,
                        height: 20,
                      ),
                    ),
                  )
              ],
            )
          ],
        ))
      ],
    );
  }

  @override
  int get rowCount => desserts.length;

  @override
  bool get isRowCountApproximate => false;

  @override
  int get selectedRowCount => _selectedCount;
}

class DataModel {
  final String srNo;
  final String userName;
  final String userEmailId;
  final String role;
  final String zones;
  final String status;

  DataModel({
    required this.srNo,
    required this.userName,
    required this.userEmailId,
    required this.role,
    required this.zones,
    required this.status,
  });

  factory DataModel.fromJson(Map<String, dynamic> json) {
    return DataModel(
        srNo: json['srNo'] ?? "",
        userName: json['userName'] ?? "",
        userEmailId: json['userEmailId'] ?? "",
        role: json['role'] ?? "",
        zones: json['zone'] ?? "",
        status: json['status']);
  }
}
