import 'dart:convert';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../../core/sclHttpClient.dart';

class CommunicationService {
  final WebStorage webStorage;
  final SclHttpClient sclHttpClient;

  CommunicationService(this.webStorage, this.sclHttpClient);

  Future getListOfPersonas({String appName = ''}) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getListOfPersona?appName=$appName&uid=$userId';
    try {
      final response = await httpClient.get(
        Uri.parse(reqUrl),
      );
      return jsonDecode(response.body);
    } catch (e) {}
  }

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

  Future getListOfRoles() async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String reqUrl =
        '${SiteConfig.baseURL}/users/$userId/visit/enum/EmployeeRoleEnum';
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

  Future getListOfDistrictBasedOnZonesStates(
      List<String> zonesList, List<String> statesList) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {"zoneList": zonesList, "stateList": statesList};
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

  // User Management
  Future getAllUserDetails(
      {currentPage = 0, listLength = 10, searchTerm = ''}) async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.get(Uri.parse(
          '${SiteConfig.baseURL}/userCommunication/getAllUserDetails?currentPage=$currentPage&fields=DEFAULT&needsTotal=true&filter=$searchTerm&pageSize=$listLength&sort=zone%3Aasc'));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  // Dashboard
  getAllUserCommunications(
      {List<String>? appName = const [],
      List<String>? zone = const [],
      List<String>? state = const [],
      List<String>? district = const [],
      List<String>? persona = const [],
      List<String> communicationType = const [],
      List<String>? status = const [],
      String campaignName = '',
      startDate = '',
      currentPage = 0,
      listLength = 10}) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "appName": appName,
      "zone": zone,
      "state": state,
      "district": district,
      "persona": persona,
      "communicationType": communicationType,
      "status": status,
      "campaignName": campaignName,
      "startDate": startDate
    };
    try {
      String reqUrl =
          '${SiteConfig.baseURL}/userCommunication/getAllUserCommunications?currentPage=$currentPage&fields=DEFAULT&needsTotal=true&pageSize=$listLength'; //&sort=activeFrom%3Aasc
      final response = await httpClient.post(
        Uri.parse(reqUrl),
        body: jsonEncode(requestBody),
      );
      print('reqUrl $reqUrl');
      print('requestBody ${jsonEncode(requestBody)}');
      print('response.body ${response.body}');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return json.decode(response.body);
      }
    } catch (e) {}
  }

  removeNotification(userCommunicationID) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    try {
      String reqUrl =
          '${SiteConfig.baseURL}/userCommunication/removeNotification?uid=$userId&userCommunicationId=$userCommunicationID';
      final response = await httpClient.post(Uri.parse(reqUrl));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  downloadExcelFromUid(userCommunicationID) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    try {
      String reqUrl =
          '${SiteConfig.baseURL}/userCommunication/ExcelExportHPAICodeLevel?uid=$userCommunicationID';
      final response = await httpClient.post(Uri.parse(reqUrl));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  getCommunicationType() async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String userRoleCode = await webStorage.getUserRoleCode();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getUserCommunicationMenus?empRole=$userRoleCode';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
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

  submitCommunicationForApps(requestBody) async {
    final httpClient = SclHttpClient.getHttpClient();
    var response = await httpClient.post(
      Uri.parse(
          '${SiteConfig.baseURL}/userCommunication/saveNotificationDetails'),
      body: jsonEncode(requestBody),
    );
    print('response ${response.body}');
    if (response.statusCode == 201) {
      return true;
    } else {
      return false;
    }
  }

  submitHPAIUserMessagesFromCsv(requestBody, fileNameForAPI, fileBytesForAPI,
      documentType, documentSubType) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    List<int> fileBytes = base64Decode(fileBytesForAPI) as List<int>;
    Dio dioHandle = Dio();
    String mediaType = documentType;
    String mediaSubType = documentSubType;
    FormData formData = FormData.fromMap({
      "reqData": requestString,
      "file": MultipartFile.fromBytes(
        fileBytes,
        filename: fileNameForAPI,
        contentType: MediaType(mediaType, mediaSubType),
      ),
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/importHPAIUserMessagesFromCsv',
        data: formData,
      );
      Map responseObj = {
        "statusCode": response.statusCode,
        "body": response.data,
      };
      print('responseObj $responseObj');
      return responseObj;
    } catch (e) {}
  }

  submitConfirmationFromCsv(requestBody, fileNameForAPI, fileBytesForAPI,
      documentType, documentSubType) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    List<int> fileBytes = base64Decode(fileBytesForAPI) as List<int>;
    Dio dioHandle = Dio();
    String mediaType = documentType;
    String mediaSubType = documentSubType;
    FormData formData = FormData.fromMap({
      "reqData": requestString,
      "file": MultipartFile.fromBytes(
        fileBytes,
        filename: fileNameForAPI,
        contentType: MediaType(mediaType, mediaSubType),
      ),
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/importWhiteGoodsDetailsFromCsv',
        data: formData,
      );
      Map responseObj = {
        "statusCode": response.statusCode,
        "body": response.data,
      };
      print('responseObj $responseObj');
      return responseObj;
    } catch (e) {
      print('Error $e');
    }
  }

  getListOfMenusForPersonaAndApp(appName, personaList) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    try {
      final response = await httpClient.get(Uri.parse(
          '${SiteConfig.baseURL}/userCommunication/getInfoTypeMenus?appName=$appName&persona=$personaList'));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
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
}
