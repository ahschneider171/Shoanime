class VttCue {
  final Duration start;
  final Duration end;
  final String text;

  const VttCue({
    required this.start,
    required this.end,
    required this.text,
  });
}

class VttParser {
  static final _timeLineRegex = RegExp(
    r'((?:\d{1,2}:)?\d{2}:\d{2}[.,]\d{3})\s+-->\s+((?:\d{1,2}:)?\d{2}:\d{2}[.,]\d{3})',
  );
  static final _htmlTagRegex = RegExp(r'<[^>]*>');

  static List<VttCue> parse(String rawVtt) {
    final lines = rawVtt.replaceAll('\r\n', '\n').split('\n');
    final cues = <VttCue>[];

    int i = 0;
    while (i < lines.length) {
      final line = lines[i].trim();
      final match = _timeLineRegex.firstMatch(line);
      if (match == null) {
        i++;
        continue;
      }

      final start = _parseTimestamp(match.group(1)!);
      final end = _parseTimestamp(match.group(2)!);
      i++;

      final textLines = <String>[];
      while (i < lines.length && lines[i].trim().isNotEmpty) {
        final cleaned = lines[i]
            .replaceAll(_htmlTagRegex, '')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .trim();
        if (cleaned.isNotEmpty) {
          textLines.add(cleaned);
        }
        i++;
      }

      if (textLines.isNotEmpty) {
        cues.add(
          VttCue(
            start: start,
            end: end,
            text: textLines.join('\n'),
          ),
        );
      }
      i++;
    }

    return cues;
  }

  static String? cueAt(List<VttCue> cues, Duration position) {
    for (final cue in cues) {
      if (position >= cue.start && position <= cue.end) {
        return cue.text;
      }
    }
    return null;
  }

  static Duration _parseTimestamp(String raw) {
    final normalized = raw.replaceAll(',', '.');
    final parts = normalized.split(':');
    int hours = 0;
    int minutes = 0;
    double seconds = 0;

    if (parts.length == 3) {
      hours = int.tryParse(parts[0]) ?? 0;
      minutes = int.tryParse(parts[1]) ?? 0;
      seconds = double.tryParse(parts[2]) ?? 0;
    } else if (parts.length == 2) {
      minutes = int.tryParse(parts[0]) ?? 0;
      seconds = double.tryParse(parts[1]) ?? 0;
    }

    final wholeSeconds = seconds.floor();
    final millis = ((seconds - wholeSeconds) * 1000).round();

    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: wholeSeconds,
      milliseconds: millis,
    );
  }
}
