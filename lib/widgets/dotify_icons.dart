import 'package:flutter/widgets.dart';

/// Authentic Dotify Mobile icon glyphs directly from Dotify.apk:
/// - `DotifySolarLinear` (`yw.ttf`, 169 glyphs)
/// - `DotifySolarBold` (`D0.ttf`, 29 glyphs)
/// Replaces all Material `Icons.*` so every single icon matches Dotify Mobile 1:1.
class DotifyIcons {
  DotifyIcons._();

  static const String _lin = 'DotifySolarLinear';
  static const String _bold = 'DotifySolarBold';

  // --- Linear (yw.ttf) ---
  static const IconData add = IconData(0xE004, fontFamily: _lin);
  static const IconData chevronDown = IconData(0xE022, fontFamily: _lin);
  static const IconData chevronLeft = IconData(0xE023, fontFamily: _lin);
  static const IconData chevronRight = IconData(0xE024, fontFamily: _lin);
  static const IconData arrowDown = IconData(0xE031, fontFamily: _lin);
  static const IconData bolt = IconData(0xE07B, fontFamily: _lin);
  static const IconData box = IconData(0xE092, fontFamily: _lin);
  static const IconData cube = IconData(0xE093, fontFamily: _lin);
  static const IconData appearance = IconData(0xE0AB, fontFamily: _lin);
  static const IconData checkCircle = IconData(0xE0EA, fontFamily: _lin);
  static const IconData check = IconData(0xE0EB, fontFamily: _lin);
  static const IconData closeCircle = IconData(0xE106, fontFamily: _lin);
  static const IconData close = IconData(0xE107, fontFamily: _lin);
  static const IconData cursor = IconData(0xE146, fontFamily: _lin);
  static const IconData database = IconData(0xE14C, fontFamily: _lin);
  static const IconData fileDoc = IconData(0xE15D, fontFamily: _lin);
  static const IconData download = IconData(0xE169, fontFamily: _lin);
  static const IconData filterFunnel = IconData(0xE19E, fontFamily: _lin);
  static const IconData folder = IconData(0xE1AE, fontFamily: _lin);
  static const IconData image = IconData(0xE1CC, fontFamily: _lin);
  static const IconData globe = IconData(0xE1DE, fontFamily: _lin);
  static const IconData listMenu = IconData(0xE1E8, fontFamily: _lin);
  static const IconData headphones = IconData(0xE1F4, fontFamily: _lin);
  static const IconData heart = IconData(0xE1FB, fontFamily: _lin);
  static const IconData history = IconData(0xE20A, fontFamily: _lin);
  static const IconData home = IconData(0xE20B, fontFamily: _lin);
  static const IconData infinity = IconData(0xE224, fontFamily: _lin);
  static const IconData layers = IconData(0xE239, fontFamily: _lin);
  static const IconData link = IconData(0xE246, fontFamily: _lin);
  static const IconData playlistAdd = IconData(0xE24C, fontFamily: _lin);
  static const IconData filterLines = IconData(0xE258, fontFamily: _lin);
  static const IconData search = IconData(0xE272, fontFamily: _lin);
  static const IconData mic = IconData(0xE29D, fontFamily: _lin);
  static const IconData moon = IconData(0xE2B7, fontFamily: _lin);
  static const IconData moonStars = IconData(0xE2B9, fontFamily: _lin);
  static const IconData musicNote = IconData(0xE2C3, fontFamily: _lin);
  static const IconData musicNotes = IconData(0xE2C9, fontFamily: _lin);
  static const IconData palette = IconData(0xE2DF, fontFamily: _lin);
  static const IconData edit = IconData(0xE2F1, fontFamily: _lin);
  static const IconData playOutline = IconData(0xE311, fontFamily: _lin);
  static const IconData queueList = IconData(0xE318, fontFamily: _lin);
  static const IconData repeat = IconData(0xE34B, fontFamily: _lin);
  static const IconData repeatOne = IconData(0xE34C, fontFamily: _lin);
  static const IconData refresh = IconData(0xE351, fontFamily: _lin);
  static const IconData proxyRoute = IconData(0xE37C, fontFamily: _lin);
  static const IconData server = IconData(0xE39E, fontFamily: _lin);
  static const IconData settings = IconData(0xE3A4, fontFamily: _lin);
  static const IconData shuffle = IconData(0xE3B9, fontFamily: _lin);
  static const IconData phone = IconData(0xE3DC, fontFamily: _lin);
  static const IconData sortVertical = IconData(0xE3EF, fontFamily: _lin);
  static const IconData waveform = IconData(0xE3F1, fontFamily: _lin);
  static const IconData crossfade = IconData(0xE475, fontFamily: _lin);
  static const IconData trash = IconData(0xE47E, fontFamily: _lin);
  static const IconData slidersH = IconData(0xE483, fontFamily: _lin);
  static const IconData eqVertical = IconData(0xE484, fontFamily: _lin);
  static const IconData volume = IconData(0xE4D1, fontFamily: _lin);
  static const IconData playerGrid = IconData(0xE4F2, fontFamily: _lin);
  static const IconData miniPlayer = IconData(0xE4FB, fontFamily: _lin);

  // --- Bold (D0.ttf) ---
  static const IconData heartBold = IconData(0xE200, fontFamily: _bold);
  static const IconData moreDotsBold = IconData(0xE29E, fontFamily: _bold);
  static const IconData moonBold = IconData(0xE2BD, fontFamily: _bold);
  static const IconData pauseBold = IconData(0xE2F3, fontFamily: _bold);
  static const IconData playBold = IconData(0xE316, fontFamily: _bold);
  static const IconData skipNextBold = IconData(0xE3D0, fontFamily: _bold);
  static const IconData skipPrevBold = IconData(0xE3D1, fontFamily: _bold);
  static const IconData eqBold = IconData(0xE48D, fontFamily: _bold);
  static const IconData verifiedBold = IconData(0xE4C5, fontFamily: _bold);
}
