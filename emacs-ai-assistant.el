;;; emacs-ai-assistant.el --- AI-powered assistant for Emacs users

;; Copyright (C) 2024 Your Name

;; Author: Your Name
;; Version: 0.1
;; Package-Requires: ((emacs "27.1") (request "0.3.0") (json "1.8.0"))
;; Keywords: ai, assistant, code, chat

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:
;; Emacs AI Assistant provides three core features:
;; 1. ai-explain-region: Explain selected code
;; 2. ai-edit-region: Edit code based on instructions
;; 3. ai-chat: Interactive coding Q&A

;;; Code:

(require 'request)
(require 'json)
(require 'subr-x)

(defgroup emacs-ai-assistant nil
  "AI-powered assistant for Emacs users."
  :group 'tools)

(defcustom emacs-ai-assistant-backend-url "http://localhost:8000"
  "URL of the AI backend service."
  :type 'string
  :group 'emacs-ai-assistant)

(defcustom emacs-ai-assistant-chat-buffer "*AI Chat*"
  "Name of the chat buffer."
  :type 'string
  :group 'emacs-ai-assistant)

(defvar emacs-ai-assistant--chat-history nil
  "History of chat messages.")

;;; Core Functions

(defun emacs-ai-assistant--get-response (prompt &optional system-prompt)
  "Get response from AI backend service for the given PROMPT.
Optional SYSTEM-PROMPT sets the system message for the AI."
  (let ((url (concat emacs-ai-assistant-backend-url "/chat"))
        (data (json-encode
               `(("messages" . [((role . "user") (content . ,prompt))])
                 ("system_prompt" . ,system-prompt)))))
    (request url
      :type "POST"
      :headers '(("Content-Type" . "application/json"))
      :data data
      :parser 'json-read
      :success (cl-function
                (lambda (&key data &allow-other-keys)
                  (assoc-default 'response data)))
      :error (cl-function
              (lambda (&key error-thrown &allow-other-keys)
                (error "AI request failed: %S" error-thrown))))))

(defun emacs-ai-assistant--handle-code (code action &optional instruction)
  "Send CODE to backend with specified ACTION and optional INSTRUCTION."
  (let ((url (concat emacs-ai-assistant-backend-url "/code"))
        (data (json-encode
               `(("code" . ,code)
                 ("action" . ,action)
                 ("instruction" . ,instruction)))))
    (request url
      :type "POST"
      :headers '(("Content-Type" . "application/json"))
      :data data
      :parser 'json-read
      :success (cl-function
                (lambda (&key data &allow-other-keys)
                  (assoc-default 'response data)))
      :error (cl-function
              (lambda (&key error-thrown &allow-other-keys)
                (error "AI request failed: %S" error-thrown))))))

;;; Feature 1: Explain Region

(defun emacs-ai-assistant-explain-region (start end)
  "Explain the selected region of code."
  (interactive "r")
  (let* ((code (buffer-substring-no-properties start end))
         (explanation (emacs-ai-assistant--handle-code code "explain")))
    (with-current-buffer (get-buffer-create "*AI Explanation*")
      (erase-buffer)
      (insert explanation)
      (markdown-mode)
      (pop-to-buffer (current-buffer)))))

;;; Feature 2: Edit Region

(defun emacs-ai-assistant-edit-region (start end)
  "Edit the selected region based on user instructions."
  (interactive "r")
  (let* ((code (buffer-substring-no-properties start end))
         (instruction (read-string "How would you like to modify this code? "))
         (modified-code (emacs-ai-assistant--handle-code code "edit" instruction)))
    (if (y-or-n-p "Replace the selected code with the AI's suggestion?")
        (progn
          (delete-region start end)
          (insert modified-code))
      (with-current-buffer (get-buffer-create "*AI Edit Suggestion*")
        (erase-buffer)
        (insert modified-code)
        (pop-to-buffer (current-buffer))))))

;;; Feature 3: Chat Interface

(defun emacs-ai-assistant-chat ()
  "Start an interactive chat session."
  (interactive)
  (let ((buffer (get-buffer-create emacs-ai-assistant-chat-buffer)))
    (with-current-buffer buffer
      (unless (eq major-mode 'markdown-mode)
        (markdown-mode))
      (setq-local emacs-ai-assistant--chat-history nil)
      (erase-buffer)
      (insert "# AI Chat\n\n")
      (pop-to-buffer buffer))
    (emacs-ai-assistant--chat-prompt)))

(defun emacs-ai-assistant--chat-prompt ()
  "Prompt for user input in chat mode."
  (let ((prompt (read-string "You: ")))
    (when (not (string-empty-p prompt))
      (emacs-ai-assistant--chat-send prompt))))

(defun emacs-ai-assistant--chat-send (prompt)
  "Send PROMPT to AI and display response."
  (let* ((buffer (get-buffer emacs-ai-assistant-chat-buffer))
         (response (emacs-ai-assistant--get-response
                   prompt
                   "You are a helpful coding assistant. Provide clear, concise answers with code examples when relevant.")))
    (with-current-buffer buffer
      (goto-char (point-max))
      (insert (format "\n\n**You:** %s\n\n**AI:** %s" prompt response))
      (emacs-ai-assistant--chat-prompt))))

;;; Keybindings and Mode

(defvar emacs-ai-assistant-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "C-c a e") 'emacs-ai-assistant-explain-region)
    (define-key map (kbd "C-c a r") 'emacs-ai-assistant-edit-region)
    (define-key map (kbd "C-c a c") 'emacs-ai-assistant-chat)
    map)
  "Keymap for Emacs AI Assistant mode.")

;;;###autoload
(define-minor-mode emacs-ai-assistant-mode
  "Toggle Emacs AI Assistant mode."
  :global t
  :lighter " AI"
  :keymap emacs-ai-assistant-mode-map)

(provide 'emacs-ai-assistant)

;;; emacs-ai-assistant.el ends here 