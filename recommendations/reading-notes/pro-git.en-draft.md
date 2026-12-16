# Pro Git

Ever ended up with files called “final”, “final-revised”, and “really-final”, with no clear idea who changed what? Git keeps a history of changes so people can work apart and bring their work together. This book starts with an ordinary commit and travels through collaboration, servers, and the machinery inside a repository.

The examples invite you to experiment: change a file, stage what belongs together, commit it, then follow a branch through a merge. Some screenshots, authentication methods, and external tools reflect an older era. Take the ideas with you, but check current documentation before configuring a service or running a destructive command.

## 1. How Git remembers
Keywords: version control, snapshots, distributed work, repository, configuration
Questions: Why does a local clone have its own history? What does Git preserve when a project changes?

The authors trace the path from local and centralized systems to distributed version control. Git models a commit as a snapshot of a project, reusing unchanged content rather than maintaining endless copies of a folder. A clone usually contains repository history, so much of your work can happen locally.

Distributed does not mean everybody automatically has everybody else's newest work. People still exchange commits with remotes. Before starting, set an identity, learn where configuration comes from, and discover how to ask Git for help.

## 2. From an edit to a commit
Keywords: working tree, staging area, commit, remote, tag
Questions: Why might a commit contain only part of what you changed? What happens when you fetch rather than pull?

Imagine fixing a bug and tidying documentation in the same afternoon. Both changes live in your working tree, but you choose what goes into the staging area before committing. Status shows the state of files and diff shows the changes; editing a file again after staging it does not automatically add the new edit to that commit.

The chapter also covers history, remotes, tags and undoing changes. Fetch obtains remote updates; pull normally goes on to integrate them according to your configuration. Before overwriting working files or changing existing commits, check what you might lose.

## 3. A branch is a movable pointer
Keywords: branches, HEAD, merge, conflict, rebase
Questions: How do two lines of work come back together? How does a rebase reshape their history?

A branch is a lightweight pointer to a commit, not another full copy of the project. Start a feature, switch to an urgent fix when necessary, and return to the feature afterward—provided local changes are in a state that allows the switch.

Git can often merge diverging work automatically, but conflicting edits need a person's judgment. Rebase reapplies commits on a different base and creates new history. Coordinate before rewriting commits others already use, or their work may no longer fit neatly with yours.

## 4. A place to exchange work
Keywords: bare repository, SSH, HTTP, authentication, hosting
Questions: Why does a shared repository often have no working tree? What trade-offs matter when choosing access methods?

A local repository is useful for one person; a team also needs a place to exchange commits. The authors explain bare repositories, local paths, SSH and HTTP, and introduce self-hosted services. Each choice brings different access, maintenance and network considerations.

Keep the principle separate from old configuration examples. The unauthenticated, unencrypted Git protocol is not a ready-made secure deployment. For a real service, choose suitable encryption, authentication and authorization, and consult current documentation.

## 5. Contributing and maintaining
Keywords: workflow, patches, review, integration, release
Questions: What should you understand when someone pushes before you? What does a maintainer need to inspect beyond whether a patch applies?

John and Jessica work in parallel, then discover that the shared history has moved before a push. The lesson is to fetch and understand the other person's work, integrate it with your own, and test the result. Teams can share a repository, rely on an integrator, or use layers of maintainers.

The book also follows patches sent by email and the maintainer's work of comparing branches, testing and preparing releases. A patch applying cleanly is only the beginning of review. Some historical mail and authentication examples use unsafe settings and should not be copied.

## 6. Collaboration on GitHub
Keywords: fork, pull request, review, organization, automation
Questions: How does a change in your fork reach the original project? How can a review change the code before it is merged?

A small blinking-light example follows a contributor who forks a project, opens a pull request, receives a comment on a specific change and updates the branch. The request is a place for an evolving conversation, not simply a frozen patch.

Organizations, teams, notifications, project instructions and automation support larger collaborations. Git is the version-control system; GitHub provides hosting and collaboration around it. Screens and authentication methods change, so treat the old screenshots as illustrations of a workflow, not a current set of instructions.

## 7. A bigger toolbox
Keywords: revisions, partial staging, stash, reset, bisect
Questions: What do HEAD, the index and the working tree each hold? Which of them will a particular command change?

This chapter opens a crowded toolbox: selecting revisions, staging individual hunks, setting work aside, searching history and rearranging commits. For reset, picture three distinct places: HEAD, the index and the working tree. Soft, mixed and hard affect different combinations; hard can overwrite working-tree changes.

The authors also explore conflict resolution, reverting merges, rerere, blame, bisect and submodules. Bisect narrows down a regression with repeatable good and bad checks. Blame identifies a last change to a line, but does not by itself establish responsibility for a bug. Check the consequences before cleaning untracked files or rewriting history.

## 8. Rules for a project
Keywords: configuration, attributes, filters, hooks, server checks
Questions: Where should a team enforce a rule? Why can a local hook not guarantee every contribution was checked?

Configuration adjusts things such as editors and line endings. Attributes can specify path-dependent behavior for differences, filters and merges; a text conversion, for instance, may make some binary formats easier to inspect.

Hooks run scripts around particular events. A client hook can offer useful feedback, but it is not automatically copied on clone and some checks can be bypassed. Enforce mandatory rules at an appropriate server boundary. The book's sample access-control script is explanatory, not a security-reviewed production system.

## 9. Arriving from another system
Keywords: migration, Subversion, Mercurial, Perforce, authors
Questions: Besides files, which parts of a project's history need to travel? What happens when the two systems model branches differently?

Git may be a new home for an old project. The authors discuss working with or migrating from Subversion, Mercurial and Perforce, including the need to map authors and examine branches, tags and commits.

They also show how fast-import describes history. A migration is not verified merely because a command finished: compare important revisions, identities and branch relationships. Some bridge tools in the book are historical, so check their present support before relying on them.

## 10. Inside the repository
Keywords: objects, blob, tree, commit, reference
Questions: Where are file contents stored, and where are their names? How does a branch lead back to a project snapshot?

Inside Git, objects connect to one another. A blob holds content; a tree associates names and modes with objects; a commit points to a tree and records parents and other information. A branch reference points to a commit, from which the corresponding snapshot can be found.

The authors also explain packed objects, references, network transfer and ways to find some unreachable objects. The model makes everyday commands less mysterious, but recovery is not guaranteed: garbage collection and changes never committed can make data impossible to retrieve.

## Appendix A. Another view of Git
Keywords: graphical tools, IDE, terminal, completion, prompts
Questions: When does a visual history help? Why should you still understand the operation a button performs?

The appendix introduces graphical tools, editor integrations and terminal enhancements. A visual graph can clarify how branches meet, while completion reduces repetitive typing. Interfaces change; choose tools that help you understand what happens to the repository.

## Appendix B. Git in your application
Keywords: subprocess, libgit2, JGit, go-git, Dulwich
Questions: What are the trade-offs between running Git and using a library? What is missing between an example and production code?

An application can invoke Git as a subprocess or use a library in its own language. Deployment requirements, error handling and feature coverage shape that choice. The examples explain interfaces; a real application must also check current versions, authentication and failure handling.

## Appendix C. A command index
Keywords: command reference, configuration, snapshots, branches, collaboration
Questions: Where does an unfamiliar command fit in the workflow? Do similar-sounding operations affect the same things?

The last appendix groups commands by purpose, from configuration and commits to debugging, collaboration and plumbing. Use it as a starting point: find the job, then return to the relevant chapter for conditions and consequences. Commands that overwrite files or rewrite history deserve particular care.
