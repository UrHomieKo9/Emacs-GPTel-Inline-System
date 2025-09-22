;;; gptel-inline.el --- Inline GPT code suggestions for Emacs -*- lexical-binding: t; -*-

;; Copyright (C) 2024 Your Name

;; Author: Your Name
;; Version: 0.1
;; Package-Requires: ((emacs "27.1") (gptel "0.1"))
;; Keywords: ai, code, suggestions

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:
;; This package provides inline GPT code suggestions in Emacs.
;; It allows users to:
;; 1. Select code and get GPT suggestions inline
;; 2. Accept or reject suggestions
;; 3. View suggestions with visual highlighting

;;; Code:

(require 'gptel)
(require 'cl-lib)

(defgroup gptel-inline nil
  "Inline GPT code suggestions for Emacs."
  :group 'tools)

(defcustom gptel-inline-suggestion-face
  '(:background "#f0f0f0" :foreground "#333333")
  "Face for GPT suggestions."
  :type 'face
  :group 'gptel-inline)

(defcustom gptel-inline-marker
  ";; --- AI Suggestion Below ---"
  "Marker text for GPT suggestions."
  :type 'string
  :group 'gptel-inline)

(defvar gptel-inline--overlay nil
  "Overlay for the current GPT suggestion.")

(defvar gptel-inline--original-text nil
  "Original text before GPT suggestion.")

(defun gptel-inline--create-overlay (start end)
  "Create an overlay for GPT suggestion from START to END."
  (let ((overlay (make-overlay start end)))
    (overlay-put overlay 'face gptel-inline-suggestion-face)
    (overlay-put overlay 'gptel-inline t)
    overlay))

(defun gptel-inline--remove-overlay ()
  "Remove the current GPT suggestion overlay."
  (when gptel-inline--overlay
    (delete-overlay gptel-inline--overlay)
    (setq gptel-inline--overlay nil)))

(defun gptel-inline--insert-suggestion (suggestion)
  "Insert SUGGESTION with proper formatting and overlay."
  (let ((start (point)))
    (insert "\n\n" gptel-inline-marker "\n\n" suggestion)
    (setq gptel-inline--overlay (gptel-inline--create-overlay start (point)))))

(defun gptel-inline--handle-response (response)
  "Handle GPT RESPONSE by inserting it with proper formatting."
  (gptel-inline--insert-suggestion response)
  (message "Press 'y' to accept or 'n' to reject the suggestion"))

(defun gptel-inline--accept-suggestion ()
  "Accept the current GPT suggestion."
  (interactive)
  (when gptel-inline--overlay
    (let ((suggestion (buffer-substring (overlay-start gptel-inline--overlay)
                                      (overlay-end gptel-inline--overlay))))
      (delete-region (point-min) (point-max))
      (insert gptel-inline--original-text)
      (delete-region (point) (point-max))
      (insert suggestion)
      (gptel-inline--remove-overlay)
      (message "Suggestion accepted"))))

(defun gptel-inline--reject-suggestion ()
  "Reject the current GPT suggestion."
  (interactive)
  (when gptel-inline--overlay
    (delete-region (overlay-start gptel-inline--overlay)
                  (overlay-end gptel-inline--overlay))
    (gptel-inline--remove-overlay)
    (message "Suggestion rejected")))

(defun gptel-inline-edit (start end)
  "Get GPT suggestion for the selected region from START to END."
  (interactive "r")
  (let ((code (buffer-substring-no-properties start end))
        (instruction (read-string "What do you want to do to this code? ")))
    (setq gptel-inline--original-text code)
    (gptel-send
     (format "Please %s this code:\n\n%s" instruction code)
     :callback #'gptel-inline--handle-response)))

;;; Keybindings

(defvar gptel-inline-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "y") 'gptel-inline--accept-suggestion)
    (define-key map (kbd "n") 'gptel-inline--reject-suggestion)
    map)
  "Keymap for gptel-inline mode.")

;;;###autoload
(define-minor-mode gptel-inline-mode
  "Toggle gptel-inline mode."
  :global t
  :lighter " GPT-Inline"
  :keymap gptel-inline-mode-map)

(provide 'gptel-inline)

;;; gptel-inline.el ends here 