import 'dart:async';
import 'dart:convert';

import 'package:crm_admin_portal/siteConfig/siteConfig.dart';
import 'package:http/http.dart' as http;

import '../../common/services/webStorage.dart';

class LoginServices {
  final WebStorage webStorage;
  LoginServices(
    this.webStorage,
  );

  loginUser(email, pwd) async {
    String username = 'mobile_android';
    String password = 'secret';
    String basicAuth =
        'Basic ${base64Encode(utf8.encode('$username:$password'))}';
    String urlEncodedPassword = Uri.encodeComponent(pwd);
    try {
      String loginUrl =
          '${SiteConfig.getAppURL}/authorizationserver/oauth/token?grant_type=password&username=$email&password=$urlEncodedPassword';
      var response = await http.post(
        Uri.parse(loginUrl),
        headers: {"Accept": "application/json", 'authorization': basicAuth},
      ).timeout(const Duration(seconds: 30));
      dynamic decodedData = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decodedData["access_token"] != null) {
        await webStorage.setUserId(data: email);
        await webStorage.setAccessToken(data: decodedData["access_token"]);
        await webStorage.setRefreshAccessToken(
            data: decodedData["refresh_token"]);
      }
      return json.decode(response.body);
    } on TimeoutException catch (_) {
      return {"response": 'Timeout', "statusCode": 'Timeout'};
    }
  }

  checkServerDown() async {
    var response = await http.post(
      Uri.parse('${SiteConfig.getURL}/tradeOrder/'),
      headers: {
        "Content-Type": "application/json",
      },
      encoding: Encoding.getByName("utf-8"),
    );
    if (response.statusCode == 503 ||
        response.headers['content-type'] == 'text/html') {
      return true;
    }
    return false;
  }

  getProfileInfoForLoggedInUser() async {
    String token = await webStorage.getAccessToken();
    String userId = await webStorage.getUserId();
    String reqUrl =
        '${SiteConfig.getURL}/userCommunication/getUserProfile?fields=DEFAULT&userId=$userId';
    try {
      var response = await http.get(Uri.parse(reqUrl), headers: {
        "Content-Type": "application/json",
        'Authorization': 'Bearer $token',
      }).timeout(const Duration(seconds: 30));
      return {
        "response": json.decode(response.body),
        "statusCode": response.statusCode
      };
    } on TimeoutException catch (_) {
      return {"response": 'Timeout', "statusCode": 'Timeout'};
    }
  }

  checkTokenActive() async {
    String userId = await webStorage.getUserId();
    String token = await webStorage.getAccessToken();
    String reqUrl =
        '${SiteConfig.getURL}/userCommunication/getUserProfile?fields=DEFAULT&userId=$userId';
    var response = await http.get(Uri.parse(reqUrl), headers: {
      "Content-Type": "application/json",
      'Authorization': 'Bearer $token',
    });
    return {
      'response': json.decode(response.body),
      'statusCode': response.statusCode.toString()
    };
  }

  getRefreshTokenFromAccessToken() async {
    try {
      String refreshToken = await webStorage.getRefreshAccessToken();
      String username = 'mobile_android';
      String password = 'secret';
      String basicAuth =
          'Basic ${base64Encode(utf8.encode('$username:$password'))}';
      var response = await http.post(
          Uri.parse(SiteConfig.getAppURL +
              "/authorizationserver/oauth/token?grant_type=refresh_token&refresh_token=$refreshToken"),
          headers: {"Accept": "application/json", 'authorization': basicAuth});
      dynamic decodedData = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decodedData["access_token"] != null) {
        await webStorage.setAccessToken(data: decodedData["access_token"]);
        await webStorage.setRefreshAccessToken(
            data: decodedData["refresh_token"]);
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  userLoginBackground() async {
    String email = await webStorage.getUserId();
    String pwd = 'Qaz1@3ws%x';
    if (SiteConfig.baseURL.contains('s1') ||
        SiteConfig.baseURL.contains('d1')) {
      pwd = '1234';
    }
    if (email == '') {
      return false;
    } else {
      String username = 'mobile_android';
      String password = 'secret';
      String basicAuth =
          'Basic ${base64Encode(utf8.encode('$username:$password'))}';

      try {
        var response = await http.post(
          Uri.parse(SiteConfig.getAppURL +
              '/authorizationserver/oauth/token?grant_type=password&username=' +
              email +
              '&password=' +
              pwd),
          headers: {"Accept": "application/json", 'authorization': basicAuth},
        ).timeout(const Duration(seconds: 30));

        dynamic decodedData = jsonDecode(response.body);
        if ((response.statusCode == 200 || response.statusCode == 201) &&
            decodedData["access_token"] != null) {
          await webStorage.setAccessToken(
              data: decodedData["access_token"].toString());
          await webStorage.setRefreshAccessToken(
              data: decodedData["refresh_token"]);
          return true;
        } else {
          return false;
        }
      } catch (e) {}
    }
  }

  logOutUser() async {
    String userId = await webStorage.getUserId();
    String token = await webStorage.getAccessToken();
    dynamic response = await http.post(
        Uri.parse(
            "${SiteConfig.baseURL}/users/$userId/logout"),
        headers: {
          "Content-Type": "application/json",
          'Authorization': 'Bearer $token',
        });
    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    } else {
      return "";
    }
  }
}
