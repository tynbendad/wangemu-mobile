import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'wang_ffi.dart';
import 'crt_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WangEmuApp());
}

const List<String> kBundledDisks = [
  'best_of_BD_fules.wvd',
  'AI.wvd',
  'gamesall.wvd',
  'stuff.wvd',
  'blank.wvd',
];

const List<int> kKeyColors = [
  0xFF162416, // Phosphor Green
  0xFF1E3524, // Bright Emerald
  0xFF2B2214, // Amber Gold
  0xFF2E1E1E, // Alert Red
  0xFF162838, // Cobalt Blue
  0xFF191D24, // Slate Gray
];

class WangKeyDef {
  final String label;
  final String sublabel;
  final int? keycode;
  final String? macro;
  final int colorHex;

  const WangKeyDef({
    required this.label,
    this.sublabel = '',
    this.keycode,
    this.macro,
    this.colorHex = 0xFF162416,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'sublabel': sublabel,
        'keycode': keycode,
        'macro': macro,
        'colorHex': colorHex,
      };

  factory WangKeyDef.fromJson(Map<String, dynamic> json) => WangKeyDef(
        label: json['label'] as String? ?? '?',
        sublabel: json['sublabel'] as String? ?? '',
        keycode: json['keycode'] as int?,
        macro: json['macro'] as String?,
        colorHex: json['colorHex'] as int? ?? 0xFF162416,
      );
}

enum PresetCategory { classic, ai }

class WangPreset {
  final String id;
  final String label;
  final String diskAsset;
  final String program;
  final String instructions;
  final PresetCategory category;
  final List<WangKeyDef>? customKeypad;

  const WangPreset({
    required this.id,
    required this.label,
    required this.diskAsset,
    required this.program,
    required this.instructions,
    this.category = PresetCategory.classic,
    this.customKeypad,
  });
}

const List<WangPreset> kPresets = [
  WangPreset(
    id: 'adventure',
    label: 'Adventure',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'ADVENTUR',
    instructions:
        'Adventure (B&D Fules, 1981)\n• Find the grail and escape with it.\n• Beware of bats, wyverns and dragons.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', sublabel: 'UP', keycode: 56, colorHex: 0xFF1E3524),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'A', sublabel: 'DECOY', keycode: 65, colorHex: 0xFF2B2214),
      WangKeyDef(label: '4', sublabel: 'LEFT', keycode: 52, colorHex: 0xFF1E3524),
      WangKeyDef(label: '5', sublabel: 'STOP', keycode: 53, colorHex: 0xFF1E3524),
      WangKeyDef(label: '6', sublabel: 'RIGHT', keycode: 54, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'S', sublabel: 'SWORD', keycode: 83, colorHex: 0xFF2B2214),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'DOWN', keycode: 50, colorHex: 0xFF1E3524),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'D', sublabel: 'DEFEND', keycode: 68, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'F', sublabel: 'SPRAY', keycode: 70, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'H', sublabel: 'HYPNO', keycode: 72, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'F9', sublabel: 'REINCARNATE', keycode: 265, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'R', keycode: 82, colorHex: 0xFF2B2214),
    ],
  ),
  WangPreset(
    id: 'skydive',
    label: 'Sky Dive',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'SKY-DIVE',
    instructions:
        'Sky Dive (B&D Fules, 1981)\n• Parachute onto the target.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: 'SPACE', sublabel: 'JUMP', keycode: 32, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: 'SPACE', sublabel: 'CHUTE', keycode: 32, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13, colorHex: 0xFF1E3524),
      WangKeyDef(label: '1', sublabel: 'FLOAT L', keycode: 49, colorHex: 0xFF1E3524),
      WangKeyDef(label: '2', keycode: 50),
      WangKeyDef(label: '3', sublabel: 'FLOAT R', keycode: 51, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'BS', sublabel: 'DEL', keycode: 8),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: 'Y', sublabel: 'YES', keycode: 89),
      WangKeyDef(label: 'N', sublabel: 'NO', keycode: 78),
    ],
  ),
  WangPreset(
    id: 'depthcharge',
    label: 'Depth Charge',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'DEPTH CH',
    instructions:
        'Depth Charge (B&D Fules, 1981)\n• Attack subs and avoid their torpedoes.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', sublabel: 'START', keycode: 32, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '4', sublabel: 'LEFT', keycode: 52, colorHex: 0xFF1E3524),
      WangKeyDef(label: '5', sublabel: 'FIRE', keycode: 53, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '6', sublabel: 'RIGHT', keycode: 54, colorHex: 0xFF1E3524),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'STOP', keycode: 50, colorHex: 0xFF1E3524),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'D', keycode: 68),
      WangKeyDef(label: 'F', keycode: 70),
    ],
  ),
  WangPreset(
    id: 'minced',
    label: 'Minced',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'MINCED',
    instructions:
        'Minced (B&D Fules, 1981)\n• Defend your bases from the Space-Shoes invasion.',
    customKeypad: [
      WangKeyDef(label: '7', sublabel: 'UP-LEFT', keycode: 55),
      WangKeyDef(label: '8', sublabel: 'FIRE TOP', keycode: 56),
      WangKeyDef(label: '9', sublabel: 'UP-RIGHT', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', sublabel: 'FIRE LEFT', keycode: 52),
      WangKeyDef(label: '5', sublabel: 'STOP', keycode: 53),
      WangKeyDef(label: '6', sublabel: 'FIRE RIGHT', keycode: 54),
      WangKeyDef(label: 'RETURN', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'DOWN-LEFT', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'FIRE BOTTOM', keycode: 50),
      WangKeyDef(label: '3', sublabel: 'DOWN-RIGHT', keycode: 51),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'Y', sublabel: 'YES', keycode: 89),
      WangKeyDef(label: 'N', sublabel: 'NO', keycode: 78),
    ],
  ),
  WangPreset(
    id: 'breakthrough',
    label: 'Break Through',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'BREAK TH',
    instructions:
        'Break Through (B&D Fules, 1981)\n• Use your paddles to break through the bricks.',
    customKeypad: [
      WangKeyDef(label: '7', sublabel: 'LEFT 5', keycode: 55),
      WangKeyDef(label: '8', sublabel: 'STOP', keycode: 56),
      WangKeyDef(label: '9', sublabel: 'RIGHT 5', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', sublabel: 'LEFT 3', keycode: 52),
      WangKeyDef(label: '5', sublabel: 'STOP', keycode: 53),
      WangKeyDef(label: '6', sublabel: 'RIGHT 3', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'LEFT 1', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'STOP', keycode: 50),
      WangKeyDef(label: '3', sublabel: 'RIGHT 1', keycode: 51),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'B', sublabel: 'BALLS', keycode: 66),
      WangKeyDef(label: 'P', sublabel: 'PADDLE SIZE', keycode: 80),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
    ],
  ),
  WangPreset(
    id: 'alieninvaders',
    label: 'Alien Invaders',
    diskAsset: 'best_of_BD_fules.wvd',
    program: 'ALIEN',
    instructions:
        'Alien Invaders (B&D Fules, 1981)\n• Defend earth from the alien invaders.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'LEFT', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'FIRE', keycode: 50),
      WangKeyDef(label: '3', sublabel: 'RIGHT', keycode: 51),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'D', keycode: 68),
      WangKeyDef(label: 'F', keycode: 70),
    ],
  ),
  WangPreset(
    id: 'startrek',
    label: 'Star Trek',
    diskAsset: 'gamesall.wvd',
    program: 'STARTREK',
    instructions:
        'Star Trek\n• Captain the Federation star ship Enterprise.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', keycode: 50),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'BS', sublabel: 'DEL', keycode: 8),
      WangKeyDef(label: 'F', keycode: 70),
    ],
  ),
  WangPreset(
    id: 'asteroid',
    label: 'Asteroid',
    diskAsset: 'gamesall.wvd',
    program: 'ASTEROID',
    instructions:
        'Asteroid\n• Maneuver your ship through the asteroid belt.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'FORWARD', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'REVERSE', keycode: 50),
      WangKeyDef(label: '3', sublabel: 'FAST FWD', keycode: 51),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', sublabel: 'STOP', keycode: 48),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'D', keycode: 68),
      WangKeyDef(label: 'F', keycode: 70),
    ],
  ),
  WangPreset(
    id: 'hexapawn',
    label: 'Hexapawn',
    diskAsset: 'stuff.wvd',
    program: 'HEXAPAWN',
    instructions:
        'Hexapawn\n• Defeat the computer with chess moves on a 3x3 board.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', keycode: 50),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'BS', sublabel: 'DEL', keycode: 8),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: ',', keycode: 44),
      WangKeyDef(label: 'Y', sublabel: 'YES', keycode: 89),
      WangKeyDef(label: 'N', sublabel: 'NO', keycode: 78),
    ],
  ),
  WangPreset(
    id: 'aigalaga',
    label: 'Galaga',
    diskAsset: 'AI.wvd',
    program: 'AIGALAGA',
    instructions:
        'Galaga (B&D Fules, 2026, created with AI)\n• Defend against diving Bees, Butterflies, and 2-hit Boss Galagas.\n• Shoot a diving Boss carrying your captured ship to unlock dual-fighter firepower!',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', sublabel: 'START', keycode: 32, colorHex: 0xFF1E3524),
      WangKeyDef(label: '4', keycode: 52),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', keycode: 54),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'LEFT', keycode: 49, colorHex: 0xFF1E3524),
      WangKeyDef(label: '2', sublabel: 'FIRE', keycode: 50, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '3', sublabel: 'RIGHT', keycode: 51, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'A', keycode: 65),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'S', keycode: 83),
      WangKeyDef(label: 'D', keycode: 68),
      WangKeyDef(label: 'F', keycode: 70),
    ],
  ),
  WangPreset(
    id: 'd2200m',
    label: 'D2200M (3D)',
    diskAsset: 'AI.wvd',
    program: 'D2200M',
    instructions:
        'D2200M - can the Wang 2200T run Doom?... (2026, created with AI)\n• Fight through 3 levels (Hangar, Nuclear Lab, and Hell\'s Core) against Imps, Demons, and the Cyber-Baron Boss!\n• Tip: 2x or Turbo emulator speed is recommended for snappy play.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', sublabel: 'FWD', keycode: 56, colorHex: 0xFF1E3524),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', sublabel: 'START', keycode: 32, colorHex: 0xFF162838),
      WangKeyDef(label: '4', sublabel: 'TURN L', keycode: 52, colorHex: 0xFF1E3524),
      WangKeyDef(label: '5', sublabel: 'FIRE', keycode: 53, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '6', sublabel: 'TURN R', keycode: 54, colorHex: 0xFF1E3524),
      WangKeyDef(label: '-', keycode: 45),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'BACK', keycode: 50, colorHex: 0xFF1E3524),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'Q', sublabel: 'QUIT', keycode: 81, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: 'Y', sublabel: 'YES', keycode: 89),
      WangKeyDef(label: 'N', sublabel: 'NO', keycode: 78),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
    ],
  ),
  WangPreset(
    id: 'nndemo',
    label: 'NN Demo',
    diskAsset: 'AI.wvd',
    program: 'NNDEMO',
    category: PresetCategory.ai,
    instructions:
        'Neural Network Demo (NNDEMO, 2026, created with AI)\n• Interactive 5-step walkthrough of how TINYLM, AITPUZZ, and NNECT4 work: Neurons & Activations, Wang ROM MAT Matrix Math, Epochs & Backpropagation, LIVE Training on XOR, and Interactive Inference!',
    customKeypad: [
      WangKeyDef(label: 'SPACE', sublabel: 'NEXT', keycode: 32, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'ENTER', sublabel: 'NEXT', keycode: 13, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'B', sublabel: 'BACK', keycode: 66, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'Q', sublabel: 'QUIT', keycode: 81, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '1', sublabel: '0,0', keycode: 49, colorHex: 0xFF162838),
      WangKeyDef(label: '2', sublabel: '0,1', keycode: 50, colorHex: 0xFF162838),
      WangKeyDef(label: '3', sublabel: '1,0', keycode: 51, colorHex: 0xFF162838),
      WangKeyDef(label: '4', sublabel: '1,1', keycode: 52, colorHex: 0xFF162838),
      WangKeyDef(label: '5', sublabel: 'CUSTOM', keycode: 53, colorHex: 0xFF162838),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: '.', keycode: 46),
      WangKeyDef(label: ',', keycode: 44),
      WangKeyDef(label: 'T', sublabel: 'RETRAIN', keycode: 84, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'R', sublabel: 'RESTART', keycode: 82, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'BS', sublabel: 'DEL', keycode: 8),
      WangKeyDef(label: 'RUN', sublabel: 'RUN', macro: 'RUN\n', colorHex: 0xFF1E3524),
    ],
  ),
  WangPreset(
    id: 'tinylm',
    label: 'TinyLM Chatbot',
    diskAsset: 'AI.wvd',
    program: 'TINYLM',
    category: PresetCategory.ai,
    instructions:
        'TinyLM v3 (TINYLM + TINYLMW, 2026, created with AI)\n• 12-neuron generative Seq2Seq chatbot with temperature sampling, multi-turn memory, and ELIZA-style word copying.\n• Tip: runs best in 2x or Turbo speed mode for snappy responses.',
    customKeypad: [
      WangKeyDef(label: 'HI', sublabel: 'GREET', macro: 'HI\n', colorHex: 0xFF1E3524),
      WangKeyDef(label: 'WHO', sublabel: 'IDENTITY', macro: 'WHO ARE YOU?\n', colorHex: 0xFF162838),
      WangKeyDef(label: 'HOW', sublabel: 'SEQ2SEQ', macro: 'HOW DO YOU WORK?\n', colorHex: 0xFF162838),
      WangKeyDef(label: 'MORE', sublabel: 'FOLLOWUP', macro: 'MORE\n', colorHex: 0xFF1E3524),
      WangKeyDef(label: 'WANG', sublabel: '2200T', macro: 'WHAT IS WANG?\n', colorHex: 0xFF162838),
      WangKeyDef(label: 'RAM', sublabel: '32K MEM', macro: 'HOW MUCH RAM?\n', colorHex: 0xFF162838),
      WangKeyDef(label: 'MARS', sublabel: 'SPACE', macro: 'ABOUT MARS\n', colorHex: 0xFF162838),
      WangKeyDef(label: 'WHY', sublabel: 'FOLLOWUP', macro: 'WHY\n', colorHex: 0xFF1E3524),
      WangKeyDef(label: 'JOKE', sublabel: 'FUNNY', macro: 'TELL A JOKE\n', colorHex: 0xFF2B2214),
      WangKeyDef(label: '2+2', sublabel: 'MATH', macro: 'WHAT IS 2+2?\n', colorHex: 0xFF2B2214),
      WangKeyDef(label: 'PI', sublabel: '3.14', macro: 'WHAT IS PI?\n', colorHex: 0xFF2B2214),
      WangKeyDef(label: '/V', sublabel: 'VOCAB', macro: '/V\n'),
      WangKeyDef(label: '/TEMP', sublabel: 'CREATIVE', macro: '/TEMP\n', colorHex: 0xFF1E3524),
      WangKeyDef(label: '/T', sublabel: 'THOUGHT', macro: '/T\n'),
      WangKeyDef(label: '/C', sublabel: 'RESET', macro: '/C\n'),
      WangKeyDef(label: '/Q', sublabel: 'QUIT', macro: '/Q\n', colorHex: 0xFF2E1E1E),
    ],
  ),
  WangPreset(
    id: 'aitpuzz',
    label: 'AI 8-Puzzle',
    diskAsset: 'AI.wvd',
    program: 'AITPUZZ',
    category: PresetCategory.ai,
    instructions:
        'AI 8-Puzzle (AITPUZZ, 2026, created with AI)\n• Slide tiles A-H into order (A B C / D E F / G H), or let the Neural Network auto-solve it.',
    customKeypad: [
      WangKeyDef(label: '7', keycode: 55),
      WangKeyDef(label: '8', sublabel: 'UP', keycode: 56, colorHex: 0xFF1E3524),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'N', sublabel: 'NN SOLVE', keycode: 78, colorHex: 0xFF162838),
      WangKeyDef(label: '4', sublabel: 'LEFT', keycode: 52, colorHex: 0xFF1E3524),
      WangKeyDef(label: '5', keycode: 53),
      WangKeyDef(label: '6', sublabel: 'RIGHT', keycode: 54, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'P', sublabel: 'PAUSE NN', keycode: 80, colorHex: 0xFF2B2214),
      WangKeyDef(label: '1', keycode: 49),
      WangKeyDef(label: '2', sublabel: 'DOWN', keycode: 50, colorHex: 0xFF1E3524),
      WangKeyDef(label: '3', keycode: 51),
      WangKeyDef(label: 'R', sublabel: 'NEW PUZZ', keycode: 82, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'SPACE', sublabel: 'START', keycode: 32, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'F', sublabel: 'FAST NN', keycode: 70, colorHex: 0xFF162838),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: 'Q', sublabel: 'QUIT', keycode: 81, colorHex: 0xFF2E1E1E),
    ],
  ),
  WangPreset(
    id: 'nnect4',
    label: 'NN Connect 4',
    diskAsset: 'AI.wvd',
    program: 'NNECT4',
    category: PresetCategory.ai,
    instructions:
        'Neural Network Connect 4 (NNECT4, 2026, created with AI)\n• Drop pieces into columns 1-7 to get 4 in a row against the 13->6->1 neural net.',
    customKeypad: [
      WangKeyDef(label: '7', sublabel: 'COL 7', keycode: 55, colorHex: 0xFF1E3524),
      WangKeyDef(label: '8', keycode: 56),
      WangKeyDef(label: '9', keycode: 57),
      WangKeyDef(label: 'SPACE', keycode: 32),
      WangKeyDef(label: '4', sublabel: 'COL 4', keycode: 52, colorHex: 0xFF1E3524),
      WangKeyDef(label: '5', sublabel: 'COL 5', keycode: 53, colorHex: 0xFF1E3524),
      WangKeyDef(label: '6', sublabel: 'COL 6', keycode: 54, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      WangKeyDef(label: '1', sublabel: 'COL 1', keycode: 49, colorHex: 0xFF1E3524),
      WangKeyDef(label: '2', sublabel: 'COL 2', keycode: 50, colorHex: 0xFF1E3524),
      WangKeyDef(label: '3', sublabel: 'COL 3', keycode: 51, colorHex: 0xFF1E3524),
      WangKeyDef(label: 'Q', sublabel: 'QUIT', keycode: 81, colorHex: 0xFF2E1E1E),
      WangKeyDef(label: '0', keycode: 48),
      WangKeyDef(label: '1', sublabel: 'YOU FIRST', keycode: 49, colorHex: 0xFF162838),
      WangKeyDef(label: '2', sublabel: 'WANG FIRST', keycode: 50, colorHex: 0xFF2B2214),
      WangKeyDef(label: 'RUN', sublabel: 'RESTART', macro: 'RUN\n', colorHex: 0xFF1E3524),
    ],
  ),
];

List<List<WangKeyDef>> defaultKeyBanks() => [
      // Bank 0: GAME (Default game controls)
      [
        WangKeyDef(label: '7', keycode: 55),
        WangKeyDef(label: '8', sublabel: 'UP', keycode: 56),
        WangKeyDef(label: '9', keycode: 57),
        WangKeyDef(label: 'SPACE', sublabel: 'ACTION', keycode: 32),
        WangKeyDef(label: '4', sublabel: 'LEFT', keycode: 52),
        WangKeyDef(label: '5', sublabel: 'ACTION', keycode: 53),
        WangKeyDef(label: '6', sublabel: 'RIGHT', keycode: 54),
        WangKeyDef(label: 'S', keycode: 83),
        WangKeyDef(label: '1', keycode: 49),
        WangKeyDef(label: '2', sublabel: 'DOWN', keycode: 50),
        WangKeyDef(label: '3', keycode: 51),
        WangKeyDef(label: 'D', keycode: 68),
        WangKeyDef(label: '0', keycode: 48),
        WangKeyDef(label: 'F', keycode: 70),
        WangKeyDef(label: 'H', keycode: 72),
        WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13),
      ],
      // Bank 1: NUMPAD (Consistent number pad)
      [
        WangKeyDef(label: '7', keycode: 55),
        WangKeyDef(label: '8', keycode: 56),
        WangKeyDef(label: '9', keycode: 57),
        WangKeyDef(label: '+', keycode: 43),
        WangKeyDef(label: '4', keycode: 52),
        WangKeyDef(label: '5', keycode: 53),
        WangKeyDef(label: '6', keycode: 54),
        WangKeyDef(label: '-', keycode: 45),
        WangKeyDef(label: '1', keycode: 49),
        WangKeyDef(label: '2', keycode: 50),
        WangKeyDef(label: '3', keycode: 51),
        WangKeyDef(label: '*', keycode: 42),
        WangKeyDef(label: '0', keycode: 48),
        WangKeyDef(label: '.', keycode: 46),
        WangKeyDef(label: '/', keycode: 47),
        WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13, colorHex: 0xFF1E3524),
      ],
      // Bank 2: BASIC / SYS
      [
        WangKeyDef(label: 'RUN (exec)', macro: 'RUN\n', colorHex: 0xFF1E3524),
        WangKeyDef(label: 'LIST (exec)', macro: 'LIST\n'),
        WangKeyDef(label: 'LIST DC F (exec)', macro: 'LIST DC F\n'),
        WangKeyDef(label: 'CLEAR (exec)', macro: 'CLEAR\n', colorHex: 0xFF2E1E1E),
        WangKeyDef(label: 'LOAD DC F', macro: 'LOAD DC F "'),
        WangKeyDef(label: 'SAVE DC F', macro: 'SAVE DC F "'),
        WangKeyDef(label: 'PRINT', macro: 'PRINT '),
        WangKeyDef(label: 'EDIT', sublabel: '0xF0', keycode: 0xF0, colorHex: 0xFF162838),
        WangKeyDef(label: 'CLEAR', keycode: 0x81),
        WangKeyDef(label: 'RUN', keycode: 0x82),
        WangKeyDef(label: 'RENUMBER', keycode: 0x83),
        WangKeyDef(label: 'CONTINUE', keycode: 0x84),
        WangKeyDef(label: 'HALT', sublabel: 'STEP', keycode: 0x0200, colorHex: 0xFF2B2214),
        WangKeyDef(label: 'RESET', sublabel: 'SOFT', keycode: 0x0201, colorHex: 0xFF2E1E1E),
        WangKeyDef(label: 'BS', sublabel: 'DEL', keycode: 8),
        WangKeyDef(label: 'RETURN', sublabel: 'ENTER', keycode: 13, colorHex: 0xFF1E3524),
      ],
      // Bank 3: CUSTOM 4x4
      List.generate(
        16,
        (i) => WangKeyDef(
          label: i == 15 ? 'RETURN' : 'CUSTOM ${i + 1}',
          sublabel: 'HOLD TO EDIT',
          keycode: i == 15 ? 13 : 32,
          colorHex: i == 15 ? 0xFF1E3524 : 0xFF191D24,
        ),
      ),
    ];


class WangEmuApp extends StatelessWidget {
  final bool showQuickLaunchOnStart;

  const WangEmuApp({super.key, this.showQuickLaunchOnStart = true});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emu 2200T',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0C0F0C),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF00FF66), secondary: Color(0xFF00B84A)),
      ),
      home: EmulatorScreen(showQuickLaunchOnStart: showQuickLaunchOnStart),
    );
  }
}

class EmulatorScreen extends StatefulWidget {
  final bool showQuickLaunchOnStart;

  const EmulatorScreen({super.key, this.showQuickLaunchOnStart = true});

  @override
  State<EmulatorScreen> createState() => _EmulatorScreenState();
}

class _EmulatorScreenState extends State<EmulatorScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const MethodChannel _bellChannel = MethodChannel('wangemu/bell');

  final WangFfi _ffi = WangFfi.instance;
  late final Ticker _ticker;
  late Uint8List _chargen;
  CrtSnapshot _snapshot = CrtSnapshot(cols: 64, rows: 16, cursX: 0, cursY: 0, dingCount: 0, buffer: Uint8List(64 * 16));

  int _speedMode = 0; // 0 = 1x, 1 = 2x, 2 = Turbo
  bool _isFeeding = false;
  String _statusText = 'Wang 2200T Ready';
  String? _presetInstructions;
  String _driveFLabel = 'Empty';
  String _driveRLabel = 'Empty';
  int _lastDingCount = 0;

  int _selectedBank = 0;
  int _gameCycleIndex = 0;
  late final PageController _pageController;
  final GlobalKey _pageViewKey = GlobalKey();
  final List<String> _bankNames = ['GAME', 'NUMPAD', 'BASIC / SYS', 'CUSTOM'];
  List<List<WangKeyDef>> _banks = defaultKeyBanks();

  String _getGameButtonText() {
    if (_gameCycleIndex == 0) return 'GAME';
    if (_gameCycleIndex > 0 && _gameCycleIndex <= kPresets.length) {
      final label = kPresets[_gameCycleIndex - 1].label;
      if (label == 'Adventure') return 'ADVENTURE';
      if (label == 'Sky Dive') return 'SKY DIVE';
      if (label == 'Depth Charge') return 'DEPTH CHG';
      if (label == 'TinyLM Chatbot') return 'TINYLM';
      return label.toUpperCase();
    }
    return 'GAME';
  }

  final TextEditingController _kbdController = TextEditingController();
  final FocusNode _kbdFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _selectedBank);
    _ffi.ensureInitialized();
    _chargen = _ffi.getChargenRom();
    _lastDingCount = _ffi.getCrtSnapshot().dingCount;
    _loadSavedBanks();
    _ticker = createTicker((_) {
      _ffi.step(16);
      final snap = _ffi.getCrtSnapshot();
      if (snap.dingCount != _lastDingCount) {
        _lastDingCount = snap.dingCount;
        _playBell();
      }
      if (mounted) setState(() => _snapshot = snap);
    });
    _ticker.start();
    if (widget.showQuickLaunchOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openQuickLaunchSheet();
      });
    }
  }

  void _playBell() {
    if (Platform.isAndroid || Platform.isIOS) {
      _bellChannel.invokeMethod<void>('playBell').catchError((_) {});
    } else {
      SystemSound.play(SystemSoundType.alert);
    }
    HapticFeedback.mediumImpact();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (_ticker.isTicking) _ticker.stop();
    } else if (state == AppLifecycleState.resumed) {
      if (!_ticker.isTicking) _ticker.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _pageController.dispose();
    _kbdController.dispose();
    _kbdFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedBanks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('wang_key_banks_v2');
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded.map((bank) => (bank as List<dynamic>).map((item) => WangKeyDef.fromJson(item as Map<String, dynamic>)).toList()).toList();
      if (loaded.length == 4 && loaded.every((b) => b.length == 16)) setState(() => _banks = loaded);
    } catch (_) {}
  }

  Future<void> _saveBanks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wang_key_banks_v2', jsonEncode(_banks.map((b) => b.map((k) => k.toJson()).toList()).toList()));
  }

  Future<void> _feedText(String text) async {
    if (_isFeeding || text.isEmpty) return;
    _isFeeding = true;
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    for (int i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (ch == '\n') {
        _ffi.sendKeystroke(13);
        await Future.delayed(const Duration(milliseconds: 150));
      } else {
        final code = ch.codeUnitAt(0);
        if (code >= 32 && code <= 126) {
          _ffi.sendKeystroke(code);
          await Future.delayed(const Duration(milliseconds: 35));
        }
      }
    }
    _isFeeding = false;
  }

  void _pressKeyDef(WangKeyDef key) {
    HapticFeedback.lightImpact();
    if (key.macro != null && key.macro!.isNotEmpty) {
      _feedText(key.macro!);
    } else if (key.keycode != null) {
      _ffi.sendKeystroke(key.keycode!);
    }
  }

  String _assetSignature(Uint8List bytes) {
    int hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${bytes.length}:${hash.toRadixString(16)}';
  }

  Future<bool> _mountBundledAsset(int drive, String assetName) async {
    final dir = await getApplicationDocumentsDirectory();
    final diskFile = File('${dir.path}/$assetName');
    final exists = await diskFile.exists();
    if (!exists || assetName != 'blank.wvd') {
      final byteData = await rootBundle.load('assets/disks/$assetName');
      final bytes = byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      final sig = _assetSignature(bytes);
      final prefs = await SharedPreferences.getInstance();
      final sigKey = 'bundled_disk_sig_$assetName';
      final savedSig = prefs.getString(sigKey);
      if (!exists || savedSig != sig) {
        if (_driveFLabel == assetName) _ffi.ejectDisk(0);
        if (_driveRLabel == assetName) _ffi.ejectDisk(1);
        await diskFile.writeAsBytes(bytes, flush: true);
        await prefs.setString(sigKey, sig);
      }
    }
    final ok = _ffi.mountDisk(drive, diskFile.path);
    if (ok) {
      setState(() {
        if (drive == 0) _driveFLabel = assetName;
        if (drive == 1) _driveRLabel = assetName;
        _statusText = 'Mounted $assetName in Drive ${drive == 0 ? "F" : "R"}';
      });
    }
    return ok;
  }

  Future<void> _pickExternalDisk(int drive) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || files.first.path == null) return;
    final path = files.first.path!;
    final name = files.first.name;
    final ok = _ffi.mountDisk(drive, path);
    setState(() {
      if (ok) {
        if (drive == 0) _driveFLabel = name;
        if (drive == 1) _driveRLabel = name;
        _statusText = 'Mounted $name in Drive ${drive == 0 ? "F" : "R"}';
      } else {
        _statusText = 'Failed to mount $name';
      }
    });
  }

  Future<bool> _waitForPrompt({int timeoutMs = 12000}) async {
    final start = DateTime.now().millisecondsSinceEpoch;
    while (DateTime.now().millisecondsSinceEpoch - start < timeoutMs) {
      final lines = _snapshot.extractScreenText().split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
      final last = lines.isNotEmpty ? lines.last : '';
      if (last == 'READY' || last == ':') return true;
      await Future.delayed(const Duration(milliseconds: 60));
    }
    return false;
  }

  Future<void> _launchPreset(WangPreset preset) async {
    if (_isFeeding) return;
    final pIdx = kPresets.indexWhere((p) => p.id == preset.id);
    if (pIdx >= 0) {
      _gameCycleIndex = pIdx + 1;
    }
    setState(() {
      _presetInstructions = preset.instructions;
      if (preset.customKeypad != null) {
        _banks[0] = List.from(preset.customKeypad!);
        _selectedBank = 0;
        _pageController.animateToPage(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
      _statusText = 'Cold booting for ${preset.label}...';
    });
    _ffi.triggerReset(hardReset: true);
    await Future.delayed(const Duration(milliseconds: 250));
    await _waitForPrompt();
    try {
      if (!await _mountBundledAsset(0, preset.diskAsset)) return;
      setState(() => _statusText = 'Loading ${preset.program}...');
      await _feedText('LOAD DC F "${preset.program}"\n');
      await Future.delayed(const Duration(milliseconds: 150));
      if (await _waitForPrompt()) {
        await _feedText('RUN\n');
        setState(() => _statusText = 'Running ${preset.label}');
      }
    } catch (_) {
      setState(() => _statusText = 'Error loading ${preset.diskAsset}');
    }
  }

  Widget _buildPresetGrid(
    BuildContext ctx,
    List<WangPreset> presets, {
    required int? activeIndex,
    required void Function(WangPreset preset) onSelect,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        mainAxisExtent: 54,
      ),
      itemCount: presets.length,
      itemBuilder: (ctx, i) {
        final preset = presets[i];
        final pIdx = kPresets.indexOf(preset);
        final isActive = activeIndex != null && activeIndex == pIdx + 1;
        return Material(
          color: isActive ? const Color(0xFF173822) : const Color(0xFF171E17),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              Navigator.pop(ctx);
              onSelect(preset);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isActive ? const Color(0xFF00FF66) : const Color(0xFF28422C),
                  width: isActive ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    preset.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF00FF66),
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${preset.program} • ${preset.diskAsset}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF77AA77),
                      fontFamily: 'monospace',
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openQuickLaunchSheet() {
    final aiPresets = kPresets.where((p) => p.category == PresetCategory.ai).toList();
    final classicPresets = kPresets.where((p) => p.category == PresetCategory.classic).toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121812),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E4A32),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'QUICK LAUNCH',
                            style: TextStyle(
                              color: Color(0xFF00FF66),
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Cold boots, mounts disk, loads & runs program',
                            style: TextStyle(color: Color(0xFF77AA77), fontFamily: 'monospace', fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close to BASIC',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, color: Color(0xFF77AA77), size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AI PROGRAMS',
                          style: TextStyle(
                            color: Color(0xFF98FFB0),
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _buildPresetGrid(
                          ctx,
                          aiPresets,
                          activeIndex: _gameCycleIndex,
                          onSelect: (preset) => _launchPreset(preset),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'CLASSIC GAMES',
                          style: TextStyle(
                            color: Color(0xFF98FFB0),
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _buildPresetGrid(
                          ctx,
                          classicPresets,
                          activeIndex: _gameCycleIndex,
                          onSelect: (preset) => _launchPreset(preset),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openKeypadPickerSheet() {
    final aiPresets = kPresets.where((p) => p.category == PresetCategory.ai).toList();
    final classicPresets = kPresets.where((p) => p.category == PresetCategory.classic).toList();

    Future<void> selectPresetKeypad(WangPreset preset) async {
      final pIdx = kPresets.indexOf(preset);
      setState(() {
        _gameCycleIndex = pIdx + 1;
        if (preset.customKeypad != null) {
          _banks[0] = List.from(preset.customKeypad!);
        }
        _selectedBank = 0;
        _statusText = 'Game Keypad: ${preset.label}';
      });
      if (_pageController.hasClients) {
        _pageController.animateToPage(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
      await _saveBanks();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121812),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E4A32),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Text(
                  'SELECT GAME KEYPAD',
                  style: TextStyle(
                    color: Color(0xFF00FF66),
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Switch Bank 1 keypad without rebooting',
                  style: TextStyle(color: Color(0xFF77AA77), fontFamily: 'monospace', fontSize: 11),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _gameCycleIndex == 0 ? const Color(0xFF173822) : const Color(0xFF171E17),
                              side: BorderSide(
                                color: _gameCycleIndex == 0 ? const Color(0xFF00FF66) : const Color(0xFF28422C),
                                width: _gameCycleIndex == 0 ? 1.5 : 1,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              setState(() {
                                _gameCycleIndex = 0;
                                _banks[0] = defaultKeyBanks()[0];
                                _selectedBank = 0;
                                _statusText = 'Default Game Keypad';
                              });
                              if (_pageController.hasClients) {
                                _pageController.animateToPage(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
                              }
                              await _saveBanks();
                            },
                            child: const Text(
                              'DEFAULT GAME KEYPAD',
                              style: TextStyle(
                                color: Color(0xFF00FF66),
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'AI PROGRAMS',
                          style: TextStyle(
                            color: Color(0xFF98FFB0),
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _buildPresetGrid(
                          ctx,
                          aiPresets,
                          activeIndex: _gameCycleIndex,
                          onSelect: selectPresetKeypad,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'CLASSIC GAMES',
                          style: TextStyle(
                            color: Color(0xFF98FFB0),
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _buildPresetGrid(
                          ctx,
                          classicPresets,
                          activeIndex: _gameCycleIndex,
                          onSelect: selectPresetKeypad,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDiskSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF121812),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('VIRTUAL FLOPPY DRIVES (.WVD)', style: TextStyle(color: Color(0xFF00FF66), fontFamily: 'monospace', fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            for (final drive in <int>[0, 1]) ...[
              Text('Drive ${drive == 0 ? "F (0)" : "R (1)"}: ${drive == 0 ? _driveFLabel : _driveRLabel}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    hint: const Text('Mount Bundled Disk...'),
                    items: kBundledDisks.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                    onChanged: (val) async { if (val != null) { Navigator.pop(ctx); await _mountBundledAsset(drive, val); } },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: () async { Navigator.pop(ctx); await _pickExternalDisk(drive); }, child: const Text('FILE')),
                IconButton(
                  icon: const Icon(Icons.eject, color: Colors.redAccent),
                  onPressed: () {
                    _ffi.ejectDisk(drive);
                    setState(() {
                      if (drive == 0) _driveFLabel = 'Empty';
                      if (drive == 1) _driveRLabel = 'Empty';
                      _statusText = 'Ejected Drive ${drive == 0 ? "F" : "R"}';
                    });
                    Navigator.pop(ctx);
                  },
                ),
              ]),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editKeyDialog(int keyIdx) async {
    final bankIdx = _selectedBank;
    final current = _banks[bankIdx][keyIdx];
    final labelCtrl = TextEditingController(text: current.label);
    final subCtrl = TextEditingController(text: current.sublabel);
    final macroCtrl = TextEditingController(text: current.macro ?? '');
    int? selectedKeycode = current.keycode;
    int selectedColor = current.colorHex;
    bool isMacro = current.macro != null && current.macro!.isNotEmpty;

    final specialChoices = <MapEntry<String, int>>[
      const MapEntry('RETURN (13)', 13), const MapEntry('BACKSPACE (8)', 8), const MapEntry('SPACE (32)', 32),
      const MapEntry('EDIT (0xF0)', 0xF0), const MapEntry('HALT / STEP (0x0200)', 0x0200), const MapEntry('SOFT RESET (0x0201)', 0x0201),
      const MapEntry('UP ARROW (0x81)', 0x81), const MapEntry('DOWN ARROW (0x82)', 0x82),
      const MapEntry('LEFT ARROW (0x83)', 0x83), const MapEntry('RIGHT ARROW (0x84)', 0x84),
      ...List.generate(32, (i) {
        String name = 'SF$i';
        if (i == 8) name = 'SF8 (ERASE)';
        else if (i == 9) name = 'SF9 (DELETE)';
        else if (i == 10) name = 'SF10 (INSERT)';
        else if (i == 11) name = 'SF11 (---->)';
        else if (i == 12) name = 'SF12 (->)';
        else if (i == 13) name = 'SF13 (<-)';
        else if (i == 14) name = 'SF14 (<----)';
        else if (i == 15) name = 'SF15 (RCL)';
        return MapEntry('$name (0x${(0x0100 + i).toRadixString(16).toUpperCase()})', 0x0100 + i);
      }),
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF141A14),
          title: Text('Customize Key #${keyIdx + 1}', style: const TextStyle(color: Color(0xFF00FF66), fontFamily: 'monospace')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Key Label')),
              TextField(controller: subCtrl, decoration: const InputDecoration(labelText: 'Sub-label')),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: kKeyColors.map((hex) => GestureDetector(
                  onTap: () => setDlgState(() => selectedColor = hex),
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(color: Color(hex), shape: BoxShape.circle, border: Border.all(color: selectedColor == hex ? const Color(0xFF00FF66) : Colors.white24, width: selectedColor == hex ? 2.5 : 1)),
                  ),
                )).toList(),
              ),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Send Text / Command Macro'), value: isMacro, onChanged: (val) => setDlgState(() => isMacro = val)),
              if (isMacro)
                TextField(controller: macroCtrl, decoration: const InputDecoration(labelText: 'Macro Text (use \\n for Enter)'))
              else
                DropdownButtonFormField<int>(
                  initialValue: specialChoices.any((e) => e.value == selectedKeycode) ? selectedKeycode : null,
                  hint: Text('Code: ${selectedKeycode ?? "Pick"}'),
                  items: specialChoices.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
                  onChanged: (v) => setDlgState(() => selectedKeycode = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL')),
            FilledButton(
              onPressed: () {
                final rawMacro = macroCtrl.text.replaceAll(r'\n', '\n');
                final newLabel = labelCtrl.text.trim().isEmpty ? (isMacro ? 'MACRO' : '?') : labelCtrl.text.trim();
                int? finalCode = selectedKeycode;
                if (!isMacro && finalCode == null && newLabel.length == 1) finalCode = newLabel.toUpperCase().codeUnitAt(0);
                setState(() {
                  _banks[bankIdx][keyIdx] = WangKeyDef(label: newLabel, sublabel: subCtrl.text.trim(), keycode: isMacro ? null : (finalCode ?? 32), macro: isMacro ? rawMacro : null, colorHex: selectedColor);
                  _selectedBank = bankIdx;
                });
                if (_pageController.hasClients) {
                  _pageController.jumpToPage(bankIdx);
                }
                _saveBanks();
                Navigator.pop(ctx);
              },
              child: const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCrtPane() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WangCrtWidget(snapshot: _snapshot, chargen: _chargen),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(_statusText, style: const TextStyle(color: Color(0xFF77AA77), fontFamily: 'monospace', fontSize: 12), overflow: TextOverflow.ellipsis)),
              const Text('Hold GAME/key • Swipe banks', style: TextStyle(color: Color(0xFF557755), fontFamily: 'monospace', fontSize: 11)),
            ],
          ),
        ),
        if (_presetInstructions != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
            decoration: BoxDecoration(color: const Color(0xFF071409), border: Border.all(color: const Color(0xFF1E592C)), borderRadius: BorderRadius.circular(6)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(_presetInstructions!, style: const TextStyle(color: Color(0xFF98FFB0), fontFamily: 'monospace', fontSize: 11)),
                ),
                InkWell(
                  onTap: () => setState(() => _presetInstructions = null),
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 14, color: Color(0xFF77AA77)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildKeypadPane() {
    return Column(
      children: [
        Row(
          children: List.generate(_bankNames.length, (i) {
            final active = _selectedBank == i;
            final buttonText = (i == 0) ? _getGameButtonText() : _bankNames[i];
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    backgroundColor: active ? const Color(0xFF153822) : const Color(0xFF111511),
                    side: BorderSide(color: active ? const Color(0xFF00FF66) : const Color(0xFF2B3A2B)),
                  ),
                  onLongPress: i == 0 ? _openKeypadPickerSheet : null,
                  onPressed: () async {
                    if (i == 0) {
                      if (_selectedBank != 0) {
                        setState(() => _selectedBank = 0);
                        _pageController.animateToPage(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
                      } else {
                        _gameCycleIndex = (_gameCycleIndex + 1) % (kPresets.length + 1);
                        if (_gameCycleIndex == 0) {
                          setState(() {
                            _banks[0] = defaultKeyBanks()[0];
                            _statusText = 'Default Game Keypad';
                          });
                          await _saveBanks();
                        } else {
                          final preset = kPresets[_gameCycleIndex - 1];
                          setState(() {
                            if (preset.customKeypad != null) {
                              _banks[0] = List.from(preset.customKeypad!);
                            }
                            _statusText = 'Game Keypad: ${preset.label}';
                          });
                          await _saveBanks();
                        }
                      }
                    } else {
                      setState(() => _selectedBank = i);
                      _pageController.animateToPage(i, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
                    }
                  },
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      buttonText,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: active ? const Color(0xFF00FF66) : const Color(0xFF88AA88),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: PageView.builder(
            key: _pageViewKey,
            controller: _pageController,
            itemCount: _banks.length,
            onPageChanged: (idx) => setState(() => _selectedBank = idx),
            itemBuilder: (ctx, bankIdx) {
              final bankKeys = _banks[bankIdx];
              return LayoutBuilder(
                builder: (ctx, constraints) {
                  const sp = 6.0;
                  final w = (constraints.maxWidth - sp * 3) / 4;
                  final h = (constraints.maxHeight - sp * 3) / 4;
                  final ratio = (h > 10) ? (w / h) : 1.35;
                  return GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: sp, mainAxisSpacing: sp, childAspectRatio: ratio),
                    itemCount: 16,
                    itemBuilder: (ctx, idx) {
                      final key = bankKeys[idx];
                      return Material(
                        color: Color(key.colorHex),
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _pressKeyDef(key),
                          onLongPress: () => _editKeyDialog(idx),
                          child: Container(
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF00FF66).withValues(alpha: 0.35))),
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FittedBox(fit: BoxFit.scaleDown, child: Text(key.label, style: const TextStyle(color: Color(0xFF00FF66), fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 16))),
                                if (key.sublabel.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  FittedBox(fit: BoxFit.scaleDown, child: Text(key.sublabel, style: const TextStyle(color: Color(0xFF77BB88), fontFamily: 'monospace', fontSize: 9))),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape;
    final isKeyboardOpen = mediaQuery.viewInsets.bottom > 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E140E),
        titleSpacing: 12,
        title: const Text('EMU 2200T', style: TextStyle(color: Color(0xFF00FF66), fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Center(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFF153822),
                  side: const BorderSide(color: Color(0xFF00FF66)),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: _openQuickLaunchSheet,
                child: const Text(
                  'LAUNCH',
                  style: TextStyle(
                    color: Color(0xFF00FF66),
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
          IconButton(tooltip: 'Floppy Drives (.wvd)', visualDensity: VisualDensity.compact, icon: const Icon(Icons.save, color: Color(0xFF00FF66)), onPressed: _openDiskSheet),
          IconButton(
            tooltip: 'System Keyboard',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.keyboard, color: Color(0xFF00FF66)),
            onPressed: () {
              _kbdFocus.unfocus();
              Future.microtask(() {
                if (!mounted) return;
                FocusScope.of(context).requestFocus(_kbdFocus);
                SystemChannels.textInput.invokeMethod('TextInput.show');
              });
            },
          ),
          IconButton(
            tooltip: _speedMode == 0 ? '1x Realtime' : (_speedMode == 1 ? '2x Speed' : 'Turbo ON'),
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.bolt, color: _speedMode > 0 ? const Color(0xFF00FF66) : Colors.grey),
            onPressed: () {
              setState(() {
                _speedMode = (_speedMode + 1) % 3;
                _ffi.setSpeedMode(_speedMode);
                _statusText = _speedMode == 0 ? '1x Realtime Speed' : (_speedMode == 1 ? '2x Speed' : 'Turbo Speed ON');
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Color(0xFF00FF66)),
            tooltip: 'Menu',
            onSelected: (val) async {
              if (val == 'cold_reset') {
                _ffi.triggerReset(hardReset: true);
                setState(() { _presetInstructions = null; _statusText = 'Cold Rebooted'; });
              } else if (val == 'copy_crt') {
                await Clipboard.setData(ClipboardData(text: _snapshot.extractScreenText()));
                if (mounted) setState(() => _statusText = 'Copied CRT text');
              } else if (val == 'paste_text') {
                if (_isFeeding) {
                  if (mounted) setState(() => _statusText = 'Already typing...');
                  return;
                }
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                final text = data?.text;
                if (text == null || text.isEmpty) {
                  if (mounted) setState(() => _statusText = 'Clipboard is empty');
                  return;
                }
                if (mounted) setState(() => _statusText = 'Pasting text...');
                await _feedText(text);
                if (mounted) setState(() => _statusText = 'Paste complete');
              } else if (val == 'reset_keys') {
                setState(() {
                  _banks = defaultKeyBanks();
                  _gameCycleIndex = 0;
                });
                await _saveBanks();
                setState(() => _statusText = 'Keypad reset to defaults');
              } else if (val == 'about') {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: const Color(0xFF121812),
                    title: const Text('About Emu2200T', style: TextStyle(color: Color(0xFF00FF66), fontFamily: 'monospace')),
                    content: const SingleChildScrollView(
                      child: Text(
                        'Core Emulator Attribution:\nBuilt on wangemu, the 2200 Computer Emulator created by Jim Battle (wang2200.org), with contributions by Paul Heller.\n\n'
                        'License:\nOriginal emulator core and character ROM bitmaps are released under the MIT License (Copyright © 2019 Jim Battle). All original copyright and license notices are preserved in the repository.\n\n'
                        'AI Disclosure:\nThe Flutter mobile wrapper, Dart FFI bridge, CRT renderer, customizable 4×4 keypad, and virtual disk interface were created with the assistance of AI.\n\n'
                        'App created by:\nB&D Fules, 2026.',
                        style: TextStyle(fontSize: 13, height: 1.45),
                      ),
                    ),
                    actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('CLOSE'))],
                  ),
                );
              }
            },
            itemBuilder: (ctx) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'copy_crt', child: Text('Copy CRT Text')),
              PopupMenuItem<String>(value: 'paste_text', child: Text('Paste Text')),
              PopupMenuItem<String>(value: 'cold_reset', child: Text('Cold Reboot')),
              PopupMenuItem<String>(value: 'reset_keys', child: Text('Reset 4×4 Keypad')),
              PopupMenuDivider(),
              PopupMenuItem<String>(value: 'about', child: Text('About')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            children: [
              SizedBox(
                height: 0,
                width: 0,
                child: TextField(
                  controller: _kbdController,
                  focusNode: _kbdFocus,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (val) {
                    if (val.isEmpty) return;
                    final code = val.characters.last.toUpperCase().codeUnitAt(0);
                    if (code >= 32 && code <= 126) _ffi.sendKeystroke(code);
                    _kbdController.clear();
                  },
                  onSubmitted: (String value) {
                    _ffi.sendKeystroke(13);
                    _kbdFocus.requestFocus();
                  },
                ),
              ),
              Expanded(
                child: isLandscape
                    ? Row(children: [
                        Expanded(flex: 11, child: SingleChildScrollView(child: _buildCrtPane())),
                        const SizedBox(width: 10),
                        Expanded(flex: 9, child: _buildKeypadPane()),
                      ])
                    : (isKeyboardOpen
                        ? SingleChildScrollView(
                            child: Column(
                              children: [
                                _buildCrtPane(),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 260,
                                  child: _buildKeypadPane(),
                                ),
                              ],
                            ),
                          )
                        : Column(children: [
                            _buildCrtPane(),
                            Expanded(child: _buildKeypadPane()),
                          ])),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
