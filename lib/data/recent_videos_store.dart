// SPDX-License-Identifier: GPL-3.0-only

import 'package:shared_preferences/shared_preferences.dart';

class RecentVideosStore {
  static const String _key = 'yoru_recent_videos_v1';
  static const int _limit = 8;

  Future<List<String>> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? <String>[];
  }

  Future<void> add(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> recent = prefs.getStringList(_key) ?? <String>[];
    recent.remove(path);
    recent.insert(0, path);
    await prefs.setStringList(_key, recent.take(_limit).toList());
  }

  Future<void> remove(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> recent = prefs.getStringList(_key) ?? <String>[];
    recent.remove(path);
    await prefs.setStringList(_key, recent);
  }
}
