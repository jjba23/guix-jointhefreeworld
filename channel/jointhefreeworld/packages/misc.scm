;;; misc.scm --- programs and libraries that do not fit the other modules.

;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;
;; A shell configuration written in Scheme, a dock written in C and GTK, the
;; seven GTK4 programs that share a session with them -- a bar, a launcher, the
;; widget cards, the lock screen, notifications, the wallpaper engine and the
;; night light -- and the window that shows the desktop's own keyboard
;; reference, wallpapers and palettes.  They share nothing but their author, so
;; each is written out in the build system it actually uses.
;; The GTK4 programs pin gtk4-rs 0.11, whose MSRV is rust 1.92: a Guix that
;; still ships rust 1.85 stops in the build phase with "requires rustc 1.92",
;; so build them from a newer revision rather than patching these recipes.
;;
;;; Code:

(define-module (jointhefreeworld packages misc)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build utils)
  #:use-module (guix build-system cargo)
  #:use-module (guix build-system glib-or-gtk)
  #:use-module (guix build-system guile)
  #:use-module (guix build-system meson)
  #:use-module (guix import crate)
  #:use-module (gnu packages commencement)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gettext)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages guile)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages rust)
  #:use-module (gnu packages xorg)
  #:export (guile-heks-bash
            lambdock
            gagn
            loka
            kveld
            skyla
            gna
            balkr
            hittir
            heks-toon))

(define %package-directory
  ;; `current-filename' is #f when Guile loads this module from its compiled
  ;; cache, so the lock files are found through the load path that found this
  ;; file.
  (dirname (or (current-filename)
             (search-path %load-path "jointhefreeworld/packages/misc.scm"))))

(define-public guile-heks-bash
  (package
    (name "guile-heks-bash")
    (version "2.2.14")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/heks-bash.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1798icv54090sz4bmbvagz2r8ckfazn1qv89vh7rifzf429lgq7p"))))
    (build-system guile-build-system)
    (arguments
     (list
      #:source-directory "src"
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'build 'install-data-files
            (lambda _
              (let ((data (string-append
                           #$output "/share/guile/site/3.0/heks-bash")))
                (install-file "src/heks-bash/shell-lib.bash" data)
                (install-file "src/heks-bash/notes.bash" data)
                (install-file "src/heks-bash/lesskey" data))))
          (add-before 'build 'patch-data-lookup
            (lambda _
              ;; bash.scm reads its shell library from beside the module and,
              ;; failing that, from ./src.  Installed, the data sits beside the
              ;; installed modules, which is what %search-load-path reads.
              (substitute* "src/heks-bash/bash.scm"
                (("\\(format #f \"src/heks-bash/~a\" name\\)")
                 (string-append
                  "(or (%search-load-path (format #f \"heks-bash/~a\" name))\n"
                  "                      (format #f \"src/heks-bash/~a\" name))"))))))))
    (native-inputs
     (list guile-3.0))
    (home-page "https://github.com/jjba23/heks-bash")
    (synopsis "Bash configuration written in Guile Scheme")
    (description
     "Heks-bash is a declarative configuration for the Bourne Again Shell.  The
rc file is not edited by hand: it is generated from Scheme values that name the
prompt, the aliases, the functions and the integrations the machine should
have.  The generated configuration keeps the same prompt, palette and git
segment on every machine, with a per-machine sigil, accent and badge, and it
integrates ble.sh, fzf and direnv.")
    (license license:expat)))

(define-public lambdock
  (package
    (name "lambdock")
    (version "2.3.11")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/lambdock.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "185day2r0zq2y0p0vfb43g4cwkfw8yavrjwr6q7fgkv5hnybcf10"))))
    (build-system glib-or-gtk-build-system)
    (arguments
     ;; The wrap-glib-or-gtk phase points GSETTINGS_SCHEMA_DIR and
     ;; GIO_EXTRA_MODULES at this closure, which is what lets the dock read the
     ;; desktop's icon theme (and so resolve the icons of the running apps)
     ;; instead of falling back to Adwaita.
     (list #:parallel-build? #t
           ;; cargo builds and `cargo xtask' installs: the data files, the Scheme
           ;; modules and the compiled catalogues have no cargo target of their
           ;; own.
           #:phases #~(modify-phases %standard-phases
                        (delete 'configure)
                        (replace 'build
                          (lambda _
                            ;; Compiled in: the dock finds its Scheme modules and
                            ;; its catalogues by path, not through a wrapper, so a
                            ;; build that leaves these unset produces a binary that
                            ;; only runs from the source tree.
                            (setenv "LAMBDOCK_SCHEME_DIR"
                                    (string-append #$output
                                                   "/share/guile/site/3.0"))
                            (setenv "LAMBDOCK_LOCALEDIR"
                                    (string-append #$output "/share/locale"))
                            (invoke "cargo" "build" "--offline" "--locked"
                                    "--release")))
                        (replace 'check
                          (lambda* (#:key tests? #:allow-other-keys)
                            (when tests?
                              (invoke "cargo" "test" "--offline" "--locked"))))
                        (replace 'install
                          (lambda _
                            (invoke "cargo" "run" "--offline" "--locked"
                                    "-p" "xtask" "--" "install"
                                    "--prefix" #$output))))
           #:parallel-tests? #t))
    (native-inputs
     ;; `cargo` builds the crate and runs its display-free suite; `glib:bin' and
     ;; `wayland' bring `glib-compile-resources' and `wayland-scanner', which
     ;; `build.rs' runs to generate the resources and the protocol interfaces.
     ;; `gcc-toolchain` is what provides `cc` and `ar`: `build.rs` compiles the
     ;; generated resource bundle and protocol code, and Guix's implicit `gcc`
     ;; installs `gcc`, not those names.
     ;;
     ;; The rust here has to be at least 1.92: gtk4-rs 0.11 declares that as its
     ;; MSRV, and cargo refuses an older toolchain instead of trying. A Guix
     ;; revision that still ships rust 1.85 stops in the build phase with
     ;; "gtk4-sys@0.11.5 requires rustc 1.92" -- that is the pin, not this file,
     ;; so build the package with a newer `--channels` rather than patching it.
     (list (list glib "bin")
           pkg-config
           gettext-minimal
           wayland
           rust
           (list rust "cargo")
           gcc-toolchain))
    (inputs
     (list gtk
           gtk4-layer-shell
           guile-3.0
           ;; The optional X11 backend: the build turns it on when it finds
           ;; gtk4-x11.pc, which needs libX11 in the environment.
           libx11
           wlr-protocols
           dconf
           gsettings-desktop-schemas
           shared-mime-info
           hicolor-icon-theme))
    (home-page "https://github.com/jjba23/lambdock")
    (synopsis "Desktop dock customizable with GNU Guile Scheme")
    (description
     "Lambdock is a desktop dock built with GTK4.  On Wayland it anchors itself
with gtk4-layer-shell and tracks windows through the foreign-toplevel management
protocol; on X11 it docks itself through EWMH and reserves its edge with a strut.
It themes itself with CSS, slides out of the edge it was given, places itself on
any monitor, and embeds a GNU Guile Scheme engine so that its configuration can
be changed while it runs, from a REPL, without a restart.")
    (license license:expat)))

(define-public gagn
  (package
    (name "gagn")
    (version "0.7.2")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/gagn")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "08c1f89aa6j5syifag02xc1d4sds8s76144z0s1j3sg9wc1q6zjz"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/gagn"
                                                    (string-append out "/bin"))
                                      ;; The program reads both modules at run time: the settings
                                      ;; language it evaluates for the cards, and the theme it draws
                                      ;; them with.
                                      (install-file "scheme/gagn/config.scm"
                                                    (string-append out "/share/guile/site/3.0/gagn"))
                                      (install-file "scheme/gagn/theme.scm"
                                                    (string-append out "/share/guile/site/3.0/gagn"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/gagn"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/gagn"))
                                      (install-file "docs/gagn-banner.svg"
                                                    (string-append out "/share/doc/gagn/docs"))
                                      (install-file "docs/widgets.org"
                                                    (string-append out "/share/doc/gagn"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/gagn"))))))))
    (native-inputs (list guile-3.0 pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/gagn.lock"))
      (list gtk gtk4-layer-shell guile-3.0 wayland)))
    (home-page "https://github.com/jjba23/gagn")
    (synopsis "Floating desktop widget cards")
    (description
     "Gagn owns the desktop widget catalogue, its readings, placement and state
file, the Gtk4 card surfaces, and its own Scheme configuration.  It runs as a
program of its own: a shell may start it with a snapshot of the cards it placed,
and a session may start it with nothing at all, in which case it reads
$XDG_CONFIG_HOME/gagn/settings.scm with @code{(gagn config)} and draws the cards
that file describes.")
    (license license:expat)))

(define-public loka
  (package
    (name "loka")
    (version "0.7.1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/loka")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1ad5izm3z6xi9n3gl4pjd0mzcwd9l98lnzkjvwkly5d5n714g3b6"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '("loka")
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (setenv "GTK_A11Y" "test")
                                      (setenv "GDK_BACKEND" "x11")
                                      (setenv "GSK_RENDERER" "cairo")
                                      (invoke "xvfb-run" "-a" "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/loka"
                                                    (string-append out "/bin"))
                                      (install-file "scheme/loka/theme.scm"
                                                    (string-append out "/share/guile/site/3.0/loka"))
                                      (install-file "scheme/loka/config.scm"
                                                    (string-append out "/share/guile/site/3.0/loka"))
                                      (install-file "packaging/pam/loka-lock"
                                                    (string-append out "/share/doc/loka/pam"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/loka"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/loka"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/loka"))))))))
    (native-inputs (list guile-3.0 pkg-config xvfb-run dbus))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/loka.lock"))
      (list gtk gtk4-layer-shell guile-3.0 linux-pam wayland)))
    (home-page "https://github.com/jjba23/loka")
    (synopsis "Wayland lock screen and session authenticator")
    (description
     "Loka is a compositor-enforced Wayland lock screen with a layer-shell
fallback, a PAM conversation and a reviewed unix_chkpwd fallback, logind
triggers, and a GNU Guile Scheme theme.")
    (license license:expat)))

(define-public kveld
  (package
    (name "kveld")
    (version "0.3.7")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/kveld")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1pps4cycrl9fx4dc1gjhgvs83yyvqkmiwc7gzfhi78rmc1a6yb0g"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/kveld"
                                                    (string-append out "/bin"))
                                      (copy-recursively "scheme/kveld"
                                                        (string-append out
                                                                       "/share/guile/site/3.0/kveld"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/kveld"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/kveld"))
                                      (copy-recursively "doc"
                                                        (string-append out "/share/doc/kveld/doc"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/kveld"))))))))
    (native-inputs (list pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/kveld.lock"))
      (list gtk guile-3.0 libxcb)))
    (home-page "https://github.com/jjba23/kveld")
    (synopsis "Night-light daemon for Wayland and X11")
    (description
     "Kveld warms the screen on a schedule.  It uses the compositor's
wlr-gamma-control protocol on Wayland and RandR on X11, fades both ends of the
schedule, and restores the original gamma table when it exits.  It reads its own
Scheme settings file with libguile, so it is configured by @code{(kveld config)}
in $XDG_CONFIG_HOME/kveld/settings.scm rather than by a shell, and a running
daemon can be flipped with @command{kveld --toggle} over a per-user control
socket.")
    (license license:expat)))

(define-public skyla
  (package
    (name "skyla")
    (version "0.6.2")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/skyla")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0hmjg7wv7x0x05m1smsc39jb7zvj4f269hpbl4mzh2k39b0ajjlg"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/skyla"
                                                    (string-append out "/bin"))
                                      (copy-recursively "scheme/skyla"
                                                        (string-append out
                                                                       "/share/guile/site/3.0/skyla"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/skyla"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/skyla"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/skyla"))))))))
    (native-inputs (list pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/skyla.lock"))
      (list gdk-pixbuf guile-3.0 gtk gtk4-layer-shell wayland)))
    (home-page "https://github.com/jjba23/skyla")
    (synopsis "Standalone wallpaper engine for GTK4 Wayland desktops")
    (description
     "Skyla owns the background layer: one layer-shell surface per output,
images and videos, crossfades, a rotated collection and hotplug handling.  It
reads its own Scheme settings with libguile, so a session can start it without a
shell to evaluate a configuration for it, and the command line still overrides
the file.")
    (license license:expat)))

(define-public gna
  (package
    (name "gna")
    (version "0.8.1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/gna")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0g3r7bran3s1hfkg26fhfwrlwbk73bzxaqjq61syb9p25hj69cj6"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      ;; The sound suite asks for `pw-play' by
                                      ;; name and calls its absence a failure;
                                      ;; the rule it tests is the argv-zero
                                      ;; one, so a stand-in of that name is
                                      ;; what it needs, not a running daemon.
                                      (let ((bin (string-append (getcwd)
                                                                "/test-path")))
                                        (mkdir-p bin)
                                        (symlink (which "true")
                                                 (string-append bin "/pw-play"))
                                        (setenv "PATH"
                                                (string-append bin ":"
                                                               (getenv "PATH"))))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/gna"
                                                    (string-append out "/bin"))
                                      ;; The settings language, where `scheme_paths' looks for it.
                                      (copy-recursively "scheme/gna"
                                                        (string-append out
                                                                       "/share/guile/site/3.0/gna"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/gna"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/gna"))
                                      (install-file "assets/gna.svg"
                                                    (string-append out "/share/doc/gna/assets"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/gna"))))))))
    (native-inputs (list pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/gna.lock"))
      (list gtk gtk4-layer-shell guile-3.0 wayland)))
    (home-page "https://github.com/jjba23/gna")
    (synopsis "Standalone notification daemon and centre for GTK4 desktops")
    (description
     "Gna owns the desktop notification service, stores history, groups it by
application, draws transient toasts and opens a notification centre.  It is a
program with no dependency on a shell or a bar: it reads its own Scheme settings
with libguile.")
    (license license:expat)))

(define-public balkr
  (package
    (name "balkr")
    (version "0.14.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/balkr")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "00yl999rcx4l3i56dhqwmxz9qjqa0pgrjj0m4clhfa2268zb5yis"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (add-before 'check 'patch-test-shell
                                  (lambda _
                                    ;; The terminal test spawns `/bin/sh', which
                                    ;; a build environment has no /bin for; hand
                                    ;; it the bash the build runs under instead.
                                    (substitute* "src/actions.rs"
                                      (("\"/bin/sh\"")
                                       (string-append "\"" (which "bash") "\"")))))
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/balkr"
                                                    (string-append out "/bin"))
                                      (copy-recursively "scheme/balkr"
                                                        (string-append out
                                                                       "/share/guile/site/3.0/balkr"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/balkr"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/balkr"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/balkr"))))))))
    (native-inputs (list pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/balkr.lock"))
      (list gtk gtk4-layer-shell guile-3.0 wayland)))
    (home-page "https://github.com/jjba23/balkr")
    (synopsis "GTK4 Wayland bar program")
    (description
     "Balkr is a GTK4 layer-shell bar program for Wayland, and the library
behind it.  It reads its own Scheme configuration, owns a bar's typed settings,
monitor placement, priority fold, auto-hide, keyboard path and module lifecycle,
and ships the global-menu corpus it uses.  Its built-in modules cover the global
menu, window and workspace tracking, the taskbar and the clock, including LabWC
through wlr-foreign-toplevel-management.  A host may add its own modules,
stylesheet and overflow state.")
    (license license:expat)))

(define-public hittir
  (package
    (name "hittir")
    (version "0.8.5")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/jjba23/hittir")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0lq9rdl09zljzvlz1z2444hmazj2mjsnng0fcjgq9dkdqjagdkgg"))))
    (build-system cargo-build-system)
    (arguments
     '(#:cargo-package-crates '()
                              #:install-source? #f
                              #:phases
                              (modify-phases %standard-phases
                                (add-before 'check 'patch-test-shell
                                  (lambda _
                                    ;; The fake clipboard tools the tests spawn
                                    ;; carry `#!/bin/sh', which a build
                                    ;; environment has no /bin for; hand them
                                    ;; the bash the build runs under instead.
                                    (substitute* "src/cliphist.rs"
                                      (("#!/bin/sh")
                                       (string-append "#!" (which "bash"))))))
                                (replace 'check
                                  (lambda* (#:key tests? #:allow-other-keys)
                                    (when tests?
                                      (setenv "HOME" (getcwd))
                                      (setenv "XDG_RUNTIME_DIR" (getcwd))
                                      (invoke "cargo" "test" "--locked"))))
                                (replace 'install
                                  (lambda* (#:key outputs #:allow-other-keys)
                                    (let ((out (assoc-ref outputs "out")))
                                      (install-file "target/release/hittir"
                                                    (string-append out "/bin"))
                                      (install-file "scheme/hittir/config.scm"
                                                    (string-append out
                                                                   "/share/guile/site/3.0/hittir"))
                                      (install-file "README.org"
                                                    (string-append out "/share/doc/hittir"))
                                      (install-file "NEWS.org"
                                                    (string-append out "/share/doc/hittir"))
                                      (install-file "LICENSE"
                                                    (string-append out "/share/licenses/hittir"))))))))
    (native-inputs (list guile-3.0 pkg-config))
    (inputs
     (append
      (cargo-inputs-from-lockfile
       (string-append %package-directory "/locks/hittir.lock"))
      (list gdk-pixbuf gtk gtk4-layer-shell guile-3.0 wayland)))
    (home-page "https://github.com/jjba23/hittir")
    (synopsis "Searchable GTK4 layer-shell launcher for Wayland")
    (description
     "Hittir draws one searchable card for applications, PATH commands, Niri
windows, files, SSH hosts, web queries, arithmetic, clipboard history and the
session menu.  It reads its own GNU Guile Scheme settings with libguile in its
own process, paints its own layer-shell surface, and starts the programs its
actions name.  It is also a library: a host supplies clipboard history, the
focused application's menus and a stylesheet.")
    (license license:expat)))

(define-public heks-toon
  (package
    (name "heks-toon")
    (version "0.3.9")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://codeberg.org/jjba23/heks-toon.git")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "00q5c404i49r0gafmxflsz3sc3lxc71nrpbnscan0hvhiq11m366"))))
    (build-system meson-build-system)
    (arguments
     ;; The phases are meson's own.  0.3.9 is a C program with a Scheme brain
     ;; and a `meson.build' that installs everything - the binary, the data
     ;; files, the Scheme modules and the compiled catalogues - so the `cargo'
     ;; phases this package carried were a build the project no longer has, and
     ;; they failed with "cargo: not found" before the first object was
     ;; compiled.  The project's own `guix.scm' is the same list of inputs and
     ;; the same build system, which is why the two cannot drift again.
     (list #:glib-or-gtk? #t
           #:parallel-build? #t
           #:parallel-tests? #t))
    (native-inputs
     (list (list glib "bin")
           pkg-config))
    (inputs
     (list gdk-pixbuf
           gtk
           guile-3.0))
    (home-page "https://codeberg.org/jjba23/heks-toon")
    (synopsis "Keyboard reference, wallpapers and palettes of Heks GNU/Linux")
    (description
     "heks-toon is one GTK4 window with five views: the keyboard reference of a
Heks GNU/Linux desktop, the wallpaper collection with a large preview, the
palette chooser, the projects' own documentation, and their reconfigure tasks.

The window is painted from the palette the desktop is wearing - a blurred mesh of
the palette's colours behind translucent panes, with grain over it - and its
contents, colours and commands all come from an embedded GNU Guile Scheme
engine.")
    (license license:gpl3+)))
