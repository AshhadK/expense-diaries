import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../demo/demo_mode.dart';

class FirebaseAutoSyncService {
  FirebaseAutoSyncService._();

  static final FirebaseAutoSyncService instance = FirebaseAutoSyncService._();

  static const String _dirtyPrefix = 'auto_sync_dirty_';
  static const String _hashPrefix = 'auto_sync_last_hash_';
  static const String _restoreDonePrefix = 'auto_restore_done_';
  static const String _restorePendingPrefix = 'auto_restore_pending_';

  StreamSubscription<dynamic>? _connectivitySub;
  Timer? _debounce;
  bool _syncing = false;

  Future<void> initialize() async {
    _connectivitySub ??= Connectivity().onConnectivityChanged.listen((event) {
      _scheduleSyncAll();
    });
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    _debounce?.cancel();
    _debounce = null;
  }

  Future<void> markDirty({required String uuid, required String key}) async {
    final userId = uuid.trim();
    if (userId.isEmpty) return;
    if (isDemoAccount(userId)) return;

    final prefs = await SharedPreferences.getInstance();
    final dirtyKey = '$_dirtyPrefix$userId';
    final List<String> keys = _decodeKeyList(prefs.getString(dirtyKey));

    if (!keys.contains(key)) {
      keys.add(key);
      await prefs.setString(dirtyKey, jsonEncode(keys));
    }

    _scheduleSyncAll();
  }

  List<String> _decodeKeyList(String? raw) {
    if (raw == null || raw.isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return <String>[];
  }

  void _scheduleSyncAll() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(_runBackgroundWork());
    });
  }

  Future<void> _runBackgroundWork() async {
    try {
      await restoreAllPending();
    } catch (e) {
      debugPrint('Auto restore error: $e');
    }
    try {
      await syncAllDirty();
    } catch (e) {
      debugPrint('Auto sync error: $e');
    }
  }

  Future<bool> _isOnline() async {
    final results = await Connectivity().checkConnectivity();
    final list = results;
    if (list.contains(ConnectivityResult.none)) return false;
    return list.isNotEmpty;
  }

  Future<void> _ensureFirebase() async {
    try {
      await Firebase.initializeApp();
    } catch (_) {}
  }

  String _userDocId(String uuid) {
    return sha1.convert(utf8.encode(uuid)).toString();
  }

  Future<void> syncAllDirty() async {
    if (_syncing) return;
    _syncing = true;
    try {
      if (!await _isOnline()) return;
      await _ensureFirebase();

      final prefs = await SharedPreferences.getInstance();
      final dirtyKeys = prefs
          .getKeys()
          .where((k) => k.startsWith(_dirtyPrefix))
          .toList();

      for (final dirtyKey in dirtyKeys) {
        final uuid = dirtyKey.substring(_dirtyPrefix.length);
        if (uuid.isEmpty) continue;
        await _syncUser(uuid, prefs);
      }
    } catch (e) {
      debugPrint('Auto sync error: $e');
    } finally {
      _syncing = false;
    }
  }

  Future<void> restoreIfNeeded({required String uuid}) async {
    final userId = uuid.trim();
    if (userId.isEmpty) return;
    if (isDemoAccount(userId)) return;

    final prefs = await SharedPreferences.getInstance();
    final doneKey = '$_restoreDonePrefix$userId';
    final pendingKey = '$_restorePendingPrefix$userId';

    final alreadyDone = prefs.getBool(doneKey) ?? false;
    if (alreadyDone) return;

    final hasAnyLocalData =
        prefs.containsKey('account_key$userId') ||
        prefs.containsKey('expense_key$userId') ||
        prefs.containsKey('savings_key_$userId') ||
        prefs.containsKey('cards_key_$userId') ||
        prefs.containsKey('third_party_ledger_key_$userId');
    if (hasAnyLocalData) {
      await prefs.setBool(doneKey, true);
      await prefs.remove(pendingKey);
      return;
    }

    if (!await _isOnline()) {
      await prefs.setBool(pendingKey, true);
      return;
    }

    await _ensureFirebase();
    final firestore = FirebaseFirestore.instance;
    final snap = await firestore
        .collection('auto_backup')
        .doc(_userDocId(userId))
        .collection('lists')
        .get();

    if (snap.docs.isEmpty) {
      await prefs.setBool(doneKey, true);
      await prefs.remove(pendingKey);
      return;
    }

    for (final doc in snap.docs) {
      final data = doc.data();
      final key = data['key']?.toString() ?? '';
      final encoded = data['encoded']?.toString();
      if (key.isEmpty || encoded == null) continue;
      await prefs.setString(key, encoded);
      final hash = sha1.convert(utf8.encode(encoded)).toString();
      await prefs.setString('$_hashPrefix$userId|$key', hash);
    }

    await prefs.setBool(doneKey, true);
    await prefs.remove(pendingKey);
  }

  Future<void> restoreAllPending() async {
    if (!await _isOnline()) return;
    await _ensureFirebase();

    final prefs = await SharedPreferences.getInstance();
    final pendingKeys = prefs
        .getKeys()
        .where((k) => k.startsWith(_restorePendingPrefix))
        .toList();

    for (final pendingKey in pendingKeys) {
      final uuid = pendingKey.substring(_restorePendingPrefix.length);
      if (uuid.isEmpty) continue;
      await restoreIfNeeded(uuid: uuid);
    }
  }

  Future<void> _syncUser(String uuid, SharedPreferences prefs) async {
    final dirtyKey = '$_dirtyPrefix$uuid';
    final current = prefs.getString(dirtyKey);
    if (current == null || current.isEmpty) return;

    final List<String> keys = _decodeKeyList(current);
    if (keys.isEmpty) return;

    final firestore = FirebaseFirestore.instance;
    final baseRef = firestore.collection('auto_backup').doc(_userDocId(uuid));

    final List<String> remaining = [];
    for (final key in keys) {
      final encoded = prefs.getString(key);
      if (encoded == null) {
        continue;
      }
      final hash = sha1.convert(utf8.encode(encoded)).toString();
      final hashKey = '$_hashPrefix$uuid|$key';
      final lastHash = prefs.getString(hashKey);
      if (lastHash == hash) {
        continue;
      }

      final docId = key.replaceAll('/', '_');
      try {
        await baseRef.collection('lists').doc(docId).set({
          'key': key,
          'encoded': encoded,
          'hash': hash,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await prefs.setString(hashKey, hash);
      } catch (_) {
        remaining.add(key);
      }
    }

    if (remaining.isEmpty) {
      await prefs.remove(dirtyKey);
    } else {
      await prefs.setString(dirtyKey, jsonEncode(remaining));
    }
  }
}
