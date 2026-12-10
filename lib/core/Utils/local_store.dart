import 'dart:convert';
import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// On-device data store used by the offline edition of Hayaa.
///
/// This store deliberately does not contact Firebase or Supabase. Zego remains
/// outside this class and is used only by the voice-room feature.
class LocalStore {
  LocalStore._();

  static final LocalStore instance = LocalStore._();
  static const int _schemaVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = p.join(await getDatabasesPath(), 'hayaa_local.db');
    _database = await openDatabase(
      dbPath,
      version: _schemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            uid TEXT PRIMARY KEY,
            phone TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            photo_path TEXT NOT NULL DEFAULT '',
            gender TEXT NOT NULL DEFAULT '',
            birthdate TEXT NOT NULL DEFAULT '',
            country TEXT NOT NULL DEFAULT '',
            bio TEXT NOT NULL DEFAULT '',
            coins INTEGER NOT NULL DEFAULT 0,
            diamonds INTEGER NOT NULL DEFAULT 0,
            vip INTEGER NOT NULL DEFAULT 0,
            level INTEGER NOT NULL DEFAULT 1,
            exp INTEGER NOT NULL DEFAULT 0,
            exp2 REAL NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            seen_at TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('''
          CREATE TABLE rooms (
            room_id TEXT PRIMARY KEY,
            owner_uid TEXT NOT NULL,
            name TEXT NOT NULL,
            photo_path TEXT NOT NULL DEFAULT '',
            country TEXT NOT NULL DEFAULT '',
            password_hash TEXT NOT NULL DEFAULT '',
            seat_count INTEGER NOT NULL DEFAULT 9,
            wallpaper_path TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            FOREIGN KEY(owner_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE room_members (
            room_id TEXT NOT NULL,
            user_uid TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'member',
            joined_at TEXT NOT NULL,
            PRIMARY KEY(room_id, user_uid),
            FOREIGN KEY(room_id) REFERENCES rooms(room_id) ON DELETE CASCADE,
            FOREIGN KEY(user_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE chat_messages (
            message_id TEXT PRIMARY KEY,
            room_id TEXT NOT NULL,
            sender_uid TEXT NOT NULL,
            message_text TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY(room_id) REFERENCES rooms(room_id) ON DELETE CASCADE,
            FOREIGN KEY(sender_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE gifts (
            gift_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            price_coins INTEGER NOT NULL DEFAULT 0,
            asset_path TEXT NOT NULL DEFAULT '',
            enabled INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE user_gifts (
            user_uid TEXT NOT NULL,
            gift_id TEXT NOT NULL,
            quantity INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY(user_uid, gift_id),
            FOREIGN KEY(user_uid) REFERENCES users(uid) ON DELETE CASCADE,
            FOREIGN KEY(gift_id) REFERENCES gifts(gift_id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE agencies (
            agency_id TEXT PRIMARY KEY,
            owner_uid TEXT NOT NULL,
            name TEXT NOT NULL,
            balance_coins INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY(owner_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE notifications (
            notification_id TEXT PRIMARY KEY,
            user_uid TEXT NOT NULL,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            is_read INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY(user_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE app_settings (
            setting_key TEXT PRIMARY KEY,
            setting_value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE app_session (
            session_key TEXT PRIMARY KEY,
            user_uid TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY(user_uid) REFERENCES users(uid) ON DELETE CASCADE
          )
        ''');
        await db.execute('CREATE INDEX idx_rooms_owner ON rooms(owner_uid)');
        await db.execute('CREATE INDEX idx_chat_room_time ON chat_messages(room_id, created_at)');
        await db.execute('CREATE INDEX idx_notifications_user ON notifications(user_uid, is_read)');
        await db.execute('CREATE INDEX idx_room_members_user ON room_members(user_uid)');
        await db.execute('''
          CREATE TABLE gift_history (
            event_id TEXT PRIMARY KEY,
            room_id TEXT NOT NULL,
            sender_uid TEXT NOT NULL,
            receiver_uid TEXT NOT NULL,
            gift_id TEXT NOT NULL,
            price_coins INTEGER NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE room_supporters (
            room_id TEXT NOT NULL,
            user_uid TEXT NOT NULL,
            total_coins INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL,
            PRIMARY KEY(room_id, user_uid)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE users ADD COLUMN exp2 REAL NOT NULL DEFAULT 0');
          await db.execute('''
            CREATE TABLE gift_history (
              event_id TEXT PRIMARY KEY,
              room_id TEXT NOT NULL,
              sender_uid TEXT NOT NULL,
              receiver_uid TEXT NOT NULL,
              gift_id TEXT NOT NULL,
              price_coins INTEGER NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE room_supporters (
              room_id TEXT NOT NULL,
              user_uid TEXT NOT NULL,
              total_coins INTEGER NOT NULL DEFAULT 0,
              updated_at TEXT NOT NULL,
              PRIMARY KEY(room_id, user_uid)
            )
          ''');
        }
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _database!;
  }

  String _newId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _passwordHash(String password) {
    return BCrypt.hashpw(password, BCrypt.gensalt());
  }

  /// Creates a local account. Phone number is the unique login identifier.
  /// Returns the new uid; duplicate phone numbers throw [StateError].
  Future<String> createAccount({
    required String phone,
    required String name,
    required String password,
    String photoPath = '',
    String gender = '',
    String birthdate = '',
    String country = '',
  }) async {
    final normalizedPhone = phone.trim();
    if (normalizedPhone.isEmpty || password.length < 6 || name.trim().isEmpty) {
      throw ArgumentError('Phone, name, and a password of at least 6 characters are required.');
    }

    final db = await database;
    final uid = _newId();
    final now = DateTime.now().toUtc().toIso8601String();

    try {
      await db.insert('users', {
        'uid': uid,
        'phone': normalizedPhone,
        'name': name.trim(),
        'password_salt': '',
        'password_hash': _passwordHash(password),
        'photo_path': photoPath,
        'gender': gender,
        'birthdate': birthdate,
        'country': country,
        'created_at': now,
        'seen_at': now,
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw StateError('An account with this phone number already exists.');
      }
      rethrow;
    }
    return uid;
  }

  /// Returns the account map on success, or null when credentials do not match.
  Future<Map<String, Object?>?> authenticate({
    required String phone,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'phone = ?',
      whereArgs: [phone.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final user = Map<String, Object?>.from(rows.first);
    final expected = user['password_hash']! as String;
    if (!BCrypt.checkpw(password, expected)) return null;

    await saveSession(user['uid']! as String);
    await db.update(
      'users',
      {'seen_at': DateTime.now().toUtc().toIso8601String()},
      where: 'uid = ?',
      whereArgs: [user['uid']],
    );
    user.remove('password_salt');
    user.remove('password_hash');
    return user;
  }

  Future<void> saveSession(String uid) async {
    final db = await database;
    await db.insert(
      'app_session',
      {
        'session_key': 'current',
        'user_uid': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> currentUser() async {
    final db = await database;
    final sessions = await db.query(
      'app_session',
      where: 'session_key = ?',
      whereArgs: ['current'],
      limit: 1,
    );
    if (sessions.isEmpty) return null;
    final users = await db.query(
      'users',
      where: 'uid = ?',
      whereArgs: [sessions.first['user_uid']],
      limit: 1,
    );
    if (users.isEmpty) return null;
    final user = Map<String, Object?>.from(users.first);
    user.remove('password_salt');
    user.remove('password_hash');
    return user;
  }

  Future<void> signOut() async {
    final db = await database;
    await db.delete('app_session', where: 'session_key = ?', whereArgs: ['current']);
  }

  Future<void> updateUser(String uid, Map<String, Object?> values) async {
    const allowed = {
      'name', 'photo_path', 'gender', 'birthdate', 'country', 'bio',
      'coins', 'diamonds', 'vip', 'level', 'exp', 'exp2', 'seen_at',
    };
    final safeValues = Map<String, Object?>.fromEntries(
      values.entries.where((entry) => allowed.contains(entry.key)),
    );
    if (safeValues.isEmpty) return;
    await (await database).update(
      'users',
      safeValues,
      where: 'uid = ?',
      whereArgs: [uid],
    );
  }

  Future<void> createRoom({
    required String roomId,
    required String ownerUid,
    required String name,
    String photoPath = '',
    String country = '',
    String passwordHash = '',
    int seatCount = 9,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final now = DateTime.now().toUtc().toIso8601String();
      await txn.insert('rooms', {
        'room_id': roomId,
        'owner_uid': ownerUid,
        'name': name,
        'photo_path': photoPath,
        'country': country,
        'password_hash': passwordHash,
        'seat_count': seatCount,
        'created_at': now,
      });
      await txn.insert('room_members', {
        'room_id': roomId,
        'user_uid': ownerUid,
        'role': 'owner',
        'joined_at': now,
      });
    });
  }

  Future<List<Map<String, Object?>>> getRooms() async {
    return (await database).query('rooms', orderBy: 'created_at DESC');
  }

  Future<Map<String, Object?>?> getUserById(String uid) async {
    final rows = await (await database).query(
      'users',
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final user = Map<String, Object?>.from(rows.first);
    user.remove('password_salt');
    user.remove('password_hash');
    return user;
  }

  Future<Map<String, Object?>?> getRoom(String roomId) async {
    final rows = await (await database).query(
      'rooms',
      where: 'room_id = ?',
      whereArgs: [roomId],
      limit: 1,
    );
    return rows.isEmpty ? null : Map<String, Object?>.from(rows.first);
  }

  Future<void> joinRoom(String roomId, String uid, {String role = 'member'}) async {
    final db = await database;
    await db.insert(
      'room_members',
      {
        'room_id': roomId,
        'user_uid': uid,
        'role': role,
        'joined_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setUserRoom(String uid, String roomId) async {
    await (await database).insert(
      'app_settings',
      {'setting_key': 'user_room_$uid', 'setting_value': roomId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getUserRoom(String uid) async {
    final rows = await (await database).query(
      'app_settings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: ['user_room_$uid'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['setting_value'] as String?;
  }

  Future<List<Map<String, Object?>>> getEnabledGifts() async {
    return (await database).query(
      'gifts',
      where: 'enabled = 1',
      orderBy: 'price_coins ASC',
    );
  }

  Future<void> saveGift({
    required String giftId,
    required String name,
    required int priceCoins,
    required String assetPath,
  }) async {
    await (await database).insert(
      'gifts',
      {
        'gift_id': giftId,
        'name': name,
        'price_coins': priceCoins,
        'asset_path': assetPath,
        'enabled': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Transfers a gift value atomically on this device. Either both wallets
  /// update and the history is recorded, or the whole transaction rolls back.
  Future<Map<String, int>> sendGiftLocally({
    required String roomId,
    required String senderUid,
    required String receiverUid,
    required String giftId,
    required int priceCoins,
  }) async {
    if (priceCoins <= 0 || senderUid == receiverUid) {
      throw ArgumentError('Invalid gift transfer.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final roomRows = await txn.query('rooms', columns: ['room_id'], where: 'room_id = ?', whereArgs: [roomId], limit: 1);
      if (roomRows.isEmpty) throw StateError('Room was not found.');
      final giftRows = await txn.query('gifts', columns: ['price_coins'], where: 'gift_id = ? AND enabled = 1', whereArgs: [giftId], limit: 1);
      if (giftRows.isEmpty) throw StateError('Gift is not available in the local catalog.');
      final catalogPrice = (giftRows.first['price_coins'] as num).toInt();
      if (catalogPrice != priceCoins) throw StateError('Gift price does not match the local catalog.');
      final senderRows = await txn.query(
        'users',
        columns: ['coins', 'exp'],
        where: 'uid = ?',
        whereArgs: [senderUid],
        limit: 1,
      );
      final receiverRows = await txn.query(
        'users',
        columns: ['diamonds', 'exp2'],
        where: 'uid = ?',
        whereArgs: [receiverUid],
        limit: 1,
      );
      if (senderRows.isEmpty || receiverRows.isEmpty) {
        throw StateError('Sender or receiver account was not found.');
      }
      final balance = (senderRows.first['coins'] as num).toInt();
      if (balance < priceCoins) throw StateError('رصيد غير كافٍ');
      final senderExp = (senderRows.first['exp'] as num).toInt();
      final receiverDiamonds = (receiverRows.first['diamonds'] as num).toInt();
      final receiverExp = (receiverRows.first['exp2'] as num).toDouble();
      final now = DateTime.now().toUtc().toIso8601String();
      final newBalance = balance - priceCoins;
      final newDiamonds = receiverDiamonds + priceCoins;
      await txn.update(
        'users',
        {'coins': newBalance, 'exp': senderExp + priceCoins},
        where: 'uid = ?',
        whereArgs: [senderUid],
      );
      await txn.update(
        'users',
        {'diamonds': newDiamonds, 'exp2': receiverExp + (newDiamonds / 4)},
        where: 'uid = ?',
        whereArgs: [receiverUid],
      );
      await txn.insert('gift_history', {
        'event_id': _newId(),
        'room_id': roomId,
        'sender_uid': senderUid,
        'receiver_uid': receiverUid,
        'gift_id': giftId,
        'price_coins': priceCoins,
        'created_at': now,
      });
      await txn.insert(
        'user_gifts',
        {'user_uid': receiverUid, 'gift_id': giftId, 'quantity': 0},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await txn.rawUpdate(
        'UPDATE user_gifts SET quantity = quantity + 1 WHERE user_uid = ? AND gift_id = ?',
        [receiverUid, giftId],
      );
      await txn.insert(
        'room_supporters',
        {
          'room_id': roomId,
          'user_uid': senderUid,
          'total_coins': priceCoins,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await txn.rawUpdate(
        'UPDATE room_supporters SET total_coins = total_coins + ?, updated_at = ? WHERE room_id = ? AND user_uid = ?',
        [priceCoins, now, roomId, senderUid],
      );
      return {'coins': newBalance, 'diamonds': newDiamonds};
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
