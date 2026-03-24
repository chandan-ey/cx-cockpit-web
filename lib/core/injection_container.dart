import 'package:crm_admin_portal/common/services/webStorage.dart';
import 'package:crm_admin_portal/core/sclHttpClient.dart';
import 'package:crm_admin_portal/login/services/loginService.dart';
import 'package:crm_admin_portal/modules/notifications/services/communicationService.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

void init() {
  sl.registerLazySingleton(() => WebStorage());

  sl.registerLazySingleton(() => SclHttpClient());

  // services file initialization
  sl.registerLazySingleton(() => LoginServices(sl<WebStorage>()));
  sl.registerLazySingleton(
      () => CommunicationService(sl<WebStorage>(), sl<SclHttpClient>()));
}
