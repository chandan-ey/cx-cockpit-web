import 'dart:convert';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/sclHttpClient.dart';

class InfoDeskService {
  final WebStorage webStorage;
  final SclHttpClient sclHttpClient;

  InfoDeskService(this.webStorage, this.sclHttpClient);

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

  Future getListOfDistrictBasedOnZonesStates(List<String> zonesList,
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

  // User Management
  Future getAllUserDetails() async {
    final httpClient = SclHttpClient.getHttpClient();
    try {
      final response = await httpClient.get(Uri.parse(
          '${SiteConfig.baseURL}/userCommunication/getAllUserDetails?currentPage=0&fields=DEFAULT&needsTotal=true&pageSize=99999&sort=zone%3Aasc'));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  getAllInformationDesk(
      {List<String>? appName = const [],
      List<String>? zone = const [],
      List<String>? state = const [],
      List<String>? region = const [],
      List<String>? district = const [],
      List<String>? persona = const [],
      List<String>? menuType = const [],
      List<String>? status = const [],
      String campaignName = '',
      startDate = '',
      currentPage = 0,
      listLength = 10}) async {
    final httpClient = SclHttpClient.getHttpClient();
    final requestBody = {
      "appName": appName,
      "zone": zone,
      "region": region,
      "state": state,
      "district": district,
      "persona": persona,
      "communicationType": menuType,
      "status": status,
      // "campaignName": campaignName,
      "startDate": startDate
    };
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getAllInfoDeskDetails?currentPage=$currentPage&filter=$campaignName&fields=DEFAULT&needsTotal=true&pageSize=$listLength'; //&sort=activeFrom%3Aasc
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

  getCommunicationTypeAndStatusAndAppName(String enumType) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    try {
      final response = await httpClient.get(Uri.parse(
          '${SiteConfig.baseURL}/users/$userId/visit/enum/$enumType?fields=DEFAULT'));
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
    if (response.statusCode == 201) {
      return true;
    } else {
      return false;
    }
  }

  submitInfoDeskDataForApps(requestBody, schemesData) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    List<int> fileBytes =
        base64Decode(schemesData['documentData']) as List<int>;
    Dio dioHandle = Dio();
    String mediaType = '${schemesData['documentType']}';
    String mediaSubType = '${schemesData['documentSubType']}';
    FormData formData = FormData.fromMap({
      "infoDeskDetails": requestString,
      "file": MultipartFile.fromBytes(
        fileBytes,
        filename: schemesData['documentName'],
        contentType: MediaType(mediaType, mediaSubType),
      ),
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/saveInfoDeskDetails',
        data: formData,
      );
      if (response.statusCode == 201) {
        return true;
      } else {
        return false;
      }
    } catch (e) {}
  }

  submitInfoDeskDataForAppsWithOutMedia(requestBody) async {
    String requestString = json.encode(requestBody);
    String token = await webStorage.getAccessToken();
    Dio dioHandle = Dio();
    FormData formData = FormData.fromMap({
      "infoDeskDetails": requestString,
    });
    dioHandle.options.headers['Authorization'] = 'Bearer $token';
    dioHandle.options.headers['Content-Type'] = 'multipart/form-data';
    dioHandle.options.headers['Accept'] = 'application/json';
    try {
      var response = await dioHandle.post(
        '${SiteConfig.baseURL}/userCommunication/saveInfoDeskDetails',
        data: formData,
      );
      if (response.statusCode == 201) {
        return true;
      } else {
        return false;
      }
    } catch (e) {}
  }

  getListOfMenusForNavigation(userRole) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String userRoleCode = await webStorage.getUserRoleCode();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getInfoTypeMenus?empRole=$userRoleCode';
    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      print('reqUrl $reqUrl');
      if (response.statusCode == 210) {
        return jsonDecode(response.body);
      } else {
        return jsonDecode(response.body);
      }
    } catch (e) {}
  }

  getListOfMenusForPersonaAndApp(appName, personaList) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();
    String userRoleCode = await webStorage.getUserRoleCode();
    var reqUrl = Uri.parse(
        '${SiteConfig.baseURL}/userCommunication/getInfoTypeMenus?empRole=$userRoleCode');
    var params = "&appName=$appName";
    //var params = '';
    for (var persona in personaList) {
      params += "&persona=$persona";
    }
    var url = "$reqUrl$params";
    print('url $url');
    try {
      final response = await httpClient.get(Uri.parse(url));
      print('response.body ${response.body}');
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return response;
      }
    } catch (e) {}
  }

  getYoutubeDetail(String urlString) async {
    String embedUrl =
        "https://www.youtube.com/oembed?url=$urlString&format=json";
    //store http request response to res variable
    var response = await http.get(Uri.parse(embedUrl));
    try {
      if (response.statusCode == 200) {
        //return the json from the response
        var result = json.decode(response.body);
        return result['thumbnail_url'];
      } else {
        //return null if status code other than 200
        return null;
      }
    } on FormatException catch (e) {
      //return null if error
      return null;
    }
  }
}
