;;; applications.scm --- Guile programs from the jointhefreeworld collection.

;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;
;; The command-line programs.  Each is a Guile library plus a bash launcher, so
;; each definition installs the launcher and the data it reads, then wraps the
;; launcher with the Guile and the libraries it needs.
;;
;;; Code:

(define-module (jointhefreeworld packages applications)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system guile)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages guile)
  ;; The bindings this module uses and no others: see the note in
  ;; (jointhefreeworld packages guile) about why this is a `#:select' rather than
  ;; a `#:hide' of the packages the channel shadows.
  #:use-module ((gnu packages guile-xyz)
                #:select (guile-config guile-dbd-mysql guile-dbd-postgresql
                                       guile-dbd-sqlite3 guile-dbi guile-lib
                                       guile-uuid))
  #:use-module (gnu packages imagemagick)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages maths)
  #:use-module (gnu packages tls)
  #:use-module (jointhefreeworld packages guile)
  #:export (maak
            sift
            ggg
            iter-vitae
            lenkesamler
            consceal
            skapa
            araneola
            mutastructura
            cask-and-cons
            guile-dokgen))

(define-public maak
  (package
    (name "maak")
    (version "1.6.3")
    ;; The releases are cut on GitHub, which is where the tag is pushed;
    ;; Codeberg archived its copy of this repository on 2026-11-08, so a tag
    ;; newer than that archive has nothing to fetch there.
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/maak.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1sk0sc8ssgcd6977nw0s3qqs4vaclyiasy9j5fgrk1pzfrp3k84m"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin"))
                    (share (string-append #$output "/share")))
                (install-file "scripts/maak" bin)
                (chmod (string-append bin "/maak") #o755)
                (copy-recursively "resources"
                                  (string-append share "/resources"))
                (install-file "man/maak.1"
                              (string-append share "/man/man1")))))
          (add-after 'install-documentation 'install-completions
            (lambda _
              (let ((bash (string-append
                           #$output "/share/bash-completion/completions"))
                    (fish (string-append
                           #$output "/share/fish/vendor_completions.d"))
                    (zsh (string-append
                          #$output "/share/zsh/site-functions")))
                (mkdir-p bash)
                ;; bash loads a completion from this directory by the name of the
                ;; command, so the file is called `maak' and not after the file
                ;; it is generated from.
                (copy-file "scripts/maak-completion.bash"
                           (string-append bash "/maak"))
                (mkdir-p fish)
                (copy-file "scripts/maak-completion.fish"
                           (string-append fish "/maak.fish"))
                (mkdir-p zsh)
                (copy-file "scripts/maak-completion.zsh"
                           (string-append zsh "/_maak")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/maak")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append
                                   #$output "/lib/guile/3.0/site-ccache"))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           util-linux))
    (home-page "https://github.com/jjba23/maak")
    (synopsis "Command runner à la Make using Guile Scheme")
    (description
     "Maak is a command runner and control plane for projects.  It lets you use
the power of Lisp (Guile Scheme) to define tasks, build steps and other
automation, calling external shell commands and integrating with existing
scripts and tools.  It is inspired by GNU Make but does away with much of the
complexity that comes with its history.")
    (license license:expat)))

(define-public ggg
  (package
    (name "ggg")
    (version "2.4.2")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/ggg.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0wp65191cj48b3883caiikqq3zwyi001cbmw04j4xhq4lfwcxv67"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin")))
                (install-file "scripts/ggg" bin)
                (chmod (string-append bin "/ggg") #o755)
                (copy-recursively
                 "resources"
                 (string-append #$output "/share/ggg/resources")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/ggg")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,(string-append #$imagemagick "/bin")))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append
                                   #$output "/lib/guile/3.0/site-ccache"))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           imagemagick
           util-linux))
    (home-page "https://github.com/jjba23/ggg")
    (synopsis "SVG badge and glyph generator written in Guile Scheme")
    (description
     "GGG (Guile Glyph Generator) generates pretty SVG images and badges for
projects: the technologies they use, the projects they appreciate, the versions
they support and the sponsors they thank.  It reads Scheme files in which the
glyphs are declared, supports badges of one to three parts, and renders SVG
from S-expressions, producing pixel-perfect output.")
    (license license:expat)))

(define-public iter-vitae
  (package
    (name "iter-vitae")
    (version "1.5.13")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/iter-vitae.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0icramd6kcdacpi3qpkxsnf52aw6j5p39sy1mndwbh2s8qccslbg"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin"))
                    (share (string-append #$output "/share")))
                (install-file "scripts/iter-vitae" bin)
                (chmod (string-append bin "/iter-vitae") #o755)
                (install-file "resources/help.txt"
                              (string-append share "/resources"))
                (copy-recursively "resources/css"
                                  (string-append share "/resources/css")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/iter-vitae")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append
                                   #$output "/lib/guile/3.0/site-ccache"))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           util-linux))
    (home-page "https://github.com/jjba23/iter-vitae")
    (synopsis "Curriculum vitae generator written in Guile Scheme")
    (description
     "Iter Vitae generates a résumé or curriculum vitae from an S-expression
description of its owner.  It separates the data from the presentation, the way
a model-view-controller application does, and writes a web-site version of the
document with SXML and Olive CSS.  It is designed for long-term use, so a CV can
be updated and evolved over the years, and it supports multilingual content.")
    (license license:expat)))

(define-public lenkesamler
  (package
    (name "lenkesamler")
    (version "0.2.3")
    ;; The releases are cut on GitHub, which is where the tag is pushed;
    ;; Codeberg archived its copy of this repository, so the tag has nothing
    ;; to fetch there.
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/lenkesamler.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "04wjqrfy2ggdli5fdincicdbsw126ay2adz96x91zfyy0yh6kcps"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin"))
                    (share (string-append #$output "/share")))
                (install-file "scripts/lenkesamler" bin)
                (chmod (string-append bin "/lenkesamler") #o755)
                (install-file "resources/help.txt"
                              (string-append share "/resources"))
                (install-file "scripts/log.bash"
                              (string-append share "/scripts")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let* ((wrapper (string-append #$output "/bin/lenkesamler"))
                     (dependencies (list #$guile-json-4
                                         #$guile-gnutls)))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency "/bin"))
                                        dependencies)))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/share/guile/site/3.0"))
                                        dependencies)))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append #$output
                                                 "/lib/guile/3.0/site-ccache")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/lib/guile/3.0/site-ccache"))
                                        dependencies))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           gnutls
           util-linux))
    (propagated-inputs
     (list guile-gnutls
           guile-json-4))
    (home-page "https://github.com/jjba23/lenkesamler")
    (synopsis "Bookmark collector and converter written in Guile Scheme")
    (description
     "Lenkesamler (Norwegian for \"link collector\") gathers, checks and converts
bookmarks.  It reads the bookmark files browsers write, verifies the addresses
they contain, and emits the same collection as HTML, JSON, Markdown, Org or a
Netscape bookmarks file.")
    (license license:expat)))

(define-public consceal
  (package
    (name "consceal")
    (version "0.1.6")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://codeberg.org/jjba23/consceal.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0882kk9iif042xpaql6fbz2arqp01aaydbsxrrp4mya18ysp12bh"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin"))
                    (share (string-append #$output "/share")))
                (install-file "scripts/consceal" bin)
                (chmod (string-append bin "/consceal") #o755)
                (install-file "resources/help.txt"
                              (string-append share "/resources"))
                (install-file "scripts/log.bash"
                              (string-append share "/scripts")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let* ((wrapper (string-append #$output "/bin/consceal"))
                     (dependencies (list #$guile-bewaking
                                         #$guile-kracht
                                         #$guile-uuid)))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency "/bin"))
                                        dependencies)))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/share/guile/site/3.0"))
                                        dependencies)))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append #$output
                                                 "/lib/guile/3.0/site-ccache")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/lib/guile/3.0/site-ccache"))
                                        dependencies))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           util-linux))
    (propagated-inputs
     (list guile-bewaking
           guile-kracht
           guile-uuid))
    (home-page "https://codeberg.org/jjba23/consceal")
    (synopsis "Secret manager and deployer written in Guile Scheme")
    (description
     "Consceal manages and deploys secrets with the power of Lisp.  Secrets are
kept encrypted, and a deployment writes them where the program that needs them
expects to find them, so that a repository can describe its secrets without
ever holding them in the clear.")
    (license license:gpl3+)))

(define-public skapa
  (package
    (name "skapa")
    (version "0.0.25")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/skapa.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0ivh9hwnz32vn8h3pa34glr1b6j6il6pkvlx6h69pp6v8d7x0j67"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin")))
                (install-file "scripts/skapa" bin)
                (chmod (string-append bin "/skapa") #o755)
                (copy-recursively
                 "resources"
                 (string-append #$output "/share/resources")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let* ((wrapper (string-append #$output "/bin/skapa"))
                     (dependencies (list #$guile-scriba
                                         #$guile-json-4)))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency "/bin"))
                                        dependencies)))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/share/guile/site/3.0"))
                                        dependencies)))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append #$output
                                                 "/lib/guile/3.0/site-ccache")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/lib/guile/3.0/site-ccache"))
                                        dependencies))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           util-linux))
    (propagated-inputs
     (list guile-scriba
           guile-json-4))
    (home-page "https://github.com/jjba23/skapa")
    (synopsis "Interactive project scaffolder written in Guile Scheme")
    (description
     "Skapa (Swedish for \"create\") is a command-line wizard that scaffolds a new
project.  It asks the questions a project has to answer -- its name, its
language, its licence -- and writes the files that follow from the answers from
a template system that a project can extend.")
    (license license:expat)))

(define-public araneola
  (package
    (name "araneola")
    (version "0.2.16")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/araneola.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1gk83vwar9hr1xqfhgx096x0pj6mmg580azzpakymri6ff840fgg"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin"))
                    (share (string-append #$output "/share")))
                (install-file "scripts/araneola" bin)
                (chmod (string-append bin "/araneola") #o755)
                (install-file "resources/help.txt"
                              (string-append share "/resources"))
                (install-file "scripts/log.bash"
                              (string-append share "/scripts")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let* ((wrapper (string-append #$output "/bin/araneola"))
                     (dependencies (list #$guile-scriba
                                         #$guile-json-4
                                         #$guile-lib
                                         #$guile-gnutls)))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency "/bin"))
                                        dependencies)))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/share/guile/site/3.0"))
                                        dependencies)))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append #$output
                                                 "/lib/guile/3.0/site-ccache")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/lib/guile/3.0/site-ccache"))
                                        dependencies))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           gnutls
           util-linux))
    (propagated-inputs
     (list guile-gnutls
           guile-json-4
           guile-lib
           guile-scriba))
    (home-page "https://github.com/jjba23/araneola")
    (synopsis "Static site crawler and link checker written in Guile Scheme")
    (description
     "Araneola (a small spider) crawls a web site, reads its pages, and reports
what it finds: broken links, missing pages, duplicate addresses and the shape
of the site as a crawler sees it.  It can also write a sitemap and a robots
file from what it found.")
    (license license:expat)))

(define-public mutastructura
  (package
    (name "mutastructura")
    (version "0.9.22")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/mutastructura.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1cswlz5gxqdxl5q8wr0r2arp7nr5ab4njl0qgnr6sjn5qd12crgb"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((bin (string-append #$output "/bin")))
                (install-file "scripts/mutastructura" bin)
                (chmod (string-append bin "/mutastructura") #o755)
                (copy-recursively
                 "resources"
                 (string-append #$output "/share/resources")))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let* ((wrapper (string-append #$output "/bin/mutastructura"))
                     (dependencies (list #$guile-dbi
                                         #$guile-dbd-mysql
                                         #$guile-dbd-sqlite3
                                         #$guile-dbd-postgresql
                                         #$guile-gcrypt)))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency "/bin"))
                                        dependencies)))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/share/guile/site/3.0"))
                                        dependencies)))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append #$output
                                                 "/lib/guile/3.0/site-ccache")
                                 ,@(map (lambda (dependency)
                                          (string-append dependency
                                                         "/lib/guile/3.0/site-ccache"))
                                        dependencies)))
                              `("GUILE_DBD_PATH" ":" prefix
                                (,@(map (lambda (dependency)
                                          (string-append dependency "/lib"))
                                        dependencies))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           util-linux))
    (propagated-inputs
     (list guile-dbi
           guile-dbd-mysql
           guile-dbd-sqlite3
           guile-dbd-postgresql
           guile-gcrypt))
    (home-page "https://github.com/jjba23/mutastructura")
    (synopsis "Relational database schema migrations powered by Guile Scheme")
    (description
     "Mutastructura provides a familiar, declarative and transactional approach
to managing database states, with a command-line interface and library
functions for PostgreSQL, MySQL and SQLite.  Migrations run transactionally and
are recorded with a SHA-256 checksum in a migrations_history table, which is
what makes a migration safe to run again.")
    (license license:expat)))

(define-public cask-and-cons
  (package
    (name "cask-and-cons")
    (version "0.15.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/cask-and-cons.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0xzj8w32bnmaz5gvwq6ki7zrwy55n1w456qrixxnhxyx30i292ha"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-program-files
            (lambda _
              (let ((data (string-append
                           #$output "/share/guile/site/3.0/cask-and-cons")))
                (install-file "src/cask-and-cons/omniwm-settings.toml" data)
                (install-file "src/cask-and-cons/shell-lib.zsh" data)
                (install-file "src/cask-and-cons/notes.zsh" data)
                (install-file "src/cask-and-cons/lesskey" data))))
          (add-before 'build 'patch-data-lookup
            (lambda _
              ;; zsh.scm looks for its data beside the module and, failing
              ;; that, under ./src.  Installed, the data is beside the
              ;; installed modules, which is what %search-load-path reads.
              (substitute* "src/cask-and-cons/zsh.scm"
                (("\\(format #f \"src/cask-and-cons/~a\" name\\)")
                 (string-append
                  "(or (%search-load-path (format #f \"cask-and-cons/~a\" name))\n"
                  "                      (format #f \"src/cask-and-cons/~a\" name))")))))
          (add-after 'install-documentation 'install-launcher
            (lambda _
              ;; 0.12.2 dropped the `caco' program and its main.scm: the work
              ;; is a task file run through maak, and the tasks read their data
              ;; from the checkout.  So the checkout is what gets installed and
              ;; `caco' is the maak call the project's zsh function makes.
              ;; shortcut: it runs the installed tree, not a user's own file;
              ;; a user with their own maak.scm runs `maak -C <checkout>'.
              (let* ((tree (string-append #$output "/share/cask-and-cons"))
                     (bin (string-append #$output "/bin"))
                     (launcher (string-append bin "/caco")))
                (install-file "maak.scm" tree)
                (copy-recursively "src" (string-append tree "/src"))
                (mkdir-p bin)
                (call-with-output-file launcher
                                       (lambda (port)
                                         (format port
                                                 "#!~a/bin/bash~%exec maak -C ~a \"$@\"~%"
                                                 #$bash-minimal tree)))
                (chmod launcher #o755))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/caco")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$maak "/bin")
                                 ,(string-append #$guile-3.0 "/bin")
                                 ,(string-append #$bash-minimal "/bin")
                                 ,(string-append #$coreutils-minimal "/bin")
                                 ,(string-append #$util-linux "/bin")))
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$output "/share/guile/site/3.0")))
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,(string-append
                                   #$output "/lib/guile/3.0/site-ccache"))))))))))
    (native-inputs
     (list guile-3.0))
    (inputs
     (list bash-minimal
           coreutils-minimal
           maak
           util-linux))
    (home-page "https://github.com/jjba23/cask-and-cons")
    (synopsis "Desktop setup tasks from a Cask and Cons file")
    (description
     "Cask and Cons collects the repetitive chores of setting up and maintaining
a desktop -- installing a tool, pointing a program at a configuration, keeping
two machines in step -- into one command with named tasks.  The tasks are
written in Guile Scheme, so a task can be a value computed from the machine it
runs on rather than a script that assumes the answer.")
    (license license:expat)))

(define-public sift
  (package
    (name "sift")
    (version "1.40.5")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             ;; sift lives on GitHub, like its home-page says: the Codeberg
             ;; copy this origin used to name is not readable, so the fetch
             ;; failed before a single phase ran.
             (url "https://github.com/jjba23/sift.git")
             ;; The tag `maak release' cut, now that there is one to name.  The
             ;; version above is the number the release wrote into the sources,
             ;; so `sift version' and this definition cannot disagree.
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0ymj16zrv2c12xncbmfsm20088808b0qz1jpx5ra7dk7f62bv527"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install-documentation 'install-launcher
            (lambda _
              ;; The checkout's launcher adds the src/ next to it to the load
              ;; path, which is right in a checkout and wrong in the store.  It
              ;; is installed exactly as written: the wrapper below hands it
              ;; SIFT_LOAD_PATH, which the launcher already knows how to use,
              ;; so no substitution has to keep up with the launcher's wording.
              (let ((bin (string-append #$output "/bin")))
                (mkdir-p bin)
                (install-file "bin/sift" bin)
                (chmod (string-append bin "/sift") #o755))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/sift"))
                    (site (string-append #$output "/share/guile/site/3.0"))
                    (ccache (string-append #$output
                                           "/lib/guile/3.0/site-ccache")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")))
                              `("SIFT_LOAD_PATH" ":" =
                                (,site))
                              ;; The compiled modules live in a directory of their own, so
                              ;; Guile has to be told where they are: without it every run
                              ;; recompiles sift into the user's cache first.
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,ccache)))))))))
    (native-inputs (list guile-3.0))
    (inputs (list bash-minimal guile-3.0))
    (home-page "https://github.com/jjba23/sift")
    (synopsis
     "Dialect-aware formatter and linter for Scheme, Emacs Lisp and Common Lisp")
    (description
     "sift formats and lints Scheme, Emacs Lisp and Common Lisp without losing a
byte: it reads every comment, blank line and reader prefix as a node of its
own, so formatting is reversible and idempotent, and its checkers are
documented, independently testable and aware of which dialect they are looking
at.  It speaks the shapes an editor and a pipeline need -- a compile-style
line, JSON, SARIF, GitHub annotations, and a language server the editors talk
to.")
    (license license:expat)))

(define-public guile-dokgen
  (package
    (name "guile-dokgen")
    (version "0.23.5")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/guile-dokgen.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0alsbqb239fd4kaz83y5fhdy2m2y1mjpbk8wx5axd2mkc9c0xcpr"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install-documentation 'install-launcher
            (lambda _
              ;; The checkout's launcher adds the src/ next to it to the load
              ;; path, which is right in a checkout and wrong in the store.  It
              ;; is installed exactly as written: the wrapper below hands it
              ;; DOKGEN_LOAD_PATH, which the launcher already knows how to use,
              ;; so no substitution has to keep up with the launcher's wording.
              (let ((bin (string-append #$output "/bin")))
                (mkdir-p bin)
                (install-file "bin/dokgen" bin)
                (chmod (string-append bin "/dokgen") #o755))))
          (add-after 'install-documentation 'install-bundled-assets
            (lambda _
              ;; A `.scm' install does not carry the Mermaid renderer, and
              ;; without it a generated page cannot draw a diagram whose
              ;; image was not built.  It lives beside the module that
              ;; looks for it, with its license.
              (let ((site (string-append #$output
                                         "/share/guile/site/3.0/dokgen")))
                (install-file "src/dokgen/mermaid.min.js" site)
                (install-file "src/dokgen/mermaid.LICENSE" site))))
          (add-after 'patch-shebangs 'wrap-program
            (lambda _
              (let ((wrapper (string-append #$output "/bin/dokgen"))
                    (site (string-append #$output "/share/guile/site/3.0"))
                    (ccache (string-append #$output
                                           "/lib/guile/3.0/site-ccache")))
                (wrap-program wrapper
                              #:sh (string-append #$bash-minimal "/bin/bash")
                              `("PATH" ":" prefix
                                (,(string-append #$guile-3.0 "/bin")
                                 ;; A plot is drawn during a documentation
                                 ;; build; a project that uses dokgen should
                                 ;; not have to install gnuplot itself.
                                 ,(string-append #$gnuplot "/bin")))
                              `("DOKGEN_LOAD_PATH" ":" = (,site))
                              ;; guile-config and guile-lib are propagated
                              ;; inputs, so a profile puts them on Guile's
                              ;; load path; naming them here as well is what
                              ;; makes the store's own binary answer.
                              `("GUILE_LOAD_PATH" ":" prefix
                                (,(string-append #$guile-config
                                                 "/share/guile/site/3.0")
                                 ,(string-append #$guile-lib
                                                 "/share/guile/site/3.0")))
                              ;; The compiled modules live in a directory of
                              ;; their own, so Guile has to be told where they
                              ;; are: without it every run compiles the seven
                              ;; modules into the user's cache before it
                              ;; answers.
                              `("GUILE_LOAD_COMPILED_PATH" ":" prefix
                                (,ccache)))))))))
    (native-inputs (list guile-3.0))
    (inputs (list bash-minimal guile-3.0 gnuplot))
    (propagated-inputs (list guile-config
                             guile-lib))
    (home-page "https://github.com/jjba23/guile-dokgen")
    (synopsis "Generate API documentation for GNU Guile Scheme projects")
    (description
     "Guile Dokgen extracts the API documentation of GNU Guile Scheme modules
and writes it as Texinfo: every exported procedure, macro, variable, parameter
object and record type, with the docstring that documents it.  The
documentation is read from the module that is loaded rather than parsed from
its text, so a name the program can call is a name the manual documents.  A
docstring may carry a mermaid or gnuplot diagram: mermaid is drawn in the page
from a bundled renderer when no image was built, gnuplot is drawn at build time
when it is installed, and either is kept as source when it cannot be drawn.
The @code{check} command reports the exported names that have no docstring, for
a build that holds a library to a documented API.")
    (license license:expat)))
