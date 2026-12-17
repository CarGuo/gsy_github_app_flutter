import 'package:markdown/markdown.dart' show emojis;

/// 保留旧版使用的别名和表情变体，其余短码由 markdown 的 GitHub 词典解析。
const Map<String, String> emojiShortcodeMap = {
  ':island:': '🏝️',
  ':beach:': '🏖️',
  ':clock:': '🕑',
  ':octocat:': '🐙', // GitHub 专用图片，沿用原来的 Unicode 近似图案。
  ':thermometer:': '🌡️',
  ':spiral_calendar:': '🗓️',
  ':gear:': '⚙️',
  ':ballot_box:': '🗳️',
};

/// 2026-12-17 #950：只解析完整的表情短码，保留未知别名、原生表情和普通文本。
String? resolveEmojiShortcode(String? shortcode) {
  if (shortcode == null || shortcode.isEmpty) return null;
  if (shortcode.length < 3 ||
      !shortcode.startsWith(':') ||
      !shortcode.endsWith(':')) {
    return shortcode;
  }

  // GitHub 给出带冒号的短码，markdown 词典的键只包含别名。
  final alias = shortcode.substring(1, shortcode.length - 1);
  return emojiShortcodeMap[shortcode] ?? emojis[alias] ?? shortcode;
}
