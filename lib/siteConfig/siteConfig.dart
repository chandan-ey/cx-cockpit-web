import 'package:flutter/material.dart';

class SiteConfig {
  static const appURL =
      "https://api.ck3oh5xguk-shreeceme1-p1-public.model-t.cc.commerce.ondemand.com";

  static const baseURL =
      "https://api.ck3oh5xguk-shreeceme1-p1-public.model-t.cc.commerce.ondemand.com/occ/v2/scl";

  static const devURLSSO =
      "https://login.microsoftonline.com/4e337c10-c06f-4f31-bb24-933689c1056b/oauth2/v2.0/authorize?client_id=927e12b0-4ca2-4b83-9080-fd2281a14846&response_type=id_token&redirect_uri=https://devcommunications-cockpit.udaanconnect.com/redirect&scope=openid profile&response_mode=fragment&state=12345&nonce=678910";
  static const prodURLSSO =
      "https://login.microsoftonline.com/4e337c10-c06f-4f31-bb24-933689c1056b/oauth2/v2.0/authorize?client_id=f94c935c-c95e-4102-b464-a8054a8e0a6b&response_type=id_token&redirect_uri=https://communications-cockpit.udaanconnect.com/redirect&scope=openid profile&response_mode=fragment&state=12345&nonce=678910";

  static const geoFence = false;
  static final navigatorKey = GlobalKey<NavigatorState>();
  static bool maintenancePopup = true;

  static int globalNavIndex = 0;
  static int textInputMaxLength = 255;

  static get getURL {
    return baseURL;
  }

  static get getnavigatorKey {
    return navigatorKey;
  }

  static get getAppURL {
    return appURL;
  }

  static get isGeofenceEnabled {
    return geoFence;
  }

  static const double commonPadding = 14.0;
}
