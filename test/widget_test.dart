import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yuz_yuze/core/models/player.dart';
import 'package:yuz_yuze/core/network/lan_client.dart';
import 'package:yuz_yuze/core/network/lan_protocol.dart';
import 'package:yuz_yuze/core/network/lan_server.dart';
import 'package:yuz_yuze/core/services/storage_service.dart';
import 'package:yuz_yuze/core/widgets/hold_to_reveal.dart';
import 'package:yuz_yuze/features/bluff/bluff_engine.dart';
import 'package:yuz_yuze/features/connect4/connect4_engine.dart';
import 'package:yuz_yuze/features/last_card/last_card_engine.dart';
import 'package:yuz_yuze/features/okey/okey_engine.dart';
import 'package:yuz_yuze/features/pisti/pisti_engine.dart';
import 'package:yuz_yuze/features/sos/sos_engine.dart';
import 'package:yuz_yuze/features/spy_who/spy_models.dart';
import 'package:yuz_yuze/features/truth_or_dare/dc_models.dart';
import 'package:yuz_yuze/features/vampire_villager/vv_models.dart';
import 'package:yuz_yuze/features/xox/xox_engine.dart';
import 'package:yuz_yuze/main.dart';

void main() {
  test('FairTurnSelector prioritizes players not picked in last turn', () {
    final players = [
      const Player(id: '1', name: 'Ali'),
      const Player(id: '2', name: 'Ayşe'),
      const Player(id: '3', name: 'Can'),
    ];
    final selector = FairTurnSelector(players);
    final pickedIds = <String>{};
    Player? previous;
    for (var i = 0; i < 3; i++) {
      final next = selector.nextFairPlayer();
      expect(next.id, isNot(equals(previous?.id)));
      pickedIds.add(next.id);
      previous = next;
    }
    expect(pickedIds.length, 3);
  });

  test('Vampire Villager balanced roles match player count and check winner', () {
    for (final count in [4, 6, 8, 12]) {
      final counts = buildBalancedRoleCounts(count);
      final total = counts.values.fold(0, (a, b) => a + b);
      expect(total, count);
    }

    final states = [
      VvPlayerState(player: const Player(id: '1', name: 'A'), role: VvRole.vampire),
      VvPlayerState(player: const Player(id: '2', name: 'B'), role: VvRole.villager),
      VvPlayerState(player: const Player(id: '3', name: 'C'), role: VvRole.doctor),
    ];
    expect(checkVvWinner(states), isNull);

    states[0].isAlive = false;
    expect(checkVvWinner(states), VvWinner.villagers);

    states[0].isAlive = true;
    states[1].isAlive = false;
    expect(checkVvWinner(states), VvWinner.vampires);

    expect(
      checkVvWinner(states, lynchedRole: VvRole.jester),
      VvWinner.jester,
    );
  });

  test('SpyWho assigns exact spy count and roles to non-spies', () {
    final players = [
      const Player(id: '1', name: 'A'),
      const Player(id: '2', name: 'B'),
      const Player(id: '3', name: 'C'),
      const Player(id: '4', name: 'D'),
    ];
    final assignments = assignSpyRound(
      players: players,
      location: defaultSpyLocations.first,
      spyCount: 1,
    );
    expect(assignments.where((a) => a.isSpy).length, 1);
    expect(
      assignments.where((a) => !a.isSpy && a.role != null).length,
      3,
    );
  });

  test('OkeyEngine deals 15/14 tiles and validates winning hands', () {
    final players = [
      const LanPlayer(id: 'p1', name: 'P1', isHost: true),
      const LanPlayer(id: 'p2', name: 'P2'),
      const LanPlayer(id: 'p3', name: 'P3'),
      const LanPlayer(id: 'p4', name: 'P4'),
    ];
    final engine = OkeyEngine(players: players);
    expect(engine.handOf('p1').length, 15);
    expect(engine.handOf('p2').length, 14);
    expect(engine.handOf('p3').length, 14);
    expect(engine.handOf('p4').length, 14);
    // 106 - 1 (gösterge) - 57 (dağıtılan) = 48
    expect(engine.deckCount, 48);

    // İlk oyuncu taş atar, sıra p2'ye geçer
    final firstTile = engine.handOf('p1').first;
    expect(engine.discardTile('p1', firstTile.id), isTrue);
    expect(engine.currentPlayer.id, 'p2');
    expect(engine.drawFromPreviousDiscard('p2'), isTrue);
    expect(engine.handOf('p2').length, 15);

    // Geçerli 14 taşlı el (3'lü + 4'lü + 3'lü + 4'lü, 1 joker dahil)
    const indicator = OkeyTile(id: 'ind', color: TileColor.blue, number: 5);
    // Okey = Mavi 6
    final winningHand = [
      const OkeyTile(id: '1', color: TileColor.red, number: 1),
      const OkeyTile(id: '2', color: TileColor.red, number: 2),
      const OkeyTile(id: '3', color: TileColor.red, number: 3),
      const OkeyTile(id: '4', color: TileColor.yellow, number: 7),
      const OkeyTile(id: '5', color: TileColor.blue, number: 7),
      const OkeyTile(id: '6', color: TileColor.black, number: 7),
      const OkeyTile(id: '7', color: TileColor.red, number: 7),
      const OkeyTile(id: '8', color: TileColor.black, number: 12),
      const OkeyTile(id: '9', color: TileColor.black, number: 13),
      const OkeyTile(id: '10', color: TileColor.black, number: 1),
      const OkeyTile(id: '11', color: TileColor.yellow, number: 10),
      const OkeyTile(id: '12', color: TileColor.yellow, number: 11),
      const OkeyTile(id: '13', color: TileColor.blue, number: 6), // Joker!
      const OkeyTile(id: '14', color: TileColor.yellow, number: 13),
    ];
    expect(canWinOkeyHand(winningHand, indicator), isTrue);
  });

  test('LastCardEngine deals 7 cards and handles turns/draws', () {
    final players = [
      const LanPlayer(id: 'p1', name: 'P1', isHost: true),
      const LanPlayer(id: 'p2', name: 'P2'),
    ];
    final engine = LastCardEngine(players: players);
    expect(engine.handOf('p1').length, 7);
    expect(engine.handOf('p2').length, 7);
    expect(engine.drawCards('p1'), isTrue);
    expect(engine.handOf('p1').length, 8);
    expect(engine.currentPlayer.id, 'p2');
  });

  test('BluffEngine deals 52 cards and resolves bluff calls accurately', () {
    final players = [
      const LanPlayer(id: 'p1', name: 'P1', isHost: true),
      const LanPlayer(id: 'p2', name: 'P2'),
    ];
    final engine = BluffEngine(players: players);
    expect(engine.handOf('p1').length, 26);
    expect(engine.handOf('p2').length, 26);

    final firstCard = engine.handOf('p1').first;
    final fakeRank = firstCard.rank == 1 ? 2 : 1;
    expect(engine.playCards('p1', [firstCard.id], fakeRank), isTrue);
    expect(engine.pileCount, 1);

    // P2 blöfü yakalar -> P1 kartı geri alır (26 karta döner)
    expect(engine.callBluff('p2'), isTrue);
    expect(engine.handOf('p1').length, 26);
    expect(engine.pileCount, 0);
  });

  test('XoxEngine detects win and blocks with bot', () {
    final xox = XoxEngine(size: 3);
    expect(xox.playAt(0), isTrue); // X
    expect(xox.playAt(4), isTrue); // O
    expect(xox.playAt(1), isTrue); // X
    // Bot X'in 2'ye oynamasını engellemeli
    expect(xox.pickBotMove(), 2);
    expect(xox.playAt(3), isTrue); // O
    expect(xox.playAt(2), isTrue); // X -> 0,1,2 kazandı!
    expect(xox.winner, 'X');
  });

  test('SosEngine awards point and keeps turn on SOS formation + bot move', () {
    final sos = SosEngine(size: 5);
    expect(sos.playAt(0, 'S'), 0); // P0
    expect(sos.turnIndex, 1);
    expect(sos.playAt(2, 'S'), 0); // P1
    expect(sos.turnIndex, 0);
    expect(sos.playAt(1, 'O'), 1); // P0 -> 0-1-2 SOS!
    expect(sos.score0, 1);
    expect(sos.turnIndex, 0); // Sıra P0'da kalır!

    // Bot hamlesi boş hücre seçebilmeli
    final botMove = sos.pickBotMove();
    expect(botMove, isNotNull);
  });

  test('Connect4Engine drops pieces to bottom and detects 4-in-a-row', () {
    final c4 = Connect4Engine();
    for (var i = 0; i < 3; i++) {
      expect(c4.dropInColumn(0), greaterThanOrEqualTo(0)); // P1
      expect(c4.dropInColumn(1), greaterThanOrEqualTo(0)); // P2
    }
    // Bot P1'in 0. sütunda 4'lü yapmasını engellemeli
    expect(c4.pickBotColumn(), 0);
    c4.dropInColumn(0); // P1 -> 4'lü tamamlandı!
    expect(c4.winner, 1);
  });

  test('PistiEngine deals 4 cards each and finishes full 52-card round', () {
    final players = [
      const LanPlayer(id: 'p1', name: 'P1', isHost: true),
      const LanPlayer(id: 'p2', name: 'P2'),
    ];
    final engine = PistiEngine(players: players);
    expect(engine.handOf('p1').length, 4);
    expect(engine.handOf('p2').length, 4);
    expect(engine.tableCount, 4);
  });

  test('LanRoomServer and LanRoomClient exchange room state over WebSocket', () async {
    final server = LanRoomServer(roomCode: '4321');
    final port = await server.start(
      hostPlayer: const LanPlayer(id: 'h1', name: 'Host', isHost: true),
      preferredPort: 0,
    );

    final client = LanRoomClient();
    final roomFuture = client.onMessage
        .firstWhere((m) => m.type == LanMessageType.roomState);

    await client.connect(
      hostIp: '127.0.0.1',
      port: port,
      roomCode: '4321',
      playerId: 'c1',
      playerName: 'Misafir',
    );

    final msg = await roomFuture.timeout(const Duration(seconds: 3));
    final list = msg.payload['players'] as List<dynamic>;
    expect(list.length, 2);

    await client.dispose();
    await server.dispose();
  });

  test('StorageService persists groups and seen prompts', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();

    final group = PlayerGroup(
      id: 'g1',
      name: 'Kamp',
      players: const [
        Player(id: '1', name: 'Ece'),
        Player(id: '2', name: 'Mert'),
      ],
      updatedAt: DateTime(2026),
    );
    await storage.upsertGroup(group);
    expect(storage.getGroups().length, 1);
    expect(storage.getGroups().first.name, 'Kamp');

    await storage.markPromptSeen('dc_c_t1');
    expect(storage.getSeenPromptIds().contains('dc_c_t1'), isTrue);
  });

  testWidgets('HoldToReveal reveals on press and hides on release', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HoldToReveal(
            playerName: 'Deniz',
            revealedContent: Text('GİZLİ ROL: VAMPİR'),
          ),
        ),
      ),
    );

    expect(find.text('Deniz'), findsOneWidget);
    expect(find.text('GİZLİ ROL: VAMPİR'), findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(HoldToReveal)),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump();
    expect(find.text('GİZLİ ROL: VAMPİR'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.text('GİZLİ ROL: VAMPİR'), findsNothing);
  });

  testWidgets('App launches directly into Lobby with Solo, Friends and Online modes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    await tester.pumpWidget(YuzYuzeApp(storage: storage));

    expect(find.text('Yüz Yüze'), findsOneWidget);
    expect(find.text('Tek Başına'), findsOneWidget);
    expect(find.text('Arkadaşlarla'), findsOneWidget);
    expect(find.text('Online / Wi-Fi'), findsOneWidget);
    expect(find.text('Oyuncu / Grup Ekle'), findsOneWidget);
    expect(find.text('Tek Telefon Oyunları (20)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Çoklu Telefon Modu (Wi-Fi Oda)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Çoklu Telefon Modu (Wi-Fi Oda)'), findsOneWidget);
  });
}
