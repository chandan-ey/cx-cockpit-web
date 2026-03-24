import 'package:shared_preferences/shared_preferences.dart';

class WebStorage {
  setUserName({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userName', data);
  }

  getUserName() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userName");
    if (data == null) {
      return null;
    }
    return data;
  }

  setUserId({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userId', data);
  }

  getUserId() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userId");
    if (data == null) {
      return null;
    }
    return data;
  }

  setUserRoleString({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userRoleStr', data);
  }

  getUserRoleString() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userRoleStr");
    if (data == null) {
      return null;
    }
    return data;
  }

  setUserRoleCode({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userRoleCode', data);
  }

  getUserRoleCode() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userRoleCode");
    if (data == null) {
      return null;
    }
    return data;
  }

  setUserZones({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userZones', data);
  }

  getUserZones() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userZones");
    if (data == null) {
      return null;
    }
    return data;
  }

  setUserPermissions({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userPermissions', data);
  }

  getUserPermissions() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userPermissions");
    if (data == null) {
      return null;
    }
    return data;
  }

  setAccessToken({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userAccessToken', data);
  }

  getAccessToken() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userAccessToken");
    if (data == null) {
      return null;
    }
    return data;
  }

  setRefreshAccessToken({required String data}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString('userRefreshAccessToken', data);
  }

  getRefreshAccessToken() async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString("userRefreshAccessToken");
    if (data == null) {
      return null;
    }
    return data;
  }

  setCommunicationFromData({required String data, required String name}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString(name, data.toString());
  }

  getCommunicationFromData(name) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString(name);
    if (data == null) {
      return null;
    }
    return data;
  }

  setSelectedSchemesData({required String data, required String name}) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.setString(name, data.toString());
  }

  getSelectedSchemesData(name) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    String? data = prefsForLogin.getString(name);
    if (data == null) {
      return null;
    }
    return data;
  }

  deleteDataByKey(name) async {
    SharedPreferences prefsForLogin = await SharedPreferences.getInstance();
    prefsForLogin.remove(name);
  }

  removeTokens() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
