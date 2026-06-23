import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chapter.dart';

final chaptersRepositoryProvider = Provider((ref) => ChaptersRepository());

final chaptersListProvider = Provider<List<Chapter>>((ref) {
  final repo = ref.watch(chaptersRepositoryProvider);
  return repo.getChapters();
});

final chapterProvider = Provider.family<Chapter?, String>((ref, id) {
  final chapters = ref.watch(chaptersListProvider);
  final index = chapters.indexWhere((ch) => ch.id == id);
  return index != -1 ? chapters[index] : null;
});

class ChaptersRepository {
  List<Chapter> getChapters() {
    return [
      const Chapter(
        id: 'basic-types',
        title: '1. Basic Types',
        description: 'Explore numbers, atoms, strings, lists, and tuples in Elixir.',
        levelRequired: 1,
        quizId: 'basic-types-quiz',
        content: '''
# Elixir Basic Types

Welcome to your first step in learning **Elixir**! Elixir is a dynamic, functional language designed for building scalable and maintainable applications.

Let's explore the fundamental building blocks of Elixir data.

## Numbers
Elixir supports standard integers and floats.

```elixir
# An integer
42

# A float
3.14159

# Operations
10 / 2 # returns float 5.0
div(10, 2) # integer division, returns 5
rem(10, 3) # remainder, returns 1
```

## Atoms
Atoms are constants whose name is their value. They start with a colon `:`. If you are familiar with Ruby or JavaScript, they are similar to symbols.

```elixir
:ok
:error
:hello_world
```
Booleans `true` and `false` are also atoms in Elixir:
```elixir
true == :true
false == :false
```

## Strings
Strings in Elixir are UTF-8 encoded and double-quoted:

```elixir
name = "Elixir"
greeting = "Hello, #{name}!" # String interpolation
IO.puts(greeting)
```

## Lists
Lists are specified in square brackets. Lists are implemented as linked lists, meaning prepending is fast (\(O(1)\)) but appending is slow (\(O(N)\)).

```elixir
list = [1, 2, :three, "four"]

# Prepend
new_list = [0 | list] # [0, 1, 2, :three, "four"]

# Head and Tail
hd(new_list) # returns 0
tl(new_list) # returns [1, 2, :three, "four"]
```

## Tuples
Tuples are stored contiguously in memory. Getting the size of a tuple or accessing an element is fast, but updating or adding elements is expensive because it copies the whole tuple.

```elixir
tuple = {:ok, "success"}
elem(tuple, 1) # returns "success"
tuple_size(tuple) # returns 2
```
''',
      ),
      const Chapter(
        id: 'pattern-matching',
        title: '2. Pattern Matching',
        description: 'Master the power of the match operator and destructure complex data.',
        levelRequired: 1,
        quizId: 'pattern-matching-quiz',
        content: '''
# Pattern Matching in Elixir

In Elixir, the `=` operator is **not** an assignment operator. Instead, it is the **match operator**.

Let's see how it works!

## The Match Operator
The match operator compares the left-hand side (pattern) with the right-hand side (value). If they match, it returns the value. If they do not, it raises a `MatchError`.

```elixir
# Basic assignment (variable binding)
x = 1

# Pattern matching
1 = x # Match! returns 1
2 = x # MatchError!
```

## Destructuring Data
You can destructure lists and tuples easily with pattern matching:

```elixir
# Matching Tuples
{:ok, result} = {:ok, "Finished successfully"}
# result is now "Finished successfully"

{:error, reason} = {:ok, "Finished successfully"}
# MatchError! Because :error does not match :ok
```

```elixir
# Matching Lists
[head | tail] = [1, 2, 3]
# head is 1
# tail is [2, 3]
```

## The Pin Operator
Use the **pin operator** `^` when you want to pattern match against an existing variable's value, rather than re-binding it:

```elixir
x = 1
# Rebind x
x = 2 # x is now 2

# Match without rebinding using pin operator
^x = 3 # MatchError! Because 2 != 3
```
''',
      ),
      const Chapter(
        id: 'modules-functions',
        title: '3. Modules and Functions',
        description: 'Organize logic using modules and write named or anonymous functions.',
        levelRequired: 2,
        quizId: 'modules-functions-quiz',
        content: '''
# Modules and Functions

In Elixir, we group related functions together inside modules.

## Defining Modules
Modules are defined using the `defmodule` macro, and functions inside them are defined using `def`:

```elixir
defmodule Calculator do
  # Named function
  def add(a, b) do
    a + b
  end

  # Short syntax
  def subtract(a, b), do: a - b
end

Calculator.add(5, 3) # returns 8
```

## Private Functions
Private functions are defined using `defp`. They can only be called from inside the module they are defined in:

```elixir
defmodule User do
  def format_name(first, last) do
    assemble(first, last)
  end

  # Private function
  defp assemble(first, last), do: "#{last}, #{first}"
end
```

## Anonymous Functions
Anonymous functions have no name and are defined using `fn` and `end`. They are invoked using a dot `.` followed by parentheses:

```elixir
add = fn a, b -> a + b end
add.(1, 2) # returns 3 (Note the dot!)
```

## The Capture Operator
The capture operator `&` provides a shorthand for capturing named functions or creating anonymous functions:

```elixir
# Capture a named function (takes function name and arity)
fun = &is_atom/1
fun.(:ok) # returns true

# Shorthand for anonymous function
# &1 and &2 represent parameters
multiply = &(&1 * &2)
multiply.(3, 4) # returns 12
```
''',
      ),
      const Chapter(
        id: 'control-flow',
        title: '4. Control Flow',
        description: 'Master conditional logic using case, cond, if, and the with macro.',
        levelRequired: 2,
        quizId: 'control-flow-quiz',
        content: '''
# Control Flow in Elixir

Elixir provides several constructs for conditional branching.

## if and unless
`if` and `unless` are macros. They are useful when you only need to check a single boolean condition:

```elixir
if true do
  "This is true"
else
  "This is false"
end
```

## case
`case` compares a value against multiple patterns. It is very common and uses pattern matching under the hood:

```elixir
case {:ok, "data"} do
  {:ok, val} -> "Success: #{val}"
  {:error, _} -> "Failed"
  _ -> "Default fallback match"
end
```

## cond
Use `cond` when you want to check different conditions that do not rely on pattern matching, but rather evaluate to truthy or falsey:

```elixir
cond do
  2 + 2 == 5 -> "No"
  2 * 2 == 5 -> "No"
  true -> "This is a fallback, like an 'else'"
end
```

## with
The `with` macro is unique and powerful. It allows you to chain multiple pattern matches. If any match fails, it returns the non-matching term immediately (or passes it to an optional `else` block):

```elixir
with {:ok, user_id} <- find_user("Alice"),
     {:ok, profile} <- load_profile(user_id) do
  {:ok, profile}
else
  {:error, reason} -> {:error, "Failed because: #{reason}"}
end
```
''',
      ),
      const Chapter(
        id: 'recursion',
        title: '5. Recursion',
        description: 'Learn loop-less iteration using functional recursion and guard clauses.',
        levelRequired: 3,
        quizId: 'recursion-quiz',
        content: '''
# Recursion in Elixir

Because Elixir is a functional language with **immutable data**, it does not have traditional loop constructs like `for` or `while` loops. Instead, loops are written using **recursion**.

## Simple Recursion
A recursive function is a function that calls itself. It must have a base case to terminate, otherwise it runs infinitely.

```elixir
defmodule Math do
  def sum_list([head | tail], accumulator) do
    sum_list(tail, accumulator + head)
  end

  def sum_list([], accumulator) do
    accumulator
  end
end

Math.sum_list([1, 2, 3], 0) # returns 6
```

## Tail Call Optimization
Elixir supports **Tail Call Optimization (TCO)**. If the recursive call is the very last operation performed by the function, the runtime optimizes the call stack so that it uses constant stack space (\(O(1)\)), preventing stack overflow errors.

```elixir
# Tail-recursive: sum_list calls itself last.
# Non-tail-recursive:
defmodule MathNonTail do
  def factorial(0), do: 1
  def factorial(n), do: n * factorial(n - 1) # Must multiply after return
end
```

## Guard Clauses
Guards let you write more specific matches. They begin with `when`:

```elixir
defmodule Guards do
  def is_positive(n) when n > 0, do: true
  def is_positive(n), do: false
end
```
''',
      ),
      const Chapter(
        id: 'structs-maps',
        title: '6. Structs and Maps',
        description: 'Define custom data schemas with Structs, and manage key-value pairs with Maps.',
        levelRequired: 3,
        quizId: 'structs-maps-quiz',
        content: '''
# Structs and Maps in Elixir

## Maps
Maps are the go-to key-value store in Elixir. They are defined using the `%{}` syntax:

```elixir
# Map with atom keys
map = %{name: "Alice", age: 30}

# Accessing fields
map.name # returns "Alice"
map[:name] # returns "Alice"

# Updating maps (returns a new map)
updated = %{map | age: 31}
```

## Structs
Structs are extensions of maps that bring compile-time guarantees, default values, and module association. They are defined inside a module using `defstruct`:

```elixir
defmodule User do
  defstruct name: "Guest", age: 0
end

# Creating a struct
user = %User{name: "Alice", age: 30}

# Updating a struct (cannot add arbitrary keys!)
new_user = %User{user | age: 31}
```
If you attempt to write `%User{user | invalid_key: 1}`, compilation fails!
''',
      ),
      const Chapter(
        id: 'enums-keywords',
        title: '7. Enums and Keyword Lists',
        description: 'Process lists using the Enum module and work with parameter lists.',
        levelRequired: 4,
        quizId: 'enums-keywords-quiz',
        content: '''
# Enums and Keyword Lists

## Keyword Lists
In Elixir, when we need to pass options to a function, we often use **Keyword Lists**. A Keyword list is a list of 2-item tuples where the first item is an atom:

```elixir
# Long form:
list = [{:primary, true}, {:color, "blue"}]

# Sugar syntax:
list = [primary: true, color: "blue"]

# Accessing
list[:color] # returns "blue"
```
Keyword lists allow duplicate keys and preserve the ordering of keys, unlike Maps.

## The Enum Module
The `Enum` module provides over a hundred functions for working with collections (like lists, maps, and keyword lists):

```elixir
# Map
Enum.map([1, 2, 3], fn x -> x * 2 end) # returns [2, 4, 6]

# Filter
Enum.filter([1, 2, 3, 4], fn x -> rem(x, 2) == 0 end) # returns [2, 4]

# Reduce
Enum.reduce([1, 2, 3], 0, fn x, acc -> x + acc end) # returns 6
```

## Streams (Lazy Collections)
Unlike `Enum` which executes eagerly and creates intermediate lists, the `Stream` module is lazy. It prepares computations and only executes them when passed to an `Enum` function:

```elixir
[1, 2, 3]
|> Stream.map(&(&1 * 2)) # returns a %Stream{} struct (lazy)
|> Enum.to_list() # executes! returns [2, 4, 6]
```
''',
      ),
      const Chapter(
        id: 'otp',
        title: '8. Concurrency and Processes',
        description: 'Understand concurrency basics in Elixir using light-weight processes.',
        levelRequired: 4,
        quizId: 'otp-quiz',
        content: '''
# Concurrency and Processes

In Elixir, all code runs inside processes. Processes are isolated from each other, run concurrent to one another, and communicate via message passing. 

Processes in Elixir are extremely lightweight, costing only kilobytes of memory, unlike OS threads.

## Spawn
The easiest way to start a new process is with `spawn/1`:

```elixir
pid = spawn(fn -> 
  # This runs in a background process
  IO.puts("Hello from process!")
end)
```
`spawn` returns a **Process Identifier (PID)**.

## Send and Receive
Processes communicate by sending and receiving messages.
* `send/2` sends a message to a PID.
* `receive/1` waits for messages matching specific patterns.

```elixir
# Send a message to the current process
send(self(), {:hello, "world"})

# Receive the message
receive do
  {:hello, msg} -> 
    IO.puts("Received: #{msg}")
  {:error, _} -> 
    IO.puts("Failed")
after
  1000 -> 
    IO.puts("Timeout")
end
```
''',
      ),
      const Chapter(
        id: 'agent-genserver',
        title: '9. Agent and GenServer',
        description: 'Dive into stateful concurrent architectures using Agent and GenServer.',
        levelRequired: 5,
        quizId: 'agent-genserver-quiz',
        content: '''
# Agent and GenServer

Elixir provides powerful abstractions on top of basic processes for managing state and structuring client-server loops.

## Agent
An `Agent` is a simple wrapper around state. It is perfect when you only need to get and update state:

```elixir
# Start an agent with an initial state (empty list)
{:ok, agent} = Agent.start_link(fn -> [] end)

# Get state
Agent.get(agent, fn state -> state end) # returns []

# Update state
Agent.update(agent, fn state -> ["apple" | state] end)

Agent.get(agent, fn state -> state end) # returns ["apple"]
```

## GenServer (General Server)
A `GenServer` is a behavior that encapsulates state, handles synchronous requests (`call`), asynchronous requests (`cast`), and standard out-of-band messages (`info`).

```elixir
defmodule Stack do
  use GenServer

  # Client API
  def start_link(default) do
    GenServer.start_link(__MODULE__, default)
  end

  def pop(pid) do
    GenServer.call(pid, :pop)
  end

  def push(pid, element) do
    GenServer.cast(pid, {:push, element})
  end

  # Server Callbacks
  @impl true
  def init(elements) do
    {:ok, elements}
  end

  @impl true
  def handle_call(:pop, _from, [head | tail]) do
    {:reply, head, tail} # reply head, new state is tail
  end

  @impl true
  def handle_cast({:push, element}, state) do
    {:noreply, [element | state]} # no reply, prepend element to state
  end
end
```
''',
      ),
      const Chapter(
        id: 'errors-supervisors',
        title: '10. Error Handling & Supervisors',
        description: 'Write fault-tolerant code using Supervision trees and crash resilience.',
        levelRequired: 5,
        quizId: 'errors-supervisors-quiz',
        content: '''
# Error Handling and Supervision

Elixir promotes a **"Let it crash"** philosophy. Instead of defensively wrapping all code in try/catch structures, Elixir utilizes isolated processes and Supervision trees to recover from failures automatically.

## Raising Errors
You can raise an error using `raise/1` and capture it using `try/rescue` (though try/rescue is rarely used in typical business logic):

```elixir
try do
  raise "Something went wrong"
rescue
  e in RuntimeError -> e.message
end
```

## Links and Monitors
*   **Links** are bi-directional. If two processes are linked, a crash in one causes the other to crash.
*   **Monitors** are uni-directional. If process A monitors process B, A is notified with a message if B crashes, but A does not crash.

```elixir
# Link during spawning
spawn_link(fn -> raise "crash" end)
```

## Supervisors
A **Supervisor** is a process that monitors other child processes and restarts them if they crash. This creates a self-healing supervision tree.

Common restart strategies:
1.  `:one_for_one` - If a child crashes, only that child is restarted.
2.  `:one_for_all` - If a child crashes, all other children are restarted.
3.  `:rest_for_one` - If a child crashes, children defined *after* it in the list are restarted.
''',
      ),
      const Chapter(
        id: 'protocols',
        title: '11. Protocols',
        description: 'Implement polymorphism and extend behaviors to custom structs.',
        levelRequired: 6,
        quizId: 'protocols-quiz',
        content: '''
# Protocols

Protocols are Elixir's mechanism for achieving **polymorphism**. A protocol defines a set of function signatures that can be implemented differently for different data types.

## Defining a Protocol
Use `defprotocol` to define a protocol:

```elixir
defprotocol Utility do
  @doc "Format the data to a pretty string"
  def pretty_print(value)
end
```

## Implementing a Protocol
Use `defimpl` to specify how a protocol behaves for a specific type or struct:

```elixir
defmodule User do
  defstruct [:name, :role]
end

# Implement Utility for User struct
defimpl Utility, for: User do
  def pretty_print(user) do
    "#{user.name} [#{user.role}]"
  end
end

# Implement Utility for Map
defimpl Utility, for: Map do
  def pretty_print(map) do
    "Map with #{map_size(map)} keys"
  end
end
```

Now you can invoke `Utility.pretty_print(term)` on maps or users, and the VM will dynamically dispatch it to the correct implementation!
''',
      ),
      const Chapter(
        id: 'standard-modules-1',
        title: '12. Standard Library I: Data & Time',
        description: 'Explore Ranges, MapSets, Keyword Lists, and Date/Time temporal modules.',
        levelRequired: 6,
        quizId: 'standard-modules-1-quiz',
        content: '''
# Elixir Standard Library (Part 1): Data & Time

Elixir features a rich standard library that includes specialized data structures and date/time support.

## Ranges
Ranges represent a sequence of consecutive integers. They can be created using the `..` operator:

```elixir
# Ascending range
1..10

# Range with custom step (Elixir 1.12+)
1..10//2 # 1, 3, 5, 7, 9

# Decreasing range
10..1//-1

# Converting to a list
Range.to_list(1..5) # [1, 2, 3, 4, 5]
```

## MapSets
A `MapSet` is a collection of unique elements. It is implemented using maps under the hood:

```elixir
set = MapSet.new([1, 2, 3, 3]) # MapSet.new([1, 2, 3])

MapSet.member?(set, 2) # true
MapSet.put(set, 4) # MapSet.new([1, 2, 3, 4])

# Operations
set1 = MapSet.new([1, 2])
set2 = MapSet.new([2, 3])

MapSet.union(set1, set2) # MapSet.new([1, 2, 3])
MapSet.intersection(set1, set2) # MapSet.new([2])
MapSet.difference(set1, set2) # MapSet.new([1])
```

## Keyword Lists
While maps are the general key-value store, `Keyword` lists are lists of 2-item tuples where keys are atoms. They are typically used for options:

```elixir
options = [debug: true, port: 8080]

Keyword.keyword?(options) # true
Keyword.get(options, :port) # 8080
Keyword.keys(options) # [:debug, :port]
```

## Date and Time Modules
Elixir provides separate modules for dates, times, and zones:

*   `Date`: Repesents a date (year, month, day).
*   `Time`: Represents time without date context (hour, minute, second).
*   `DateTime`: Represents absolute datetime with UTC timezone.
*   `NaiveDateTime`: Represents datetime without a timezone.
*   `Duration`: Represents duration elapsed.

```elixir
# Literals
date = ~D[2026-06-24]
time = ~T[23:00:00]
naive = ~N[2026-06-24 23:00:00]

# Helper functions
Date.utc_today()
Time.utc_now()
DateTime.utc_now()

# Operations
Date.add(~D[2026-06-24], 5) # ~D[2026-06-29]
Date.compare(~D[2026-06-24], ~D[2026-06-29]) # :lt
```
''',
      ),
      const Chapter(
        id: 'standard-modules-2',
        title: '13. Standard Library II: Utilities & I/O',
        description: 'Master Regex, URIs, Base64, Bitwise, Filesystem operations, and concurrent Tasks.',
        levelRequired: 7,
        quizId: 'standard-modules-2-quiz',
        content: '''
# Elixir Standard Library (Part 2): Utilities & I/O

This chapter covers utility modules, system interaction, and task controls.

## Regular Expressions (Regex)
Regexes are compiled using the `~r` sigil:

```elixir
regex = ~r/elixir/i # case insensitive

Regex.match?(regex, "Elixir is awesome") # true
Regex.run(~r/(\d+)-(\d+)/, "123-456") # ["123-456", "123", "456"]
Regex.replace(~r/cats/, "I like cats", "dogs") # "I like dogs"
```

## URIs
The `URI` module provides functions for parsing, encoding, and decoding URIs:

```elixir
uri = URI.parse("https://elixir-lang.org")
uri.host # "elixir-lang.org"
uri.scheme # "https"

URI.encode("hello world") # "hello%20world"
URI.decode("hello%20world") # "hello world"
```

## Base
The `Base` module provides functions for base encoding/decoding, such as Base64:

```elixir
Base.encode64("elixir") # "ZWxpeGly"
Base.decode64("ZWxpeGly") # {:ok, "elixir"}
```

## Bitwise
The `Bitwise` module provides bitwise operators:

```elixir
import Bitwise

band(2, 3) # bitwise AND -> 2
bor(2, 3) # bitwise OR -> 3
bsl(1, 2) # bitwise Shift Left -> 4
```

## System and Path
*   `System` interacts with the host operating system.
*   `Path` manipulates file-system paths.

```elixir
System.version() # "1.20.2"
System.os_time() # Unix epoch milliseconds

Path.join("usr", "local/bin") # "usr/local/bin"
Path.extname("photo.jpg") # ".jpg"
```

## File
The `File` module contains functions for reading and writing files:

```elixir
# Write a file
File.write("hello.txt", "Hello World") # :ok

# Read a file (returns tuple status)
case File.read("hello.txt") do
  {:ok, content} -> IO.puts(content)
  {:error, reason} -> IO.puts("Failed to read: #{reason}")
end
```

## Tasks
A `Task` represents a concurrent computation. They are processes designed to calculate a specific value in the background:

```elixir
# Start an async task
task = Task.async(fn -> 2 * 2 end)

# Wait for the task output (blocks current process until ready)
Task.await(task) # 4
```
''',
      ),
    ];
  }
}
