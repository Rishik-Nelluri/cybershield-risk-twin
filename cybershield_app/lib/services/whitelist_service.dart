// lib/services/whitelist_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class WhitelistService {
  static const String _prefKeyWhitelistedApps = 'whitelisted_packages';

  static Future<Set<String>> getWhitelistedPackages() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_prefKeyWhitelistedApps) ?? [];
    return list.toSet();
  }

  static Future<void> togglePackageWhitelist(String packageName) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_prefKeyWhitelistedApps) ?? [];
    if (list.contains(packageName)) {
      list.remove(packageName);
    } else {
      list.add(packageName);
    }
    await prefs.setStringList(_prefKeyWhitelistedApps, list);
  }

  static Future<bool> isPackageWhitelisted(String packageName) async {
    final set = await getWhitelistedPackages();
    return set.contains(packageName);
  }
}