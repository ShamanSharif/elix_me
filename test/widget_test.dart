import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:elix_me/features/dashboard/providers/gamification_provider.dart';
import 'package:elix_me/core/services/elixir_execution_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Gamification Progress Tests', () {
    test('XP Needed for Next Level Calculations', () {
      final container = ProviderContainer();
      final notifier = container.read(gamificationProvider.notifier);
      
      expect(notifier.xpNeededForNextLevel(1), 150);
      expect(notifier.xpNeededForNextLevel(2), 300);
    });

    test('Add XP and Level Up correctly', () {
      final container = ProviderContainer();
      final notifier = container.read(gamificationProvider.notifier);
      
      expect(container.read(gamificationProvider).xp, 0);
      expect(container.read(gamificationProvider).level, 1);

      notifier.addXp(100);
      expect(container.read(gamificationProvider).xp, 100);
      expect(container.read(gamificationProvider).level, 1);

      final leveledUp = notifier.addXp(100);
      expect(leveledUp, true);
      expect(container.read(gamificationProvider).level, 2);
      expect(container.read(gamificationProvider).xp, 50);
    });

    test('Double level up from large XP gain', () {
      final container = ProviderContainer();
      final notifier = container.read(gamificationProvider.notifier);
      
      notifier.addXp(500);
      
      expect(container.read(gamificationProvider).level, 3);
      expect(container.read(gamificationProvider).xp, 50);
    });

    test('Complete chapter rewards XP and tracks ID', () {
      final container = ProviderContainer();
      final notifier = container.read(gamificationProvider.notifier);
      
      expect(container.read(gamificationProvider).completedChapterIds.contains('basic-types'), false);
      
      notifier.completeChapter('basic-types');
      
      expect(container.read(gamificationProvider).completedChapterIds.contains('basic-types'), true);
      expect(container.read(gamificationProvider).xp, 100);
    });
  });

  group('Elixir Comprehensive Kernel Interpreter Tests', () {
    test('Evaluates arithmetic and division', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('1 + 2 * 3')).output, '7');
      expect((await service.executeCode('div(10, 3)')).output, '3');
      expect((await service.executeCode('rem(10, 3)')).output, '1');
      expect((await service.executeCode('abs(-15)')).output, '15');
      expect((await service.executeCode('round(3.5)')).output, '4');
      expect((await service.executeCode('trunc(3.9)')).output, '3');
    });

    test('Evaluates comparison operators', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('1 < 2')).output, 'true');
      expect((await service.executeCode('3 >= 4')).output, 'false');
      
      // Structural vs Strict equality
      expect((await service.executeCode('5 == 5.0')).output, 'true');
      expect((await service.executeCode('5 === 5.0')).output, 'false');
      expect((await service.executeCode('5 !== 5.0')).output, 'true');
    });

    test('Evaluates string concatenation', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('"hello " <> "world"')).output, '"hello world"');
      expect((await service.executeCode('to_string(:ok)')).output, '"ok"');
      expect((await service.executeCode('to_string(42)')).output, '"42"');
    });

    test('Evaluates list operations', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('[1, 2] ++ [3, 4]')).output, '[1, 2, 3, 4]');
      expect((await service.executeCode('[1, 2, 3] -- [2]')).output, '[1, 3]');
      expect((await service.executeCode('hd([1, 2, 3])')).output, '1');
      expect((await service.executeCode('tl([1, 2, 3])')).output, '[2, 3]');
      expect((await service.executeCode('length([1, 2, 3])')).output, '3');
    });

    test('Evaluates tuple functions', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('elem({:ok, "value"}, 1)')).output, '"value"');
      expect((await service.executeCode('tuple_size({:a, :b, :c})')).output, '3');
      expect((await service.executeCode('put_elem({:ok, 42}, 0, :error)')).output, '{:error, 42}');
    });

    test('Evaluates type checkers', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('is_atom(:ok)')).output, 'true');
      expect((await service.executeCode('is_binary("text")')).output, 'true');
      expect((await service.executeCode('is_list({1, 2})')).output, 'false');
      expect((await service.executeCode('is_tuple({1, 2})')).output, 'true');
      expect((await service.executeCode('is_nil(nil)')).output, 'true');
    });

    test('Evaluates stateful variables and pattern matches', () async {
      final service = ElixirExecutionService();
      
      // Stateful binding
      await service.executeCode('x = 5');
      expect((await service.executeCode('x + 1')).output, '6');
      
      // Tuple pattern matching
      await service.executeCode('{:ok, val} = {:ok, "success"}');
      expect((await service.executeCode('val')).output, '"success"');
      
      // List pattern matching (cons)
      await service.executeCode('[h | t] = [1, 2, 3]');
      expect((await service.executeCode('h')).output, '1');
      expect((await service.executeCode('t')).output, '[2, 3]');
    });

    test('Evaluates pin operator assertions', () async {
      final service = ElixirExecutionService();
      
      await service.executeCode('x = 5');
      
      // Match passes
      final successResult = await service.executeCode('^x = 5');
      expect(successResult.isSuccess, true);
      expect(successResult.output, '5');
      
      // Match fails (throws MatchError)
      final failResult = await service.executeCode('^x = 6');
      expect(failResult.isSuccess, false);
      expect(failResult.error.contains('MatchError') || failResult.error.contains('match'), true);
    });

    test('Evaluates map literals and map_size', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('map_size(%{a: 1, b: 2})')).output, '2');
      expect((await service.executeCode('%{"name" => "Bob"}')).output, '%{"name" => "Bob"}');
    });

    test('Evaluates pipe operator chain', () async {
      final service = ElixirExecutionService();
      
      final result = await service.executeCode('[1, 2] |> hd() |> is_integer()');
      expect(result.output, 'true');
    });

    test('Evaluates range syntax and Range module', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('1..5')).output, '1..5');
      expect((await service.executeCode('1..5//2')).output, '1..5//2');
      expect((await service.executeCode('Range.to_list(1..5)')).output, '[1, 2, 3, 4, 5]');
      expect((await service.executeCode('Range.to_list(1..5//2)')).output, '[1, 3, 5]');
      
      // Implicit range conversion inside Enum
      expect((await service.executeCode('Enum.map(1..3, fn x -> x * 2 end)')).output, '[2, 4, 6]');
      expect((await service.executeCode('Enum.count(1..5)')).output, '5');
    });

    test('Evaluates MapSet operations', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('MapSet.new([1, 2, 2, 3])')).output, 'MapSet.new([1, 2, 3])');
      
      await service.executeCode('s = MapSet.new([1, 2])');
      expect((await service.executeCode('MapSet.member?(s, 2)')).output, 'true');
      expect((await service.executeCode('MapSet.member?(s, 5)')).output, 'false');
      
      expect((await service.executeCode('MapSet.put(s, 3)')).output, 'MapSet.new([1, 2, 3])');
      
      await service.executeCode('s2 = MapSet.new([2, 3])');
      expect((await service.executeCode('MapSet.union(s, s2)')).output, 'MapSet.new([1, 2, 3])');
      expect((await service.executeCode('MapSet.intersection(s, s2)')).output, 'MapSet.new([2])');
      expect((await service.executeCode('MapSet.difference(s, s2)')).output, 'MapSet.new([1])');
    });

    test('Evaluates Keyword lists', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('Keyword.keyword?([{:a, 1}, {:b, 2}])')).output, 'true');
      
      await service.executeCode('opts = [{:debug, true}, {:port, 8080}]');
      expect((await service.executeCode('Keyword.get(opts, :port)')).output, '8080');
      expect((await service.executeCode('Keyword.keys(opts)')).output, '[:debug, :port]');
      expect((await service.executeCode('Keyword.delete(opts, :debug)')).output, '[{:port, 8080}]');
    });

    test('Evaluates Regex sigil and methods', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('Regex.match?(~r/elixir/i, "Elixir")')).output, 'true');
      expect((await service.executeCode('Regex.run(~r/(\\d+)-(\\d+)/, "123-456")')).output, '["123-456", "123", "456"]');
      expect((await service.executeCode('Regex.replace(~r/cats/, "I like cats", "dogs")')).output, '"I like dogs"');
    });

    test('Evaluates Date/Time literals and functions', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('~D[2026-06-24]')).output, '~D[2026-06-24]');
      expect((await service.executeCode('Date.add(~D[2026-06-24], 5)')).output, '~D[2026-06-29]');
      expect((await service.executeCode('Date.compare(~D[2026-06-24], ~D[2026-06-29])')).output, ':lt');
    });

    test('Evaluates Base64 encoding/decoding', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('Base.encode64("elixir")')).output, '"ZWxpeGly"');
      expect((await service.executeCode('Base.decode64("ZWxpeGly")')).output, '{:ok, "elixir"}');
    });

    test('Evaluates Bitwise operations', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('Bitwise.band(2, 3)')).output, '2');
      expect((await service.executeCode('Bitwise.bor(2, 3)')).output, '3');
      expect((await service.executeCode('Bitwise.bsl(1, 2)')).output, '4');
    });

    test('Evaluates Task async/await mock', () async {
      final service = ElixirExecutionService();
      
      await service.executeCode('task = Task.async(fn -> 2 * 3 end)');
      expect((await service.executeCode('Task.await(task)')).output, '6');
    });

    test('Evaluates Path and File utilities', () async {
      final service = ElixirExecutionService();
      
      expect((await service.executeCode('Path.join("usr", "local/bin")')).output, '"usr/local/bin"');
      expect((await service.executeCode('Path.extname("photo.jpg")')).output, '".jpg"');
      expect((await service.executeCode('File.read("hello.txt")')).output, '{:ok, "Simulated file content"}');
      expect((await service.executeCode('File.write("hello.txt", "content")')).output, ':ok');
    });
  });
}
