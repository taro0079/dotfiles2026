;; .emacs --- Emacs configuration -*- lexical-binding: t; -*-
;; WSL: Windows 側の PATH (/mnt/c/...) は 9P 経由で非常に遅く、
;; executable-find が見つからない場合に 1 回 0.1 秒ほどかかるため
;; Emacs 自身が使う exec-path からだけ外す。
;; 環境変数 PATH は残す: xdg-open (open) は PATH 上の explorer.exe で
;; WSL を判定して呼ぶので、M-! などのシェルでは Windows のコマンドが必要。
;; Emacs Lisp から Windows のコマンドを直接呼ぶときは絶対パスで書くこと。
(when (getenv "WSL_DISTRO_NAME")
  (setq exec-path (seq-remove (lambda (p) (string-prefix-p "/mnt/" p)) exec-path)))
(scroll-bar-mode -1)
(electric-pair-mode 1)
(menu-bar-mode 1)
(scroll-bar-mode 1)
(global-visual-line-mode 1)
(tool-bar-mode -1)
;; key setting
(global-set-key (kbd "C-c <up>") 'windmove-up)
(global-set-key (kbd "C-c <down>") 'windmove-down)
(global-set-key (kbd "C-c <left>") 'windmove-left)
(global-set-key (kbd "C-c <right>") 'windmove-right)
;; (load-theme 'ef-day t)
;; backup file
(setq my-backup-dir (expand-file-name "~/.emacs.d/backups/"))
(unless (file-exists-p my-backup-dir)
  (make-directory my-backup-dir t))
(setq backup-directory-alist `(("." . ,my-backup-dir)))
(setq auto-save-file-name-transforms `((".*" ,my-backup-dir t)))
(setq create-lockfiles nil)
(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(global-display-line-numbers-mode t)
(global-auto-revert-mode 1)
;; Mint Mono は日本語グリフも持つので、日本語も同じフォントで揃える
(let* ((mono-spaced-font "Mint Mono")
       (proportionately-spaced-font "Sans")
       (jp-font (font-spec :family mono-spaced-font)))
  (set-face-attribute 'default nil :family mono-spaced-font :height 120)
  (set-face-attribute 'fixed-pitch nil :family mono-spaced-font :height 1.0)
  (set-face-attribute 'variable-pitch nil :family proportionately-spaced-font :height 1.0)
  (dolist (charset '(japanese-jisx0208 japanese-jisx0212 katakana-jisx0201))
    (set-fontset-font t charset jp-font)))

(setq custom-file (locate-user-emacs-file "custome.el"))
;; sql
(load (expand-file-name "~/.emacs.d/private-sql.el") t)
(use-package sql
  :defer t
  :bind (:map sql-mode-map
              ("C-c b" . sql-set-sqli-buffer)))


(load custom-file :no-error-file-is-missing)

;; package.el is not needed — straight.el handles everything
(require 'package)

;; straight setting
 (defvar bootstrap-version)
(let ((bootstrap-file
       (expand-file-name "straight/repos/straight.el/bootstrap.el"
                         user-emacs-directory))
      (bootstrap-version 6))
  (unless (file-exists-p bootstrap-file)
    (with-current-buffer
        (url-retrieve-synchronously
         "https://raw.githubusercontent.com/radian-software/straight.el/develop/install.el"
         'silent 'inhibit-cookies)
      (goto-char (point-max))
      (eval-print-last-sexp)))
  (load bootstrap-file nil 'nomessage))
(setq straight-use-package-by-default t)
(setq straight-repository-branch "master")
(require 'straight-x)
(straight-use-package 'use-package)

;; Org の画像や長い行もピクセル単位で滑らかにスクロールする。
(use-package ultra-scroll
  :straight (:host github :repo "jdtsmith/ultra-scroll")
  :init
  (setq scroll-conservatively 3)
  :config
  (ultra-scroll-mode 1))

(use-package delsel
  :ensure nil
  :hook (after-init . delete-selection-mode))
(use-package emacs
  :custom
  (tab-always-indent 'complete)
  (completion-ignore-case t)
  (read-buffer-completion-ignore-case t)
  (read-file-name-completion-ignore-case t)
  (text-mode-ispell-word-completion nil)
  (read-extended-command-predicate #'command-completion-default-include-p))

(use-package php-mode
  :straight t
  :hook (php-mode . (lambda ()
                      (setq-local company-backends '(company-phpactor company-files))
                      ))
  :mode "\\.php\\'"
  )
;; emacs-zmq のプリビルド版は Emacs 32 で展開に失敗するため、repo 内で make した
;; emacs-zmq.so を build ディレクトリにも含める。
(use-package zmq
  :straight (zmq :files (:defaults "Makefile" "src" "emacs-zmq.so")))
(use-package jupyter
  :straight t
  :after org
  :config
  ;; emacs-jupyter はエラー結果の drawer を :pre-blank 無しで作るが、
  ;; 新しい Org の org-element-drawer-interpreter は数値を前提にしているため補う。
  (define-advice org-element-drawer-interpreter
      (:filter-args (args) my/default-pre-blank)
    (let ((drawer (car args)))
      (unless (org-element-property :pre-blank drawer)
        (org-element-put-property drawer :pre-blank 0)))
    args)
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((emacs-lisp . t)
     (python . t)
     (jupyter . t)))
  ;; コードブロック実行後（:async yes の結果挿入後も含む）に画像をインライン表示する。
  (add-hook 'org-babel-after-execute-hook #'org-link-preview-refresh)
  ;; 信頼できる言語のコードブロックは実行時の確認 (yes/no) を省略する。
  (defun my/org-confirm-babel-evaluate (lang _body)
    "LANG が信頼できる言語なら確認しない。"
    (not (member lang '("jupyter-python" "python" "emacs-lisp"))))
  (setq org-confirm-babel-evaluate #'my/org-confirm-babel-evaluate))
(use-package ddskk
  :straight t
  :bind
  (("C-x j" . skk-mode))
  :config
  (setq skk-show-mode-show t)
  (setq skk-egg-like-newline t)
  (setq skk-jisyo-code 'utf-8)
  (setq skk-large-jisyo "~/.config/SKK-JISYO.L")
  (setq skk-server-host "localhost")
  (setq skk-server-portnum 1178))
;; 候補を縦に並べる
(use-package vertico
  :straight t
  ;; RET (vertico-exit) は「選択中の候補」で確定するため、C-x C-f で
  ;; 既存ファイルに部分一致する新規ファイル名を入力すると、その既存ファイルが
  ;; 開かれてしまう (例: newfile.txt.bak がある所で newfile.txt と入力)。
  ;; C-j に vertico-exit-input を割り当てて「入力した文字列そのまま」で
  ;; 確定できるようにする (M-RET と同じ動作。ido の C-j と同じ感覚)。
  ;; 元の C-j は minibuffer-local-map の exit-minibuffer が vertico-exit に
  ;; リマップされたもの、つまり RET と同じ動作なので失うものは無い。
  :bind (:map vertico-map
              ("C-j" . vertico-exit-input))
  :init
  (vertico-mode))
;; 絞り込みロジックを「順不同・部分一致」にする
(use-package orderless
  :straight t
  :custom
  (completion-styles '(orderless basic))
  (orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex))
  (completion-category-overrides '((file (styles basic partial-completion)))))
(use-package color-theme-modern
  :ensure t
  :config
;;   (load-theme 'ef-tritanopia-light)
  )
(use-package marginalia
  :straight t
  :init
  (marginalia-mode))
(use-package consult
  :ensure t
  ;; よく使う標準コマンドを Consult の便利なコマンドに置き換える
  :bind (("C-x b" . consult-buffer)         ;; バッファ切り替え（最近使ったファイルなども含む）
         ("C-x k" . my/consult-kill-buffer) ;; プレビューしながら削除するバッファを選択
         ("C-x 4 b" . consult-buffer-other-window)
         ("C-c l" . consult-line)             ;; 現在のバッファ内を検索（プレビュー付き）
         ("C-c t" . consult-theme)         ;; プレビューしながらテーマを選択
         ("M-y" . consult-yank-pop)         ;; クリップボード（kill-ring）の履歴から貼り付け
         ("M-g g" . consult-goto-line)      ;; 行指定ジャンプ
         ("M-g i" . consult-imenu)          ;; 関数や見出しへのジャンプ
         ("C-c f f" . consult-find) ;; find
         ("C-c r" . consult-ripgrep))       ;; ripgrepを使ったプロジェクト内検索（※rgのインストールが必要）
         
  :config
  ;; テーマは候補移動が落ち着いてからプレビューする。
  (consult-customize consult-theme :preview-key '(:debounce 0.2 any))
  (defun my/consult-kill-buffer ()
    "プレビューしながらバッファを選び、確定後に削除する。"
    (interactive)
    ;; preview のみを使い、確定時にも元の表示へ戻してから削除する。
    ;; buffer-state は確定時にバッファを切り替えるため、ここでは使わない。
    (let* ((name (consult--read
                  (consult--buffer-query :filter nil :as #'buffer-name)
                  :prompt "Kill buffer: "
                  :category 'buffer
                  :history 'buffer-name-history
                  :default (buffer-name)
                  :require-match t
                  :sort nil
                  :state (consult--buffer-preview)))
           (buffer (get-buffer name)))
      ;; 選択中に対象が消えても、現在のバッファを誤って削除しない。
      (when (buffer-live-p buffer)
        (kill-buffer buffer))))
  ;; 候補を移動するたびにプレビューする。
  (setq consult-preview-key 'any))

;; terminal emulator
(use-package vterm
  :ensure t
  :bind ("C-c C-v" . vterm))
;; どこにでもジャンプできるやつ
(use-package avy
  :straight t
  :bind (("C-:" . avy-goto-char)
         ("C-'" . avy-goto-char-2)
         ("M-g w" . avy-goto-word1)
         ("M-g l" . avy-goto-line)))
(use-package consult-ghq
  :straight t
  :bind
  ("C-c g p" . consult-ghq-switch-project)
  ("C-c g f" . consult-ghq-find)
  ("C-c g g" . consult-ghq-grep))

(use-package fzf
  :ensure t
  :bind
  (("C-c f f" . fzf-find-file)
   ("C-c f g" . fzf-grep)
   ("C-c f b" . fzf-switch-buffer)))


(with-eval-after-load 'eglot
  (defun my-eglot-disable-file-watching (orig-fn &rest args)
    (let ((caps (apply orig-fn args)))
      ;; didChangeWatchedFiles のサポートを偽装（false）する
      (setf (cl-getf (cl-getf caps :workspace) :didChangeWatchedFiles)
            '(:dynamicRegistration :json-false :relativePatternSupport :json-false))
      caps))
  (advice-add 'eglot-client-capabilities :around #'my-eglot-disable-file-watching))

;; jsonrpc は eglot より新しい版が必要 (:cancel-on-quit 引数)。
;; 同梱の古い版が使われると corfu 補完時に
;; "Keyword argument :cancel-on-quit not one of ..." エラーになるため
;; eglot より先に straight 経由で更新版をロードする。
(use-package jsonrpc
  :straight t)

(use-package citar
    :straight t
  :custom
  (org-cite-global-bibliography
   '("~/memos/roam/references.bib"))
  (citar-bibliography
   '("~/memos/roam/references.bib")))  

;; uv の標準環境 (.venv) を Pyright と Python REPL で共有する。
(defun my-python-eglot-ensure ()
  "Use the nearest .venv for Python completion, then start Eglot."
  (let* ((root (locate-dominating-file default-directory ".venv"))
         (python (and root (expand-file-name ".venv/bin/python" root))))
    (when (and python (file-executable-p python))
      (setq-local python-shell-interpreter python)
      (setq-local eglot-workspace-configuration
                  (let* ((config (copy-tree eglot-workspace-configuration))
                         (settings (plist-get config :python)))
                    (plist-put config :python
                               (plist-put settings :pythonPath python))))))
  (eglot-ensure))

;; サーバープログラムの設定 (Node 20とメモリ拡張の安全設定は維持)
(use-package eglot
  :straight t
  :custom
  (eglot-sync-connect 1)
  (eglot-autoshutdown t)
  (eglot-ignored-server-capabilities '(:documentHighlightProvider))
  
  :config
  (add-to-list 'eglot-server-programs
               '((php-mode php-ts-mode) . ("mise" "exec" "node@20" "--" "env" "NODE_OPTIONS=--max-old-space-size=8192" "intelephense" "--stdio")))
  (add-to-list 'eglot-server-programs
               '(sql-mode . ("~/go/bin/sqls")))
  (add-to-list 'eglot-server-programs
               `((python-mode python-ts-mode)
                 . (,(expand-file-name "~/.local/bin/pyright-langserver") "--stdio")))

  :hook
  ((python-mode . my-python-eglot-ensure)
   (python-ts-mode . my-python-eglot-ensure)
   (lua-ts-mode . eglot-ensure)
   (go-ts-mode . eglot-ensure)
   (go-mode . eglot-ensure)
   (js-ts-mode . eglot-ensure)
   (sql-mode . eglot-ensure)
   (typescript-ts-mode . eglot-ensure)
   (php-mode . eglot-ensure)
   (php-ts-mode . eglot-ensure)
   (rust-ts-mode . eglot-ensure)))

;; Completion: Corfu
(use-package corfu
;;  :after eglot                         
  :ensure t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0)
  (corfu-auto-prefix 1)
  (corfu-cycle t)
  (corfu-quit-no-match nil)
  (corfu-always-indent 'complete)
  (corfu-popupinfo-delay '(0.2 . 0.1))
  :init
  (global-corfu-mode)
  (corfu-popupinfo-mode 1))
;; Cape
(use-package cape
  :ensure t
  :after corfu
  :demand t
  :bind ("C-c p" . cape-prefix-map)
  :config
  (defun my/elisp-capf ()
    (setq-local completion-at-point-functions
                (list (cape-capf-super
                       #'cape-elisp-symbol
                       #'yasnippet-capf
                       #'cape-dabbrev
                       #'cape-file))))
  (add-hook 'emacs-lisp-mode-hook #'my/elisp-capf)

  (defun my/eglot-capf ()
    (setq-local completion-at-point-functions
                (list (cape-capf-super
                       #'eglot-completion-at-point
                       #'yasnippet-capf)
                      #'cape-file
                      #'cape-keyword
                      #'cape-dabbrev)))
  (add-hook 'eglot-managed-mode-hook #'my/eglot-capf)
  :init
  (add-hook 'completion-at-point-functions #'cape-dabbrev t)
  (add-hook 'completion-at-point-functions #'cape-file t)
  (add-hook 'completion-at-point-functions #'cape-elisp-block t)
  (add-hook 'completion-at-point-functions #'yasnippet-capf))
;;(add-hook 'completion-at-point-functions #'eglot-completion-at-point))
(use-package eldoc-box
  :straight t
  :config
  (setq eldoc-box-hover-render-function
        (lambda (contents)
          (with-temp-buffer
            (insert contents)
            (markdown-mode)
            (font-lock-ensure)
            (buffer-string)))))

;; Yasnippet
(use-package yasnippet
  :after cape
  :ensure t
  :config
  ;; dotfiles 管理のスニペット (dotfiles2026/emacs/snippets) も読み込む。
  (add-to-list 'yas-snippet-dirs (expand-file-name "~/dotfiles2026/emacs/snippets"))
  (yas-global-mode 1))

(use-package yasnippet-snippets
  :ensure t
  :after yasnippet
  :config
  (yas-reload-all))

(use-package yasnippet-capf
  :ensure t
  :demand t
  :after cape)

(use-package diff-hl
  :ensure t
  :init
  (setq diff-hl-draw-borders nil)
  
  :config
  (global-diff-hl-mode)
  (add-hook 'after-save-hook 'diff-hl-update)
  (diff-hl-flydiff-mode 1)
  (diff-hl-margin-mode 1))
;;  (add-hook 'dired-mode-hook 'diff-hl-dired-mode-hook))

(use-package magit
  :straight t
  :custom
  (magit-auto-revert-mode t)
  :bind
  (("C-x g" . magit-status)))
(use-package puni
  :defer t
  :bind (("C-=" . puni-expand-region)
         ("C--" . puni-contract-region)
         ))
(use-package org-download
  :ensure t
  :after org
  :hook (org-mode . org-download-enable)
  :config
  (setq org-download-method 'directory)
  (setq-default org-download-image-dir "./images"
                org-download-heading-lvl nil)
  ;; Image size: use #+ATTR_ORG: :width N when present, otherwise 600px.
  (setq org-image-actual-width '(600))
  ;; Insert "#+attr_org: :width 400" above pasted images.
  (setq org-download-image-org-width 400)
  (setq org-startup-with-inline-images t)
  (defun my-org-download--wsl-p ()
    "Return non-nil when running under WSL."
    (and (eq system-type 'gnu/linux)
         (string-match-p "microsoft\\|WSL" operating-system-release)))

  (defun my-org-download--wayland-p ()
    "Return non-nil when running under Wayland."
    (and (eq system-type 'gnu/linux)
         (or (equal (getenv "XDG_SESSION_TYPE") "wayland")
             (getenv "WAYLAND_DISPLAY"))))

  (defun my-org-download--insert-clipboard-image ()
    "Insert the clipboard image into the current unibyte buffer, unconverted.
On WSL the Windows clipboard is read via PowerShell; on Wayland via wl-paste.
Encoded data (PNG, JPEG, GIF, WebP, SVG, or an image file copied in a
file manager) is passed through byte for byte.  Only a bare bitmap, which
has no file format, is encoded (losslessly) as PNG."
    (cond
     ((my-org-download--wsl-p)
      (let ((script "$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
function Out-Bytes($b) { [Console]::Out.Write([Convert]::ToBase64String($b)); exit 0 }
$d = [System.Windows.Forms.Clipboard]::GetDataObject()
if ($d -eq $null) { exit 1 }
# 1. Image files copied in Explorer: pass the file through unchanged.
if ($d.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) {
  $f = $d.GetData([System.Windows.Forms.DataFormats]::FileDrop) |
    Where-Object { $_ -match '\\.(png|jpe?g|gif|bmp|tiff?|webp|svg)$' } |
    Select-Object -First 1
  if ($f) { Out-Bytes ([System.IO.File]::ReadAllBytes($f)) }
}
# 2. Encoded image data placed by apps (browsers, Snipping Tool, ...).
foreach ($fmt in 'PNG','image/png','JFIF','image/jpeg','GIF','image/gif','image/webp','image/svg+xml') {
  if ($d.GetDataPresent($fmt)) {
    $v = $d.GetData($fmt)
    if ($v -is [System.IO.MemoryStream]) { Out-Bytes $v.ToArray() }
    if ($v -is [byte[]]) { Out-Bytes $v }
    if ($v -is [string]) { Out-Bytes ([System.Text.Encoding]::UTF8.GetBytes($v)) }
  }
}
# 3. Bare bitmap only: there is no original file format, so save as PNG.
$img = [System.Windows.Forms.Clipboard]::GetImage()
if ($img -eq $null) { exit 1 }
$ms = New-Object System.IO.MemoryStream
$img.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
Out-Bytes $ms.ToArray()"))
        (unless (eq 0 (call-process "/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe" nil '(t nil) nil
                                    "-NoProfile" "-NonInteractive" "-STA"
                                    "-Command" script))
          (erase-buffer))
        ;; Base64 text is ASCII, so decoding in place is safe.
        (when (> (buffer-size) 0)
          (base64-decode-region (point-min) (point-max)))))
     (t
      (unless (executable-find "wl-paste")
        (user-error "Please install wl-clipboard (wl-paste)"))
      ;; Take the first image type the source offers, i.e. its native one.
      (let ((type (seq-find (lambda (ty) (string-prefix-p "image/" ty))
                            (process-lines-ignore-status
                             "wl-paste" "--list-types")))
            (coding-system-for-read 'binary))
        (when type
          (unless (eq 0 (call-process "wl-paste" nil '(t nil) nil
                                      "--type" type))
            (erase-buffer)))))))

  (defun my-org-download--buffer-image-type ()
    "Return the file extension for the image bytes in the current buffer, else nil."
    (let ((head (buffer-substring-no-properties
                 1 (1+ (min (buffer-size) 4096)))))
      (cond
       ((string-prefix-p (unibyte-string 137 80 78 71 13 10 26 10) head) "png")
       ((string-prefix-p (unibyte-string 255 216 255) head) "jpg")
       ((string-prefix-p "GIF8" head) "gif")
       ((and (string-prefix-p "RIFF" head) (>= (length head) 12)
             (equal (substring head 8 12) "WEBP"))
        "webp")
       ((string-prefix-p "BM" head) "bmp")
       ((or (string-prefix-p "II*\0" head) (string-prefix-p "MM\0*" head)) "tiff")
       ((string-match-p "<svg[ \t\n\r>]" head) "svg"))))

  (defun my-org-download-clipboard (original &optional basename)
    "Insert the clipboard image on WSL/Wayland.
Call ORIGINAL with BASENAME on other platforms."
    (if (not (or (my-org-download--wsl-p) (my-org-download--wayland-p)))
        (funcall original basename)
      ;; A private directory avoids stale screenshots and concurrent captures.
      (let* ((capture-dir (make-temp-file "org-download-" t))
             (org-download-screenshot-file
              (expand-file-name
               (file-name-nondirectory
                (or basename org-download-screenshot-file))
               capture-dir)))
        (unwind-protect
            (progn
              (with-temp-buffer
                (set-buffer-multibyte nil)
                (my-org-download--insert-clipboard-image)
                (let ((ext (or (my-org-download--buffer-image-type)
                               (user-error "Could not read an image from the clipboard; copy an image first"))))
                  ;; Keep the clipboard's own format: just name the file to match.
                  (setq org-download-screenshot-file
                        (concat (file-name-sans-extension
                                 org-download-screenshot-file)
                                "." ext)))
                (let ((coding-system-for-write 'binary))
                  (write-region (point-min) (point-max)
                                org-download-screenshot-file nil 'silent)))
              (org-id-get-create)
              (org-download-image org-download-screenshot-file))
          (delete-directory capture-dir t)))))

  (advice-add 'org-download-clipboard :around
              #'my-org-download-clipboard))

(use-package flashtex
  :straight (:host github :repo "vale981/flashtex.el")
  :commands (flashtex-mode flashtex-attach)
  ;; プレビュー中の文書の子ファイル (TeX-master 設定済み) を自動で参加させる
  :hook (hack-local-variables . flashtex-attach))

(use-package majutsu
  :straight (:host github :repo "0WD0/majutsu"))

(put 'upcase-region 'disabled nil)

;; org
(custom-set-faces
 '(org-document-title ((t (:height 1.8 :weight bold))))
 '(org-level-1 ((t (:height 1.5 :weight bold))))
 '(org-level-2 ((t (:height 1.3 :weight bold))))
 '(org-level-3 ((t (:height 1.2 :weight bold))))
 '(org-level-4 ((t (:height 1.1 :weight bold)))))
(use-package org
  :straight t
  :bind
  (("C-c c" . org-capture)
   ("C-c a" . org-agenda)
   ("C-c i" . (lambda () (interactive) (find-file "~/memos/inbox.org"))))
  :config
  (setq org-use-sub-superscripts '{})
  (setq org-babel-python-command "python3")
  ;; LaTeX 数式プレビュー (C-c C-x C-l) のサイズ
  ;; straight の Org は新しい org-latex-preview を使う:
  ;;   :zoom  = 表示サイズの倍率 (これで大きくなる)
  ;;   :scale = 画像の解像度 (大きさは変わらない)
  (with-eval-after-load 'org-latex-preview
    (setq org-latex-preview-appearance-options
          (plist-put (copy-sequence org-latex-preview-appearance-options)
                     :zoom 1.5))
    (setq org-latex-preview-process-default 'dvisvgm))
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((python . t)
     (ruby . t)))

  :custom
  (org-hide-emphasis-markers t)
  (org-pretty-entities t)

  (org-todo-keywords
        '((sequence "TODO(t)" "DOING(i)" "|" "DONE(d)")))  
  (org-directory "~/memos")
  (org-refile-targets '((org-agenda-files :maxlevel . 3)))
  ;; inbox.org だけでなく ~/memos 配下の .org を全てアジェンダ対象にする
  (org-agenda-files '("~/memos" "~/memos/inbox.org" "~/memos/rpst.org" "~/memos/research.org"))
  (org-default-notes-file (expand-file-name "inbox.org" org-directory))

  ;; --- weekly summary の前提 ---
  ;; DONE にした時刻を CLOSED: として記録する。
  ;; これが無いとアジェンダの log-mode (l) が「今週やったこと」を表示できない。
  (org-log-done 'time)
  (org-log-into-drawer t)           ;; ログは :LOGBOOK: ドロワーに畳む
  (org-agenda-span 'week)
  (org-agenda-start-on-weekday 1)   ;; 週の始まりを月曜にする

  ;; --- 週次レビュー: C-c a w ---
  ;; 直近1週間に完了した項目 + 作業時間集計 + 残 TODO を1画面で出す
  (org-agenda-custom-commands
   '(("w" "Weekly review"
      ((agenda "" ((org-agenda-span 'week)
                   (org-agenda-start-day "-7d")
                   (org-agenda-start-with-log-mode '(closed clock state))
                   (org-agenda-start-with-clockreport-mode t)
                   (org-agenda-archives-mode t)))
       (todo "TODO" ((org-agenda-overriding-header "未完了のタスク")))))))

  ;; Task は SCHEDULED (アクティブタイムスタンプ) を持たせてアジェンダに載せる。
  ;; %U は非アクティブなのでアジェンダには出ない → 作成日時は CREATED プロパティへ。
  (org-capture-templates
   '(("t" "Task" entry (file+headline org-default-notes-file "Tasks")
      "* TODO %?\n SCHEDULED: %t\n :PROPERTIES:\n :CREATED: %U\n :END:\n")
     ("n" "Note" entry (file+headline org-default-notes-file "Notes")
      "* %?\n created_at: %U\n %i")
     ("m" "Mail" entry (file+headline org-default-notes-file "Mails")
      "* %:subject\n:PROPERTIES:\n:CREATED: %U\n:END:\nFrom: %:from\nDate: %:date\n%a\n\n%i\n%?"))))
(put 'narrow-to-region 'disabled nil)

;; インライン画像の高速化:
;; 5712x4284 の PNG (20〜30MB) などを表示のたびに丸ごと読むと非常に重い。
;; 原画像はそのまま残し、同じフォルダの .thumbs/ に長辺 1600px の縮小版を
;; 作って表示だけそちらに差し替える (リンク・エクスポート・C-c C-o は原画像)。
(defvar my/org-image-thumb-max 1600
  "縮小版の長辺のピクセル数。")
(defvar my/org-image-thumb-min-bytes (* 1024 1024)
  "これより大きい画像ファイルだけ縮小版を使う。")

(defun my/org-image-thumbnail (file)
  "FILE の表示用縮小版のパスを返す。不要・作成失敗なら FILE を返す。
縮小版が無いか原画像より古ければ ImageMagick で作り直す。"
  (setq file (expand-file-name file))
  (let ((thumb (expand-file-name (file-name-nondirectory file)
                                 (expand-file-name ".thumbs" (file-name-directory file))))
        (attrs (file-attributes file)))
    (cond
     ((or (file-remote-p file)
          (null attrs)
          ;; GIF はアニメーション、SVG はベクターなのでそのまま。
          (not (string-match-p "\\.\\(png\\|jpe?g\\|webp\\|bmp\\|tiff?\\)\\'" (downcase file)))
          (< (file-attribute-size attrs) my/org-image-thumb-min-bytes)
          (not (executable-find "magick")))
      file)
     ((file-newer-than-file-p thumb file) thumb)
     (t
      (make-directory (file-name-directory thumb) t)
      (message "縮小版を作成中: %s" (file-name-nondirectory file))
      (let ((size (format "%dx%d>" my/org-image-thumb-max my/org-image-thumb-max)))
        (if (eq 0 (call-process "magick" nil nil nil
                                (concat file "[0]") "-auto-orient" "-resize" size thumb))
            thumb
          file))))))

(defun my/org-create-inline-image-fast (orig file width)
  "縮小版を使い、遅い ImageMagick ローダーを避けて画像を作る。"
  (cl-letf* ((real-available (symbol-function 'image-type-available-p))
             ((symbol-function 'image-type-available-p)
              (lambda (type)
                (and (not (eq type 'imagemagick))
                     (funcall real-available type)))))
    (funcall orig (my/org-image-thumbnail file) width)))

(with-eval-after-load 'ol
  (advice-add 'org--create-inline-image :around #'my/org-create-inline-image-fast))

(use-package org-roam
  :ensure t
  :custom
  (org-roam-directory (file-truename "~/memos/roam/"))
  (org-roam-dailies-directory "daily/")
  (org-roam-node-display-template
   (concat "${title:*} "
           (propertize "${tags:10}" 'face 'org-tag)))
  :bind
  (("C-c n f" . org-roam-node-find)
   ("C-c n i" . org-roam-node-insert)
   ("C-c n c" . org-roam-capture)
   ("C-c n l" . org-roam-buffer-toggle)
   ("C-c n g" . org-roam-graph)
   ("C-c n t" . org-roam-dailies-goto-today)
   ("C-c n d" . org-roam-dailies-capture-today)
   ("C-c n D" . org-roam-dailies-goto-date))
  :config
  (setq org-roam-capture-templates
        '(("d" "default" plain "%?"
           :target
           (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                      ":PROPERTIES:\n:CREATED: %U\n:TYPE: %^{Type|idea|literature|project}\n:STATUS: draft\n:END:\n#+title: ${title}\n\n")
           :unnarrowed t)))
  (with-eval-after-load 'org-roam-dailies
    ;; Daily Note 内の TODO も Org Agenda に表示する。
    (add-to-list 'org-agenda-files
                 (expand-file-name org-roam-dailies-directory
                                   org-roam-directory))
    (setq org-roam-dailies-capture-templates
          '(("d" "daily" entry
             "* %<%H:%M> %?\n:PROPERTIES:\n:CREATED: %U\n:TYPE: idea\n:STATUS: draft\n:END:\n"
             :target
             (file+head "%<%Y-%m-%d>.org"
                        "#+title: %<%Y-%m-%d>\n\n"))
            ("t" "task" entry
             "* TODO %?\nSCHEDULED: %t\n:PROPERTIES:\n:CREATED: %U\n:TYPE: task\n:END:\n"
             :target
             (file+head "%<%Y-%m-%d>.org"
                        "#+title: %<%Y-%m-%d>\n\n")))))
  (org-roam-db-autosync-mode))

(use-package flyspell
  :init
  (setq ispell-program-name "aspell")
  (setq ispell-dictionary "en_US")
  ;; C-M-i は補完に使うので flyspell に割り当てない
  (setq flyspell-use-meta-tab nil)
  (defun my/LaTeX-flyspell-verify ()
    "カーソル前の単語をスペルチェックするなら non-nil。
\\ce{} や \\SI{}{} などの化学式・単位の引数は除外する。"
    (and (tex-mode-flyspell-verify)
         (not (save-excursion
                (let ((open (nth 1 (syntax-ppss))))
                  (and open
                       (goto-char open)
                       (eq (char-after) ?{)
                       (looking-back
                        "\\\\\\(?:ce\\|si\\|SI\\|qty\\|unit\\|num\\)\\(?:\\[[^]]*\\]\\)?\\(?:{[^{}]*}\\)?"
                        (line-beginning-position))))))))
  (defun my/LaTeX-flyspell-setup ()
    "LaTeX 用の除外設定をして flyspell を有効にする。"
    (require 'tex-mode)                 ; tex-mode-flyspell-verify
    (setq-local flyspell-generic-check-word-predicate
                #'my/LaTeX-flyspell-verify)
    (flyspell-mode 1))
  :hook
  (LaTeX-mode . my/LaTeX-flyspell-setup)
  (php-ts-mode . flyspell-mode)
  (ruby-ts-mode . flyspell-mode))
(use-package tex
  :straight auctex
  :ensure nil
  :defer t
  :hook
  (LaTeX-mode . turn-on-reftex)
  :config
  (add-to-list 'TeX-command-list
               '("LuaLaTeX" "lualatex -synctex=1 %s" TeX-run-TeX nil t
                 :help "Run LuaLaTeX"))
  (setq TeX-source-correlate-mode t)
  (setq TeX-source-correlate-start-server t)
  (setq TeX-auto-save t)
  (setq TeX-parse-self t)
  (setq TeX-PDF-mode t)
  (setq-default TeX-engine 'luatex)
  ;; pdf viewer settings
  (setq TeX-view-program-selection
        '((output-pdf "PDF Tools")))
  (setq TeX-view-program-list
        '(("PDF Tools" TeX-pdf-tools-sync-view)))
  (setq-default TeX-command-default "LaTeX")
  ;; 数式中の補完候補にフォントコマンドを加える
  (setq LaTeX-math-list
        '((nil "mathrm" "Fonts") (nil "mathbf" "Fonts")
          (nil "mathit" "Fonts") (nil "mathsf" "Fonts")
          (nil "mathtt" "Fonts") (nil "mathcal" "Fonts")
          (nil "mathbb" "Fonts"))))
(use-package pdf-tools
  :ensure t
  :config
  (pdf-tools-install))
(add-to-list 'load-path "/opt/homebrew/share/emacs/site-lisp/mu/mu4e")
(use-package mu4e
  :ensure nil
  :straight nil
  :commands mu4e
  :bind (:map mu4e-headers-mode-map
              ("C-c c" . mu4e-org-store-and-capture)
         :map mu4e-view-mode-map
              ("C-c c" . mu4e-org-store-and-capture))
  :config
  (require 'mu4e-org)
  (require 'smtpmail)
  (require 'auth-source)
  ;; GUI Emacs の PATH に Homebrew がなくても実行できるようにする。
  (setq mu4e-mu-binary (or (executable-find "mu") "/opt/homebrew/bin/mu")
        mu4e-get-mail-command
        (concat (shell-quote-argument
                 (or (executable-find "mbsync") "/opt/homebrew/bin/mbsync"))
                " gmail")
        mu4e-update-interval 300
        ;; mbsync の UID と移動先のファイル名が衝突するのを防ぐ。
        mu4e-change-filenames-when-moving t
        mu4e-drafts-folder "/gmail/[Gmail]/Drafts"
        mu4e-sent-folder "/gmail/[Gmail]/Sent Mail"
        mu4e-trash-folder "/gmail/[Gmail]/Trash"
        mu4e-refile-folder "/gmail/[Gmail]/All Mail"
        ;; Gmail が送信済みメールを保存するので、二重保存しない。
        mu4e-sent-messages-behavior 'delete
        mu4e-headers-skip-duplicates t
        mu4e-maildir-shortcuts
        '((:maildir "/gmail/INBOX" :key ?i)
          (:maildir "/gmail/[Gmail]/Sent Mail" :key ?s)
          (:maildir "/gmail/[Gmail]/Drafts" :key ?d)
          (:maildir "/gmail/[Gmail]/All Mail" :key ?a)
          (:maildir "/gmail/[Gmail]/Trash" :key ?t))
        message-send-mail-function #'smtpmail-send-it
        smtpmail-smtp-server "smtp.gmail.com"
        smtpmail-smtp-service 587
        smtpmail-stream-type 'starttls)
  ;; SMTP と mbsync は同じインターネットパスワードを参照する。
  (when (eq system-type 'darwin)
    (add-to-list 'auth-sources 'macos-keychain-internet))
  ;; アドレスや Gmail の言語によるフォルダー名の差はローカル設定で上書き。
  (load (expand-file-name "private-mail.el" user-emacs-directory) t))
(use-package ef-themes
  :straight t
  :config
  (load-theme 'ef-duo-dark)
  )

(use-package org-modern
  :straight t
  :hook
  (org-mode . org-modern-mode)
  :custom
  (org-modern-star 'replace)
  (org-modern-hide-stars 'leading)  
  (org-modern-todo t)
  (org-modern-timestamp t)
  (org-modern-priority t)
  (org-modern-tag t)  
  (org-modern-block-fringe 4)
  (org-modern-replace-stars "◉○◆◇✦")
  (org-modern-list '((?+ . "➤")
                     (?- . "–")
                     (?* . "•")))
  (org-modern-checkbox '((?X . "☑")
                         (?- . "◩")
                         (?\s . "☐")))  
  )

(defun my/org-region-to-markdown (beg end)
  "Convert selected Org region to Markdown and copy it"
  (interactive "r")
  (let* ((org-text (buffer-substring-no-properties beg end))
         (markdown (org-export-string-as org-text 'md t)))
    (kill-new markdown)
    (message "Converted Org region to Markdown and copied to clipboard.")))

(defun my-org-daily-report-entry (title)
  "現在のOrg見出しから、TITLEと親見出しの情報を取得する。"
  (save-excursion
    (org-back-to-heading t)
    (let ((id (cons (current-buffer) (point)))
          (ancestors '()))
      (while (org-up-heading-safe)
        (push (cons (current-buffer) (point)) ancestors))
      (list :id id :ancestors ancestors :title title))))

(defun my/wsl-copy-to-clipboard (text &rest _)
  "TEXT を Windows のクリップボードへ送る。
GUI (WSLg) では Emacs 自身の選択も更新し、WSLg の同期に頼らず
常に clip.exe にも渡す。kill のたびに待たされないよう非同期で実行する。"
  (when (display-graphic-p)
    (gui-select-text text))
  (let* ((process-connection-type nil) ; pty ではなく pipe を使う
         (proc (make-process
                :name "wsl-clip"
                :command '("/mnt/c/Windows/System32/clip.exe")
                :connection-type 'pipe
                :noquery t
                :coding 'utf-16le-dos)))
    (process-send-string proc text)
    (process-send-eof proc))
  (setq my/wsl-last-clipboard-text text))

(defvar my/wsl-last-clipboard-text nil
  "Emacs から最後にクリップボードへ送ったテキスト。")

(defun my/wsl-paste-from-clipboard ()
  "Windows のクリップボードのテキストを返す。
pgtk の選択は WSLg で古い内容のままになることがあるので wl-paste で読む。
CRLF の CR を除き、Emacs 自身が送ったテキストなら nil を返す。"
  (when (executable-find "wl-paste")
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8))
        (when (eq 0 (call-process "wl-paste" nil '(t nil) nil
                                  "--no-newline" "--type" "text/plain;charset=utf-8"))
          (let ((text (replace-regexp-in-string
                       "\r" "" (buffer-substring-no-properties
                                (point-min) (point-max)))))
            (unless (or (string-empty-p text)
                        (equal text my/wsl-last-clipboard-text))
              (setq my/wsl-last-clipboard-text text))))))))
(cond
 ((eq system-type 'darwin)
  (setq select-enable-clipboard t))
 ((and (eq system-type 'gnu/linux)
       (or (getenv "WSL_DISTRO_NAME")
           (getenv "WSL_INTEROP")))
  (setq interprogram-cut-function #'my/wsl-copy-to-clipboard)
  (when (getenv "WAYLAND_DISPLAY")
    (setq interprogram-paste-function #'my/wsl-paste-from-clipboard))))

(defun my/org-roam-dailies--content (file)
  "FILE の本文を返す。先頭のプロパティと #+ 行を除き、見出しを1段下げる。"
  (with-temp-buffer
    (insert-file-contents file)
    (goto-char (point-min))
    ;; ファイル先頭の :PROPERTIES: ... :END: を削除
    (when (looking-at-p "[ \t]*:PROPERTIES:")
      (when (re-search-forward "^[ \t]*:END:[ \t]*\n?" nil t)
        (delete-region (point-min) (point))))
    ;; 続く #+title: などのキーワード行と空行を削除
    (while (and (not (eobp))
                (looking-at "\\(#\\+[A-Za-z_]+:.*\\|[ \t]*\\)\n"))
      (replace-match ""))
    ;; 見出しを1段下げる
    (goto-char (point-min))
    (while (re-search-forward "^\\*+ " nil t)
      (beginning-of-line)
      (insert "*")
      (forward-line 1))
    (string-trim-right (buffer-string))))

(defun my/org-roam-dailies-view-all (&optional n)
  "デイリーノートを新しい順に連結して表示する。C-u N で最新N件だけ。"
  (interactive "P")
  (require 'org-roam-dailies)
  (let* ((dir (expand-file-name org-roam-dailies-directory org-roam-directory))
         (files (sort (directory-files dir t "\\`[^.].*\\.org\\'") #'string>))
         (files (if n (seq-take files (prefix-numeric-value n)) files))
         (buf (get-buffer-create "*org-roam dailies*")))
    (with-current-buffer buf
      (let ((inhibit-read-only t))
        (erase-buffer)
        (org-mode)
        (dolist (f files)
          (insert (format "* [[file:%s][%s]]\n%s\n\n"
                          f (file-name-base f)
                          (my/org-roam-dailies--content f))))
        (goto-char (point-min)))
      (setq buffer-read-only t))
    (pop-to-buffer buf)))
