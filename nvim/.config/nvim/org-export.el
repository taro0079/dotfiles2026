;;; org-export.el --- nvim-orgmode のエクスポート (<leader>oe) 用の Emacs 設定 -*- lexical-binding: t -*-

;; nvim-orgmode は `emacs --batch --load この設定' で Org のエクスポートを行う。
;; ~/.emacs を丸ごと読み込むと遅いので、エクスポートに必要な設定だけを置く。
;; 文書の書き方に関わる設定は emacs/.emacs と揃えておくこと。

(require 'ox-latex)

;; a_b のような下付き・上付きは {} で囲んだときだけ解釈する (.emacs と同じ)
(setq org-use-sub-superscripts '{})
(setq org-export-with-sub-superscripts '{})

;; 日本語を通すため LuaLaTeX + ltjsarticle を使う
(setq org-latex-compiler "lualatex")
(add-to-list 'org-latex-classes
             '("ltjsarticle"
               "\\documentclass[11pt,a4paper]{ltjsarticle}"
               ("\\section{%s}" . "\\section*{%s}")
               ("\\subsection{%s}" . "\\subsection*{%s}")
               ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
               ("\\paragraph{%s}" . "\\paragraph*{%s}")
               ("\\subparagraph{%s}" . "\\subparagraph*{%s}")))
(setq org-latex-default-class "ltjsarticle")

;; PDF へのエクスポートは latexmk で必要な回数だけコンパイルする
(setq org-latex-pdf-process
      '("latexmk -lualatex -interaction=nonstopmode -output-directory=%o %f"))

;;; org-export.el ends here
