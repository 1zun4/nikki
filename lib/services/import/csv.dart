/// @agent gemini-4-neon
String detectDelimiter(String input) {
  var commas = 0;
  var semis = 0;
  var inQuotes = false;
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          i++;
        } else {
          inQuotes = false;
        }
      }
    } else if (ch == '"') {
      inQuotes = true;
    } else if (ch == '\r' || ch == '\n') {
      break;
    } else if (ch == ',') {
      commas++;
    } else if (ch == ';') {
      semis++;
    }
  }
  return semis > commas ? ';' : ',';
}

/// @agent gemini-4-neon
List<({int line, List<String> cells})> parseCsv(
  String input,
  String delimiter,
) {
  final rows = <({int line, List<String> cells})>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;
  var currentLine = 1;
  var rowStartLine = 1;

  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        if (ch == '\r') {
          currentLine++;
          if (i + 1 < input.length && input[i + 1] == '\n') {
            cell.write('\r\n');
            i++;
            continue;
          }
        } else if (ch == '\n') {
          currentLine++;
        }
        cell.write(ch);
      }
    } else if (ch == '"' && cell.isEmpty) {
      inQuotes = true;
    } else if (ch == delimiter) {
      row.add(cell.toString());
      cell.clear();
    } else if (ch == '\r') {
      row.add(cell.toString());
      cell.clear();
      rows.add((line: rowStartLine, cells: row));
      row = <String>[];
      currentLine++;
      if (i + 1 < input.length && input[i + 1] == '\n') i++;
      rowStartLine = currentLine;
    } else if (ch == '\n') {
      row.add(cell.toString());
      cell.clear();
      rows.add((line: rowStartLine, cells: row));
      row = <String>[];
      currentLine++;
      rowStartLine = currentLine;
    } else {
      cell.write(ch);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    row.add(cell.toString());
    rows.add((line: rowStartLine, cells: row));
  }
  return rows;
}
