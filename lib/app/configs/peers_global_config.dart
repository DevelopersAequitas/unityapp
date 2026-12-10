import '../app_config.dart';
import '../app_flavor.dart';

final AppConfig peersGlobalDevConfig = AppConfig(
  flavor: AppFlavor.dev,
  appName: 'Peers Global Unity Dev',
  androidPackageName: 'com.peers.peersunity.dev',
  iosBundleId: 'com.brapps.pgu.dev',
  logoPath: 'assets/logo/peers_global_logo.png',
  appScheme: 'peersunity',
  appDomain: 'dev.peersunity.com',
  devBaseUrl: 'https://dev.peersunity.com/api/v1',
  prodBaseUrl: 'https://unity.peersglobal.com/api/v1',
  appStoreUrl: 'https://apps.apple.com/in/app/peers-global-unity/id6739198477',
  appStoreId: '6739198477',
);

final AppConfig peersGlobalProdConfig = AppConfig(
  flavor: AppFlavor.prod,
  appName: 'Peers Global Unity',
  androidPackageName: 'com.peers.peersunity',
  iosBundleId: 'com.brapps.pgu',
  logoPath: 'assets/logo/peers_global_logo.png',
  appScheme: 'peersunity',
  appDomain: 'unity.peersglobal.com',
  devBaseUrl: 'https://dev.peersunity.com/api/v1',
  prodBaseUrl: 'https://unity.peersglobal.com/api/v1',
  appStoreUrl: 'https://apps.apple.com/in/app/peers-global-unity/id6739198477',
  appStoreId: '6739198477',
);

// Backward-compatibility alias
final AppConfig peersGlobalConfig = peersGlobalProdConfig;
