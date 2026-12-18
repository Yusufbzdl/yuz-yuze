import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';

enum VvRole {
  vampire(
    'Vampir',
    'Gece diğer vampirlerle uyanıp bir kurban seçersin. Gündüz kimliğini gizle!',
    Icons.nights_stay_rounded,
    AppTheme.danger,
  ),
  villager(
    'Köylü',
    'Özel gücün yok ama gündüz tartışmalarında mantığınla vampirleri bulmalısın.',
    Icons.person_rounded,
    AppTheme.primary,
  ),
  doctor(
    'Doktor',
    'Her gece bir kişiyi (kendin dahil) vampir saldırısından koruyabilirsin.',
    Icons.medical_services_rounded,
    AppTheme.info,
  ),
  seer(
    'Gözcü (Dedektif)',
    'Her gece bir oyuncunun Vampir olup olmadığını gizlice öğrenebilirsin.',
    Icons.visibility_rounded,
    AppTheme.purple,
  ),
  hunter(
    'Avcı',
    'Eğer elenirsen, giderken bir kişiyi daha yanında götürebilirsin.',
    Icons.gps_fixed_rounded,
    AppTheme.secondary,
  ),
  jester(
    'Soytarı',
    'Amacın gündüz oylamasında kendini astırmak! Bunu başarırsan tek başına kazanırsın.',
    Icons.theater_comedy_rounded,
    Color(0xFFEC4899),
  );

  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const VvRole(this.title, this.description, this.icon, this.color);
}

class VvPlayerState {
  final Player player;
  final VvRole role;
  bool isAlive;

  VvPlayerState({
    required this.player,
    required this.role,
    this.isAlive = true,
  });
}

/// Oyuncu sayısına göre otomatik dengelenmiş rol dağılımı üretir.
Map<VvRole, int> buildBalancedRoleCounts(int playerCount) {
  final vampires = playerCount <= 5
      ? 1
      : playerCount <= 9
          ? 2
          : playerCount <= 13
              ? 3
              : 4;

  final hasDoctor = playerCount >= 4;
  final hasSeer = playerCount >= 5;
  final hasHunter = playerCount >= 7;
  final hasJester = playerCount >= 8;

  var specialCount = vampires +
      (hasDoctor ? 1 : 0) +
      (hasSeer ? 1 : 0) +
      (hasHunter ? 1 : 0) +
      (hasJester ? 1 : 0);

  final villagers = max(1, playerCount - specialCount);

  return {
    VvRole.vampire: vampires,
    if (hasDoctor) VvRole.doctor: 1,
    if (hasSeer) VvRole.seer: 1,
    if (hasHunter) VvRole.hunter: 1,
    if (hasJester) VvRole.jester: 1,
    VvRole.villager: villagers,
  };
}

List<VvPlayerState> assignRoles(
  List<Player> players,
  Map<VvRole, int> roleCounts, {
  Random? rng,
}) {
  final pool = <VvRole>[];
  roleCounts.forEach((role, count) {
    for (var i = 0; i < count; i++) {
      pool.add(role);
    }
  });
  while (pool.length < players.length) {
    pool.add(VvRole.villager);
  }
  pool.shuffle(rng ?? Random());
  return [
    for (var i = 0; i < players.length; i++)
      VvPlayerState(player: players[i], role: pool[i]),
  ];
}

enum VvWinner { villagers, vampires, jester }

/// Mevcut hayatta kalan oyunculara göre kazanma koşulunu kontrol eder.
VvWinner? checkVvWinner(List<VvPlayerState> states, {VvRole? lynchedRole}) {
  if (lynchedRole == VvRole.jester) {
    return VvWinner.jester;
  }
  final aliveVampires =
      states.where((s) => s.isAlive && s.role == VvRole.vampire).length;
  final aliveOthers =
      states.where((s) => s.isAlive && s.role != VvRole.vampire).length;

  if (aliveVampires == 0) return VvWinner.villagers;
  if (aliveVampires >= aliveOthers) return VvWinner.vampires;
  return null;
}
