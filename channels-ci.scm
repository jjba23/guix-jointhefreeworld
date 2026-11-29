;;; channels-ci.scm --- the Guix revision the checks build against.

;; SPDX-License-Identifier: MIT
;; Copyright © Josep Bigorra <jjbigorra@gmail.com>

;;; Commentary:
;;
;; `maak build' and `maak check' run through `guix time-machine' with this
;; file, so a release is built by a Guix the channel names instead of by
;; whatever `guix' is installed on the machine that runs the checks.
;;
;; The revision matters for the GTK4 programs: gtk4-rs 0.11 declares rust 1.92
;; as its MSRV, and Guix 1.5 still ships rust 1.85, which stops their build in
;; the build phase.  This is the same revision heks-linux pins, so the channel
;; and the distribution are built by one Guix rather than two.
;;
;; The introduction is Guix's own: without it `guix time-machine' would fetch
;; the revision but could not authenticate the history it belongs to.  The
;; file is not a channel list for users -- `channels.scm' is that, and it
;; names this channel -- and it is not read by `guix pull'.
;;
;;; Code:

(list (channel
       (name 'guix)
       (url "https://codeberg.org/guix/guix.git")
       (branch "master")
       (commit "c2cb76176093793e633c6620f755f2200502c436")
       (introduction
        (make-channel-introduction
         "9edb3f66fd807b096b48283debdcddccfea34bad"
         (openpgp-fingerprint
          "BBB0 2DDF 2CEA F6A8 0D1D  E643 A2A0 6DF2 A33A 54FA")))))
