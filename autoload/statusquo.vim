" autoload/statusquo.vim - build the status line and fill its parts
"
" 'statusline' is set once, for all the windows. Vim evaluates its %{} items
" for each window it draws, with that window as the current one:
"
"   %{statusquo#begin()}       computes every part, shows nothing
"   %#Group#%{statusquo#get()} shows a part, '' when there is nothing
"
" The highlight group of an item cannot depend on an expression, so each mode
" has its own item, and only one of them is not empty.

let s:save_cpo = &cpo
set cpo&vim

" Vim 8.0 accepts 80 items in 'statusline'. A part takes four at most.
let s:max_parts = 12

let s:modes = [
      \ ['Normal', 'NORMAL', 'N'], ['Insert', 'INSERT', 'I'], ['Visual', 'VISUAL', 'V'],
      \ ['Replace', 'REPLACE', 'R'], ['Command', 'COMMAND', 'C'], ['Terminal', 'TERMINAL', 'T']]

" priority: when there is no room, the lowest ones go first.
let s:builtin = {
      \ 'mode': {'text': 'statusquo#mode', 'side': 'left', 'priority': 90, 'inactive': 0},
      \ 'path': {'text': 'statusquo#path', 'side': 'left', 'priority': 100, 'inactive': 1},
      \ 'type': {'text': 'statusquo#type', 'side': 'right', 'priority': 50, 'inactive': 1},
      \ 'percent': {'text': 'statusquo#percent', 'side': 'right', 'priority': 60, 'inactive': 0},
      \ 'position': {'text': 'statusquo#position', 'side': 'right', 'priority': 80, 'inactive': 0},
      \ }

let s:on = 0
let s:active = 0
" What was changed to keep the last line of the screen empty.
let s:quiet = {}
let s:cleared = [0, 0]
let s:layout = {'left': [], 'right': []}
let s:parts = {}
let s:broken = {}
let s:level = 0
let s:shown = {'active': 0, 'texts': {}, 'left': '', 'right': ''}

function! s:opt(name, default) abort
  let value = get(g:, 'statusquo_' . a:name, a:default)
  return type(value) == type(a:default) ? value : a:default
endfunction

" The standard groups with a background look alike in many color schemes, not
" those of the syntax: each mode has the text color of one of them, reversed.
let s:sources = {'Normal': 'Function', 'Insert': 'String', 'Visual': 'Statement',
      \ 'Replace': 'WarningMsg', 'Command': 'Type', 'Terminal': 'Special'}

function! s:highlights() abort
  for [mode, source] in items(s:sources)
    let id = synIDtrans(hlID(source))
    let line = 'highlight default Statusquo' . mode
          \ . ' term=bold,reverse cterm=bold,reverse gui=bold,reverse'
    let color = synIDattr(id, 'fg', 'cterm')
    if color =~# '^\d\+$'
      let line .= ' ctermfg=' . color
    endif
    let color = synIDattr(id, 'fg#', 'gui')
    if color =~# '^#\x\{6}$'
      let line .= ' guifg=' . color
    endif
    execute line
  endfor
endfunction

" --------------------------------------------------------------- on and off

" g:statusquo_show: 'status', 'both' or 'vim'.
function! s:wanted() abort
  return s:opt('enabled', 1) && s:opt('show', 'status') !=# 'vim'
endfunction

function! statusquo#start() abort
  if s:wanted()
    call s:enable()
  endif
endfunction

" The last line of the screen cannot be removed, commands are typed there.
" With g:statusquo_show at 'status', keep it empty: no name and size of the
" file when it is read or written, no pending command. Errors still show.
function! statusquo#quiet() abort
  if !s:wanted() || s:opt('show', 'status') ==# 'both'
    if !empty(s:quiet)
      for flag in split(s:quiet.flags, '\zs')
        execute 'set shortmess-=' . flag
      endfor
      let &showcmd = s:quiet.showcmd
      let s:quiet = {}
    endif
  elseif empty(s:quiet)
    let flags = join(filter(['F', 'W'], 'stridx(&shortmess, v:val) < 0'), '')
    let s:quiet = {'flags': flags, 'showcmd': &showcmd}
    let &shortmess .= flags
    set noshowcmd
  endif
endfunction

" Remove the command that was typed (":w", ":edit x") from the last line, but
" never an error: v:errmsg is emptied before a file is read or written.
function! s:clear() abort
  " Not for each buffer of a ":bufdo".
  if !empty(s:quiet) && v:errmsg ==# '' && reltimefloat(reltime(s:cleared)) > 0.05
    redraw
    echo ''
    let s:cleared = reltime()
  endif
endfunction

function! s:enable() abort
  if !s:on
    let s:saved = {'statusline': &g:statusline, 'laststatus': &laststatus, 'showmode': &showmode}
    let s:on = 1
    set laststatus=2 noshowmode
  endif
  call statusquo#quiet()
  let s:active = win_getid()
  call s:highlights()
  augroup statusquo
    autocmd!
    autocmd WinEnter,BufEnter,TabEnter,BufWinEnter * let s:active = win_getid()
    " ":highlight clear" in a color scheme removes the default links.
    autocmd ColorScheme * call s:highlights()
    autocmd User EyeConChanged redrawstatus!
    autocmd BufLeave,BufReadPre,BufWritePre * let v:errmsg = ''
    autocmd BufEnter,BufWritePost * call s:clear()
  augroup END
  call s:build()
endfunction

function! s:disable() abort
  call statusquo#quiet()
  if !s:on
    return
  endif
  let s:on = 0
  autocmd! statusquo
  let &g:statusline = s:saved.statusline
  let &laststatus = s:saved.laststatus
  let &showmode = s:saved.showmode
  redrawstatus!
endfunction

" :StatusQuo
function! statusquo#toggle() abort
  let g:statusquo_enabled = !s:on
  if !s:on && s:opt('show', 'status') ==# 'vim'
    let g:statusquo_show = 'status'
  endif
  call statusquo#refresh()
endfunction

" Take the options and g:statusquo_parts into account again.
function! statusquo#refresh(...) abort
  if s:wanted()
    call s:enable()
  else
    call s:disable()
  endif
endfunction

" For the plugins whose part changes by itself (a clock, a branch).
function! statusquo#redraw() abort
  if s:on
    redrawstatus!
  endif
endfunction

" ------------------------------------------------------------------- layout

function! s:build() abort
  let s:broken = {}
  let s:parts = {}
  let registered = get(g:, 'statusquo_parts', {})
  for [name, part] in type(registered) == type({}) ? items(registered) : []
    if type(part) == type({}) && type(get(part, 'text', 0)) == type('')
          \ && len(s:parts) < s:max_parts
      let s:parts[name] = {'text': part.text,
            \ 'side': get(part, 'side', 'right') ==# 'left' ? 'left' : 'right',
            \ 'group': matchstr(get(part, 'group', ''), '^\w*$'),
            \ 'priority': get(part, 'priority', 40), 'inactive': get(part, 'inactive', 0)}
    endif
  endfor
  for [name, part] in items(s:builtin)
    let s:parts[name] = extend({'group': ''}, part)
  endfor

  let hidden = s:opt('hidden', [])
  let left = s:opt('left', ['mode', 'branch', 'path'])
  let right = s:opt('right', ['type', 'percent', 'position', 'clock'])
  let s:layout = {'left': [], 'right': []}
  let placed = copy(hidden)
  for [side, names] in [['left', left], ['right', right]]
    for name in names
      if has_key(s:parts, name) && index(placed, name) < 0
        call add(s:layout[side], name)
        call add(placed, name)
      endif
    endfor
  endfor
  " The parts of other plugins that the options do not name go in the middle.
  let others = filter(sort(keys(s:parts)),
        \ '!has_key(s:builtin, v:val) && index(placed, v:val) < 0')
  let s:layout.left += filter(copy(others), 's:parts[v:val].side ==# "left"')
  let s:layout.right = filter(copy(others), 's:parts[v:val].side ==# "right"') + s:layout.right

  let line = '%{statusquo#begin()}'
  for side in ['left', 'right']
    let line .= (side ==# 'right' ? '%*%=' : '') . '%{statusquo#other(''' . side . ''')}'
    for name in s:layout[side]
      let quoted = '''' . substitute(name, '[^A-Za-z0-9_-]', '', 'g') . ''''
      if name ==# 'mode'
        let line .= '%*%{statusquo#separator(''mode'')}'
        for mode in s:modes
          let line .= '%#Statusquo' . mode[0] . '#%{statusquo#get(''mode'',''' . mode[0] . ''')}'
        endfor
      elseif s:parts[name].group ==# ''
        let line .= '%*%{statusquo#item(' . quoted . ')}'
      else
        let line .= '%*%{statusquo#separator(' . quoted . ')}%#' . s:parts[name].group
              \ . '#%{statusquo#get(' . quoted . ')}'
      endif
    endfor
  endfor
  let &g:statusline = line
  redrawstatus!
endfunction

function! s:width(text) abort
  return a:text =~# '[^\x20-\x7e]' ? strdisplaywidth(a:text) : strlen(a:text)
endfunction

" The text of a part, '' when it has nothing to say or fails.
function! s:text(name) abort
  if has_key(s:broken, a:name)
    return ''
  endif
  try
    let text = call(s:parts[a:name].text, [])
    return type(text) == type('') || type(text) == type(0) ? strtrans(text) : ''
  catch
    " An error here would come back at each redraw: leave this part out until
    " the next statusquo#refresh().
    let s:broken[a:name] = v:exception
    return ''
  endtry
endfunction

function! statusquo#errors() abort
  return copy(s:broken)
endfunction

" [text of the separator, width] between {names}: none after the mode, which
" has a color.
function! s:separators(texts) abort
  let mark = s:opt('separator', '|')
  let found = {}
  for side in ['left', 'right']
    let previous = ''
    for name in s:layout[side]
      if get(a:texts, name, '') !=# ''
        let found[name] = previous ==# '' || previous ==# 'mode' ? '' : mark
        let previous = name
      endif
    endfor
  endfor
  return found
endfunction

function! s:total(texts, separators) abort
  let total = 0
  for [name, text] in items(a:texts)
    let total += text ==# '' ? 0 : s:width(text) + 2 + s:width(a:separators[name])
  endfor
  return total
endfunction

" Compute the parts of the window being drawn.
function! statusquo#begin() abort
  let active = win_getid() == s:active
  let room = winwidth(0)
  let s:level = 0
  let texts = {}
  for name in s:layout.left + s:layout.right
    if active || s:parts[name].inactive
      let texts[name] = s:text(name)
    endif
  endfor
  let separators = s:separators(texts)

  if s:total(texts, separators) > room
    " Shorten the path, then the mode, then leave parts out, and at last keep
    " the name of the file only.
    let s:level = 1
    let texts = map(texts, 'v:key ==# "path" || v:key ==# "mode" ? s:text(v:key) : v:val')
    let order = sort(filter(keys(texts), 'v:val !=# "path"'),
          \ {a, b -> s:parts[a].priority - s:parts[b].priority})
    while s:total(texts, separators) > room && !empty(order)
      let texts[remove(order, 0)] = ''
      let separators = s:separators(texts)
    endwhile
    if s:total(texts, separators) > room && has_key(texts, 'path')
      let s:level = 2
      let texts.path = s:text('path')
      while s:width(texts.path) > max([room - 2, 1])
        let texts.path = '<' . substitute(texts.path, '^<\?.', '', '')
      endwhile
    endif
  endif

  let s:shown = {'active': active, 'texts': texts, 'separators': separators}
  return ''
endfunction

" Vim removes a space at the start of an item: give it one more.
function! s:keep(text) abort
  return a:text[0] ==# ' ' ? ' ' . a:text : a:text
endfunction

function! statusquo#separator(name) abort
  return s:shown.active ? s:keep(get(s:shown.separators, a:name, '')) : ''
endfunction

" The part {name}, for the active window. For the mode: only in mode {1}.
function! statusquo#get(name, ...) abort
  let text = get(s:shown.texts, a:name, '')
  return !s:shown.active || text ==# '' || (a:0 && a:1 !=# s:mode()[0]) ? '' : '  ' . text . ' '
endfunction

" The same with its separator, for a part without highlight group.
function! statusquo#item(name) abort
  let text = get(s:shown.texts, a:name, '')
  return !s:shown.active || text ==# '' ? ''
        \ : s:keep(s:shown.separators[a:name] . ' ' . text . ' ')
endfunction

" A whole side of the line, for the windows that are not active.
function! statusquo#other(side) abort
  if s:shown.active
    return ''
  endif
  let line = ''
  for name in s:layout[a:side]
    if get(s:shown.texts, name, '') !=# ''
      let line .= s:shown.separators[name] . ' ' . s:shown.texts[name] . ' '
    endif
  endfor
  return s:keep(line)
endfunction

" ------------------------------------------------------------------- parts

function! s:mode() abort
  let mode = mode()
  return s:modes[mode ==# 'i' ? 1 : mode =~# "^[vVsS\<C-v>\<C-s>]" ? 2 : mode ==# 'R' ? 3
        \ : mode =~# '^[cr!]' ? 4 : mode ==# 't' ? 5 : 0]
endfunction

function! statusquo#mode() abort
  let mode = mode()
  if s:level > 0 || s:opt('mode', 'long') ==# 'short'
    return s:mode()[2]
  endif
  return mode ==# 'V' ? 'V-LINE' : mode ==# "\<C-v>" ? 'V-BLOCK'
        \ : mode =~# "^[sS\<C-s>]" ? 'SELECT' : s:mode()[1]
endfunction

function! statusquo#path() abort
  let name = bufname('%')
  let flags = ''
  if &buftype ==# 'quickfix'
    let text = get(w:, 'quickfix_title', '')
    let text = text ==# '' ? 'quickfix' : text
  elseif &buftype ==# 'help'
    let text = 'help: ' . fnamemodify(name, ':t')
  elseif name ==# ''
    let text = '[No Name]'
  elseif &buftype !=# '' || name =~# '^\a\+://'
    let text = &buftype ==# 'nofile' ? fnamemodify(name, ':t') : name
  else
    let style = s:opt('path', 'relative')
    let text = s:level > 1 || style ==# 'name' ? fnamemodify(name, ':t')
          \ : fnamemodify(name, style ==# 'full' ? ':p:~' : ':~:.')
    if text ==# ''
      let text = name
    endif
    if s:level == 1 || style ==# 'short'
      let text = pathshorten(text)
    endif
  endif
  if &buftype ==# ''
    let flags = (&modified ? ' [+]' : '') . (&readonly || !&modifiable ? ' [RO]' : '')
  endif
  let icon = ''
  if s:opt('icon', 1) && get(g:, 'loaded_eyecon', 0)
    let icon = eyecon#buffer('%')
  endif
  return (icon ==# '' ? '' : icon . ' ') . text . flags
endfunction

function! statusquo#type() abort
  return &buftype ==# 'help' || &buftype ==# 'quickfix' ? '' : &filetype
endfunction

function! statusquo#percent() abort
  return printf('%3d%%', line('.') * 100 / line('$'))
endfunction

" The column counts characters, as they are seen, not bytes.
function! statusquo#position() abort
  return line('.') . ':' . (strchars(strpart(getline('.'), 0, col('.') - 1)) + 1)
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
