import 'dart:convert';
import 'dart:developer';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';

import '../../../core/sclHttpClient.dart';

class CatalogueServices {
  final WebStorage webStorage;
  final SclHttpClient sclHttpClient;

  CatalogueServices(this.webStorage, this.sclHttpClient);

  Future getListOfZones() async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getListOfZones?uid=$userId';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfStates() async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.post(Uri.parse(
          '${SiteConfig.baseURL}/userCommunication/getListOfGeographicalStatesFromZone'));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfStatesBasedOnZones(List<String> zonesList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {"zoneList": zonesList};
    try {
      final response = await httpClient.post(
          Uri.parse(
              '${SiteConfig.baseURL}/userCommunication/getListOfGeographicalStatesFromZone'),
          body: jsonEncode(requestBody));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfRegionBasedOnZonesStates(
      List<String> zonesList, List<String> statesList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {"zoneList": zonesList, "stateList": statesList};
    try {
      final response = await httpClient.post(
          Uri.parse('${SiteConfig.baseURL}/userCommunication/getListOfRegion'),
          body: jsonEncode(requestBody));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfDistrictBasedOnZonesStates(
      List<String> zonesList, List<String> statesList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "zoneList": zonesList,
      "stateList": statesList,
    };
    try {
      final response = await httpClient.post(
          Uri.parse(
              '${SiteConfig.baseURL}/userCommunication/getListOfGeographicalDistrictFromZoneState'),
          body: jsonEncode(requestBody));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfDistrictBasedOnZonesStatesRegion(List<String> zonesList,
      List<String> statesList, List<String> regionsList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "zoneList": zonesList,
      "stateList": statesList,
      "regionList": regionsList
    };
    try {
      final response = await httpClient.post(
          Uri.parse(
              '${SiteConfig.baseURL}/userCommunication/getListOfGeographicalDistrictFromZoneState'),
          body: jsonEncode(requestBody));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  // get all statess
  Future getListOfAllStates() async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.get(
        Uri.parse('${SiteConfig.baseURL}/userCommunication/getListOfAllStates'),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('get all states exception $e');
    }
  }

  Future getListOfAllManMadeRegions(List<String> statesList) async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final queryParams =
          statesList.map((code) => 'statesCode=$code').join('&');
      final response = await httpClient.get(
        Uri.parse(
            '${SiteConfig.baseURL}/userCommunication/getListOfAllManMadeRegions?$queryParams'),
      );
      debugPrint('');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('get all man made region exception $e');
    }
  }

  Future getDistrictsByStateAndRegion(
      List<String> statesList, List<String> regionsList) async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final stateParams =
          statesList.map((code) => 'statesCode=$code').join('&');
      final regionParams =
          regionsList.map((code) => 'regionsCode=$code').join('&');

      final queryParams =
          [stateParams, regionParams].where((q) => q.isNotEmpty).join('&');

      debugPrint('');
      final response = await httpClient.get(
        Uri.parse(
            '${SiteConfig.baseURL}/userCommunication/getDistrictsByStateAndRegion?$queryParams'),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('get districts exception $e');
    }
  }

  getStatusAndAppName(String enumType) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String reqUrl = '${SiteConfig.baseURL}/users/$userId/visit/enum/$enumType';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  Future getListOfProductsBasedOnGeography(
      List<String> statesList, List<String> districtsList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "state": statesList,
      "district": districtsList,
    };
    try {
      final response = await httpClient.post(
        Uri.parse(
            '${SiteConfig.baseURL}/products/getProductsForCommunicationPortal?currentPage=0&needsTotal=true&sort=name'),
        body: jsonEncode(requestBody),
      );
      log('requestBody ${jsonEncode(requestBody)}');
      print('response ${response.body}');
      return jsonDecode(response.body);
    } catch (e) {
      print("e $e");
    }
  }

  Future getListOfProductAliasBasedOnProduct(List<String> statesList,
      List<String> distritsList, List<String> productsList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "state": statesList,
      "district": distritsList,
      "products": productsList
    };
    try {
      final response = await httpClient.post(
        Uri.parse(
            '${SiteConfig.baseURL}/userCommunication/getProductAliasForStateDistrict'),
        body: jsonEncode(requestBody),
      );
      print('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {
      print('e $e');
    }
  }

  getAppSettings() async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl = "${SiteConfig.baseURL}/singleSignOnAuth/getAppSettings";
    final response = await httpClient.get(Uri.parse(reqUrl));
    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      return "";
    }
  }

  getAllPOPProductCatalogueMedia(
      {List<String>? status = const [],
      String campaignName = '',
      currentPage = 0,
      listLength = 10}) async {
    final httpClient = SclHttpClient.getHttpClient();
    String statusFilter = '';
    if (status != null && status.isNotEmpty) {
      statusFilter = '&status=${status[0]}';
    }

    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getAllPopItems?currentPage=$currentPage&searchKey=$campaignName&fields=DEFAULT&needsTotal=true&pageSize=$listLength&sort=creationtime:desc$statusFilter'; //&sort=activeFrom%3Aasc

    try {
      final response = await httpClient.get(
        Uri.parse(reqUrl),
        //body: jsonEncode(requestBody)
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {}
  }

  getAllProductCatalogueMedia(
      {List<String>? zone = const [],
      List<String>? state = const [],
      List<String>? district = const [],
      List<String>? status = const [],
      String campaignName = '',
      currentPage = 0,
      listLength = 10}) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "zone": zone,
      "state": state,
      "district": district,
      "status": status,
      // "campaignName": campaignName,
    };

    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getAllProductCatalogueMedia?currentPage=$currentPage&filter=$campaignName&fields=DEFAULT&needsTotal=true&pageSize=$listLength&sort=activeFrom%3Aasc'; //&sort=activeFrom%3Aasc

    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      print('reqUrl $reqUrl');
      print('requestBody ${jsonEncode(requestBody)}');
      print('response ${response.body}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {}
  }

  removeProductCatalogue({required String productAlias}) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/updateProductCatalogueMedia?aliasPK=$productAlias&fields=DEFAULT';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  submitImageForProduct(requestBody, imageNameForProduct,
      base64StringForProduct, typeForImage, subTypeForImage) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    List<int> fileBytes = base64Decode(base64StringForProduct) as List<int>;
    Dio dioHandle = Dio();
    String mediaType = typeForImage;
    String mediaSubType = subTypeForImage;
    print('requestString $requestString');
    FormData formData = FormData.fromMap({
      "reqData": requestString,
      "file": MultipartFile.fromBytes(
        fileBytes,
        filename: imageNameForProduct,
        contentType: MediaType(mediaType, mediaSubType),
      ),
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/saveProductsCatalogueMedia',
        data: formData,
      );
      print('response ${response.data}');
      return response.data;
    } catch (e) {
      print('exception $e');
    }
  }

  updateForProductWithoutMedia(requestBody) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    Dio dioHandle = Dio();
    print('requestString $requestString');
    FormData formData = FormData.fromMap({
      "reqData": requestString,
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/saveProductsCatalogueMedia',
        data: formData,
      );
      print('response ${response.data}');
      return response.data;
    } catch (e) {
      print('exception $e');
    }
  }

  submitImageForPOPProduct(requestBody, imageNameForProduct,
      base64StringForProduct, typeForImage, subTypeForImage) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    List<int> fileBytes = base64Decode(base64StringForProduct) as List<int>;
    Dio dioHandle = Dio();
    String mediaType = typeForImage;
    String mediaSubType = subTypeForImage;
    print('requestString $requestString');
    FormData formData = FormData.fromMap({
      "requestData": requestString,
      "file": MultipartFile.fromBytes(
        fileBytes,
        filename: imageNameForProduct,
        contentType: MediaType(mediaType, mediaSubType),
      ),
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/savePopItem',
        data: formData,
      );
      print('response ${response.data}');
      return response.data;
    } catch (e) {
      print('exception $e');
    }
  }

  updateForPOPProductWithoutMedia(requestBody) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    Dio dioHandle = Dio();
    print('requestString $requestString');
    FormData formData = FormData.fromMap({
      "requestData": requestString,
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/savePopItem',
        data: formData,
      );
      print('response ${response.data}');
      return response.data;
    } catch (e) {
      print('exception $e');
    }
  }

  getRetailerLiftingThreshold() async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/retailerLifting/getRetailerLiftingThreshold';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      debugPrint('');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  addUpdateRetailerLiftingThreshold(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/retailerLifting/createOrUpdateThresholdDetails?fields=DEFAULT';
    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      debugPrint('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  updateMultipleRetailerLiftingThreshold(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/retailerLifting/updateAllThresholdDetails?fields=DEFAULT';
    debugPrint('');
    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      debugPrint('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  validateGeographyForRetailerLiftingThreshold(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/retailerLifting/createOrUpdateThresholdDetails?fields=DEFAULT';
    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      debugPrint('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future getRetailerLiftingThresholdCount(
      String stateCode, String regionCode) async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.post(
        Uri.parse(
            '${SiteConfig.baseURL}/retailerLifting/getRetailerLiftingThresholdCount?regionCode=$regionCode&stateCode=$stateCode'),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('get retailer lifting threshold count exception $e');
    }
  }

  // ePOD
  getEPOD() async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/epodManagement/getEpodManagementData';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      debugPrint('');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  addUpdateEPOD(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/epodManagement/createOrUpdateEpodManagementData?fields=DEFAULT';
    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      debugPrint('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  validateGeographyForEPOD(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/epodManagement/createOrUpdateEpodManagementData?fields=DEFAULT';
    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      debugPrint('requestBody ${jsonEncode(requestBody)}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future getEPODCount(String stateCode, String regionCode) async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.post(
        Uri.parse(
            '${SiteConfig.baseURL}/epodManagement/getEpodManagementDataCount?regionCode=$regionCode&stateCode=$stateCode'),
      );
      debugPrint('');
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('get retailer lifting threshold count exception $e');
    }
  }
}
