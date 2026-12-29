import 'package:flutter/material.dart';
import 'core/models/game_info.dart';
import 'core/models/player.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/avalon/avalon_screen.dart';
import 'features/bomb_pass/bomb_pass_screen.dart';
import 'features/celebrity_guess/celebrity_guess_screen.dart';
import 'features/charades/charades_screen.dart';
import 'features/closest_guess/closest_guess_screen.dart';
import 'features/codenames/codenames_screen.dart';
import 'features/connect4/connect4_screen.dart';
import 'features/forehead_guess/forehead_guess_screen.dart';
import 'features/hangman/hangman_screen.dart';
import 'features/hub/game_hub_screen.dart';
import 'features/lobby/lobby_screen.dart';
import 'features/most_likely/most_likely_screen.dart';
import 'features/one_night/one_night_screen.dart';
import 'features/sos/sos_screen.dart';
import 'features/spy_who/spy_who_screen.dart';
import 'features/taboo/taboo_screen.dart';
import 'features/truth_or_dare/truth_or_dare_screen.dart';
import 'features/twenty_questions/twenty_questions_screen.dart';
import 'features/vampire_villager/vampire_villager_screen.dart';
import 'features/wavelength/wavelength_screen.dart';
import 'features/word_chain/word_chain_screen.dart';
import 'features/xox/xox_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  runApp(YuzYuzeApp(storage: storage));
}

class YuzYuzeApp extends StatefulWidget {
  final StorageService storage;

  const YuzYuzeApp({super.key, required this.storage});

  @override
  State<YuzYuzeApp> createState() => _YuzYuzeAppState();
}

class _YuzYuzeAppState extends State<YuzYuzeApp> {
  late bool _lowAnimationMode;

  @override
  void initState() {
    super.initState();
    _lowAnimationMode = widget.storage.getLowAnimationMode();
  }

  Future<void> _toggleLowAnimation(bool value) async {
    await widget.storage.setLowAnimationMode(value);
    setState(() => _lowAnimationMode = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yüz Yüze',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(lowAnimation: _lowAnimationMode),
      home: _RootNavigator(
        storage: widget.storage,
        lowAnimationMode: _lowAnimationMode,
        onToggleLowAnimation: _toggleLowAnimation,
      ),
    );
  }
}

class _RootNavigator extends StatefulWidget {
  final StorageService storage;
  final bool lowAnimationMode;
  final ValueChanged<bool> onToggleLowAnimation;

  const _RootNavigator({
    required this.storage,
    required this.lowAnimationMode,
    required this.onToggleLowAnimation,
  });

  @override
  State<_RootNavigator> createState() => _RootNavigatorState();
}

class _RootNavigatorState extends State<_RootNavigator> {
  void _openHub(PlayerGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _HubFlow(
          storage: widget.storage,
          initialGroup: group,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LobbyScreen(
      storage: widget.storage,
      lowAnimationMode: widget.lowAnimationMode,
      onToggleLowAnimation: widget.onToggleLowAnimation,
      onStartWithGroup: _openHub,
    );
  }
}

class _HubFlow extends StatefulWidget {
  final StorageService storage;
  final PlayerGroup initialGroup;

  const _HubFlow({required this.storage, required this.initialGroup});

  @override
  State<_HubFlow> createState() => _HubFlowState();
}

class _HubFlowState extends State<_HubFlow> {
  late PlayerGroup _activeGroup;

  @override
  void initState() {
    super.initState();
    _activeGroup = widget.initialGroup;
  }

  void _launchGame(GameInfo game, PlayerGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (gameCtx) {
          void switchGame() => Navigator.of(gameCtx).pop();
          return switch (game.type) {
            GameType.truthOrDare => TruthOrDareScreen(
                storage: widget.storage,
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.vampireVillager => VampireVillagerScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.oneNight => OneNightScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.avalon => AvalonScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.celebrityGuess => CelebrityGuessScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.spyWho => SpyWhoScreen(
                storage: widget.storage,
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.taboo => TabooScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.foreheadGuess => ForeheadGuessScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.mostLikely => MostLikelyScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.charades => CharadesScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.wordChain => WordChainScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.closestGuess => ClosestGuessScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.xox => XoxScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.sos => SosScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.bombPass => BombPassScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.twentyQuestions => TwentyQuestionsScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.codenames => CodenamesScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.wavelength => WavelengthScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.connect4 => Connect4Screen(
                group: group,
                onSwitchGame: switchGame,
              ),
            GameType.hangman => HangmanScreen(
                group: group,
                onSwitchGame: switchGame,
              ),
          };
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameHubScreen(
      storage: widget.storage,
      activeGroup: _activeGroup,
      onGroupChanged: (g) => setState(() => _activeGroup = g),
      onSelectGame: _launchGame,
    );
  }
}
