# Code: Quick Guide

After lights-out, two friends still have things to say. Their bedroom windows face each other, so they reach for flashlights. Drawing letters in the air is hard to follow; counting blinks takes so long that even a greeting becomes work.

Charles Petzold follows that small problem into telegraphs, relays and circuits that make decisions. Piece by piece, he builds a computer on paper: first an adder, then memory, then a machine that can follow a program. Numbers, writing, pictures and sound all become things a machine can represent.

The first edition comes from a time when personal computers looked quite different. Its pleasure lies in seeing each part earn its place in the next construction. Treat descriptions of contemporary hardware and software as a snapshot of that era, and give yourself time to follow the circuits.

Questions to bring along:
- How can two simple signal states carry letters, numbers and images?
- How do switches and relays combine to calculate and remember?
- What conventions turn a program or a picture into patterns a machine can handle?

## Chapter 1: Best Friends
Keywords: flashlights, Morse code, timing, shared conventions
Questions: Why is drawing letters with a flashlight so hard to read? How do pauses separate signals, letters and words?
Points: A moving light is difficult to assemble into a letter; counting blinks takes time; Morse code combines short and long signals with pauses.
Overview:
A friend waves a flashlight in the opposite window, tracing circles and strokes in the dark. You try to assemble them into letters. It is harder than either of you expected.

Counting blinks for each letter works, but even a short greeting demands many presses. Morse code offers shorter patterns of long and short signals, with pauses to distinguish the parts. Frequently used letters tend to get the shorter patterns.

Petzold then looks at speech, writing and Braille as different ways to convey information. Before the flashlight can say anything, both friends need to agree on how to read it.

## Chapter 2: Codes and Combinations
Keywords: decoding tree, binary choices, combinations, powers of two
Questions: How can a receiver find a letter without scanning an alphabetical table? What happens when another signal position is added?
Points: A decoding tree branches according to each signal; n binary positions allow 2ⁿ patterns; Morse characters of different lengths also need pauses.
Overview:
Sending is easy when you know the letter and can look up its code. Receiving reverses the problem: a sequence arrives, and the letter has to be found.

Petzold rearranges the choices into a branching tree. Take one branch for a dot and the other for a dash; each new signal doubles the number of possible paths. Three positions give eight patterns, four give sixteen.

That count concerns patterns of a fixed length. Morse letters have different lengths, so the receiver still needs the pauses to know when a letter has ended and a new walk through the tree can begin.

## Chapter 3: Braille and Binary Codes
Keywords: Braille cell, touch, combinations, number indicator
Questions: How many patterns can six raised-or-flat positions make? Why can the same pattern mean a letter in one context and a number in another?
Points: A six-position cell has 64 possible patterns; symbols can take different roles in context; indicators can change how following symbols are read.
Overview:
Louis Braille encountered raised-dot writing and adapted the idea into a system that could be read and written by touch. Petzold asks us to examine one small cell, two positions across and three down.

Each position can be raised or flat, giving sixty-four combinations. Those patterns must do a lot of work. In the English Braille system described in the book, an indicator can tell the reader to interpret following symbols as numbers; another signals a capital letter.

The historical account and conventions belong to the system the author describes. Watch how context makes a limited set of patterns more useful without requiring a new pattern for every possible meaning.

## Chapter 4: Anatomy of a Flashlight
Keywords: circuit, battery, current, resistance, switch
Questions: Why does the bulb go dark when a wire is disconnected? How do voltage and resistance affect current in the circuit?
Points: A working lamp needs a complete circuit; a battery supplies a potential difference through chemical reactions; a switch opens or closes the path.
Overview:
Take the flashlight apart in your mind: batteries, a bulb, wires and a switch. Break the path at any point and the bulb goes out. Close it and the battery's chemical reactions can drive charge around the circuit.

Petzold uses this familiar object to introduce voltage, current, resistance and power. He also points out a practical wrinkle: a filament's resistance changes as it heats, so a cold measurement does not tell the whole story of a glowing bulb.

Return now to the humble switch. It has two useful states, open and closed. Earlier, two kinds of signal helped friends communicate; here is an electrical device whose two states can be put to work.

## Chapter 5: Seeing Around Corners
Keywords: wires, common connection, ground, resistance, distance
Questions: How can a signal reach a friend whose window no longer faces yours? Why does a longer wire make the bulb harder to light?
Points: Wires carry signals beyond the line of sight; two circuits can share a connection; wire resistance limits the distance of a simple circuit.
Overview:
The new best friend lives next door, but both bedroom windows face the same way. No amount of pointing a flashlight straight ahead will reach the other room. Put the switch at one end, the bulb at the other, and connect them with wire.

Give each friend a circuit and both can send. The author then shows how the circuits can share part of their connection and discusses the historical use of the earth as part of a return path, including the resistance of soil and electrodes.

Wire has resistance too. Stretch it far enough and the current becomes too small to light the bulb properly. Telegraph builders faced a similar problem: once a signal grows weak, who will pass it along?

## Chapter 6: Telegraphs and Relays
Keywords: telegraph, electromagnet, relay, repeater
Questions: How does a telegraph receiver turn a signal into something an operator can hear? How can a weak incoming signal control a fresh outgoing one?
Points: Electric current can control an electromagnet; operators distinguish Morse signals by timing; a relay uses one circuit to switch another.
Overview:
Imagine being hired at a lonely telegraph station between two distant cities. You hear a message from the east and send it west. With practice you can nearly do both at once, but your fingers still have to follow every click.

Now imagine linking the moving receiver to the sending key. A real relay uses an electromagnet and contacts: current in one circuit moves a switch that controls another circuit with its own supply. The message can continue with a renewed signal.

A relay is a switch, but electricity can operate it. Petzold puts it aside for the moment; once we can express numbers in binary, that little device will return as a building block for calculation.

## Chapter 7: Our Ten Digits
Keywords: decimal, place value, zero, number representation
Questions: Why does the digit 2 represent different amounts in 25 and 205? What problem does zero solve in positional notation?
Points: A numeral is a representation rather than the quantity itself; decimal places correspond to powers of ten; zero preserves an empty place.
Overview:
Four ducks can be recorded with four little pictures or with a single numeral. After a look at Roman numerals, Petzold returns to the familiar decimal system and asks what makes its compact notation work.

Position matters. In 4825, the 4 counts thousands, the 8 hundreds, the 2 tens and the 5 ones. Zero keeps an empty place visible, so 25, 205 and 250 do not collapse into the same writing.

The places to the right of the decimal point follow the same pattern in the other direction: tenths, hundredths and so on. Once place value feels comfortable, changing the base becomes much less mysterious.

## Chapter 8: Alternatives to Ten
Keywords: number bases, octal, binary, place value, carry
Questions: Why can the written number 10 stand for different quantities in different bases? What quantity does each position represent in binary?
Points: A base determines the available digits; place values grow as powers of the base; binary states can be represented by electrical states.
Overview:
Suppose cartoon characters, with four fingers on each hand, found it natural to count in eights. After 7 they would write 10. Those two familiar marks would represent a different quantity from decimal ten.

Petzold then invites dolphins to count with only two digits, 0 and 1. Binary numbers become long quickly, but the rule is consistent: from right to left, the places count ones, twos, fours, eights and onward.

Look back at the flashlight. Its switch can be open or closed. Agree which state means 0 and which means 1, and a collection of such circuits can represent a binary number.

## Chapter 9: Bit by Bit by Bit
Keywords: bit, convention, redundancy, film, barcode
Questions: How many possibilities does one additional bit provide? Why does a checkout scanner check more than just the product digits?
Points: n bits allow up to 2ⁿ patterns; the meaning of a pattern depends on an agreed code; redundancy and checks help detect some errors.
Overview:
A light in a window can be agreed to mean “come,” while darkness means “do not.” The message may matter enormously, yet choosing between two possibilities takes just one bit. Add a bit and the number of patterns doubles.

The examples move from a film canister to a soup can. Conductive and insulated patches tell a camera about its film; a barcode includes patterns for orientation and checking as well as product digits.

A string of zeros and ones never announces its own meaning. It could represent a film rating, a product identifier or something else entirely. Sender and receiver need the same agreement before the bits become useful.

## Chapter 10: Logic and Switches
Keywords: Boolean algebra, AND, OR, series, parallel
Questions: How can a long list of conditions for choosing a cat become a logical expression? What do switches in series and parallel each test?
Points: Boolean operations combine true and false conditions; switches in series must all close to complete the path; parallel paths conduct when at least one is closed.
Overview:
You enter a pet shop with a complicated list of preferences. Some cats qualify because of color and whether they are neutered; a black cat has a rule of its own. The shopkeeper could write the conditions down and check each candidate.

Boolean algebra gives that decision a structure. AND asks for conditions to hold together; OR allows more than one route to an acceptable result. Petzold writes the cat preferences as an expression, then returns to batteries and bulbs.

Two switches in series both have to close before the lamp lights. In parallel, either branch can complete a path. The lamp now reports a simple decision; next, relays will make it possible to pass that result to another circuit.

## Chapter 11: Gates
Keywords: relay, logic gates, decoder, inversion
Questions: How can one circuit's output control another? How can two choices become four separate color signals?
Points: A relay can be controlled electrically; gates can be combined; a decoder turns an input pattern into a selected output.
Overview:
The cat-selection circuit needs quite a few switches, all operated by hand. A relay offers another possibility: current in one circuit can move a switch in another, allowing one result to control the next step.

Petzold assembles relays into AND, OR and inverter circuits, then combines them. Two switches can encode four possible colors; a decoder produces a separate output for each choice, with only the selected one active.

The diagrams soon become crowded, so standard gate symbols stand in for the individual relays. Inverted outputs and De Morgan's laws give us different ways to express the same logic. The pieces are ready for an adder.

## Chapter 12: A Binary Adding Machine
Keywords: XOR, carry, half adder, full adder
Questions: Which gates produce the sum and carry of two bits? Why is a half adder insufficient for every column of a longer sum?
Points: XOR produces the sum bit of two inputs; AND produces their carry; a full adder also accepts a carry from the previous column.
Overview:
The interesting case in binary addition is 1 plus 1: write 0 and carry 1. Petzold separates those two outputs and finds that XOR gives the sum bit while AND gives the carry.

Together they make a half adder. It adds two bits but cannot accept a carry arriving from the previous column. Combining two half adders with another gate produces a full adder that handles all three inputs.

Line up eight full adders and pass each carry to its neighbor: an eight-bit adder takes shape. The carry has to ripple through the chain, so the author also mentions faster designs that look ahead.

## Chapter 13: But What About Subtraction?
Keywords: complement, XOR, subtraction, signed numbers, overflow
Questions: Can the adder we already built perform subtraction? Why can the same eight bits sometimes represent a negative number?
Points: Inverting binary digits and adding one forms a two's complement; an adder can use control signals for subtraction; fixed width makes overflow significant.
Overview:
Borrowing makes subtraction awkward to wire. Petzold first takes a detour through decimal complements, then applies the idea in binary: invert the number being subtracted, add it to the first number and add one.

XOR gates get a new assignment. In one control state they let the input pass unchanged; in the other they flip every bit. The same adder can therefore participate in both addition and subtraction.

If eight-bit values are interpreted using two's complement, their signed range differs from the unsigned range. A bit pattern needs an interpretation before it has a numerical meaning, and an out-of-range result needs careful attention.

## Chapter 14: Feedback and Flip-Flops
Keywords: feedback, oscillator, latch, clock, counter
Questions: Why can a lamp retain its state after both switches return to their original positions? How can feeding an output back help make a counter?
Points: Feedback can create oscillation or stable states; a latch can retain one bit; clocked flip-flops can be combined into a counter.
Overview:
A relay turns itself off, its contact springs back, and the circuit turns on again. Repeat the motion quickly and you have a buzzer; electrically, it is an oscillator.

Wire feedback differently and the lamp can remember. Press and release one switch and it stays on; press the other and it stays off. The switch positions are the same afterward, but the outcome depends on what happened before.

Petzold extends one stored bit into a latch, compares level and edge triggering, and connects flip-flops so they change in sequence. Their outputs trace out binary numbers: the circuit has learned to count.

## Chapter 15: Bytes and Hex
Keywords: byte, nibble, hexadecimal, binary grouping
Questions: Why can one byte be written with exactly two hexadecimal digits? How do you know whether the same byte is signed or unsigned?
Points: A byte usually contains eight bits; one hexadecimal digit corresponds to four bits; interpretation still determines a bit pattern's value.
Overview:
A long row of zeros and ones is easy to misread. Octal shortens it, but groups of three bits do not divide an eight-bit byte neatly. Hexadecimal offers a tidier grouping.

After 0 through 9, hexadecimal uses A through F. Each digit matches four binary positions, so the byte 10110110 can be written as B6.

The shorter notation does not remove the need for an agreement. The same byte can be read as an unsigned quantity or as a negative two's-complement value. Ask which interpretation is intended before deciding what the number means.

## Chapter 16: An Assemblage of Memory
Keywords: latch, address, decoder, selector, RAM
Questions: How can an address select one of many storage locations? Why does the relay memory lose its contents when power is removed?
Points: Latches retain data; an address selects a location for reading and writing; the relay memory described requires power to retain its state.
Overview:
One latch can remember one bit; eight side by side can hold a byte. Once there are many groups of data, another problem appears: how do we choose which one to read or change?

The author uses an address to control a decoder that sends the write signal to the selected location. The same address controls a selector on the way out. Each additional address bit doubles the number of distinguishable locations.

A control panel lets a person take over and inspect or write the imagined memory. Remember what it is made of: remove the supply, and the electromagnets release their contacts. The stored contents disappear with them.

## Chapter 17: Automation
Keywords: accumulator, instruction, program counter, conditional jump, loop
Questions: How does the machine know when to load, add or stop? How can a sequential machine repeat a calculation and end at the right time?
Points: Operation codes select actions in the same hardware; addresses allow data to be revisited; conditional jumps control repetition.
Overview:
An adder that automatically reads a list of numbers sounds convenient, until it keeps going and eventually adds the list a second time. Petzold gives it a way to stop, then adds operations to load, add, subtract and store.

Operation codes tell the hardware what to do. Addresses let later instructions return to data or reuse a result. Code and data eventually share the same memory, so what a byte means depends on how it is being used.

A jump sends execution elsewhere; a conditional jump first checks a flag. The author uses repeated addition to multiply, then reveals a bug when the program is run a second time. Designing the instructions has become as important as wiring the machine.

## Chapter 18: From Abaci to Chips
Keywords: mechanical calculation, punched cards, relays, transistors, integrated circuits
Questions: What problems besides arithmetic did automatic calculation have to solve? How did engineers reduce the work of connecting so many small components?
Points: Calculating devices took mechanical and electronic forms; tubes and transistors can form logic circuits; integrated circuits combine components on a chip.
Overview:
The camera pulls back from our paper computer. Abaci, mechanical calculators, Babbage's designs and census punch cards each solved a problem and left others behind.

Vacuum tubes and transistors could perform switching after relays. A smaller transistor did not by itself eliminate the work of wiring everything together; integrated circuits made it possible to fabricate components and connections together.

The chapter turns to chip manuals and processors from the 1970s. Their prices, capacities and speeds belong to that period. Follow the trade-offs among performance, power and cost instead of treating those figures as current.

## Chapter 19: Two Classic Microprocessors
Keywords: 8080, 6800, registers, instruction set, byte order
Questions: Why does a processor need registers and a stack? Why can the same two bytes produce different addresses on different processors?
Points: A processor executes its own machine instructions; registers and the stack retain intermediate state; multibyte values require a byte-order convention.
Overview:
Petzold puts the 8080 and 6800 side by side, examining how their pins and instructions communicate with memory. Both can load, calculate and branch, but their instruction sets and register arrangements differ.

Registers hold values the processor is using. The stack behaves like a pile of folders: the last one placed on top comes off first. A subroutine can save a return address there and restore it when its work is done.

The chips even arrange the bytes of an address differently: one puts the low-order byte first, the other the high-order byte. Without an agreement, the very same bytes can point to different locations.

## Chapter 20: ASCII and a Cast of Characters
Keywords: character encoding, ASCII, control characters, Unicode, text
Questions: Why need the character “2” and the number 2 have different codes? What happens when an encoding has too few places for the world's writing systems?
Points: Character encodings assign codes to symbols; control characters perform functions such as line movement; exchanging text requires an agreed encoding.
Overview:
The digit 2 in a sentence is a character, stored alongside letters and spaces. The numerical value 2 used in a calculation has a different job. Their appearance on screen does not guarantee the same internal representation.

An early telegraph code reused positions by shifting between letter and figure modes. If a message ended without shifting back, the next message could begin as nonsense. ASCII instead assigned codes to English letters, digits and control functions.

The book also raises the difficulty of supporting many languages. Its claim that Unicode always uses two bytes is outdated: Unicode's code space is larger, and UTF-8 and UTF-16 use variable-length encodings. Read the original problem alongside the later solution.

## Chapter 21: Get on the Bus
Keywords: bus, memory, display, keyboard, disk
Questions: How can several devices share data lines with a processor? What happens between pressing a key and identifying it?
Points: A bus connects the processor and peripherals; address and control signals select operations; displays, keyboards and storage use different interfaces.
Overview:
A processor needs memory, a display, a keyboard and a disk. Petzold connects them through a bus: addresses select destinations, data lines carry values and control signals say what should happen.

When several devices share a line, they cannot all drive conflicting values at once. A tri-state output lets an unselected device effectively step aside while the selected device responds.

A display turns character codes or pixel values into an image. A keyboard scans for a pressed key; a disk keeps information after power is removed. Familiar input and output depend on all of these parts cooperating.

## Chapter 22: The Operating System
Keywords: booting, file system, CP/M, interface, Unix
Questions: How does a newly powered machine find its first program? Why need an application not know every detail of every keyboard and disk?
Points: A bootstrap loads further system software; a file system tracks named data and locations; operating-system interfaces provide common services.
Overview:
Switch on the newly assembled computer and the display fills with random characters. Memory is not yet prepared. The author starts there, adding a bootstrap, keyboard handling and commands one step at a time.

As programs multiply, keeping a handwritten list of disk sectors becomes a chore. A file system lets people name their work and records where the pieces are stored. CP/M offers a concrete example of directories and allocation.

An operating system also offers services to applications. A program can request a file or display text while system components handle the particular hardware. The chapter follows these ideas through DOS, Unix and multitasking.

## Chapter 23: Fixed Point, Floating Point
Keywords: fixed point, floating point, significand, exponent, rounding
Questions: Why might money and astronomical distances need different representations? How can two different numbers become the same finite floating-point value?
Points: Fixed-point formats assume a position for the radix point; floating-point formats separate sign, exponent and significand; finite precision introduces rounding.
Overview:
Two decimal places are convenient when recording dollars and cents. A format that must also accommodate the distance to the Sun and the size of an atom faces a much wider range. Floating point borrows from scientific notation and stores an exponent alongside a significand.

Petzold opens up the binary single-precision format. Its finite bits cannot distinguish every number: around some magnitudes, even neighboring integers can round to the same stored value. Small differences in money can disappear too.

One formula in the book gives the wrong exponent for single-precision subnormal numbers; it is −126. The broader question is worth keeping in view: how do the range and precision of a chosen format shape a calculation?

## Chapter 24: Languages High and Low
Keywords: assembler, compiler, variables, loops, programming languages
Questions: How do mnemonics become instructions a processor can execute? What needs to change when a program targets a different processor?
Points: An assembler translates assembly notation into machine code; high-level languages offer more abstract expressions; languages develop around different needs.
Overview:
Translating every instruction into a number by hand and setting switches soon becomes tedious. An assembler takes over that translation, leaving a programmer able to work with mnemonics and labels.

A high-level language raises the view again. Petzold uses ALGOL to introduce variables, conditions and loops, then follows a sieve for finding primes. Watch the program begin with candidates and progressively cross out their multiples.

COBOL, BASIC, Pascal and C arrive with different histories and audiences. Each gives people a way to express an idea; running it still depends on an implementation suited to the target machine.

## Chapter 25: The Graphical Revolution
Keywords: graphical interface, pixels, compression, digital audio, networks
Questions: How did a screen move from showing lines of text to interactive windows and images? How do pictures, sound and web pages return to numerical codes?
Points: Graphical interfaces make the screen an interactive two-dimensional space; images and sound need representations and sometimes compression; network protocols allow machines to exchange information.
Overview:
The screen changes from lines arriving on a teletype to windows, buttons and a mouse on machines such as the Alto and Macintosh. Petzold places that change alongside faster hardware and more affordable memory.

An image can be described with lines and curves or broken into pixels. Sound can be sampled over time and stored as numbers. Compression saves space; a lossy method does so by discarding some information.

The web connects information through links, while network protocols carry data between machines. The book ends with light traveling through optical fiber and returns us to those two friends signaling across the street. The medium has changed; the need for an agreed code remains.
