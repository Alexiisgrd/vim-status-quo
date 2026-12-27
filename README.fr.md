# vim-status-quo

[English](README.md) | Français

**Une barre d'état qui dit l'essentiel** : le mode, le chemin, le type du
fichier, le pourcentage et `ligne:colonne`. En ASCII simple, pour tous les Vim
depuis 8.0.

![les modes](assets/demo.gif)

- **Marche tout de suite** : installez-la, rien à régler.
- **Chaque fenêtre a sa barre** : le mode seulement dans la fenêtre active.
- **Une ligne, pas deux** : la ligne de Vim dessous reste vide, sans le nom et
  la taille du fichier. Une option montre les deux, ou seulement celle de Vim.
- **S'adapte aux fenêtres étroites** : le chemin est raccourci, puis les
  éléments les moins utiles partent ; le nom du fichier reste.
- **Ouverte aux autres plugins** : il suffit de remplir un dictionnaire pour
  ajouter un élément, comme une horloge ou une branche Git. Aucune dépendance,
  ni d'un côté ni de l'autre.
- **Aucune couleur à elle** : les couleurs sont celles de votre thème.
- **Marche avec [vim-tuner](https://github.com/Alexiisgrd/vim-tuner)** (les
  options sont dans `:Tuner`) et
  **[vim-eye-con](https://github.com/Alexiisgrd/vim-eye-con)** (l'icône du
  fichier). Ils ne sont pas nécessaires.
- Testée sur Vim 8.0.0000 et sur Vim 9.

## Captures d'écran

Deux fenêtres et une étroite, avec vim-eye-con :

![fenêtres](assets/windows.png)

| Les options dans vim-tuner | Vim 8.0.0000 sans aucun thème |
| --- | --- |
| ![tuner](assets/tuner.png) | ![Vim 8.0](assets/vim80.png) |

## Installation

Le dépôt suit l'organisation habituelle des plugins : toutes les méthodes
conviennent.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-status-quo.git
```

Lancez ensuite `:Helptags` une fois pour créer les index de l'aide.

### Paquets natifs de Vim 8

Aucun gestionnaire de plugins n'est nécessaire (voir `:help packages`) :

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

Puis `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-status-quo'
```

Puis `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-status-quo')
```

Puis `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-status-quo')
```

Puis `:call dein#install()`.

### À la main

Copiez `plugin/`, `autoload/` et `doc/` dans `~/.vim/` (ou `vimfiles\` sous
Windows), puis lancez `:helptags ~/.vim/doc`.

## Utilisation

La barre d'état est là au démarrage de Vim. `:StatusQuo` l'arrête, avec le
retour de votre ancien `'statusline'`, et la remet.

`[+]` veut dire que le fichier est modifié, `[RO]` qu'il est en lecture seule.

## Configuration

Les valeurs par défaut :

```vim
let g:statusquo_enabled = 1
let g:statusquo_show = 'status'      " ou 'both', 'vim' : voir plus bas
let g:statusquo_mode = 'long'        " ou 'short' : N, I, V...
let g:statusquo_path = 'relative'    " ou 'full', 'short', 'name'
let g:statusquo_icon = 1             " l'icône de vim-eye-con, s'il est installé
let g:statusquo_separator = '|'
let g:statusquo_left = ['mode', 'branch', 'path']
let g:statusquo_right = ['type', 'percent', 'position', 'clock']
let g:statusquo_hidden = []          " éléments à ne pas montrer
```

`branch` et `clock` sont des places gardées pour d'autres plugins : sans eux,
rien ne s'affiche.

`g:statusquo_show` choisit les lignes du bas de l'écran :

| Valeur | Cette barre d'état | La ligne de Vim, dessous |
| --- | --- | --- |
| `'status'` | oui | vide, sauf pour les commandes et les erreurs |
| `'both'` | oui | avec les messages sur les fichiers |
| `'vim'` | non | comme sans le plugin |

Vim ne peut pas enlever sa dernière ligne, puisque les commandes s'y tapent.

Le mode change une seconde après `<Esc>` ? C'est le temps que Vim attend un
code de touche par défaut. `set ttimeout ttimeoutlen=50` va plus vite.

## Ajouter un élément

Dans votre vimrc ou dans un plugin :

```vim
function! WordCount()
  return wordcount().words . ' mots'
endfunction
let g:statusquo_parts = get(g:, 'statusquo_parts', {})
let g:statusquo_parts['words'] = {'text': 'WordCount'}
```

Un élément peut aussi avoir un côté (`side`), un groupe de coloration
(`group`), une priorité (`priority`), et se montrer dans les fenêtres
inactives. Voir `:help statusquo-parts@fr`.

## Lancer les tests

```sh
test/run.sh                 # avec le vim de votre PATH
test/run.sh /path/to/vim    # avec un autre Vim, par exemple un Vim 8.0.0000
```

## Licence

MIT, voir [LICENSE](LICENSE).
