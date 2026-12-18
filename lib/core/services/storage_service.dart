import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/player.dart';

/// Çevrimdışı yerel depolama servisi.
/// Kayıtlı oyuncu grupları, görülen sorular ve özel desteleri cihazda saklar.
class StorageService {
  static const _groupsKey = 'saved_groups_v1';
  static const _activeGroupIdKey = 'active_group_id_v1';
  static const _seenPromptIdsKey = 'seen_prompt_ids_v1';
  static const _customDcCardsKey = 'custom_dc_cards_v1';
  static const _lowAnimKey = 'low_animation_mode_v1';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // --- Kayıtlı Gruplar ---

  List<PlayerGroup> getGroups() {
    final raw = _prefs.getString(_groupsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PlayerGroup.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveGroups(List<PlayerGroup> groups) async {
    final encoded = jsonEncode(groups.map((g) => g.toJson()).toList());
    await _prefs.setString(_groupsKey, encoded);
  }

  Future<void> upsertGroup(PlayerGroup group) async {
    final groups = getGroups();
    final idx = groups.indexWhere((g) => g.id == group.id);
    if (idx >= 0) {
      groups[idx] = group;
    } else {
      groups.insert(0, group);
    }
    await saveGroups(groups);
  }

  Future<void> deleteGroup(String groupId) async {
    final groups = getGroups()..removeWhere((g) => g.id == groupId);
    await saveGroups(groups);
    if (getActiveGroupId() == groupId) {
      await setActiveGroupId(groups.isNotEmpty ? groups.first.id : null);
    }
  }

  String? getActiveGroupId() => _prefs.getString(_activeGroupIdKey);

  Future<void> setActiveGroupId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeGroupIdKey);
    } else {
      await _prefs.setString(_activeGroupIdKey, id);
    }
  }

  // --- Görülen Sorular (İçerik Tekrarını Önleme) ---

  Set<String> getSeenPromptIds() {
    return (_prefs.getStringList(_seenPromptIdsKey) ?? []).toSet();
  }

  Future<void> markPromptSeen(String promptId) async {
    final current = getSeenPromptIds()..add(promptId);
    await _prefs.setStringList(_seenPromptIdsKey, current.toList());
  }

  Future<void> clearSeenPromptsByPrefix(String prefix) async {
    final current = getSeenPromptIds()
      ..removeWhere((id) => id.startsWith(prefix));
    await _prefs.setStringList(_seenPromptIdsKey, current.toList());
  }

  // --- Özel D/C Kartları ---

  List<Map<String, dynamic>> getCustomDcCardsRaw() {
    final raw = _prefs.getString(_customDcCardsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomDcCardsRaw(List<Map<String, dynamic>> cards) async {
    await _prefs.setString(_customDcCardsKey, jsonEncode(cards));
  }

  // --- Ayarlar ---

  bool getLowAnimationMode() => _prefs.getBool(_lowAnimKey) ?? false;

  Future<void> setLowAnimationMode(bool value) async {
    await _prefs.setBool(_lowAnimKey, value);
  }
}
