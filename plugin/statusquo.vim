" statusquo.vim - a status line: mode, path, file type, percentage, position
" Other plugins add their parts to it with g:statusquo_parts.
" Requires: Vim 8.0 or later.
" License:  MIT (see LICENSE)

if exists('g:loaded_statusquo') || &compatible || v:version < 800 || !has('statusline')
  finish
endif
let g:loaded_statusquo = 1

let s:save_cpo = &cpo
set cpo&vim

command! -bar StatusQuo call statusquo#toggle()
nnoremap <silent> <Plug>(statusquo) :<C-u>call statusquo#toggle()<CR>

" Wait for the vimrc and the other plugins: they may add parts.
if v:vim_did_enter
  call statusquo#start()
else
  " Before the first file is read, or Vim shows its name and size below.
  call statusquo#quiet()
  augroup statusquo_start
    autocmd!
    autocmd VimEnter * call statusquo#start()
  augroup END
endif

" Options shown in vim-tuner (:Tuner). vim-tuner is not needed: this only
" fills a dictionary.
if !exists('g:tuner_registry')
  let g:tuner_registry = {}
endif
let g:tuner_registry['vim-status-quo'] = {
      \ 'description': 'Status line: mode, path, file type, percentage, line:column (:StatusQuo).',
      \ 'description_fr': 'Barre d''etat : mode, chemin, type de fichier, pourcentage, ligne:colonne (:StatusQuo).',
      \ 'options': [
      \   {'name': 'statusquo_enabled', 'type': 'bool', 'default': 1, 'on_change': 'statusquo#refresh',
      \    'description': 'Show the status line of the plugin. 0: the one of Vim.',
      \    'description_fr': 'Montrer la barre d''etat du plugin. 0 : celle de Vim.'},
      \   {'name': 'statusquo_show', 'type': 'choice', 'default': 'status',
      \    'choices': ['status', 'both', 'vim'], 'on_change': 'statusquo#refresh',
      \    'description': 'status: this line, the one of Vim below stays empty. both. vim: only the one of Vim.',
      \    'description_fr': 'status : cette barre, la ligne de Vim dessous reste vide. both : les deux. vim : seulement celle de Vim.'},
      \   {'name': 'statusquo_mode', 'type': 'choice', 'default': 'long', 'choices': ['long', 'short'],
      \    'on_change': 'statusquo#refresh', 'description': 'The mode: NORMAL or N.',
      \    'description_fr': 'Le mode : NORMAL ou N.'},
      \   {'name': 'statusquo_path', 'type': 'choice', 'default': 'relative',
      \    'choices': ['relative', 'full', 'short', 'name'], 'on_change': 'statusquo#refresh',
      \    'description': 'The path: from the current folder, full, s/h/ortened, or only the name.',
      \    'description_fr': 'Le chemin : relative depuis le dossier courant, full complet, short a/b/rege, name seulement le nom.'},
      \   {'name': 'statusquo_icon', 'type': 'bool', 'default': 1, 'on_change': 'statusquo#refresh',
      \    'description': 'Show the icon of the file, when vim-eye-con is there.',
      \    'description_fr': 'Montrer l''icone du fichier, quand vim-eye-con est la.'},
      \   {'name': 'statusquo_separator', 'type': 'string', 'default': '|', 'on_change': 'statusquo#refresh',
      \    'description': 'What is between two parts. Empty: only spaces.',
      \    'description_fr': 'Ce qui separe deux elements. Vide : seulement des espaces.'},
      \   {'name': 'statusquo_left', 'type': 'expr', 'default': ['mode', 'branch', 'path'],
      \    'on_change': 'statusquo#refresh',
      \    'description': 'Order of the parts on the left. Unknown names are ignored.',
      \    'description_fr': 'Ordre des elements a gauche. Les noms inconnus sont ignores.'},
      \   {'name': 'statusquo_right', 'type': 'expr',
      \    'default': ['type', 'percent', 'position', 'clock'], 'on_change': 'statusquo#refresh',
      \    'description': 'Order of the parts on the right. Unknown names are ignored.',
      \    'description_fr': 'Ordre des elements a droite. Les noms inconnus sont ignores.'},
      \   {'name': 'statusquo_hidden', 'type': 'expr', 'default': [], 'on_change': 'statusquo#refresh',
      \    'description': 'Parts that are not shown, those of other plugins included.',
      \    'description_fr': 'Elements qui ne sont pas montres, ceux d''autres plugins compris.'},
      \ ]}

let &cpo = s:save_cpo
unlet s:save_cpo
