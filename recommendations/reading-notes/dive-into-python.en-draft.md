# Dive Into Python

Many programming books teach a long list of syntax before showing a complete program. Mark Pilgrim takes the opposite route. He puts a database connection-string function on the table, then takes it apart: how does the dictionary work, why does a function have attributes, and what is that compact expression actually doing?

Later you will parse files, inspect network requests, test a Roman-numeral converter and time a surname-encoding program. This guide follows the May 2004 draft, written for Python 2. Much of its syntax, libraries and services are historical; use current Python documentation when putting an idea into practice.

## 1. Find the Python you are running
Keywords: installation, platform, version, path, interactive shell
Questions: If several Python versions are installed, which one did your command start? What can an interactive shell help you explore?

The author walks through Windows, Mac and Linux installation as they stood at the time, repeatedly asking readers to notice the executable path. A computer may have more than one version, and the same command does not always start the one you expect.

In an interactive shell, you can try an expression, assign a variable and see the result immediately. The installers and operating-system versions here are historical; consult current installation guidance before trying them.

## 2. Put the whole program on the table
Keywords: functions, docstrings, objects, imports, indentation
Questions: How does a dictionary become a connection string? Why can you inspect a function without calling it?

Rather than catalog every rule first, Pilgrim opens with `odbchelper.py`, which turns server and database parameters into a string. He then unpacks the function definition, docstring, indentation and import until the compact line becomes legible.

A function is an object whose documentation can be inspected. A module also has a different `__name__` when run directly than when imported. The password in the example is demonstration data; real credentials should not be hard-coded this way.

## 3. Dictionaries, lists and tuples
Keywords: dictionaries, lists, tuples, comprehensions, strings
Questions: Why does adding a list to a list sometimes create a nested item? How does each connection parameter become text?

A dictionary associates keys with values; a list preserves an order and can be sliced, appended to or extended; tuple elements cannot be reassigned. The distinction between `append` and `extend` is especially tangible: the former adds the list as one item, the latter adds its items individually.

A list comprehension turns each key-value pair into text, and `join` puts semicolons between the pieces. Claims in the book about dictionary ordering, tuple methods and the return value of `items` describe the old environment and should not be applied unchanged today.

## 4. A program looks at itself
Keywords: introspection, getattr, defaults, filtering, lambda
Questions: If you do not know a method name beforehand, can you find it and call it? Do `and` and `or` always return a Boolean?

`apihelper.py` takes an object and lists callable methods with their documentation. It uses `dir` to find names, `getattr` to retrieve attributes and a filter to discard what it does not need. Functions are objects: they can be stored, passed and called.

The old `and/or` selection trick can choose the wrong branch when the desired value is false. It is useful for understanding operand semantics; a modern conditional expression is usually clearer. One passage also incorrectly describes what two-argument `getattr` does when an attribute is missing.

## 5. An object that reads music tags
Keywords: classes, inheritance, instances, special methods, attributes
Questions: Why can assigning a filename cause a file to be read? How does a class attribute differ from an instance attribute?

Pilgrim builds `FileInfo` and `MP3FileInfo` to behave like dictionaries. Setting a filename triggers a special method that reads ID3v1 tags and fills fields such as title and artist. An ordinary-looking assignment is connected to a longer chain of work.

The example opens a discussion of initialization, inheritance, `__getitem__`, `__setitem__` and class attributes. Double-underscore names are mangled, not protected by strict access control; garbage-collection details also vary across Python implementations.

## 6. When a file operation fails
Keywords: exceptions, files, resource cleanup, directories, dynamic selection
Questions: How does an exception give a program a chance to respond to a missing file? What happens to an open resource if reading fails?

The MP3 example continues: the program reads a tag at the end of a file, handles errors and uses `finally` to close the resource. The author also distinguishes writing from appending: opening in write mode can overwrite existing contents.

He then walks a directory and chooses a handler class by extension. The framework shows paths, loops and dynamic lookup working together. Its decision to ignore every I/O error silently is not a general production error-handling recipe.

## 7. The road to regular expressions
Keywords: regular expressions, boundaries, groups, Roman numerals, phone numbers
Questions: Why can replacing ROAD with RD damage BROAD? What should you check after a pattern matches the examples you started with?

A simple address replacement unexpectedly changes BROAD as well as ROAD. From that small mishap, the author introduces word boundaries and anchors, then uses Roman numerals to explain optional pieces, repetition and groups.

The phone-number example keeps meeting new formats: spaces, parentheses, extensions and prefixes. Each fix calls for checking that earlier examples still work. The final pattern serves the book's particular inputs; it is not a universal phone-number validator.

## 8. Change the words, leave the tags
Keywords: HTML, parser, callbacks, namespaces, text transformation
Questions: How might you turn a page's prose into a silly dialect while preserving its tags? How does a parser find the handler for a tag?

The parser breaks HTML into start tags, end tags and text, then reconstructs it. A “dialectizer” transforms ordinary text while leaving `pre` code blocks alone. The example is whimsical, but it makes the flow through layers of handlers visible.

Along the way, Pilgrim introduces local and global namespaces, formatting and dynamic dispatch. The SGML parser and script-handling advice are historical and should not be used as a modern HTML security approach.

## 9. XML writes like “Kant”
Keywords: XML, DOM, packages, Unicode, nodes
Questions: Why can whitespace appear as a node in an XML tree? How can a program combine rules into randomly generated prose?

An example reads an XML grammar and generates paragraphs that sound philosophical without necessarily making sense. Following it, the author introduces packages, the DOM tree, elements, attributes and text nodes; even a newline can appear as a node.

The chapter also discusses characters and encodings. Its description of Unicode as fixed at two bytes, and its claims about support for larger code points, are outdated. Use current documentation when working with modern text.

## 10. One interface, different pipes
Keywords: streams, standard input, pipes, node cache, command line
Questions: Why can the same parser read from a file, network response or in-memory string? How do direct children differ from all descendants?

The author wraps files, network responses and strings in readable objects, so a parser need not be rewritten for each source. Standard input and pipes then let one program's output become another program's input.

The Kant generator also caches nodes, dispatches handlers by node type and accepts command-line options. It illustrates a shared interface; its automatic guessing of input sources is not a ready-made design for untrusted input.

## 11. Don't fetch the same data every time
Keywords: HTTP, ETag, 304, redirects, compression
Questions: If you fetch a feed every hour, how can you avoid downloading an unchanged copy? How do temporary and permanent redirects differ?

Suppose you poll a news feed. The server may provide a modification time or ETag; send it back later and a 304 response lets your client reuse its saved copy instead of downloading identical content again.

Pilgrim also follows redirects, handles gzip and reads request and response headers. The examples use Python 2 networking modules and historical HTTP addresses. The protocol ideas are useful, but real implementations need current interfaces and security practices.

## 12. The envelope behind a remote call
Keywords: SOAP, WSDL, proxy, parameters, faults
Questions: What happens behind a call that looks like a local function? Why is a service description useful without explaining every parameter's meaning?

A temperature lookup looks like an ordinary function call. Behind it, a proxy constructs an XML request, sends it away and converts the response. The author opens these envelopes to show how SOAP and WSDL describe services, arguments and return values.

Historical Google search examples and fault messages show how namespaces, argument types and keys can go wrong. The old services and dependencies may no longer work; read for the collaboration mechanism, not a promise that the addresses remain usable.

## 13. Define what correct means first
Keywords: unit tests, requirements, known values, bad input, round trips
Questions: How can a test exist before the Roman-numeral converter? Does converting there and back prove both directions are correct?

Before writing the converter, Pilgrim specifies its behavior and tests known values, out-of-range numbers, malformed strings and case. A test is not just a label added at the end: it forces you to say what should happen.

He also converts every number to a numeral and back. That round trip is useful, but cannot alone prove correctness: matching errors in both directions could cancel each other. Independently checked examples still matter.

## 14. Watch tests turn green
Keywords: test first, stubs, conversion, validation, feedback
Questions: What will the report say when a function does nothing? Why test bad input after good input starts working?

Start with empty functions and the tests fail. The author then adds integer-to-numeral conversion, range checks, the reverse conversion and format validation in stages. After each change he runs the tests and watches which failures remain.

The work becomes a sequence of observable steps. A green report shows the existing tests passed; it does not prove nothing was missed. The next chapter finds an empty string that escaped them.

## 15. Green tests meet an empty string
Keywords: regression tests, bugs, changing requirements, refactoring, performance
Questions: How can an empty string reveal a bug after the tests pass? What should change when the requirements change?

The original regular expression accepts an empty string unexpectedly. Pilgrim first adds a failing test, then fixes the code and checks that older tests still pass. When the allowed range expands from 3999 to 4999, the tests and implementation change together.

He compares compiled patterns, readable expressions and a pair of lookup tables. His timing numbers belong to that old environment; the lasting lesson is to verify behavior and measure whether a change helps.

## 16. Gather the tests
Keywords: regression tests, filter, map, dynamic imports, test suites
Questions: How can many test files be run together? What is the difference between filtering data and transforming it?

A small script finds test files by name, turns filenames into module names, imports them and combines the tests. It demonstrates filtering and mapping: keep the data you need, then turn it into the form needed next.

The `map` and `filter` behavior described is Python 2 behavior; modern Python returns iterators. Whether you use a comprehension or a loop, clarity and the particular problem matter more than making code as short as possible.

## 17. Plural rules become replaceable parts
Keywords: plural rules, function objects, closures, rule files, generators
Questions: Why can a growing chain of pluralization rules become difficult to maintain? Once rules live in a file, how can the program read only what it needs?

From `vacancy` becoming `vacancies` to `day` simply gaining an s, the author builds a deliberately incomplete set of English plural rules. He separates matching and transformation into functions, makes rules data and eventually moves them into a file.

A generator produces rules one at a time, so a match need not wait for every rule to be processed. Closures, anonymous functions and generators are flexible, but too much abstraction can leave the next debugger scratching their head.

## 18. Before optimizing, get a stopwatch
Keywords: performance, measurement, Soundex, strings, maintainability
Questions: Is this piece of code worth optimizing? If a method is faster for a short name, does that prove it is faster for every input?

The author times variants of a Soundex surname encoder, comparing regular expressions, loops, character mappings and string operations. Clever-looking code is not always faster, and a change can help some inputs more than others.

Speed is not the only measure: is a tiny gain worth compressing code into an unreadable line? One input-validation condition in the book contains a logic error, and its timings depend on an old environment. Keep the habit of measuring and checking behavior rather than copying its rankings.
