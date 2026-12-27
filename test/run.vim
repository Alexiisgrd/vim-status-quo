" Run the tests from the root of the repository:
"
"   test/run.sh [path/to/vim]
"
" The exit code is 0 when every test passes.

set nocompatible t_Co=256 encoding=utf-8 hidden noswapfile
let s:root = expand('<sfile>:p:h:h')
execute 'set runtimepath^=' . fnameescape(s:root)
filetype plugin on
syntax on
set columns=80 lines=24
set statusline=mine laststatus=1 showmode
runtime plugin/statusquo.vim
call statusquo#start()

let s:results = []

" The status line on the screen, for the window that ends on {row}.
function! s:screen(...) abort
  redraw!
  let row = a:0 ? a:1 : &lines - &cmdheight
  return substitute(join(map(range(1, &columns), 'nr2char(screenchar(row, v:val))'), ''), '\s\+$', '', '')
endfunction

function! s:set(name, value) abort
  let g:['statusquo_' . a:name] = a:value
  call statusquo#refresh()
endfunction

function! s:reset() abort
  for name in filter(keys(g:), 'v:val =~# "^statusquo_"')
    unlet g:[name]
  endfor
  call statusquo#refresh()
endfunction

function! s:file(name, lines) abort
  silent! only!
  silent! %bwipeout!
  execute 'silent file' fnameescape(a:name)
  call setline(1, a:lines)
  setlocal nomodified
endfunction

function! TestPart() abort
  return get(g:, 'test_part', 'part')
endfunction

function! TestBroken() abort
  let s:calls = get(s:, 'calls', 0) + 1
  throw 'oops'
endfunction

function! Test_line() abort
  call s:file('src/main.c', range(1, 200))
  setlocal filetype=c
  normal! 50G2l
  let line = s:screen()
  call assert_match('^ NORMAL  src/main\.c \+ c |  25% | 50:2$', line)
  call assert_equal(79, strlen(line))
  setlocal modified
  call assert_match('main\.c \[+\] ', s:screen())
  setlocal nomodified readonly
  call assert_match('main\.c \[RO\] ', s:screen())
  setlocal noreadonly
  " Characters, not bytes.
  call setline(1, "\u00e9\u00e9x")
  normal! 1G$
  call assert_match('| 1:3$', s:screen())
  enew
  call assert_match('^ NORMAL  \[No Name\] \+100% | 1:1$', s:screen())
endfunction

function! Test_modes() abort
  call s:file('a.txt', ['one two', 'three'])
  for [keys, name] in [['v', 'VISUAL'], ['V', 'V-LINE'], ["\<C-v>", 'V-BLOCK'], ['gh', 'SELECT']]
    let s:seen = ''
    vnoremap <expr> <F5> <SID>see()
    snoremap <expr> <F5> <SID>see()
    call feedkeys(keys . "\<F5>\<Esc>", 'tx')
    call assert_equal(name, s:seen)
  endfor
  inoremap <expr> <F5> <SID>see()
  call feedkeys("i\<F5>\<Esc>", 'tx')
  call assert_equal('INSERT', s:seen)
  call feedkeys("R\<F5>\<Esc>", 'tx')
  call assert_equal('REPLACE', s:seen)
  call s:set('mode', 'short')
  call assert_match('^ N  a\.txt ', s:screen())
  call s:reset()
endfunction

function! s:see() abort
  let s:seen = statusquo#mode()
  return ''
endfunction

function! Test_windows() abort
  call s:file('one.txt', ['1'])
  let bottom = &lines - &cmdheight
  new two.txt
  " The active window has the mode, the other one only its file and its type.
  let top = winheight(1) + 1
  call assert_match('^ NORMAL  two\.txt ', s:screen(top))
  call assert_match('^ one\.txt \+$\|^ one\.txt$\|^ one\.txt \+text$', s:screen(bottom))
  wincmd w
  call assert_match('^ two\.txt', s:screen(top))
  call assert_match('^ NORMAL  one\.txt .*1:1$', s:screen(bottom))
  " The same buffer in both windows.
  wincmd w
  edit one.txt
  call assert_match('^ NORMAL  one', s:screen(top))
  call assert_match('^ one', s:screen(bottom))
  only
endfunction

function! Test_paths() abort
  let dir = getcwd()
  call s:file(dir . '/some/folder/x.txt', [''])
  call assert_match('  some/folder/x\.txt ', s:screen())
  call s:set('path', 'name')
  call assert_match('NORMAL  x\.txt ', s:screen())
  call s:set('path', 'short')
  call assert_match('NORMAL  s/f/x\.txt ', s:screen())
  call s:set('path', 'full')
  call assert_match('/some/folder/x\.txt ', s:screen())
  call s:reset()
  " A % in a name is not an item, and nothing in it runs.
  call s:file('100%{oops}%#Error#.txt', [''])
  call assert_match('100%{oops}%#Error#\.txt ', s:screen())
endfunction

function! Test_narrow() abort
  call s:file('some/long/folder/with/a/name.txt', [''])
  setlocal filetype=text
  vnew
  wincmd w
  for size in range(1, 78)
    execute 'vertical resize' size
    let line = strpart(s:screen(), &columns - winwidth(0), winwidth(0))
    call assert_equal(winwidth(0), size)
    if size > 40
      call assert_match('name\.txt', line, size)
    elseif size >= 12
      call assert_match('name.txt', line, size)
    endif
    if size >= 30
      call assert_match('1:1', line, size)
    endif
  endfor
  only
endfunction

function! Test_parts() abort
  call s:file('a.txt', [''])
  let g:statusquo_parts = {
        \ 'branch': {'text': 'TestPart', 'side': 'left', 'group': 'Title'},
        \ 'extra': {'text': 'TestPart'},
        \ 'broken': {'text': 'TestBroken'},
        \ 'missing': {'text': 'no#such#function'},
        \ 'wrong': 3}
  call statusquo#refresh()
  call assert_match('^ NORMAL  part | a\.txt \+ part |.*100% | 1:1$', s:screen())
  call s:screen()
  call assert_equal(1, s:calls)
  call assert_equal(['broken', 'missing'], sort(keys(statusquo#errors())))
  let col = stridx(s:screen(), 'part') + 1
  call assert_notequal(screenattr(&lines - 1, 1), screenattr(&lines - 1, col))
  let g:test_part = ''
  call assert_match('^ NORMAL  a\.txt ', s:screen())
  let g:test_part = "a\tb%{1}"
  call statusquo#redraw()
  call assert_match(' a^Ib%{1} ', s:screen())
  call s:set('hidden', ['extra', 'branch', 'percent'])
  call assert_match('^ NORMAL  a\.txt \+\%(text | \)\?1:1$', s:screen())
  call s:set('hidden', [])
  let g:test_part = 'part'
  call s:set('right', ['position', 'branch'])
  call s:set('left', ['path'])
  call s:set('separator', '')
  call assert_match('^ a\.txt \+part  1:1  part$', s:screen())
  " Many parts: 'statusline' holds 80 items at most.
  let g:statusquo_parts = {}
  for i in range(40)
    let g:statusquo_parts['p' . i] = {'text': 'TestPart', 'group': 'Title'}
  endfor
  call s:reset()
  let g:statusquo_parts = {}
  for i in range(40)
    let g:statusquo_parts['p' . i] = {'text': 'TestPart', 'group': 'Title', 'side': i % 2 ? 'left' : 'right'}
  endfor
  call statusquo#refresh()
  call assert_match('^ N\%(ORMAL\)\?  .*1:1$', s:screen())
  unlet g:test_part
  call s:reset()
endfunction

function! Test_special() abort
  call s:file('a.txt', [''])
  cexpr ['a.txt:1:hello']
  copen
  call assert_match('quickfix\|cexpr\|Quickfix', s:screen())
  cclose
  call setqflist([])
endfunction

function! Test_toggle() abort
  call assert_equal([2, 0], [&laststatus, &showmode])
  StatusQuo
  call assert_equal(['mine', 1, 1], [&statusline, &laststatus, &showmode])
  StatusQuo
  call assert_match('statusquo#begin', &statusline)
  call s:set('enabled', 0)
  call assert_equal('mine', &statusline)
  call s:reset()
  call assert_match('statusquo#begin', &statusline)
  for option in g:tuner_registry['vim-status-quo'].options
    call assert_equal('statusquo#refresh', option.on_change)
    call assert_true(has_key(option, 'default') && has_key(option, 'description'))
  endfor
endfunction

function! s:last_line() abort
  return substitute(join(map(range(1, &columns), 'nr2char(screenchar(&lines, v:val))'), ''), '\s\+$', '', '')
endfunction

function! Test_show() abort
  let file = tempname() . '.txt'
  call writefile(['one'], file)
  set showcmd shortmess=filnxtToO
  call s:reset()
  " Off then on, to start from the options above.
  call s:set('show', 'both')
  set showcmd shortmess=filnxtToO
  execute 'edit' fnameescape(file)
  write
  call assert_match('\.txt" 1L, 4[BC] written', s:last_line())
  call s:set('show', 'status')
  call assert_match('statusquo#begin', &statusline)
  call assert_equal([0, 2], [&showcmd, &laststatus])
  sleep 60m
  write
  call assert_equal('', s:last_line())
  sleep 60m
  edit
  enew
  execute 'edit' fnameescape(file)
  call assert_equal('', s:last_line())
  " What is asked for still shows.
  echo 'hello'
  call assert_equal('hello', s:last_line())
  " An error is not removed.
  sleep 60m
  silent! write /no/such/folder/file
  let v:errmsg = ''
  redraw!
  sleep 60m
  try
    write /no/such/folder/file
  catch
    let caught = v:exception
  endtry
  call assert_match('E212', caught)
  echo 'an error'
  let v:errmsg = 'an error'
  doautocmd <nomodeline> BufWritePost
  call assert_equal('an error', s:last_line())
  let v:errmsg = ''
  doautocmd <nomodeline> BufWritePost
  call assert_equal('', s:last_line())
  " Only the line of Vim: everything is as before.
  call s:set('show', 'vim')
  call assert_equal(['mine', 1, 1, 1], [&statusline, &laststatus, &showmode, &showcmd])
  call assert_equal(sort(split('filnxtToO', '\zs')), sort(split(&shortmess, '\zs')))
  write
  call assert_match('written', s:last_line())
  " :StatusQuo brings the status line back.
  StatusQuo
  call assert_match('statusquo#begin', &statusline)
  call assert_equal('status', g:statusquo_show)
  " A flag that the user had set stays.
  call s:set('show', 'both')
  set shortmess+=W
  call s:set('show', 'status')
  call s:set('show', 'both')
  call assert_match('W', &shortmess)
  call assert_notmatch('F', &shortmess)
  set noshowcmd
  call s:reset()
  call delete(file)
endfunction

function! Test_colorscheme() abort
  for scheme in ['desert', 'default']
    execute 'colorscheme' scheme
    " The color of the scheme, reversed, and not the same for all the modes.
    let colors = {}
    for mode in ['Normal', 'Insert', 'Visual', 'Replace']
      let id = hlID('Statusquo' . mode)
      call assert_equal('1', synIDattr(id, 'reverse', 'cterm'), scheme)
      let colors[synIDattr(id, 'fg', 'cterm')] = 1
    endfor
    call assert_equal(synIDattr(synIDtrans(hlID('Function')), 'fg', 'cterm'),
          \ synIDattr(hlID('StatusquoNormal'), 'fg', 'cterm'), scheme)
    call assert_true(len(colors) >= 3, scheme)
  endfor
  " The colors of the user are kept.
  highlight StatusquoInsert ctermfg=1 cterm=NONE
  call statusquo#refresh()
  call assert_equal('1', synIDattr(hlID('StatusquoInsert'), 'fg', 'cterm'))
  highlight clear StatusquoInsert
endfunction

" The French texts: README.fr.md, the help (same tags as in English), and the
" descriptions of the options shown by vim-tuner.
function! Test_french() abort
  let tags = {}
  for ext in ['txt', 'frx']
    let tags[ext] = []
    let file = glob(s:root . '/doc/*.' . ext)
    for line in readfile(file)
      call assert_true(strdisplaywidth(line) <= 80, file . ': ' . line)
      call assert_notmatch('[^\x01-\x7e]', line, file)
      call substitute(line, '\%(^\|\s\)\*\zs[^* \t|]\+\ze\*\%(\s\|$\)', '\=add(tags[ext], submatch(0))', 'g')
    endfor
  endfor
  call assert_equal(uniq(sort(tags.txt)), uniq(sort(tags.frx)))
  call assert_true(filereadable(s:root . '/README.fr.md'))
  for spec in values(get(g:, 'tuner_registry', {}))
    for item in [spec] + get(spec, 'options', [])
      call assert_true(get(item, 'description_fr', '') !=# '', string(item))
      call assert_notmatch('[^\x01-\x7e]', get(item, 'description_fr', ''))
    endfor
  endfor
endfunction

function! Test_ascii() abort
  for file in split(glob(s:root . '/{plugin,autoload,doc,test}/*.{vim,txt,sh}'), "\n")
        \ + [s:root . '/README.md']
    call assert_equal([], filter(readfile(file), 'v:val =~# "[^\\x01-\\x7e]"'), file)
  endfor
endfunction

let s:failed = 0
for s:name in ['Test_line', 'Test_modes', 'Test_windows', 'Test_paths', 'Test_narrow',
      \ 'Test_parts', 'Test_special', 'Test_toggle', 'Test_show',
      \ 'Test_colorscheme', 'Test_french', 'Test_ascii']
  let v:errors = []
  try
    call call(s:name, [])
  catch
    call add(v:errors, v:exception . ' @ ' . v:throwpoint)
  endtry
  if empty(v:errors)
    call add(s:results, 'ok   ' . s:name)
  else
    let s:failed += 1
    call add(s:results, 'FAIL ' . s:name)
    call extend(s:results, map(copy(v:errors), '"     " . v:val'))
  endif
endfor
call add(s:results, printf('%s -- Vim %d.%d', s:failed ? 'FAILED' : 'PASSED',
      \ v:version / 100, v:version % 100))
if $STATUSQUO_TEST_OUT !=# ''
  call writefile(s:results, $STATUSQUO_TEST_OUT)
endif
if s:failed
  cquit!
endif
qall!
