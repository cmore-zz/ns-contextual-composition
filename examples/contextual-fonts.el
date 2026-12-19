;;; contextual-fonts.el --- Enable shaping by font family -*- lexical-binding: t; -*-

(defcustom my/contextual-font-families
  '("CommitMono" "CommitMonoLigature"
    "Monaspace Argon" "Monaspace Krypton" "Monaspace Neon"
    "Monaspace Radon" "Monaspace Xenon")
  "Base font families for which to enable contextual composition."
  :type '(repeat string)
  :group 'faces)

(defun my/contextual-font-family ()
  "Return the buffer's base family on the selected frame."
  (let ((face (and (bound-and-true-p buffer-face-mode)
                   buffer-face-mode-face)))
    (cond
     ((and (consp face) (plist-get face :family))
      (plist-get face :family))
     ;; This also handles variable-pitch-mode.
     ((and face (symbolp face) (facep face))
      (face-attribute face :family nil 'default))
     (t (face-attribute 'default :family nil 'default)))))

(defvar-local my/contextual-font-manual nil
  "Non-nil when `ns-contextual-composition-mode' was toggled by hand here.
Automatic synchronization then leaves this buffer alone.")

(defvar my/contextual-font--syncing nil
  "Non-nil while `my/sync-contextual-font-mode' is changing the mode.")

(defun my/contextual-font-note-manual-toggle ()
  "Remember a toggle of the mode that did not come from automatic sync."
  (unless my/contextual-font--syncing
    (setq my/contextual-font-manual t)))

(defun my/contextual-font-resume-auto ()
  "Return this buffer to font-based contextual shaping."
  (interactive)
  (setq my/contextual-font-manual nil)
  (my/sync-contextual-font-mode)
  (message "Contextual shaping follows the font again (%s)"
           (if (bound-and-true-p ns-contextual-composition-mode) "on" "off")))

(defun my/sync-contextual-font-mode ()
  "Toggle contextual shaping only when the desired state changes."
  (unless my/contextual-font-manual
    (let ((enable (and (display-graphic-p)
                       (member (my/contextual-font-family)
                               my/contextual-font-families))))
      (unless (eq (not enable) (not (bound-and-true-p ns-contextual-composition-mode)))
        (let ((my/contextual-font--syncing t))
          (ns-contextual-composition-mode (if enable 1 -1)))))))

(defun my/sync-contextual-font-buffers ()
  "Apply the font policy to buffers created before startup finished."
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (my/sync-contextual-font-mode))))

(when (and (featurep 'ns-contextual-composition-boundaries)
           (require 'ns-contextual-composition "term/ns-contextual-composition" t))
  ;; Run after major-mode hooks have set up any buffer-local face.
  (add-hook 'after-change-major-mode-hook #'my/sync-contextual-font-mode t)
  ;; Recheck when switching fonts, buffers or frames.
  (add-hook 'post-command-hook #'my/sync-contextual-font-mode)
  ;; A manual M-x ns-contextual-composition-mode sticks in that buffer until
  ;; M-x my/contextual-font-resume-auto.
  (add-hook 'ns-contextual-composition-mode-hook
            #'my/contextual-font-note-manual-toggle)
  (add-hook 'emacs-startup-hook #'my/sync-contextual-font-buffers t)
  (when after-init-time
    (my/sync-contextual-font-buffers)))

;;; contextual-fonts.el ends here
