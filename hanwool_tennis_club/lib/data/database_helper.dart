import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/member.dart';
import '../models/tournament.dart';
import '../models/game.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('hanwool_club.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 8,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await _createMemberTable(db);
    await _createTournamentTables(db);
    await _createGameTable(db);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createTournamentTables(db);
    }
    if (oldVersion < 3) {
      await _createGameTable(db);
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE tournament_participants ADD COLUMN isSeed INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE tournaments ADD COLUMN isConfirmed INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE tournaments ADD COLUMN location TEXT');
    }
    if (oldVersion < 7) {
      await db.execute(
        'ALTER TABLE tournaments ADD COLUMN matchesGenerated INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 8) {
      await db.execute(
        'ALTER TABLE tournaments ADD COLUMN isEnded INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future _createMemberTable(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE members ( 
  id $idType, 
  name $textType,
  phoneNumber $textType,
  age $integerType
  )
''');
  }

  Future _createTournamentTables(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE tournaments (
  id $idType,
  name $textType,
  tournamentDate $textType,
  location TEXT,
  isConfirmed INTEGER NOT NULL DEFAULT 0,
  matchesGenerated INTEGER NOT NULL DEFAULT 0,
  isEnded INTEGER NOT NULL DEFAULT 0
)
''');

    await db.execute('''
CREATE TABLE tournament_participants (
  tournamentId INTEGER NOT NULL,
  memberId INTEGER NOT NULL,
  isSeed INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (tournamentId, memberId),
  FOREIGN KEY (tournamentId) REFERENCES tournaments (id) ON DELETE CASCADE,
  FOREIGN KEY (memberId) REFERENCES members (id) ON DELETE CASCADE
)
''');
  }

  Future _createGameTable(Database db) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const integerType = 'INTEGER NOT NULL';
    const nullableIntegerType = 'INTEGER';

    await db.execute('''
CREATE TABLE games (
  id $idType,
  tournamentId $integerType,
  gameOrder $integerType,
  courtNumber $integerType,
  team1Player1Id $integerType,
  team1Player2Id $integerType,
  team2Player1Id $integerType,
  team2Player2Id $integerType,
  team1Score $nullableIntegerType,
  team2Score $nullableIntegerType,
  FOREIGN KEY (tournamentId) REFERENCES tournaments (id) ON DELETE CASCADE,
  FOREIGN KEY (team1Player1Id) REFERENCES members (id) ON DELETE CASCADE,
  FOREIGN KEY (team1Player2Id) REFERENCES members (id) ON DELETE CASCADE,
  FOREIGN KEY (team2Player1Id) REFERENCES members (id) ON DELETE CASCADE,
  FOREIGN KEY (team2Player2Id) REFERENCES members (id) ON DELETE CASCADE
)
''');
  }

  // Member CRUD...
  Future<Member> create(Member member) async {
    final db = await instance.database;
    final id = await db.insert('members', member.toMap());
    return member.copyWith(id: id);
  }

  Future<Member> readMember(int id) async {
    final db = await instance.database;
    final maps = await db.query('members', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) {
      return Member.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Member>> readAllMembers() async {
    final db = await instance.database;
    final result = await db.query('members', orderBy: 'name ASC');
    return result.map((json) => Member.fromMap(json)).toList();
  }

  Future<int> update(Member member) async {
    final db = await instance.database;
    return db.update(
      'members',
      member.toMap(),
      where: 'id = ?',
      whereArgs: [member.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete('members', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAllMembers() async {
    final db = await instance.database;
    return await db.delete('members');
  }

  // Tournament CRUD...
  Future<Tournament> createTournament(Tournament tournament) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final tournamentId = await txn.insert('tournaments', tournament.toMap());
      tournament = tournament.copyWith(id: tournamentId);
      for (final member in tournament.participants) {
        await txn.insert('tournament_participants', {
          'tournamentId': tournamentId,
          'memberId': member.id,
          'isSeed': member.isSeed ? 1 : 0,
        });
      }
    });
    return tournament;
  }

  Future<List<Tournament>> readAllTournaments() async {
    final db = await instance.database;
    final tournamentMaps = await db.query(
      'tournaments',
      orderBy: 'tournamentDate DESC',
    );
    if (tournamentMaps.isEmpty) return [];

    final List<Tournament> tournaments = [];
    for (final tournamentMap in tournamentMaps) {
      final tournament = Tournament.fromMap(tournamentMap);
      final participantMaps = await db.rawQuery(
        '''
        SELECT m.*, tp.isSeed FROM members m
        INNER JOIN tournament_participants tp ON m.id = tp.memberId
        WHERE tp.tournamentId = ?
      ''',
        [tournament.id],
      );

      final List<Member> participants = [];
      for (final map in participantMaps) {
        try {
          participants.add(Member.fromMap(map));
        } catch (e, s) {
          // ignore: avoid_print
          print('--- ERROR in Member.fromMap ---');
          // ignore: avoid_print
          print('Failed to parse map: $map');
          // ignore: avoid_print
          print('Error: $e');
          // ignore: avoid_print
          print('Stack Trace: $s');
          rethrow;
        }
      }
      tournament.participants = participants;
      tournaments.add(tournament);
    }
    return tournaments;
  }

  Future<int> updateTournament(Tournament tournament) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      int count = await txn.update(
        'tournaments',
        tournament.toMap(),
        where: 'id = ?',
        whereArgs: [tournament.id],
      );
      await txn.delete(
        'tournament_participants',
        where: 'tournamentId = ?',
        whereArgs: [tournament.id],
      );
      for (final member in tournament.participants) {
        await txn.insert('tournament_participants', {
          'tournamentId': tournament.id,
          'memberId': member.id,
          'isSeed': member.isSeed ? 1 : 0,
        });
      }
      return count;
    });
  }

  Future<void> updateSeedsAndMatchesGeneratedForTournament(
    int tournamentId,
    Set<int> seedMemberIds,
    bool matchesGenerated,
  ) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.update(
        'tournament_participants',
        {'isSeed': 0},
        where: 'tournamentId = ?',
        whereArgs: [tournamentId],
      );
      for (final memberId in seedMemberIds) {
        await txn.update(
          'tournament_participants',
          {'isSeed': 1},
          where: 'tournamentId = ? AND memberId = ?',
          whereArgs: [tournamentId, memberId],
        );
      }
      await txn.update(
        'tournaments',
        {'matchesGenerated': matchesGenerated ? 1 : 0},
        where: 'id = ?',
        whereArgs: [tournamentId],
      );
    });
  }

  Future<int> deleteTournament(int id) async {
    final db = await instance.database;
    return db.delete('tournaments', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateTournamentIsEndedStatus(
    int tournamentId,
    bool isEnded,
  ) async {
    final db = await instance.database;
    return db.update(
      'tournaments',
      {'isEnded': isEnded ? 1 : 0},
      where: 'id = ?',
      whereArgs: [tournamentId],
    );
  }

  // Game CRUD...
  Future<void> createGames(List<Game> games) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      if (games.isNotEmpty) {
        await txn.delete(
          'games',
          where: 'tournamentId = ?',
          whereArgs: [games.first.tournamentId],
        );
      }
      for (final game in games) {
        await txn.insert('games', game.toMap());
      }
    });
  }

  Future<List<Game>> readGamesForTournament(int tournamentId, {int? year, int? month}) async {
    final db = await instance.database;
    List<String> whereClauses = ['g.tournamentId = ?'];
    List<dynamic> whereArgs = [tournamentId];

    if (year != null) {
      whereClauses.add("strftime('%Y', t.tournamentDate) = ?");
      whereArgs.add(year.toString());
    }
    if (month != null) {
      whereClauses.add("strftime('%m', t.tournamentDate) = ?");
      whereArgs.add(month.toString().padLeft(2, '0'));
    }

    final gameMaps = await db.rawQuery(
      '''
      SELECT g.*, t.tournamentDate
      FROM games g
      INNER JOIN tournaments t ON g.tournamentId = t.id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY g.gameOrder, g.courtNumber
      ''',
      whereArgs,
    );
    if (gameMaps.isEmpty) return [];

    // Get participants for this specific tournament
    final participantMaps = await db.rawQuery(
      '''
      SELECT m.*, tp.isSeed FROM members m
      INNER JOIN tournament_participants tp ON m.id = tp.memberId
      WHERE tp.tournamentId = ?
    ''',
      [tournamentId],
    );
    final membersMap = {
      for (var map in participantMaps) map['id']: Member.fromMap(map),
    };

    final unknownMember = Member(
      id: 0,
      name: '탈퇴한 회원',
      age: 0,
      phoneNumber: '',
    );

    final List<Game> games = [];
    for (final gameMap in gameMaps) {
      final t1p1 = membersMap[gameMap['team1Player1Id']] ?? unknownMember;
      final t1p2 = membersMap[gameMap['team1Player2Id']] ?? unknownMember;
      final t2p1 = membersMap[gameMap['team2Player1Id']] ?? unknownMember;
      final t2p2 = membersMap[gameMap['team2Player2Id']] ?? unknownMember;

      games.add(
        Game(
          id: gameMap['id'] as int,
          tournamentId: gameMap['tournamentId'] as int,
          gameOrder: gameMap['gameOrder'] as int,
          courtNumber: gameMap['courtNumber'] as int,
          team1Player1: t1p1,
          team1Player2: t1p2,
          team2Player1: t2p1,
          team2Player2: t2p2,
          team1Score: gameMap['team1Score'] as int?,
          team2Score: gameMap['team2Score'] as int?,
        ),
      );
    }
    return games;
  }

  Future<List<Game>> readAllGames() async {
    final db = await instance.database;
    final gameMaps = await db.query('games', orderBy: 'id ASC');
    if (gameMaps.isEmpty) return [];

    final allMembers = await readAllMembers();
    final membersMap = {for (var m in allMembers) m.id: m};
    final unknownMember = Member(
      id: 0,
      name: '탈퇴한 회원',
      age: 0,
      phoneNumber: '',
    );

    final List<Game> games = [];
    for (final gameMap in gameMaps) {
      final t1p1 = membersMap[gameMap['team1Player1Id']] ?? unknownMember;
      final t1p2 = membersMap[gameMap['team1Player2Id']] ?? unknownMember;
      final t2p1 = membersMap[gameMap['team2Player1Id']] ?? unknownMember;
      final t2p2 = membersMap[gameMap['team2Player2Id']] ?? unknownMember;

      games.add(
        Game(
          id: gameMap['id'] as int,
          tournamentId: gameMap['tournamentId'] as int,
          gameOrder: gameMap['gameOrder'] as int,
          courtNumber: gameMap['courtNumber'] as int,
          team1Player1: t1p1,
          team1Player2: t1p2,
          team2Player1: t2p1,
          team2Player2: t2p2,
          team1Score: gameMap['team1Score'] as int?,
          team2Score: gameMap['team2Score'] as int?,
        ),
      );
    }
    return games;
  }

  Future<int> updateGameScore(Game game) async {
    final db = await instance.database;
    return db.update(
      'games',
      {'team1Score': game.team1Score, 'team2Score': game.team2Score},
      where: 'id = ?',
      whereArgs: [game.id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
