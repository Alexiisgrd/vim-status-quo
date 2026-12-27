# vim-status-quo

English | [French](README.fr.md)

**A status line that says what matters**: the mode, the path, the file type,
the percentage and `line:column`. In plain ASCII, for every Vim from 8.0 on.

![the modes](assets/demo.gif)

- **Works at once**: install it, nothing to set.
- **Each window has its line**: the mode only in the active one.
- **One line, not two**: the line of Vim below stays empty, without the name
  and size of the file. Show both, or only the one of Vim, with an option.
- **Fits narrow windows**: the path is shortened, then the least useful parts
  go; the name of the file stays.
- **Open to other plugins**: a dictionary to fill is enough to add a part, such
  as a clock or a Git branch. No dependency on either side.
- **No color of its own**: the colors are those of your color scheme.
- **Works with [vim-tuner](https://github.com/Alexiisgrd/vim-tuner)** (the
  options show up in `:Tuner`) and
  **[vim-eye-con](https://github.com/Alexiisgrd/vim-eye-con)** (the icon of the
  file). They are not needed.
- Tested on Vim 8.0.0000 and on Vim 9.

## Screenshots

Two windows and a narrow one, with vim-eye-con:

![windows](assets/windows.png)

| The options in vim-tuner | Vim 8.0.0000 without any color scheme |
| --- | --- |
| ![tuner](assets/tuner.png) | ![Vim 8.0](assets/vim80.png) |

## Installation

The repository follows the standard plugin layout, so any method works.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-status-quo.git
```

Then run `:Helptags` once to build the help tags.

### Vim 8 native packages

No plugin manager needed (see `:help packages`):

```sh
mkdir -p ~/.vim/pack/plugins/start
cd ~/.vim/pack/plugins/start
git clone https://github.com/Alexiisgrd/vim-status-quo.git
vim -u NONE -c 'helptags vim-status-quo/doc' -c q
```

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'Alexiisgrd/vim-status-quo'
```

Then `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-status-quo'
```

Then `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-status-quo')
```

Then `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-status-quo')
```

Then `:call dein#install()`.

### Manually

Copy `plugin/`, `autoload/` and `doc/` into `~/.vim/` (or `vimfiles\` on
Windows), then run `:helptags ~/.vim/doc`.

## Usage

The status line is there when Vim starts. `:StatusQuo` turns it off, with your
previous `'statusline'` back, and on again.

`[+]` means that the file is modified, `[RO]` that it is read-only.

## Configuration

These are the defaults:

```vim
let g:statusquo_enabled = 1
let g:statusquo_show = 'status'      " or 'both', 'vim': see below
let g:statusquo_mode = 'long'        " or 'short': N, I, V...
let g:statusquo_path = 'relative'    " or 'full', 'short', 'name'
let g:statusquo_icon = 1             " the icon of vim-eye-con, if installed
let g:statusquo_separator = '|'
let g:statusquo_left = ['mode', 'branch', 'path']
let g:statusquo_right = ['type', 'percent', 'position', 'clock']
let g:statusquo_hidden = []          " parts not to show
```

`branch` and `clock` are places kept for other plugins: nothing is shown
without them.

`g:statusquo_show` chooses the lines at the bottom of the screen:

| Value | This status line | The line of Vim, below |
| --- | --- | --- |
| `'status'` | yes | empty, except for commands and errors |
| `'both'` | yes | with the messages about the files |
| `'vim'` | no | as without the plugin |

Vim cannot remove its last line, since commands are typed there.

The mode changes a second after `<Esc>`? That is how long Vim waits for a key
code by default. `set ttimeout ttimeoutlen=50` makes it faster.

## Adding a part

In your vimrc or in a plugin:

```vim
function! WordCount()
  return wordcount().words . ' words'
endfunction
let g:statusquo_parts = get(g:, 'statusquo_parts', {})
let g:statusquo_parts['words'] = {'text': 'WordCount'}
```

A part can also have a `side`, a highlight `group`, a `priority`, and be shown
in inactive windows. See `:help statusquo-parts`.

## Running the tests

```sh
test/run.sh                 # with the vim in your PATH
test/run.sh /path/to/vim    # with another Vim, e.g. a Vim 8.0.0000 build
```

## License

MIT, see [LICENSE](LICENSE).
