import 'dart:convert';

import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/siteConfig/siteConfig.dart';

class UserManagementService {
  final WebStorage webStorage;

  final SclHttpClient sclHttpClient;
  UserManagementService(this.webStorage, this.sclHttpClient);

  Future addUser(
      {required String userEmailID,
      required String userName,
      required String role,
      required List<String> zone,
      required bool active}) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();

    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/createOrUpdateUserDetails';

    final requestBody = {
      // "contactNumber": "string",
      "emailId": userEmailID,
      "name": userName,
      // "pendingRequest": 0,
      "role": role,
      "zone": zone,
      // "message": "string",
      "isActive": active
    };

    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      print('reqUrl $reqUrl ${jsonEncode(requestBody)} ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return json.decode(response.body);
      }
    } catch (e) {
      print(e);
    }
  }

  Future removeUser({required String userEmailID}) async {
    final httpClient = SclHttpClient.getHttpClient();
    String userId = await webStorage.getUserId();

    String reqUrl = '${SiteConfig.baseURL}/userCommunication/updateUserDetails';

    final requestBody = {
      "user": userEmailID,
      // "zone": zone,
      // "persona": ["string"],
      // "isActive": active,
      // "role": role,
      "operation": "DELETE",
      // "userName": userName,
      //  "message": "string"
    };

    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      print('reqUrl $reqUrl ${jsonEncode(requestBody)} ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return json.decode(response.body);
      }
    } catch (e) {
      print(e);
    }
  }

  Future editUser(
      {String userEmailID = '',
      List<String> zone = const [],
      bool active = true,
      String role = '',
      String userName = 'cm'}) async {
    final httpClient = SclHttpClient.getHttpClient();
    // String userId = await webStorage.getUserId();

    String reqUrl = '${SiteConfig.baseURL}/userCommunication/updateUserDetails';

    final requestBody = {
      "user": userEmailID,
      "zone": zone,
      // "persona": ["string"],
      "isActive": active,
      "role": role,
      "operation": "EDIT",
      "userName": userName,
      //  "message": "string"
    };

    try {
      final response = await httpClient.post(Uri.parse(reqUrl),
          body: jsonEncode(requestBody));
      print('reqUrl $reqUrl ${jsonEncode(requestBody)} ${response.body}');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return json.decode(response.body);
      }
    } catch (e) {
      print(e);
    }
  }

  Future getModulesListForUserRole(String userRole) async {
    final httpClient = SclHttpClient.getHttpClient();
    String reqUrl =
        '${SiteConfig.baseURL}/userCommunication/getModulesListForUserRole?fields=DEFAULT&employeeRole=$userRole';

    try {
      final response = await httpClient.get(Uri.parse(reqUrl));
      print('reqUrl $reqUrl ${response.body}');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return json.decode(response.body);
      }
    } catch (e) {
      print(e);
    }
  }
}
