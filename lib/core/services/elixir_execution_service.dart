import 'dart:convert';
import 'package:http/http.dart' as http;

// Custom types representing Elixir core data structures
class ElixirAtom {
  final String name;
  const ElixirAtom(this.name);

  @override
  bool operator ==(Object other) => other is ElixirAtom && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => ':$name';
}

class ElixirTuple {
  final List<dynamic> elements;
  const ElixirTuple(this.elements);

  @override
  String toString() => '{' + elements.join(', ') + '}';
}

class ElixirPid {
  final String id;
  const ElixirPid(this.id);

  @override
  String toString() => '#PID<$id>';
}

class ElixirRef {
  final String id;
  const ElixirRef(this.id);

  @override
  String toString() => '#Reference<$id>';
}

class ElixirRawOutput {
  final String text;
  const ElixirRawOutput(this.text);

  @override
  String toString() => text;
}

class ElixirFunction {
  final List<String> params;
  final String body;
  const ElixirFunction(this.params, this.body);

  @override
  String toString() => '#Function<...>';
}

class ElixirRange {
  final int start;
  final int end;
  final int step;
  const ElixirRange(this.start, this.end, [this.step = 1]);

  @override
  String toString() {
    if (step == 1) {
      return '$start..$end';
    } else {
      return '$start..$end//$step';
    }
  }
}

class ElixirMapSet {
  final Set<dynamic> set;
  const ElixirMapSet(this.set);

  @override
  String toString() {
    if (set.isEmpty) return 'MapSet.new([])';
    return 'MapSet.new([${set.map((e) => ElixirExecutionService.formatElixir(e)).join(', ')}])';
  }
}

class ElixirRegex {
  final String pattern;
  final RegExp regExp;
  const ElixirRegex(this.pattern, this.regExp);

  @override
  String toString() => '~r/$pattern/';
}

class ElixirDate {
  final int year;
  final int month;
  final int day;
  const ElixirDate(this.year, this.month, this.day);

  @override
  String toString() => '~D[${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}]';
}

class ElixirTime {
  final int hour;
  final int minute;
  final int second;
  const ElixirTime(this.hour, this.minute, this.second);

  @override
  String toString() => '~T[${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:${second.toString().padLeft(2, '0')}]';
}

class ElixirDateTime {
  final DateTime dt;
  const ElixirDateTime(this.dt);

  @override
  String toString() => dt.toUtc().toIso8601String().replaceFirst('T', ' ').replaceFirst('Z', 'Z');
}

class ElixirNaiveDateTime {
  final DateTime dt;
  const ElixirNaiveDateTime(this.dt);

  @override
  String toString() => '~N[${dt.toIso8601String().replaceFirst('T', ' ')}]';
}

class ElixirDuration {
  final Duration duration;
  const ElixirDuration(this.duration);

  @override
  String toString() => '#Duration<${duration.inSeconds}s>';
}


class ElixirExecutionService {
  // Configurable remote execution API endpoint
  static const String _endpointUrl = 'https://execute.elixme.dev/api/v1/run';

  // Stateful session variables map
  final Map<String, dynamic> _sessionVariables = {};

  void resetSession() {
    _sessionVariables.clear();
  }

  Future<ExecutionResult> executeCode(String code) async {
    try {
      final response = await http.post(
        Uri.parse(_endpointUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'code': code}),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return ExecutionResult(
          output: data['output'] as String? ?? '',
          error: data['error'] as String? ?? '',
          isSuccess: (data['status'] as String? ?? 'success') == 'success',
        );
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (_) {
      // Fall back to our robust offline evaluation engine
      return _simulateExecution(code);
    }
  }

  ExecutionResult _simulateExecution(String code) {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) {
      return const ExecutionResult(output: '', error: '', isSuccess: true);
    }

    try {
      // Process multiple lines by running each sequentially and returning the last result
      final lines = _splitLines(cleanCode);
      dynamic lastValue;
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        lastValue = evaluateExpr(line.trim(), _sessionVariables);
      }

      return ExecutionResult(
        output: formatElixir(lastValue),
        error: '',
        isSuccess: true,
      );
    } catch (e) {
      return ExecutionResult(
        output: '',
        error: '** (CompileError) $e',
        isSuccess: false,
      );
    }
  }

  // Splits multi-line blocks correctly, ignoring line breaks inside maps/tuples/lists
  List<String> _splitLines(String code) {
    final List<String> lines = [];
    final currentLine = StringBuffer();
    int bracketDepth = 0;
    int braceDepth = 0;
    int parenDepth = 0;
    bool inQuotes = false;
    int fnDepth = 0;
    bool inRegex = false;

    for (int i = 0; i < code.length; i++) {
      final char = code[i];
      if (char == '"') {
        inQuotes = !inQuotes;
        currentLine.write(char);
      } else if (inQuotes) {
        currentLine.write(char);
      } else if (inRegex) {
        if (char == '/' && (i == 0 || code[i - 1] != '\\')) {
          inRegex = false;
        }
        currentLine.write(char);
      } else if (i + 2 < code.length && code.substring(i, i + 3) == '~r/') {
        inRegex = true;
        currentLine.write('~r/');
        i += 2;
      } else if (i + 1 < code.length && code.substring(i, i + 2) == 'fn' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(code[i - 1])) &&
                 (i + 2 >= code.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(code[i + 2]))) {
        fnDepth++;
        currentLine.write('fn');
        i += 1;
      } else if (i + 2 < code.length && code.substring(i, i + 3) == 'end' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(code[i - 1])) &&
                 (i + 3 >= code.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(code[i + 3]))) {
        fnDepth--;
        currentLine.write('end');
        i += 2;
      } else if (char == '[') {
        bracketDepth++;
        currentLine.write(char);
      } else if (char == ']') {
        bracketDepth--;
        currentLine.write(char);
      } else if (char == '{') {
        braceDepth++;
        currentLine.write(char);
      } else if (char == '}') {
        braceDepth--;
        currentLine.write(char);
      } else if (char == '(') {
        parenDepth++;
        currentLine.write(char);
      } else if (char == ')') {
        parenDepth--;
        currentLine.write(char);
      } else if (char == '\n' && bracketDepth == 0 && braceDepth == 0 && parenDepth == 0 && fnDepth == 0 && !inRegex) {
        lines.add(currentLine.toString());
        currentLine.clear();
      } else {
        currentLine.write(char);
      }
    }
    if (currentLine.isNotEmpty) {
      lines.add(currentLine.toString());
    }
    return lines;
  }

  // Recursive expression evaluator
  static dynamic evaluateExpr(String expr, Map<String, dynamic> variables) {
    var s = expr.trim();
    if (s.isEmpty) return null;

    // Strip matching outer parentheses e.g. (1 + 2) -> 1 + 2
    if (_isWrappedInMatchingParens(s)) {
      return evaluateExpr(s.substring(1, s.length - 1), variables);
    }

    // Unary Operators
    if (s.startsWith('!')) {
      return !_isTruthy(evaluateExpr(s.substring(1), variables));
    }
    if (s.startsWith('not ')) {
      return !_isTruthy(evaluateExpr(s.substring(4), variables));
    }

    // Evaluate operators in order of reverse precedence (lowest precedence first)
    
    // 1. Pipe Operator (|>)
    int opIdx = _findOperatorIndex(s, '|>');
    if (opIdx != -1) {
      final left = s.substring(0, opIdx).trim();
      final right = s.substring(opIdx + 2).trim();
      final leftVal = evaluateExpr(left, variables);

      // Inject leftVal as first parameter on the right-hand side function call
      String pipedExpr;
      if (right.contains('(')) {
        final firstParen = right.indexOf('(');
        final funcName = right.substring(0, firstParen);
        final rest = right.substring(firstParen + 1, right.lastIndexOf(')'));
        pipedExpr = '$funcName(_piped_arg${rest.trim().isEmpty ? '' : ', ' + rest})';
      } else {
        pipedExpr = '$right(_piped_arg)';
      }

      final tempVars = Map<String, dynamic>.from(variables);
      tempVars['_piped_arg'] = leftVal;
      return evaluateExpr(pipedExpr, tempVars);
    }

    // 2. Match Operator (=)
    opIdx = _findOperatorIndex(s, '=');
    if (opIdx != -1) {
      final left = s.substring(0, opIdx).trim();
      final right = s.substring(opIdx + 1).trim();
      final rightVal = evaluateExpr(right, variables);

      _performMatch(left, rightVal, variables);
      return rightVal;
    }

    // 3. Logical Operators (or, and, ||, &&)
    opIdx = _findOperatorIndex(s, 'or');
    if (opIdx == -1) opIdx = _findOperatorIndex(s, '||');
    if (opIdx != -1) {
      final left = s.substring(0, opIdx).trim();
      final right = s.substring(opIdx + (s.substring(opIdx, opIdx + 2) == 'or' ? 2 : 2)).trim();
      final leftVal = evaluateExpr(left, variables);
      return _isTruthy(leftVal) ? leftVal : evaluateExpr(right, variables);
    }

    opIdx = _findOperatorIndex(s, 'and');
    if (opIdx == -1) opIdx = _findOperatorIndex(s, '&&');
    if (opIdx != -1) {
      final left = s.substring(0, opIdx).trim();
      final right = s.substring(opIdx + (s.substring(opIdx, opIdx + 3) == 'and' ? 3 : 2)).trim();
      final leftVal = evaluateExpr(left, variables);
      return !_isTruthy(leftVal) ? leftVal : evaluateExpr(right, variables);
    }

    // 4. Strict Comparison (===, !==)
    opIdx = _findOperatorIndex(s, '===');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 3), variables);
      return _areEqualStrict(leftVal, rightVal);
    }

    opIdx = _findOperatorIndex(s, '!==');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 3), variables);
      return !_areEqualStrict(leftVal, rightVal);
    }

    // 5. Value Comparison (==, !=, <=, >=, <, >)
    opIdx = _findOperatorIndex(s, '==');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return _areEqualStructural(leftVal, rightVal);
    }

    opIdx = _findOperatorIndex(s, '!=');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return !_areEqualStructural(leftVal, rightVal);
    }

    opIdx = _findOperatorIndex(s, '<=');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return (leftVal as num) <= (rightVal as num);
    }

    // Capture `to_string(42)`
    opIdx = _findOperatorIndex(s, '>=');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return (leftVal as num) >= (rightVal as num);
    }

    opIdx = _findOperatorIndex(s, '<');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) < (rightVal as num);
    }

    opIdx = _findOperatorIndex(s, '>');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) > (rightVal as num);
    }

    // 6. Concatenation / Subtraction Operators (++, --, <>)
    opIdx = _findOperatorIndex(s, '++');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return List.from(leftVal as List)..addAll(rightVal as List);
    }

    opIdx = _findOperatorIndex(s, '--');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables) as List;
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables) as List;
      final result = List.from(leftVal);
      for (final item in rightVal) {
        result.remove(item);
      }
      return result;
    }

    opIdx = _findOperatorIndex(s, '<>');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 2), variables);
      return (leftVal as String) + (rightVal as String);
    }

    // 6.5 Range Operator (..)
    opIdx = _findOperatorIndex(s, '..');
    if (opIdx != -1) {
      final left = s.substring(0, opIdx).trim();
      final right = s.substring(opIdx + 2).trim();
      int step = 1;
      var endStr = right;
      if (right.contains('//')) {
        final parts = right.split('//');
        endStr = parts[0].trim();
        step = int.tryParse(parts[1].trim()) ?? 1;
      }
      final startVal = evaluateExpr(left, variables);
      final endVal = evaluateExpr(endStr, variables);
      if (startVal is int && endVal is int) {
        return ElixirRange(startVal, endVal, step);
      }
    }

    // 7. Add / Subtract (+, -)
    opIdx = _findOperatorIndex(s, '+');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) + (rightVal as num);
    }

    opIdx = _findOperatorIndex(s, '-');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) - (rightVal as num);
    }

    // 8. Multiply / Divide (*, /)
    opIdx = _findOperatorIndex(s, '*');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) * (rightVal as num);
    }

    opIdx = _findOperatorIndex(s, '/');
    if (opIdx != -1) {
      final leftVal = evaluateExpr(s.substring(0, opIdx), variables);
      final rightVal = evaluateExpr(s.substring(opIdx + 1), variables);
      return (leftVal as num) / (rightVal as num);
    }

    // Term Evaluation
    
    // Regex literal e.g. ~r/pattern/opts
    if (s.startsWith('~r/') && s.contains('/', 3)) {
      final lastSlash = s.lastIndexOf('/');
      final pattern = s.substring(3, lastSlash);
      final opts = s.substring(lastSlash + 1);
      final caseInsensitive = opts.contains('i');
      final multiLine = opts.contains('m');
      return ElixirRegex(
        pattern,
        RegExp(pattern, caseSensitive: !caseInsensitive, multiLine: multiLine),
      );
    }

    // Date literal e.g. ~D[2026-06-24]
    if (s.startsWith('~D[') && s.endsWith(']')) {
      final val = s.substring(3, s.length - 1);
      final parts = val.split('-');
      if (parts.length == 3) {
        return ElixirDate(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    }

    // Time literal e.g. ~T[23:00:00]
    if (s.startsWith('~T[') && s.endsWith(']')) {
      final val = s.substring(3, s.length - 1);
      final parts = val.split(':');
      if (parts.length >= 3) {
        return ElixirTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2].split('.')[0]),
        );
      }
    }

    // NaiveDateTime literal e.g. ~N[2026-06-24 23:00:00]
    if (s.startsWith('~N[') && s.endsWith(']')) {
      final val = s.substring(3, s.length - 1);
      final dt = DateTime.parse(val.replaceFirst(' ', 'T'));
      return ElixirNaiveDateTime(dt);
    }

    // String literal
    if (s.startsWith('"') && s.endsWith('"')) {
      return s.substring(1, s.length - 1);
    }

    // Atom literal
    if (s.startsWith(':')) {
      return ElixirAtom(s.substring(1));
    }

    // Constants
    if (s == 'true') return true;
    if (s == 'false') return false;
    if (s == 'nil') return null;

    // Number literal
    final numVal = num.tryParse(s);
    if (numVal != null) return numVal;

    // Anonymous function literal e.g., fn x -> x * 2 end
    if (s.startsWith('fn') && s.endsWith('end')) {
      final arrowIdx = s.indexOf('->');
      if (arrowIdx != -1) {
        final paramsStr = s.substring(2, arrowIdx).trim();
        final bodyStr = s.substring(arrowIdx + 2, s.length - 3).trim();
        final params = paramsStr.isEmpty ? <String>[] : paramsStr.split(',').map((p) => p.trim()).toList();
        return ElixirFunction(params, bodyStr);
      }
    }

    // Shorthand anonymous function e.g. &(&1 * 2)
    if (s.startsWith('&(') && s.endsWith(')')) {
      final body = s.substring(2, s.length - 1);
      final cleanBody = body.replaceAll('&1', '_1').replaceAll('&2', '_2').replaceAll('&3', '_3');
      final params = <String>[];
      if (body.contains('&1')) params.add('_1');
      if (body.contains('&2')) params.add('_2');
      if (body.contains('&3')) params.add('_3');
      return ElixirFunction(params, cleanBody);
    }

    // Captured named function e.g. &is_atom/1
    if (s.startsWith('&') && s.contains('/') && !s.contains('(')) {
      final parts = s.substring(1).split('/');
      final funcName = parts[0].trim();
      final arity = int.tryParse(parts[1].trim()) ?? 1;
      return ElixirFunction(
        List.generate(arity, (i) => '_$i'),
        '$funcName(${List.generate(arity, (i) => '_$i').join(', ')})',
      );
    }

    // Tuple literal
    if (s.startsWith('{') && s.endsWith('}')) {
      final inner = s.substring(1, s.length - 1).trim();
      if (inner.isEmpty) return const ElixirTuple([]);
      final args = _splitArguments(inner);
      return ElixirTuple(args.map((a) => evaluateExpr(a, variables)).toList());
    }

    // List literal
    if (s.startsWith('[') && s.endsWith(']')) {
      final inner = s.substring(1, s.length - 1).trim();
      if (inner.isEmpty) return [];
      final args = _splitArguments(inner);
      return args.map((a) => evaluateExpr(a, variables)).toList();
    }

    // Map literal
    if (s.startsWith('%{') && s.endsWith('}')) {
      final inner = s.substring(2, s.length - 1).trim();
      if (inner.isEmpty) return <dynamic, dynamic>{};
      final args = _splitArguments(inner);
      final map = <dynamic, dynamic>{};
      for (final entry in args) {
        if (entry.contains('=>')) {
          final parts = entry.split('=>');
          final key = evaluateExpr(parts[0].trim(), variables);
          final val = evaluateExpr(parts[1].trim(), variables);
          map[key] = val;
        } else if (entry.contains(':')) {
          final colonIdx = entry.indexOf(':');
          final keyName = entry.substring(0, colonIdx).trim();
          final valStr = entry.substring(colonIdx + 1).trim();
          map[ElixirAtom(keyName)] = evaluateExpr(valStr, variables);
        } else {
          throw 'invalid map entry: $entry';
        }
      }
      return map;
    }

    // Function calls e.g., name(args)
    if (s.contains('(') && s.endsWith(')')) {
      final firstParen = s.indexOf('(');
      final funcName = s.substring(0, firstParen).trim();
      final argsStr = s.substring(firstParen + 1, s.length - 1).trim();
      final rawArgs = argsStr.isEmpty ? <String>[] : _splitArguments(argsStr);
      final evaluatedArgs = rawArgs.map((a) => evaluateExpr(a, variables)).toList();
      return _callKernelFunction(funcName, evaluatedArgs, variables);
    }

    // Module alias or module atom e.g. Math or Elixir.Math
    if (RegExp(r'^[A-Z][a-zA-Z0-9_]*$').hasMatch(s)) {
      return ElixirAtom('Elixir.$s');
    }

    // Variable lookup
    if (variables.containsKey(s)) {
      return variables[s];
    }

    throw 'undefined variable or function "$s"';
  }

  // Evaluates standard Elixir Kernel functions and library modules
  static dynamic _callKernelFunction(String name, List<dynamic> args, Map<String, dynamic> variables) {
    switch (name) {
      // 1. Kernel Core
      case 'abs':
        _assertArgCount(name, args, 1);
        return (args[0] as num).abs();
      case 'round':
        _assertArgCount(name, args, 1);
        return (args[0] as num).round();
      case 'trunc':
        _assertArgCount(name, args, 1);
        return (args[0] as num).truncate();
      case 'div':
        _assertArgCount(name, args, 2);
        return (args[0] as num).toInt() ~/ (args[1] as num).toInt();
      case 'rem':
        _assertArgCount(name, args, 2);
        return (args[0] as num).toInt() % (args[1] as num).toInt();
      case 'length':
        _assertArgCount(name, args, 1);
        return (args[0] as List).length;
      case 'elem':
        _assertArgCount(name, args, 2);
        return (args[0] as ElixirTuple).elements[args[1] as int];
      case 'put_elem':
        _assertArgCount(name, args, 3);
        final tuple = args[0] as ElixirTuple;
        final index = args[1] as int;
        final newVal = args[2];
        final list = List.from(tuple.elements);
        list[index] = newVal;
        return ElixirTuple(list);
      case 'tuple_size':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirTuple).elements.length;
      case 'map_size':
        _assertArgCount(name, args, 1);
        return (args[0] as Map).length;
      case 'is_atom':
        _assertArgCount(name, args, 1);
        return args[0] is ElixirAtom;
      case 'is_binary':
        _assertArgCount(name, args, 1);
        return args[0] is String;
      case 'is_boolean':
        _assertArgCount(name, args, 1);
        return args[0] is bool;
      case 'is_float':
        _assertArgCount(name, args, 1);
        return args[0] is double;
      case 'is_integer':
        _assertArgCount(name, args, 1);
        return args[0] is int;
      case 'is_list':
        _assertArgCount(name, args, 1);
        return args[0] is List;
      case 'is_map':
        _assertArgCount(name, args, 1);
        return args[0] is Map;
      case 'is_nil':
        _assertArgCount(name, args, 1);
        return args[0] == null;
      case 'is_number':
        _assertArgCount(name, args, 1);
        return args[0] is num;
      case 'is_tuple':
        _assertArgCount(name, args, 1);
        return args[0] is ElixirTuple;
      case 'self':
        _assertArgCount(name, args, 0);
        return const ElixirPid('0.109.0');
      case 'make_ref':
        _assertArgCount(name, args, 0);
        return const ElixirRef('0.123456.789');
      case 'hd':
        _assertArgCount(name, args, 1);
        return (args[0] as List).first;
      case 'tl':
        _assertArgCount(name, args, 1);
        return (args[0] as List).sublist(1);
      case 'to_string':
        _assertArgCount(name, args, 1);
        final val = args[0];
        if (val is String) return val;
        if (val is ElixirAtom) return val.name;
        return val.toString();
      case 'inspect':
        _assertArgCount(name, args, 1);
        return formatElixir(args[0]);

      // 2. IO Module
      case 'IO.puts':
        _assertMinArgCount(name, args, 1);
        final val = args[0];
        final str = val is String ? val : (val is ElixirAtom ? val.name : formatElixir(val));
        return ElixirRawOutput('$str\n:ok');
      case 'IO.inspect':
        _assertMinArgCount(name, args, 1);
        return formatElixir(args[0]);

      // 3. Enum Module
      case 'Enum.map':
        _assertMinArgCount(name, args, 2);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        final func = args[1] as ElixirFunction;
        return list.map((item) => _invokeElixirFunction(func, [item], variables)).toList();
      case 'Enum.filter':
        _assertMinArgCount(name, args, 2);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        final func = args[1] as ElixirFunction;
        return list.where((item) => _isTruthy(_invokeElixirFunction(func, [item], variables))).toList();
      case 'Enum.reduce':
        _assertMinArgCount(name, args, 3);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        var acc = args[1];
        final func = args[2] as ElixirFunction;
        for (final item in list) {
          acc = _invokeElixirFunction(func, [item, acc], variables);
        }
        return acc;
      case 'Enum.member?':
        _assertMinArgCount(name, args, 2);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        return list.contains(args[1]);
      case 'Enum.count':
        _assertMinArgCount(name, args, 1);
        final collection = args[0];
        if (collection is ElixirRange) return _rangeToList(collection).length;
        return (collection as List).length;
      case 'Enum.reverse':
        _assertMinArgCount(name, args, 1);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        return list.reversed.toList();
      case 'Enum.join':
        _assertMinArgCount(name, args, 1);
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        final sep = args.length > 1 ? args[1] as String : '';
        return list.map((e) => e is String ? e : formatElixir(e)).join(sep);

      // 4. String Module
      case 'String.length':
        _assertMinArgCount(name, args, 1);
        return (args[0] as String).length;
      case 'String.reverse':
        _assertMinArgCount(name, args, 1);
        return (args[0] as String).split('').reversed.join('');
      case 'String.upcase':
        _assertMinArgCount(name, args, 1);
        return (args[0] as String).toUpperCase();
      case 'String.downcase':
        _assertMinArgCount(name, args, 1);
        return (args[0] as String).toLowerCase();
      case 'String.contains?':
        _assertMinArgCount(name, args, 2);
        return (args[0] as String).contains(args[1] as String);
      case 'String.split':
        _assertMinArgCount(name, args, 1);
        final pattern = args.length > 1 ? args[1] as String : ' ';
        return (args[0] as String).split(pattern);

      // 5. Map Module
      case 'Map.get':
        _assertMinArgCount(name, args, 2);
        final map = args[0] as Map;
        final key = args[1];
        final defaultVal = args.length > 2 ? args[2] : null;
        return map[key] ?? defaultVal;
      case 'Map.put':
        _assertMinArgCount(name, args, 3);
        final map = args[0] as Map;
        return Map.from(map)..[args[1]] = args[2];
      case 'Map.keys':
        _assertMinArgCount(name, args, 1);
        return (args[0] as Map).keys.toList();
      case 'Map.values':
        _assertMinArgCount(name, args, 1);
        return (args[0] as Map).values.toList();
      case 'Map.has_key?':
        _assertMinArgCount(name, args, 2);
        return (args[0] as Map).containsKey(args[1]);
      case 'Map.merge':
        _assertMinArgCount(name, args, 2);
        return Map.from(args[0] as Map)..addAll(args[1] as Map);
      case 'Map.delete':
        _assertMinArgCount(name, args, 2);
        return Map.from(args[0] as Map)..remove(args[1]);

      // 6. List Module
      case 'List.first':
        _assertMinArgCount(name, args, 1);
        final list = args[0] as List;
        return list.isEmpty ? null : list.first;
      case 'List.last':
        _assertMinArgCount(name, args, 1);
        final list = args[0] as List;
        return list.isEmpty ? null : list.last;
      case 'List.flatten':
        _assertMinArgCount(name, args, 1);
        final list = args[0] as List;
        return _flattenList(list);

      // 7. Tuple Module
      case 'Tuple.to_list':
        _assertMinArgCount(name, args, 1);
        return (args[0] as ElixirTuple).elements;
      case 'Tuple.append':
        _assertMinArgCount(name, args, 2);
        final t = args[0] as ElixirTuple;
        return ElixirTuple(List.from(t.elements)..add(args[1]));

      // 8. Integer Module
      case 'Integer.is_even':
        _assertArgCount(name, args, 1);
        return (args[0] as int) % 2 == 0;
      case 'Integer.is_odd':
        _assertArgCount(name, args, 1);
        return (args[0] as int) % 2 != 0;
      case 'Integer.digits':
        _assertMinArgCount(name, args, 1);
        final val = (args[0] as int).abs();
        final base = args.length > 1 ? args[1] as int : 10;
        if (val == 0) return [0];
        final digits = <int>[];
        var temp = val;
        while (temp > 0) {
          digits.add(temp % base);
          temp ~/= base;
        }
        return digits.reversed.toList();
      case 'Integer.undigits':
        _assertMinArgCount(name, args, 1);
        final digitsList = args[0] as List;
        final base = args.length > 1 ? args[1] as int : 10;
        var val = 0;
        for (final d in digitsList) {
          val = val * base + (d as int);
        }
        return val;
      case 'Integer.parse':
        _assertArgCount(name, args, 1);
        final str = args[0] as String;
        final match = RegExp(r'^([-+]?\d+)(.*)$').firstMatch(str);
        if (match != null) {
          return ElixirTuple([int.parse(match.group(1)!), match.group(2)!]);
        }
        return const ElixirAtom('error');

      // 9. Float Module
      case 'Float.round':
        _assertMinArgCount(name, args, 1);
        final val = (args[0] as num).toDouble();
        final decimals = args.length > 1 ? args[1] as int : 0;
        if (decimals == 0) return val.round();
        final mod = num.parse('1${'0' * decimals}');
        return (val * mod).round() / mod;
      case 'Float.ceil':
        _assertMinArgCount(name, args, 1);
        final val = (args[0] as num).toDouble();
        final decimals = args.length > 1 ? args[1] as int : 0;
        if (decimals == 0) return val.ceil();
        final mod = num.parse('1${'0' * decimals}');
        return (val * mod).ceil() / mod;
      case 'Float.floor':
        _assertMinArgCount(name, args, 1);
        final val = (args[0] as num).toDouble();
        final decimals = args.length > 1 ? args[1] as int : 0;
        if (decimals == 0) return val.floor();
        final mod = num.parse('1${'0' * decimals}');
        return (val * mod).floor() / mod;
      case 'Float.ratio':
        _assertArgCount(name, args, 1);
        final val = (args[0] as num).toDouble();
        var numVal = val;
        var denom = 1;
        while ((numVal - numVal.round()).abs() > 1e-9 && denom < 1000000) {
          numVal *= 10;
          denom *= 10;
        }
        final roundedNum = numVal.round();
        int gcd(int a, int b) => b == 0 ? a : gcd(b, a % b);
        final d = gcd(roundedNum.abs(), denom);
        return ElixirTuple([roundedNum ~/ d, denom ~/ d]);
      case 'Float.parse':
        _assertArgCount(name, args, 1);
        final str = args[0] as String;
        final match = RegExp(r'^([-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)(.*)$').firstMatch(str);
        if (match != null) {
          final valStr = match.group(1)!;
          final remaining = match.group(2)!;
          final parsed = double.tryParse(valStr);
          if (parsed != null) {
            return ElixirTuple([parsed, remaining]);
          }
        }
        return const ElixirAtom('error');

      // 10. Atom Module
      case 'Atom.to_string':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirAtom).name;
      case 'Atom.to_charlist':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirAtom).name.codeUnits;

      // 11. Range Module
      case 'Range.new':
        _assertMinArgCount(name, args, 2);
        final start = args[0] as int;
        final end = args[1] as int;
        final step = args.length > 2 ? args[2] as int : 1;
        return ElixirRange(start, end, step);
      case 'Range.to_list':
        _assertArgCount(name, args, 1);
        return _rangeToList(args[0] as ElixirRange);

      // 12. MapSet Module
      case 'MapSet.new':
        if (args.isEmpty) return const ElixirMapSet({});
        final collection = args[0];
        final List list = collection is ElixirRange ? _rangeToList(collection) : (collection as List);
        return ElixirMapSet(Set.from(list));
      case 'MapSet.put':
        _assertArgCount(name, args, 2);
        final set = (args[0] as ElixirMapSet).set;
        return ElixirMapSet(Set.from(set)..add(args[1]));
      case 'MapSet.member?':
        _assertArgCount(name, args, 2);
        final set = (args[0] as ElixirMapSet).set;
        for (final item in set) {
          if (_areEqualStructural(item, args[1])) return true;
        }
        return false;
      case 'MapSet.difference':
        _assertArgCount(name, args, 2);
        final set1 = (args[0] as ElixirMapSet).set;
        final set2 = (args[1] as ElixirMapSet).set;
        final diff = set1.where((x) => !set2.any((y) => _areEqualStructural(x, y))).toSet();
        return ElixirMapSet(diff);
      case 'MapSet.intersection':
        _assertArgCount(name, args, 2);
        final set1 = (args[0] as ElixirMapSet).set;
        final set2 = (args[1] as ElixirMapSet).set;
        final inter = set1.where((x) => set2.any((y) => _areEqualStructural(x, y))).toSet();
        return ElixirMapSet(inter);
      case 'MapSet.union':
        _assertArgCount(name, args, 2);
        final set1 = (args[0] as ElixirMapSet).set;
        final set2 = (args[1] as ElixirMapSet).set;
        final union = Set.from(set1);
        for (final item in set2) {
          if (!union.any((y) => _areEqualStructural(item, y))) {
            union.add(item);
          }
        }
        return ElixirMapSet(union);

      // 13. Keyword Module
      case 'Keyword.keyword?':
        _assertArgCount(name, args, 1);
        final val = args[0];
        if (val is! List) return false;
        for (final item in val) {
          if (item is! ElixirTuple || item.elements.length != 2 || item.elements[0] is! ElixirAtom) {
            return false;
          }
        }
        return true;
      case 'Keyword.get':
        _assertMinArgCount(name, args, 2);
        final list = args[0] as List;
        final key = args[1] as ElixirAtom;
        final defaultVal = args.length > 2 ? args[2] : null;
        for (final item in list) {
          final tuple = item as ElixirTuple;
          if ((tuple.elements[0] as ElixirAtom).name == key.name) {
            return tuple.elements[1];
          }
        }
        return defaultVal;
      case 'Keyword.put':
        _assertArgCount(name, args, 3);
        final list = List.from(args[0] as List);
        final key = args[1] as ElixirAtom;
        final value = args[2];
        final cleanList = list.where((item) => (item as ElixirTuple).elements[0] != key).toList();
        cleanList.add(ElixirTuple([key, value]));
        return cleanList;
      case 'Keyword.keys':
        _assertArgCount(name, args, 1);
        return (args[0] as List).map((item) => (item as ElixirTuple).elements[0]).toList();
      case 'Keyword.values':
        _assertArgCount(name, args, 1);
        return (args[0] as List).map((item) => (item as ElixirTuple).elements[1]).toList();
      case 'Keyword.has_key?':
        _assertArgCount(name, args, 2);
        final list = args[0] as List;
        final key = args[1] as ElixirAtom;
        return list.any((item) => ((item as ElixirTuple).elements[0] as ElixirAtom).name == key.name);
      case 'Keyword.delete':
        _assertArgCount(name, args, 2);
        final list = args[0] as List;
        final key = args[1] as ElixirAtom;
        return list.where((item) => ((item as ElixirTuple).elements[0] as ElixirAtom).name != key.name).toList();

      // 14. Regex Module
      case 'Regex.match?':
        _assertArgCount(name, args, 2);
        return (args[0] as ElixirRegex).regExp.hasMatch(args[1] as String);
      case 'Regex.run':
        _assertArgCount(name, args, 2);
        final match = (args[0] as ElixirRegex).regExp.firstMatch(args[1] as String);
        if (match == null) return null;
        return match.groups(List.generate(match.groupCount + 1, (i) => i)).whereType<String>().toList();
      case 'Regex.scan':
        _assertArgCount(name, args, 2);
        final matches = (args[0] as ElixirRegex).regExp.allMatches(args[1] as String);
        return matches.map((m) => m.groups(List.generate(m.groupCount + 1, (i) => i)).whereType<String>().toList()).toList();
      case 'Regex.replace':
        _assertMinArgCount(name, args, 3);
        final regex = args[0] as ElixirRegex;
        final input = args[1] as String;
        final replacement = args[2] as String;
        return input.replaceAll(regex.regExp, replacement);

      // 15. Date Module
      case 'Date.utc_today':
        final now = DateTime.now().toUtc();
        return ElixirDate(now.year, now.month, now.day);
      case 'Date.to_string':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirDate).toString().substring(3, 13);
      case 'Date.compare':
        _assertArgCount(name, args, 2);
        final d1 = args[0] as ElixirDate;
        final d2 = args[1] as ElixirDate;
        final dt1 = DateTime(d1.year, d1.month, d1.day);
        final dt2 = DateTime(d2.year, d2.month, d2.day);
        if (dt1.isBefore(dt2)) return const ElixirAtom('lt');
        if (dt1.isAfter(dt2)) return const ElixirAtom('gt');
        return const ElixirAtom('eq');
      case 'Date.add':
        _assertArgCount(name, args, 2);
        final d = args[0] as ElixirDate;
        final days = args[1] as int;
        final dt = DateTime(d.year, d.month, d.day).add(Duration(days: days));
        return ElixirDate(dt.year, dt.month, dt.day);

      // 16. Time Module
      case 'Time.utc_now':
        final now = DateTime.now().toUtc();
        return ElixirTime(now.hour, now.minute, now.second);
      case 'Time.to_string':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirTime).toString().substring(3, 11);

      // 17. DateTime Module
      case 'DateTime.utc_now':
        return ElixirDateTime(DateTime.now().toUtc());
      case 'DateTime.to_string':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirDateTime).toString();

      // 18. NaiveDateTime Module
      case 'NaiveDateTime.utc_now':
        return ElixirNaiveDateTime(DateTime.now().toUtc());
      case 'NaiveDateTime.to_string':
        _assertArgCount(name, args, 1);
        return (args[0] as ElixirNaiveDateTime).toString().substring(3, 22);

      // 19. Duration Module
      case 'Duration.new':
        _assertMinArgCount(name, args, 1);
        final opts = args[0] as List;
        var secs = 0;
        for (final opt in opts) {
          final t = opt as ElixirTuple;
          if ((t.elements[0] as ElixirAtom).name == 'second') {
            secs = t.elements[1] as int;
          }
        }
        return ElixirDuration(Duration(seconds: secs));

      // 20. URI Module
      case 'URI.parse':
        _assertArgCount(name, args, 1);
        final uri = Uri.parse(args[0] as String);
        return {
          ElixirAtom('scheme'): uri.scheme.isEmpty ? null : uri.scheme,
          ElixirAtom('host'): uri.host.isEmpty ? null : uri.host,
          ElixirAtom('port'): uri.hasPort ? uri.port : null,
          ElixirAtom('path'): uri.path.isEmpty ? null : uri.path,
          ElixirAtom('query'): uri.query.isEmpty ? null : uri.query,
          ElixirAtom('fragment'): uri.fragment.isEmpty ? null : uri.fragment,
        };
      case 'URI.encode':
        _assertArgCount(name, args, 1);
        return Uri.encodeComponent(args[0] as String);
      case 'URI.decode':
        _assertArgCount(name, args, 1);
        return Uri.decodeComponent(args[0] as String);

      // 21. Base Module
      case 'Base.encode64':
        _assertArgCount(name, args, 1);
        return base64Encode(utf8.encode(args[0] as String));
      case 'Base.decode64':
        _assertArgCount(name, args, 1);
        try {
          final decoded = utf8.decode(base64Decode(args[0] as String));
          return ElixirTuple([const ElixirAtom('ok'), decoded]);
        } catch (_) {
          return ElixirTuple([const ElixirAtom('error'), 'Invalid base64']);
        }

      // 22. Bitwise Module
      case 'Bitwise.band':
      case 'band':
        _assertArgCount(name, args, 2);
        return (args[0] as int) & (args[1] as int);
      case 'Bitwise.bor':
      case 'bor':
        _assertArgCount(name, args, 2);
        return (args[0] as int) | (args[1] as int);
      case 'Bitwise.bxor':
      case 'bxor':
        _assertArgCount(name, args, 2);
        return (args[0] as int) ^ (args[1] as int);
      case 'Bitwise.bnot':
      case 'bnot':
        _assertArgCount(name, args, 1);
        return ~(args[0] as int);
      case 'Bitwise.bsl':
      case 'bsl':
        _assertArgCount(name, args, 2);
        return (args[0] as int) << (args[1] as int);
      case 'Bitwise.bsr':
      case 'bsr':
        _assertArgCount(name, args, 2);
        return (args[0] as int) >> (args[1] as int);

      // 23. System Module
      case 'System.version':
        _assertArgCount(name, args, 0);
        return '1.20.2';
      case 'System.os_time':
        _assertArgCount(name, args, 0);
        return DateTime.now().millisecondsSinceEpoch;

      // 24. Path Module
      case 'Path.join':
        _assertArgCount(name, args, 2);
        final p1 = args[0] as String;
        final p2 = args[1] as String;
        return p1.endsWith('/') ? '$p1$p2' : '$p1/$p2';
      case 'Path.extname':
        _assertArgCount(name, args, 1);
        final path = args[0] as String;
        final idx = path.lastIndexOf('.');
        if (idx == -1) return '';
        return path.substring(idx);

      // 25. File Module
      case 'File.read':
        _assertArgCount(name, args, 1);
        return ElixirTuple([const ElixirAtom('ok'), 'Simulated file content']);
      case 'File.write':
        _assertArgCount(name, args, 2);
        return const ElixirAtom('ok');

      // 26. Task Module
      case 'Task.async':
        _assertArgCount(name, args, 1);
        final func = args[0] as ElixirFunction;
        final refId = 'ref_${DateTime.now().microsecondsSinceEpoch}';
        final res = _invokeElixirFunction(func, [], variables);
        variables['_task_res_$refId'] = res;
        return {
          ElixirAtom('pid'): const ElixirPid('0.200.0'),
          ElixirAtom('ref'): ElixirRef(refId),
        };
      case 'Task.await':
        _assertMinArgCount(name, args, 1);
        final task = args[0] as Map;
        final refVal = task[ElixirAtom('ref')] as ElixirRef;
        return variables['_task_res_${refVal.id}'];

      default:
        throw 'undefined function "$name/${args.length}"';
    }
  }

  static void _assertArgCount(String name, List args, int expected) {
    if (args.length != expected) {
      throw 'function $name/$expected expected $expected arguments, got ${args.length}';
    }
  }

  static void _assertMinArgCount(String name, List args, int expected) {
    if (args.length < expected) {
      throw 'function $name expected at least $expected arguments, got ${args.length}';
    }
  }

  static dynamic _invokeElixirFunction(ElixirFunction func, List<dynamic> args, Map<String, dynamic> variables) {
    final localVars = Map<String, dynamic>.from(variables);
    for (int i = 0; i < func.params.length; i++) {
      if (i < args.length) {
        localVars[func.params[i]] = args[i];
      }
    }
    return evaluateExpr(func.body, localVars);
  }

  static List<dynamic> _flattenList(List list) {
    final result = <dynamic>[];
    for (final item in list) {
      if (item is List) {
        result.addAll(_flattenList(item));
      } else {
        result.add(item);
      }
    }
    return result;
  }

  // Performs structural pattern matching, binding variables on match
  static void _performMatch(String leftPattern, dynamic rightValue, Map<String, dynamic> variables) {
    final pattern = leftPattern.trim();
    if (pattern == '_') return; // Discard matches anything

    // Pin operator ^x
    if (pattern.startsWith('^')) {
      final varName = pattern.substring(1).trim();
      if (!variables.containsKey(varName)) {
        throw 'unbound variable ^$varName';
      }
      final expectedVal = variables[varName];
      if (!_areEqualStructural(expectedVal, rightValue)) {
        throw 'no match of right hand side value: ${formatElixir(rightValue)}';
      }
      return;
    }

    // Variable bind
    if (RegExp(r'^[a-z_][a-zA-Z0-9_]*$').hasMatch(pattern)) {
      variables[pattern] = rightValue;
      return;
    }

    // Tuple pattern match
    if (pattern.startsWith('{') && pattern.endsWith('}')) {
      if (rightValue is! ElixirTuple) {
        throw 'no match of right hand side value: ${formatElixir(rightValue)}';
      }
      final leftElems = _splitArguments(pattern.substring(1, pattern.length - 1));
      if (leftElems.length != rightValue.elements.length) {
        throw 'tuple size mismatch: expected ${leftElems.length}, got ${rightValue.elements.length}';
      }
      for (int i = 0; i < leftElems.length; i++) {
        _performMatch(leftElems[i], rightValue.elements[i], variables);
      }
      return;
    }

    // List pattern match e.g. [head | tail] or [1, x, 3]
    if (pattern.startsWith('[') && pattern.endsWith(']')) {
      final inner = pattern.substring(1, pattern.length - 1).trim();
      if (inner.contains('|')) {
        if (rightValue is! List || rightValue.isEmpty) {
          throw 'no match of right hand side value: ${formatElixir(rightValue)}';
        }
        final parts = inner.split('|');
        final headPattern = parts[0].trim();
        final tailPattern = parts[1].trim();

        _performMatch(headPattern, rightValue.first, variables);
        _performMatch(tailPattern, rightValue.sublist(1), variables);
        return;
      }

      if (rightValue is! List) {
        throw 'no match of right hand side value: ${formatElixir(rightValue)}';
      }
      final leftElems = _splitArguments(inner);
      if (leftElems.length != rightValue.length) {
        throw 'list size mismatch: expected ${leftElems.length}, got ${rightValue.length}';
      }
      for (int i = 0; i < leftElems.length; i++) {
        _performMatch(leftElems[i], rightValue[i], variables);
      }
      return;
    }

    // Literal match
    final patternVal = evaluateExpr(pattern, variables);
    if (!_areEqualStructural(patternVal, rightValue)) {
      throw 'no match of right hand side value: ${formatElixir(rightValue)}';
    }
  }

  // Structural equality ==
  static bool _areEqualStructural(dynamic a, dynamic b) {
    if (a == null && b == null) return true;
    if (a is num && b is num) {
      return a.toDouble() == b.toDouble();
    }
    if (a is ElixirAtom && b is ElixirAtom) return a.name == b.name;
    if (a is ElixirPid && b is ElixirPid) return a.id == b.id;
    if (a is ElixirRef && b is ElixirRef) return a.id == b.id;
    if (a is ElixirRange && b is ElixirRange) {
      return a.start == b.start && a.end == b.end && a.step == b.step;
    }
    if (a is ElixirMapSet && b is ElixirMapSet) {
      if (a.set.length != b.set.length) return false;
      for (final x in a.set) {
        bool found = false;
        for (final y in b.set) {
          if (_areEqualStructural(x, y)) {
            found = true;
            break;
          }
        }
        if (!found) return false;
      }
      return true;
    }
    if (a is ElixirTuple && b is ElixirTuple) {
      if (a.elements.length != b.elements.length) return false;
      for (int i = 0; i < a.elements.length; i++) {
        if (!_areEqualStructural(a.elements[i], b.elements[i])) return false;
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (int i = 0; i < a.length; i++) {
        if (!_areEqualStructural(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_areEqualStructural(a[key], b[key])) return false;
      }
      return true;
    }
    return a == b;
  }

  // Strict equality ===
  static bool _areEqualStrict(dynamic a, dynamic b) {
    if (a.runtimeType != b.runtimeType) return false;
    return _areEqualStructural(a, b);
  }

  static bool _isTruthy(dynamic val) {
    if (val == null) return false;
    if (val is bool) return val;
    return true;
  }

  // Helper checking parentheses bounds
  static bool _isWrappedInMatchingParens(String s) {
    if (!s.startsWith('(') || !s.endsWith(')')) return false;
    int depth = 0;
    for (int i = 0; i < s.length - 1; i++) {
      if (s[i] == '(') depth++;
      if (s[i] == ')') depth--;
      if (depth == 0) return false;
    }
    return true;
  }

  // Separates arguments by commas respecting nestings (parenthesis, lists, tuples)
  static List<String> _splitArguments(String argsStr) {
    final List<String> args = [];
    int bracketDepth = 0;
    int braceDepth = 0;
    int parenDepth = 0;
    bool inQuotes = false;
    int fnDepth = 0;
    bool inRegex = false;
    final currentArg = StringBuffer();

    for (int i = 0; i < argsStr.length; i++) {
      final char = argsStr[i];
      if (char == '"') {
        inQuotes = !inQuotes;
        currentArg.write(char);
      } else if (inQuotes) {
        currentArg.write(char);
      } else if (inRegex) {
        if (char == '/' && (i == 0 || argsStr[i - 1] != '\\')) {
          inRegex = false;
        }
        currentArg.write(char);
      } else if (i + 2 < argsStr.length && argsStr.substring(i, i + 3) == '~r/') {
        inRegex = true;
        currentArg.write('~r/');
        i += 2;
      } else if (i + 1 < argsStr.length && argsStr.substring(i, i + 2) == 'fn' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(argsStr[i - 1])) &&
                 (i + 2 >= argsStr.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(argsStr[i + 2]))) {
        fnDepth++;
        currentArg.write('fn');
        i += 1;
      } else if (i + 2 < argsStr.length && argsStr.substring(i, i + 3) == 'end' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(argsStr[i - 1])) &&
                 (i + 3 >= argsStr.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(argsStr[i + 3]))) {
        fnDepth--;
        currentArg.write('end');
        i += 2;
      } else if (char == '[') {
        bracketDepth++;
        currentArg.write(char);
      } else if (char == ']') {
        bracketDepth--;
        currentArg.write(char);
      } else if (char == '{') {
        braceDepth++;
        currentArg.write(char);
      } else if (char == '}') {
        braceDepth--;
        currentArg.write(char);
      } else if (char == '(') {
        parenDepth++;
        currentArg.write(char);
      } else if (char == ')') {
        parenDepth--;
        currentArg.write(char);
      } else if (char == ',' && bracketDepth == 0 && braceDepth == 0 && parenDepth == 0 && fnDepth == 0 && !inRegex) {
        args.add(currentArg.toString().trim());
        currentArg.clear();
      } else {
        currentArg.write(char);
      }
    }
    if (currentArg.isNotEmpty) {
      args.add(currentArg.toString().trim());
    }
    return args;
  }

  // Validator to distinguish composite/unary operators from binary ones
  static bool _isValidBinaryOperator(String expr, int idx, String op) {
    // 1. Check if it is part of a longer operator
    if (op == '=') {
      if (idx > 0) {
        final prev = expr[idx - 1];
        if (prev == '=' || prev == '!' || prev == '<' || prev == '>') return false;
      }
      if (idx + 1 < expr.length) {
        final next = expr[idx + 1];
        if (next == '=') return false;
      }
    } else if (op == '<') {
      if (idx + 1 < expr.length) {
        final next = expr[idx + 1];
        if (next == '=' || next == '>') return false;
      }
    } else if (op == '>') {
      if (idx + 1 < expr.length) {
        final next = expr[idx + 1];
        if (next == '=') return false;
      }
      if (idx > 0) {
        final prev = expr[idx - 1];
        if (prev == '<') return false;
      }
    } else if (op == '+') {
      if (idx > 0 && expr[idx - 1] == '+') return false;
      if (idx + 1 < expr.length && expr[idx + 1] == '+') return false;
    } else if (op == '-') {
      if (idx > 0 && expr[idx - 1] == '-') return false;
      if (idx + 1 < expr.length && expr[idx + 1] == '-') return false;
    }

    // 2. Binary operator must have a valid left-hand side (non-empty, non-operator)
    if (op == '+' || op == '-' || op == '*' || op == '/' || op == '++' || op == '--' || op == '<>') {
      final leftStr = expr.substring(0, idx).trim();
      if (leftStr.isEmpty) return false; // Unary operator (like -15)

      final lastChar = leftStr[leftStr.length - 1];
      const operatorChars = ['+', '-', '*', '/', '=', '<', '>', '&', '|', '!'];
      if (operatorChars.contains(lastChar)) {
        return false;
      }
    }

    return true;
  }

  // Finds operator position index ignoring those inside structures
  static int _findOperatorIndex(String expr, String op) {
    int bracketDepth = 0;
    int braceDepth = 0;
    int parenDepth = 0;
    bool inQuotes = false;
    int fnDepth = 0;
    bool inRegex = false;

    for (int i = 0; i < expr.length - op.length + 1; i++) {
      final char = expr[i];
      if (char == '"') {
        inQuotes = !inQuotes;
        continue;
      }
      if (inQuotes) {
        continue;
      }
      if (inRegex) {
        if (char == '/' && (i == 0 || expr[i - 1] != '\\')) {
          inRegex = false;
        }
        continue;
      }
      if (i + 2 < expr.length && expr.substring(i, i + 3) == '~r/') {
        inRegex = true;
        i += 2;
        continue;
      }
      if (i + 1 < expr.length && expr.substring(i, i + 2) == 'fn' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(expr[i - 1])) &&
                 (i + 2 >= expr.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(expr[i + 2]))) {
        fnDepth++;
        i += 1;
        continue;
      }
      if (i + 2 < expr.length && expr.substring(i, i + 3) == 'end' &&
                 (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(expr[i - 1])) &&
                 (i + 3 >= expr.length || !RegExp(r'[a-zA-Z0-9_]').hasMatch(expr[i + 3]))) {
        fnDepth--;
        i += 2;
        continue;
      }
      if (char == '[') {
        bracketDepth++;
      } else if (char == ']') {
        bracketDepth--;
      } else if (char == '{') {
        braceDepth++;
      } else if (char == '}') {
        braceDepth--;
      } else if (char == '(') {
        parenDepth++;
      } else if (char == ')') {
        parenDepth--;
      } else if (bracketDepth == 0 && braceDepth == 0 && parenDepth == 0 && fnDepth == 0 && !inRegex) {
        if (expr.substring(i, i + op.length) == op) {
          // Verify it is a valid operator in this context
          if (!_isValidBinaryOperator(expr, i, op)) {
            continue;
          }
          
          if (op == 'and' || op == 'or') {
            final before = i > 0 ? expr[i - 1] : ' ';
            final after = i + op.length < expr.length ? expr[i + op.length] : ' ';
            final wordRegex = RegExp(r'[a-zA-Z0-9_]');
            if (wordRegex.hasMatch(before) || wordRegex.hasMatch(after)) {
              continue;
            }
          }
          return i;
        }
      }
    }
    return -1;
  }

  // Formats Dart results to match standard Elixir text format
  static String formatElixir(dynamic value) {
    if (value == null) return 'nil';
    if (value is bool) return value.toString();
    if (value is num) return value.toString();
    if (value is String) return '"$value"';
    if (value is ElixirAtom) return ':${value.name}';
    if (value is ElixirPid) return value.toString();
    if (value is ElixirRef) return value.toString();
    if (value is ElixirRawOutput) return value.text;
    if (value is ElixirFunction) return value.toString();
    if (value is ElixirRange) return value.toString();
    if (value is ElixirMapSet) return value.toString();
    if (value is ElixirRegex) return value.toString();
    if (value is ElixirDate) return value.toString();
    if (value is ElixirTime) return value.toString();
    if (value is ElixirDateTime) return value.toString();
    if (value is ElixirNaiveDateTime) return value.toString();
    if (value is ElixirDuration) return value.toString();
    if (value is ElixirTuple) {
      return '{${value.elements.map(formatElixir).join(', ')}}';
    }
    if (value is List) {
      return '[${value.map(formatElixir).join(', ')}]';
    }
    if (value is Map) {
      final entries = value.entries.map((e) {
        final keyStr = e.key is ElixirAtom ? '${(e.key as ElixirAtom).name}:' : '${formatElixir(e.key)} =>';
        return '$keyStr ${formatElixir(e.value)}';
      }).join(', ');
      return '%{$entries}';
    }
    return value.toString();
  }

  static List<int> _rangeToList(ElixirRange r) {
    final list = <int>[];
    if (r.start <= r.end) {
      for (int i = r.start; i <= r.end; i += r.step) {
        list.add(i);
      }
    } else {
      final step = r.step == 1 ? -1 : -r.step.abs();
      for (int i = r.start; i >= r.end; i += step) {
        list.add(i);
      }
    }
    return list;
  }
}

class ExecutionResult {
  final String output;
  final String error;
  final bool isSuccess;

  const ExecutionResult({
    required this.output,
    required this.error,
    required this.isSuccess,
  });
}
