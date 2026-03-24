import 'dart:async';
import 'dart:html' as html;
import 'dart:html' hide VoidCallback;
import 'dart:ui_web' as ui;

import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/injection_container.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/modules/catalogue/services/catalogueServices.dart';
import 'package:crm_admin_portal/modules/infodesk/services/infoDeskServices.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';

import '../../common/bottomBar.dart';
import '../../common/customPager.dart';
import '../../common/navigation/appbar.dart';
import '../../packages/multidropdown/multi_dropdown.dart';
import '../../theme/theme.dart';
import '../infodesk/infoDeskDashboard.dart';
import 'addEditPOPImage.dart';



class PopCatalogueDashboard extends StatefulWidget {
  const PopCatalogueDashboard({super.key});

  @override
  State<PopCatalogueDashboard> createState() => PopCatalogueDashboardState();
}

class PopCatalogueDashboardState extends State<PopCatalogueDashboard> {
  final InfoDeskService _infoDeskService =
  InfoDeskService(sl<WebStorage>(), sl<SclHttpClient>());
  final CatalogueServices _catalogueservices =
  CatalogueServices(sl<WebStorage>(), sl<SclHttpClient>());
  Timer? _debounce;

  final bool _sortAscending = true;
  int? _sortColumnIndex;
  int _currentPage = 0, totalDataCount = 0;
  List<DataModel> _data = [];
  bool _isLoading = true,
      stateDropdownEnabled = true,
      regionDropdownEnabled = false,
      districtDropdownEnabled = false,
      personaDropdownEnabled = false,
      clearAllFilterButtonEnabled = false;
  List dataList = [];
  int listLength = 10;
  String filterString = '';
  final horizontalController = ScrollController();
  List<String> selectedZones = [],
      selectedStates = [],
      selectedDistricts = [],
      selectedStatus = [];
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
  final _districtsMultiDropdownController = MultiSelectController<String>();
  final PaginatorController _controller = PaginatorController();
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

  addOrEditProductPopUp(data, mode) async {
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
              child: AddEditPOPImage(
                formData: data,
                mode: mode,
              ),
            );
          }),
        );
      },
    );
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
        });
      }
      await disableBackNavigation();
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

  getStatus() {
    statusList = [
      DropdownItem(label: 'Active', value: 'Active'),
      DropdownItem(label: 'Inactive', value: 'Inactive')
    ];
    _statusMultiDropdownController.setItems(statusList);
    setState(() {});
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
      _data = [];
      _isLoading = true;
    });
    List<DataModel> newData = [];
    final response = await _catalogueservices.getAllPOPProductCatalogueMedia(
        status: selectedStatus,
        campaignName: filterString,
        currentPage: currentPage,
        listLength: listLength);
    if (response != null && response.isNotEmpty) {
      setState(() {
        totalDataCount = response['totalCount'] ?? 0;
      });
      debugPrint('');
      if (response['popItems'] != null &&
          response['popItems'].isNotEmpty) {
        for (int i = 0; i < response['popItems'].length; i++) {
          var userCommunication = response['popItems'][i];
          dataList.add({
            "displayName": userCommunication['name'],
            "productMedia": userCommunication['imageUrl'],
            "uid": userCommunication['uid'],
            "creationDateTime": userCommunication['creationTime'],
            "createdBy": userCommunication['createdBy'],
            "status": userCommunication['status'],
            "pk" : userCommunication["pk"],
          });
          // });
        }
        debugPrint('');
        if (dataList.isNotEmpty) {
          // setState(() {
          newData = dataList.map((item) {
            return DataModel.fromJson(item);
          }).toList();
          dataList.clear();
          // });
        }
        setState(() {
          print('newData length ${newData.length}');
          _data = [];
          _data.addAll(newData);
          newData.clear();
          _isLoading = false;
        });
        debugPrint('');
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
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      await fetchData(_currentPage, listLength);
    });
  }


  resetFilter() async {
    window.location.reload();
  }

  checkFilterApplied() {
    if ((_statusMultiDropdownController.selectedItems.isNotEmpty) ||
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
          title: 'POP Catalogue Management',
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
                      const Text('Filter'),

                      const SizedBox(
                        width: 20,
                      ),
                      SizedBox(
                        width: 250,
                        child: MultiDropdown(
                          items: statusList,
                          enabled: true,
                          controller: _statusMultiDropdownController,
                          searchEnabled: false,
                          singleSelect: true,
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
                            borderRadius: BorderRadius.all(Radius.circular(5)),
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
                            debugPrint("OnSelectionChange: $selectedItems");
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
                                width: 350,
                                child: TextFormField(
                                  controller: _campaignName,
                                  decoration: InputDecoration(
                                    hintText:
                                    'Item Name',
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
                          ElevatedButton(
                            onPressed: () async {
                              addOrEditProductPopUp(null, 'add');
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
                              'Add New POP item',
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
                      : MediaQuery.of(context).size.height * 0.456,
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
                              ? _data.length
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
                          checkboxHorizontalMargin: 12,
                          columnSpacing: 20,
                          wrapInCard: false,
                          minWidth: 1700,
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
                            Future.delayed(
                                const Duration(milliseconds: 1),
                                    () async {
                                  setState(() {
                                    _currentPage =
                                    (value / listLength) as int;
                                  });
                                  await fetchData(_currentPage, listLength);
                                });
                          },
                          sortColumnIndex: _sortColumnIndex,
                          sortAscending: _sortAscending,
                          sortArrowIcon: Icons.keyboard_arrow_up,
                          sortArrowAnimationDuration:
                          const Duration(milliseconds: 0),
                          controller: _controller,
                          hidePaginator: true,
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
                            userRoleCode: userRoleCode,
                            dataSource: _data,
                            totalDataLength: totalDataCount,
                            addOrEditProductPopUpCallback:
                            addOrEditProductPopUp,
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
        ),
      ),
    );
  }

  List<DataColumn> get _columns {
    return [
      const DataColumn(
        label: Text(
          'POP Item Name',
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
      ),
      if (userRoleCode == 'SUPER_ADMIN')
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
      ),
    ];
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
  DessertDataSource(
      this.context, {
        required String? userRoleCode,
        required List<DataModel> dataSource,
        required int totalDataLength,
        required Function addOrEditProductPopUpCallback,
      })  : desserts = dataSource,
        userRoleCodeTable = userRoleCode,
        totalDataCount = totalDataLength,
        addOrEditProductPopUpFunc = addOrEditProductPopUpCallback;
  final BuildContext context;
  String? pathParameterVal, userRoleCodeTable;
  late List<DataModel> desserts;
  final int _selectedCount = 0;
  bool hasRowTaps = false;
  bool hasRowHeightOverrides = false;
  bool hasZebraStripes = false;
  int totalDataCount = 0;
  Function addOrEditProductPopUpFunc;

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
        return null;
      }),
      cells: [
        DataCell(
          SizedBox(
            child: Text(item.displayName),
          ),
        ),
        DataCell(
          Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 4, 8.0, 4),
            child: item.image != ''
                ? InkWell(
                onTap: () {
                  launchImagePreview('${SiteConfig.appURL}${item.image}',
                      isNewTab: true);
                },
                child: Tooltip(
                  message: 'Click for image preview.',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ClipRRect(
                      //   borderRadius: BorderRadius.circular(6),
                      //   child: Image.network(
                      //     '${SiteConfig.appURL}${item.image}',
                      //     // width: 75,
                      //     // height: 75,
                      //     fit: BoxFit.cover,
                      //     filterQuality: FilterQuality.high,
                      //   ),
                      // )
                      WebImage(
                        url: "${SiteConfig.appURL}${item.image}",
                        width: 75,
                        height: 75,
                        fit: BoxFit.cover,
                        onTap: () {
                          launchImagePreview(
                            '${SiteConfig.appURL}${item.image}',
                            isNewTab: true,
                          );
                        },
                      )
                    ],
                  ),
                ))
                : const Text('No Image'),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.uniqueIdentifier),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.creationDate),
          ),
        ),
        DataCell(
          SizedBox(
            child: Text(item.createdBy),
          ),
        ),
        if (userRoleCodeTable == 'SUPER_ADMIN')
          DataCell(Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Tooltip(
                message: 'Edit POP Item',
                child: GestureDetector(
                  onTap: () async {
                    List itemData = [
                      {
                        "displayName": item.displayName,
                        "status": [item.status],
                        "aliasPK": item.pk,
                      }
                    ];
                    print('itemData $itemData');
                    await addOrEditProductPopUpFunc(itemData, 'edit');
                  },
                  child: Image.asset(
                    "images/editProfile.png",
                    color: Colors.black,
                    width: 20,
                    height: 20,
                  ),
                ),
              )
            ],
          )),
        DataCell(
          SizedBox(
            child: Text(item.status),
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
}


class WebImage extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  final BoxFit fit;
  final VoidCallback? onTap;

  WebImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    this.onTap,
  }) {
    final viewType = _viewTypeFromUrl(url);

    // ignore: undefined_prefixed_name
    ui.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final img = html.ImageElement()
        ..src = url
        ..style.width = '${width}px'
        ..style.height = '${height}px'
        ..style.objectFit = _mapBoxFit(fit)
        ..style.cursor = onTap != null ? 'pointer' : 'default';

      if (onTap != null) {
        img.onClick.listen((_) {
          onTap!();
        });
      }

      return img;
    });
  }

  String _viewTypeFromUrl(String url) => url.hashCode.toString();

  String _mapBoxFit(BoxFit fit) {
    switch (fit) {
      case BoxFit.fill:
        return 'fill';
      case BoxFit.contain:
        return 'contain';
      case BoxFit.cover:
        return 'cover';
      case BoxFit.fitWidth:
      case BoxFit.fitHeight:
      case BoxFit.scaleDown:
        return 'scale-down';
      case BoxFit.none:
        return 'none';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: HtmlElementView(
        viewType: _viewTypeFromUrl(url),
      ),
    );
  }
}



class DataModel {

  final String displayName;
  final String image;
  final String uniqueIdentifier;
  final String creationDate;
  final String createdBy;
  final String status;
  final String pk;

  DataModel({
    required this.displayName,
    required this.image,
    required this.uniqueIdentifier,
    required this.creationDate,
    required this.createdBy,
    required this.status,
    required this.pk,
  });

  factory DataModel.fromJson(Map<String, dynamic> json) {
    return DataModel(
      displayName: json['displayName'] ?? '',
      image: json['productMedia'] ?? '',
      uniqueIdentifier: json['uid'] ?? '',
      creationDate: json['creationDateTime'] ?? '',
      createdBy: json['createdBy'] ?? '',
      status: json['status'] ?? '',
      pk: json['pk'] ??'',
    );
  }
}
