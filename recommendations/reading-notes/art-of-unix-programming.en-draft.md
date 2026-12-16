# The Art of Unix Programming

Why should one program quietly pass its results to another? Why can't an email fetcher always be split into a neat one-way pipeline? Eric S. Raymond takes you into the workshop behind Unix, from an old Bell Labs machine to editors, mail tools and graphics software, to see how a set of engineering habits grew—and where they run into limits.

This guide follows the 2019 reformatted version of the text sent to print in 2003. Software versions, performance claims and legal discussion belong to that historical setting; check current documentation before applying them today.

## 1. The habits behind small tools
Keywords: Unix philosophy, composition, clarity, separation, feedback
Questions: Why should a program leave room for an unknown downstream user? What burden can separating mechanism from policy place on people?

Raymond begins by acknowledging a drawback: more choices can mean more decisions for the user. He then brings in McIlroy, Pike and others to connect pipes, clear interfaces and measurement before optimization into a family of practices.

These are not slogans to memorize. Being forgiving of input sounds friendly, for instance, but McIlroy warns that incompatible interpretations of errors can leave a mess. The rules become interesting when they pull against one another.

## 2. From a game machine to a community
Keywords: Bell Labs, PDP-7, C, BSD, open source
Questions: How did a repurposed machine become the home of an operating system? How did sharing and commercialization change its community?

Thompson used a PDP-7 to experiment with file systems and give Space Travel somewhere to run. Patent-office word processing later justified better hardware, while rewriting Unix in C helped it leave its original machine behind.

Raymond places Berkeley TCP/IP, vendor fragmentation, GNU and Linux in one story. He also participated in the open-source movement, so his account has a point of view. Watch how he connects technical choices with organizations and economics.

## 3. See Unix beside its neighbors
Keywords: processes, interfaces, security boundaries, files, comparison
Questions: How can the cost of starting a process shape a program? What might ease of use mean to different people?

From VMS and classic MacOS to MVS and VM/CMS, the author compares multitasking, communication, files and the cost of becoming a developer. Batch systems and personal machines had different priorities, and those priorities shaped their tools.

This is a snapshot from 2003, not a review of current systems. Keep the underlying question: when an operation is costly or awkward, what workaround do developers choose, and what complexity comes with it?

## 4. Where should a module end?
Keywords: encapsulation, interfaces, orthogonality, single source, glue
Questions: Why can splitting a module too finely make a system harder to understand? Why need a parser open its own file?

A good interface draws a boundary: you can explain what a module does without inspecting its internals. A parser that accepts a file handle instead of opening a fixed file can work with a disk file, a pipe or a network stream.

Smaller pieces are not automatically better; their interfaces impose a cost too. The book's defect-density graph suggests an intermediate region, but the author warns about differences in measurement. It is not a universal line-count rule.

## 5. Let data explain itself
Keywords: text formats, serialization, PNG, protocols, extensibility
Questions: Why make data readable to a person? When is a binary format the better choice?

Password files and newsreader records show the convenience of text: ordinary tools can inspect, search and edit them. PNG provides a counterexample. Images can be large, making binary storage useful, while chunk types and lengths leave room to extend the format.

SMTP, POP3 and IMAP take the question across a network: how are requests, replies and message boundaries represented? The book's plaintext authentication examples are historical; use current standards and security guidance for real systems.

## 6. Leave a window for maintainers
Keywords: transparency, discoverability, logs, data, maintenance
Questions: Can the next person see what a program is doing? What can go wrong if unknown fields are silently ignored?

Audacity turns sound into waveforms a person can manipulate. Fetchmail's verbose mode exposes protocol exchanges to someone diagnosing a problem, while masking passwords. Different interfaces answer the same question: how can people understand what is happening?

Freeciv keeps rules in data files so they can change without rewriting its engine. But ignoring unknown fields can also hide spelling mistakes. The author proposes a separate validator to help balance extension with early error detection.

## 7. Pipes are useful, not universal
Keywords: pipes, processes, sockets, shared memory, acknowledgement
Questions: Why can't a mail fetcher simply become a one-way pipeline? Does a network error prove the other end received nothing?

Mutt delegates editing to the user's chosen editor; ordinary commands share a pager through pipes. Each piece can concentrate on its own job and be combined with tools its author never anticipated.

Fetchmail faces a catch: it must not delete remote mail before local delivery is acknowledged. A one-way pipeline lacks that feedback, and adding it can make the whole system more complicated. The book's sweeping judgments about threads and RPC are the author's views, to be weighed against the case at hand.

## 8. When configuration becomes a language
Keywords: domain language, regular expressions, Glade, macros, grammar
Questions: When does a configuration file start describing actions? Why can errors after macro expansion be hard to trace?

Regular expressions describe searches compactly, Glade's XML describes widgets, and make declares dependencies. Along a spectrum from data to declarations to programs, little languages let tools handle repeated low-level work.

There is a trap: adding one feature after another can turn a configuration file into an accidental, hard-to-maintain language. If you need a language, design its syntax, boundaries and errors deliberately. Check current documentation for the syntax of particular tools.

## 9. Let machines write repetition
Keywords: data driven, generators, reuse, configuration parser, single source
Questions: Why fix the generator instead of editing its output? Can an existing parser serve a new interface?

The ascii utility keeps character names in a table instead of a long chain of branches; even its help display is generated from text that can be edited in the shape users will see. Changes start with the understandable source.

Fetchmailconf has a harder task: its graphical editor must understand existing configuration. Raymond lets fetchmail's own parser export the structure, avoiding a second parser that might drift, then checks that structure against the editor's object fields.

## 10. Where does configuration belong?
Keywords: configuration files, environment, command line, defaults, overrides
Questions: Where should a preference that changes for one run live? What does every new switch cost in testing?

The author matches configuration to its lifetime: site-wide settings in system files, lasting personal preferences in user files, and temporary changes in the environment or command line. Later, more local settings commonly override earlier defaults.

He also regrets giving fetchmail too many command-line switches. Rare options still need documentation, maintenance and tests. The book's plaintext password-file example is historical, not a current credential-management recipe.

## 11. An interface for the person using it
Keywords: interfaces, expressiveness, ease, scripting, engine
Questions: Why can familiar calculator buttons hide a mistake? Can a graphical interface and scripts share an engine?

Xcalc's buttons are easy to recognize; a bc expression is easier to review and combine. This little calculator comparison exposes tradeoffs among ease, expressiveness and scriptability. Start with the user's task before picking a style.

Separating engine from interface can give a GUI, command line and scripts access to the same capability. But a long-running engine must report progress and errors clearly; a silent back end alone does not make a usable interface.

## 12. Get out the stopwatch
Keywords: performance, measurement, cache, latency, throughput
Questions: Have you measured where the program is slow? Can cache consistency cost more than the cache saves?

Intuition often points at the wrong bottleneck. Profiling results can also be distorted by measurement overhead, network delays and call relationships. Repeated observations under representative workloads reveal more than a single number.

Reducing round trips, batching work or caching results may help, but a cache introduces another state to keep consistent. The book's optimism about hardware costs is historical; measure on the system you actually use.

## 13. Simple for whom?
Keywords: complexity, editors, shared context, features, tradeoffs
Questions: If the code gets smaller, does the user have more work to do? What can a large program buy?

Ed, vi, Sam, Emacs and Wily act like five mirrors. Their different choices about modes, mouse selection, extensions and subprocesses help the author separate implementation complexity, interface complexity and code size.

A tiny editor can leave the user carrying context among separate tools; a larger framework may earn its size by sharing that context. The book's specific assessments describe 2003 versions. The lasting question is what each design is trying to accomplish.

## 14. Languages are tools, not creeds
Keywords: C, scripting languages, toolchains, performance, maintenance
Questions: Why might one project use more than one language? How do existing code and libraries change the choice?

Fetchmail keeps a C core tested over years, while its graphical configurator uses Python. PIL puts intensive image operations in C and orchestration in Python. These examples are about dividing work, not awarding a language a trophy.

Raymond offers strong opinions about Perl, Java, C++ and GUI toolkits, alongside data from 2003. Ask the question afresh: what are this team's constraints, ecosystem and measured performance today?

## 15. Give repetitive work to tools
Keywords: builds, make, parsers, version control, debugging
Questions: Why might a program behave as though a fix was never made? What can version control remember besides files?

Make grew out of an irritating experience: source had been fixed, but an old object file had not been rebuilt. Dependency rules record steps people might forget, and can generate documents as well as programs.

Lex and yacc divide tokenizing from grammar; version control records changes and reasons; debuggers expose runtime state. CVS and RCS are historical examples from before Git. The chapter's practical challenge is to find the tool combination that removes today's drudgery.

## 16. Why reuse can be hard
Keywords: reuse, transparency, documentation, maintenance, licenses
Questions: Why might a newcomer who believes in reuse end up rewriting everything? Does access to source solve every problem?

Raymond invents a newcomer working under a deadline with poorly documented, opaque components. Every failure demands a workaround. Building a personal toolkit starts to feel easier, even though repeated reinvention can waste effort across projects.

He argues for inspectable, modifiable source and clear documentation and maintenance information. The licensing discussion reflects the author's views and legal setting in 2003; check the applicable license version and current requirements in practice.

## 17. Help software travel
Keywords: portability, C, POSIX, standards, internationalization
Questions: Why is running on another machine only part of portability? What happens when a specification and an implementation disagree?

From the evolution of C and Unix standards to X's specification-driven tests, the author shows how shared agreements let independent implementations cooperate. Portability also depends on libraries, external commands, paths and versions.

One encoding claim in the book needs correction: UTF-8 preserves ASCII bytes, but non-ASCII Latin-1 characters do not retain the same single-byte encoding. Use current specifications and tool documentation for practical work.

## 18. One source, many presentations
Keywords: documentation, structural markup, DocBook, stylesheets, tutorials
Questions: Why is a heading more than a line of large bold text? When might visual editing be the better fit?

Dragging an image into a short brochure is intuitive. For a long manual with consistent chapters, contents and multiple outputs, structured source can make global changes easier. Troff, TeX and DocBook illustrate different ways to divide content, structure and appearance.

Raymond also distinguishes reference material, a guided tutorial and an evolving FAQ. His forecast about the DocBook toolchain is historical; the durable question is what a reader needs to find and whether they can find it reliably.

## 19. Make your work easy to receive
Keywords: open source, patches, releases, tests, communication
Questions: What does a maintainer need to know when a patch arrives? Why does packaging affect whether people can use software?

The author favors small releases and quick feedback: an initial version should at least build, run and show its direction. A patch should explain its purpose and risks, and carry the relevant documentation so a maintainer can assess what changed and what remains.

Archives, a README, tests and version information are part of that communication. The book's recommendation of MD5 for security is outdated; use current security methods and verify provenance when checking a release.

## 20. Questions Unix has not settled
Keywords: Plan 9, file model, security, user experience, future
Questions: Which Unix habits are principles, and which reflect old machine constraints? Is strong infrastructure enough for ordinary users?

Plan 9 explores a more uniform system of file services and per-process namespaces. Raymond uses it to question metadata, deletion, permissions and graphical interfaces, while recognizing how hard a new design finds it to displace an existing ecosystem.

The final reflection is about people. Builders of reliable infrastructure also need to listen to those who do not know a command line. The technical and business predictions remain in 2003; the questions can still sharpen how we assess designs today.
