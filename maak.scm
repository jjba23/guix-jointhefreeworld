;;; maak.scm --- the tasks of the guix-jointhefreeworld channel.

;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;
;; A channel is checked by building its packages, linting them, and verifying
;; that the commit history users will fetch is signed.  These tasks are those
;; three things, plus the formatting and the shell that make working on the
;; channel pleasant.
;;
;;; Code:

(define-module (maak)
  #:declarative? #t
  #:use-module (ice-9 format)
  #:use-module (maak maak)
  #:use-module ((ice-9 rdelim) #:select (read-line)))

;; ====== Maak file constants ======

;; The directory .guix-channel declares as the channel's module root.
(define channel-directory
  "channel")

;; The Guix revision the checks build against: `maak build' and `maak check'
;; go through `guix time-machine' with this file, so a release is built by the
;; Guix the pin names and not by whatever `guix' the machine has installed.
;; The GTK4 programs need rust 1.92 and Guix 1.5 ships 1.85, so an unpinned
;; build stops in the build phase; the pin is the same one heks-linux uses.
(define channels-pin
  "channels-ci.scm")

;; The first signed commit and its signer: the channel introduction users put
;; in their channels.scm.  These are the same values as in channels.scm.
(define introductory-commit
  "b0ac3f05075d7959860fc9e1db5871acddea3986")

(define signing-fingerprint
  "83BC 6E1C 8726 B8C2 97F8  D16E 24F4 6738 CE11 4AF6")

;; The package names in manifest.scm, in the order they are declared there.
;; `maak lint' and `maak check' lint them all; keep this list in step when a
;; package is added.
(define %packages
  '("guile-kracht"
    "guile-scriba"
    "guile-veritas"
    "guile-bewaking"
    "guile-hygguile"
    "guile-orgwebalchemy"
    "guile-openapi-generator"
    "guile-olive-css"
    "maak"
    "sift"
    "ggg"
    "iter-vitae"
    "lenkesamler"
    "consceal"
    "skapa"
    "araneola"
    "mutastructura"
    "cask-and-cons"
    "guile-dokgen"
    "emacs-maak"
    "emacs-modusregel"
    "emacs-veritas"
    "emacs-welkomscherm"
    "emacs-tekengrootte"
    "guile-heks-bash"
    "lambdock"
    "gagn"
    "loka"
    "kveld"
    "skyla"
    "gna"
    "balkr"
    "hittir"
    "heks-toon"
    "jointhefreeworld"))

;; ====== Tasks ======

(define (default)
  "List the available tasks."
  (list-tasks))

(define (pinned-guix)
  "Return the command prefix that runs Guix at the revision channels-pin names."
  (list "guix" "time-machine"
        (string-append "--channels=" channels-pin) "--"))

(define* (build #:optional package)
  "Build PACKAGE, or every package in the channel when none is given.

The build runs in the pinned Guix revision rather than in the installed one:
the GTK4 programs need rust 1.92 and Guix 1.5 ships 1.85, so an unpinned build
stops in the build phase with the crates' own MSRV message."
  (if package
    (run (append (pinned-guix)
                 (list "build" "-L" channel-directory package))
         #:verbose? #t)
    (run (append (pinned-guix)
                 (list "build" "-L" channel-directory "-m" "manifest.scm"))
         #:verbose? #t)))

(define* (lint #:optional package)
  "Lint PACKAGE, or every package in the channel when none is given.

Linting every package reaches the network for the updater and CVE checks; use
`maak check' for the offline version."
  (run (if package
         (list "guix" "lint" "-L" channel-directory package)
         (append (list "guix" "lint" "-L" channel-directory)
                 %packages))
       #:verbose? #t))

(define (git-certificate-directory)
  "Return the trust store the tag fetches need, or #f.

`guix refresh' reads tags through libgit2, which verifies the certificate of
every repository against the system's trust store; a Guix installed on another
distribution has no /etc/ssl/certs to offer it, and every repository then looks
unreachable.  When neither variable nor either default file is there, hand
libgit2 the nss-certs Guix provides instead."
  (and (not (getenv "SSL_CERT_FILE"))
    (not (getenv "SSL_CERT_DIR"))
    (not (file-exists? "/etc/ssl/certs/ca-certificates.crt"))
    (not (file-exists? "/etc/ssl/certs/ca-bundle.crt"))
    (let ((result (run-pipeline (list (list "guix" "build" "nss-certs"))
                                #:capture? #t
                                #:allow-failure? #t)))
      (and (pipeline-ok? result)
        (string-append (string-trim-both
                        (car (pipeline-outputs result)))
                       "/etc/ssl/certs")))))

(define (outdated)
  "Report the packages whose project has a release newer than the one pinned.

The `generic-git' updater compares each package's version against its
repository's tags: one fetch per package, no token, and none of the rate limit
that the GitHub API puts on an unauthenticated caller.  The check reaches the
network, so it is not part of `maak check'."
  (run (list "guix" "refresh" "-L" channel-directory
             "-t" "generic-git"
             "-m" "manifest.scm")
       #:env (let ((directory (git-certificate-directory)))
               (if directory
                 (list (string-append "SSL_CERT_DIR=" directory))
                 '()))
       #:verbose? #t))

(define (fmt)
  "Format every Scheme source the way the project's formatter writes it."
  (run (list "find" "." "-maxdepth" "8" "-name" "*.scm" "-type" "f"
             "-exec" "sift" "format" "--write" "{}" ";")
       #:verbose? #t))

(define (check-formatting)
  "Fail when a Scheme source is not the way the formatter would write it.

`maak fmt' rewrites the tree it is judging, so it cannot fail on a file nobody
formatted; this asks the same formatter to check instead of write, which is
the question a gate can ask."
  ;; `sift check' takes the directory and recurses, so its exit status is the
  ;; task's: a `find -exec' would run the check and report nothing.
  (run (list "sift" "check" ".")
       #:verbose? #t))

(define (authenticate)
  "Verify the channel's commit signatures from the introduction to HEAD."
  (run (list "guix" "git" "authenticate"
             introductory-commit signing-fingerprint)
       #:verbose? #t))

(define (check)
  "Lint without the network, build every package, then authenticate the history."
  (run (append (list "guix" "lint" "-L" channel-directory "--no-network")
               %packages)
       #:verbose? #t)
  (build)
  (authenticate))

(define (shell)
  "Open a shell with every package in the channel."
  (run (list "guix" "shell" "-L" channel-directory "-m" "manifest.scm")
       #:verbose? #t))

(define (show-introduction)
  "Print the channel introduction to put in a channels.scm."
  (format #t
          "(introduction~% (make-channel-introduction~%  ~s~%  (openpgp-fingerprint~%   ~s)))~%"
          introductory-commit signing-fingerprint))

(define (publish)
  "Push the authenticated trunk and the keyring branch to Codeberg.

The keyring branch is the root of trust and is not part of the channel's
authenticated history, so it is pushed with --no-verify: the pre-push hook
installed by `guix git authenticate' would otherwise try to authenticate a
commit that is not a descendant of the introduction and refuse the push."
  (git (list "push" "origin" "trunk") #:verbose? #t)
  (git (list "push" "--no-verify" "origin" "keyring") #:verbose? #t))

;; ====== Agent skills ======

;; AGENTS.md is generated, never edited by hand.  The section has two halves:
;; the data below, which is this project's, and the task itself, which is not.
;; Another repository copies the whole section and replaces the data - the
;; header, the pinned skills (repository, commit, path, licence) and the
;; practices - and `maak agents' writes its own AGENTS.md.  Regeneration is
;; deterministic: the same pins and the same text produce the same file, byte
;; for byte, and it needs nothing but curl.  The skill URLs assume GitHub, so a
;; skill hosted elsewhere needs a URL of its own.

(define ponytail-commit
  "96608e078b2d5ea607c5c3b8b5a54d1c1fba6846")

(define tdd-commit
  "22f0b463e7a5e579904dd6211a520321035526f7")

;; Name, repository, commit, the path the repository keeps the skill at and the
;; licence.  A skill arrives whole: trimming it means scanning for headings, and
;; such a scan cannot tell a heading from a `##' line inside a code fence.
(define agent-skills
  (list (list "ponytail"
              "DietrichGebert/ponytail"
              ponytail-commit
              "skills/ponytail/SKILL.md"
              "MIT")
        (list "test-driven-development"
              "obra/superpowers"
              tdd-commit
              "skills/test-driven-development/SKILL.md"
              "MIT")))

(define agent-skills-dir
  "reports/agent-skills")

(define agents-header
  "# AGENTS.md

Generated by `maak agents` from the pinned skills and the practices in
`maak.scm`; edit that task, never this file.  The pins and the text are the whole
input, so regenerating gives the same document.  The repository's own rules win
over general advice, and the narrowest rule here wins over the broadest.
")

;; Practices this project keeps.  They are short on purpose: a rule a reader
;; checks in a second is a rule that gets followed.  The pinned skills are the
;; long form of the same habits.
(define agent-practices
  (list
   "## Documentation

- Every user-visible change reaches the documentation: the page that owns the
  feature, the manual page for a flag or an environment variable, and the
  release notes under the unreleased heading.
- Keep the table of contents in step with the headings.  A section with no entry
  is a section nobody finds.
- The guide is Org: one `*` heading per page, `**` for sections, `#+TITLE` and
  `#+EMAIL` at the top, a `CUSTOM_ID` on anything linked from elsewhere, and
  `file:` links between pages.
- Explain why and when, never what: the code already says what.  A docstring's
  first line works as a summary on its own.
- Spell an identifier the way the code spells it - the exact name, not a
  description of it.
- An example must run as written, copied from a real invocation.
- No promises about the future and no changelog in the guide; history lives in
  the release notes.
"
   "## Security

- No secrets in the tree.  Tokens, keys and passwords arrive through the
  environment, and no recipe, workflow or example embeds one.
- Validate at the edge: anything from a file, a report, a path or a subprocess
  is untrusted until it has been checked.
- Never build a shell string out of data.  Tasks pass argument lists, and Guile
  calls `(system \"program\" \"arg\")` or `open-pipe*`, never a command
  assembled with `string-append`.
- Do not `eval` or `read` input you did not write; parse with `(json)` or a
  reader built for the format.
- Escape what leaves the process: a name that came from input is escaped when
  it is written to XML, HTML or a data file.
- Fail closed.  A file that cannot be read is an error, not an empty result.
- Input never chooses the path of a written file; writes stay inside the
  directory reserved for them.
- A dependency is a security decision: it must be needed, MIT compatible and
  pinned.
- Report a vulnerability privately, not in a public issue.
"
   "## Performance

- Measure first.  A before and after belongs in the benchmark, and a speedup
  claimed without a number is not a speedup.
- Prefer not doing the work: cache it, skip it, batch it, or delete the call,
  before making the call faster.
- Then the algorithm, then the data structure (hash table, vector), then the
  micro-optimisation.  In that order, for that reason.
- Guile specifics: keep module resolution and long `assoc` chains out of loops,
  use `#:declarative?` modules and compiled `.go` files at startup, and reach
  for `statprof` instead of guessing where the time goes.
- A shortcut that buys speed costs clarity; it gets a measurement and a
  `shortcut:` comment saying what it costs and when to revisit it.
- Coverage instrumentation is slow by design: iterate without it, and measure
  before finishing.
"
   "## Architecture decisions

- A decision that is expensive to reverse gets a short record: the context, the
  decision, the consequences, and the alternatives that lost.  A small decision
  belongs in the commit body instead.
- Two paragraphs beat a design document; record the choice while it is still a
  choice, not after it has become a fact.
- An accepted record is not rewritten.  Supersede it with a new one and link the
  two directions.
- The record lives next to its subject: the documentation for anything a user
  would notice, the release notes for the release-level result.
- Changes to the public API, a file format, the pipeline or the licence get this
  treatment at a minimum in the commit body.
"
   "## Semantic versioning

- The project follows SemVer 2.0.0 for its public API: the exported functions,
  the CLI flags and environment variables, and the shape of its file formats.
- A breaking change bumps MAJOR, a new feature MINOR, a fix PATCH.  A new export
  is MINOR; removing or changing one is MAJOR.
- One version string, named everywhere it appears: the source, the build
  recipes, the manual page and the packaging.
- A release is a dated release-notes section, an annotated `vX.Y.Z` tag on the
  release commit, and a packaging checksum updated afterwards from the published
  archive.
"
   "## Conventional commits

- `type(scope): summary`, imperative, lower case, no full stop, about seventy
  characters.
- Types in use: `feat`, `fix`, `perf`, `refactor`, `test`, `docs`, `build`, `ci`,
  `chore`.  A `!` after the type or a `BREAKING CHANGE:` footer marks a MAJOR
  change, and says what breaks.
- The subject says what changed.  The body says why, and what was rejected.
- One logical change per commit: a refactor and a fix travel apart, so either
  can be reverted alone.
- Run the full validation task before committing, and never commit a red suite
  without saying so in the message.
- Reference the issue in the footer - `Closes #12` - not in the subject.
"
   "## Functional programming and immutability

- Pure functions in the core, effects at the edges.  Whatever touches the file
  system or the clock sits at the edge; the core does not.
- Prefer `let` and new values to `set!`.  Build results with `map`, `filter`,
  `fold` and named `let`, not with index loops that push into a list.
- A record is a value: construct a new one instead of mutating a shared one, and
  pass configuration as arguments or parameters rather than as globals.
- Handle an exception at the boundary: catch it there, turn it into a result
  record, and let the caller decide what it means.
- A function that both computes and prints is two functions.
- Temporary effects - a changed directory, a bound environment variable - go
  through `dynamic-wind`.
- Prefer the expression style: `if` and `cond` that return a value, not a branch
  that assigns one.
"
   "## Do not reinvent the wheel

- Guile's standard library first: `(ice-9 ...)` for the runtime, `(srfi srfi-1)`
  for lists, `(srfi srfi-9)` for records, `(srfi srfi-13)` for strings, `(json)`
  for JSON.  The project already depends on all of them.
- Then this codebase: read the existing modules before writing a helper, and use
  the one that is nearly right instead of adding a second one.
- A new dependency needs a reason the standard library cannot meet, a licence
  the project can carry, and a paragraph in the commit body.
- Prefer deleting a special case to writing code that handles it.
- The best diff removes lines and keeps the behaviour; the second best is a
  small diff that is obvious a year later.
"))

(define (slurp path)
  "Return the whole of @var{path} as a string."
  (call-with-input-file path
                        (lambda (port)
                          (let loop ((lines '())
                                     (line (read-line port)))
                            (if (eof-object? line)
                              (string-concatenate-reverse lines)
                              (loop (cons (string-append line "\n") lines)
                                    (read-line port)))))))

(define (fetch-skill name repository commit path)
  "Download one skill pinned at @var{commit}, into the reports tree.

  Returns the skill's text."
  (let ((target (~ "~a/~a.md" agent-skills-dir name))
        (url (~ "https://raw.githubusercontent.com/~a/~a/~a"
                repository commit path)))
    (run (list "curl" "--fail" "--silent" "--show-error" "--location"
               "--output" target url)
         #:verbose? #t)
    (slurp target)))

(define (agents)
  "Regenerate AGENTS.md from the pinned skills and the practices."
  (run (list "mkdir" "-p" agent-skills-dir))
  ;; Every download happens before the file is opened, so a fetch that fails
  ;; leaves the previous AGENTS.md in place rather than a half-written one.
  (let ((skills (map (lambda (skill)
                       (append skill
                               (list (fetch-skill (list-ref skill 0)
                                                  (list-ref skill 1)
                                                  (list-ref skill 2)
                                                  (list-ref skill 3)))))
                     agent-skills)))
    (call-with-output-file "AGENTS.md"
                           (lambda (port)
                             (display agents-header port)
                             (for-each (lambda (skill)
                                         (format port
                                                 "~%## ~a~%~%`~a` at `~a`, `~a`, ~a licensed.~%~%"
                                                 (list-ref skill 0)
                                                 (list-ref skill 1)
                                                 (list-ref skill 2)
                                                 (list-ref skill 3)
                                                 (list-ref skill 4))
                                         (display (list-ref skill 5) port))
                                       skills)
                             (for-each (lambda (practice)
                                         (newline port)
                                         (display practice port))
                                       agent-practices)))))
