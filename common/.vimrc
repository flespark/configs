" ban backspace for a better command edit habit
set nocompatible
set tabstop=4
set shiftwidth=4
set softtabstop=4
set autoindent
set smartindent
set relativenumber number
syntax on
set showmatch
set ignorecase smartcase
set incsearch
" Vim: sync yanks to the system clipboard separately (unnamedplus breaks
" internal yank/paste there on macOS); use "+p to paste from outside Vim.
" Neovim: unnamedplus works (verified with pbcopy/pbpaste) — the unnamed
" register aliases "+, so y/p/dd all share the system clipboard.
if has('nvim')
    set clipboard^=unnamedplus
endif
if has('clipboard')
    autocmd TextYankPost * if v:event.operator ==# 'y' | call setreg('+', getreg('"')) | endif
endif
" colorscheme is applied after plug#end() below: dracula's plugin dir
" must already be on 'runtimepath' when it loads.
filetype plugin indent on
set cursorline
" show status line
set laststatus=2
set statusline=\ %<%F[%1*%M%*%n%R%H]%=\ %y\ %0(%{&fileformat}\ %{&encoding}\ Ln\ %l,\ Col\ %c/%L%)
" disable auto line feed
set nowrap
set hlsearch
set showmatch
" paste mode will obstruct auto-pairs, use shortkey
" set paste
" hide buffer when switch
set hidden
set fileformat=unix
set encoding=utf-8
set fileencoding=utf-8
set fileencodings=ucs-bom,utf-8,gbk,gb18030,big5,euc-jp,latin1
set tags=./.tags,.tags
" a faciler leader key
let mapleader = "\<space>"

set foldenable
set foldmethod=syntax
set foldcolumn=0
set foldlevel=99

" enlarge regex pattern memory limit to 8MB
set maxmempattern=8000

set undofile
set undodir=~/.vim/undo
set viminfo=%,<100,'10,/50,:100,h,f0,
if !has('nvim')
  set viminfo+=n~/.vim/viminfo
else
  set viminfo+=n~/.vim/.shada
endif
" manually save/load view
" set viewoptions=folds,cursor,curdir
" manually save/load session
" set sessionoptions=blank,buffers,curdir,folds,help,tabpages,winsize,terminal
set directory=~/.vim/swap
set backup
set backupdir=~/.vim/backup

" get off arrow key
noremap <up> <nop>
noremap <down> <nop>
noremap <right> <nop>
noremap <left> <nop>

set ttimeout
set ttimeoutlen=200
nnoremap D "_d
" ban useless key prone to hit
noremap U <nop>
noremap K <nop>
nnoremap <silent> <Leader>+ :exe "resize " . (winheight(0) * 4/3)<CR>
nnoremap <silent> <Leader>- :exe "resize " . (winheight(0) * 3/4)<CR>
" Hex read
nmap <Leader>hr :%!xxd<CR> :set filetype=xxd<CR>
" Hex write
nmap <Leader>hw :%!xxd -r<CR> :set binary<CR> :set filetype=<CR>
nnoremap <silent> <leader>p :set paste!<cr>
nnoremap <esc><esc> :nohlsearch<return><esc>
nnoremap <silent> <leader>l <esc>:set norelativenumber! nonumber!<cr>
function! Tscl()
    if &signcolumn == "auto" || &signcolumn == "yes"
        set signcolumn=no
    else
        set signcolumn=auto
    endif
endfunction
nnoremap <leader>c :call Tscl()<cr>
" clean trailing whitspace
nnoremap <silent> <F12> :let _s=@/ <bar> :%s/\s\+$//e <bar> :let @/=_s <bar> :nohl <bar> :unlet _s <cr>
inoremap jj <esc>
" not auto indent when comment
autocmd BufNewFile,BufReadPost * if &filetype == "python" | set indentkeys-=0# | endif
autocmd BufNewFile,BufReadPost * if &filetype == "yaml" | set expandtab shiftwidth=2 indentkeys-=0# | endif

" All plugins are managed by vim-plug
call plug#begin('~/.vim/plugged')
" install plugin
Plug 'junegunn/fzf', { 'dir': '~/fzf', 'do': './install --all' }
Plug 'junegunn/fzf.vim'
" dracula colorscheme, guarded at the theme block below plug#end()
Plug 'dracula/vim', { 'as': 'dracula' }

if !exists('g:vscode')
    Plug 'dense-analysis/ale'

    if has('nvim-0.7')
        let g:ale_use_neovim_diagnostics_api = 1
    endif
endif

" editorconfig-vim works on both Vim and Neovim (pure Vimscript).
Plug 'editorconfig/editorconfig-vim'
Plug 'tpope/vim-fugitive'
Plug 'skywind3000/asyncrun.vim'
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
Plug 'tpope/vim-surround'
Plug 'tpope/vim-commentary'
Plug 'preservim/nerdtree'
Plug 'jiangmiao/auto-pairs'
Plug 'sheerun/vim-polyglot'
Plug 'easymotion/vim-easymotion'
Plug 'KabbAmine/zeavim.vim'
Plug 'andymass/vim-matchup'
Plug 'christoomey/vim-tmux-navigator'
Plug 'vim/killersheep'
call plug#end()

" Theme: dracula from the dracula/vim plugin. Its colors/dracula.vim needs
" the plugin's autoload/dracula.vim palette (the bare vendored colors file
" errors with E121), so guard on the autoload: before PlugInstall, or after
" the legacy pack copy is gone, fall back to the built-in desert (dark,
" syntax-rich, ships with vim/nvim runtime — no plugin needed).
set background=dark
if !empty(globpath(&rtp, 'autoload/dracula.vim'))
    colorscheme dracula
else
    colorscheme desert
endif
hi normal guibg=NONE ctermbg=NONE
hi endofbuffer guibg=NONE ctermbg=NONE

" fzf-vim shortkey
nnoremap <silent> <Leader>b :Buffers<CR>
nnoremap <silent> <C-f> :Files<CR>
nnoremap <silent> <Leader>f :Rg<CR>
nnoremap <silent> <Leader>/ :BLines<CR>

" NERDTree shortkey
nnoremap <C-e> :NERDTreeToggle<CR>
nnoremap <M-l> :tabn<CR>
nnoremap <M-h> :tabp<CR>
nnoremap <M-j> :tablast<CR>
nnoremap <M-k> :tabfirst<CR>
nnoremap <M-x> :tabclose<CR>

" air-line
let g:airline#extensions#ale#enabled = 1
let g:airline_powerline_fonts = 1
let g:airline#extensions#tabline#enabled = 1

" ale
let g:ale_linters = {
\   'c': ['clangd'],
\   'cpp': ['clangd'],
\   'sh': ['shellcheck'],
\   'python': ['pylint'],
\   'lua': ['luac'],
\}
let g:ale_fixers = {
\   '*': ['trim_whitespace'],
\	'c': ['clangd'],
\}

let g:ale_linters_explicit = 1
let g:ale_completion_enabled = 1
let g:ale_completion_autoimport = 1
let g:ale_set_quickfix = 1
let g:ale_open_list = 0
let g:ale_completion_delay = 200
let g:ale_lint_delay = 500
let g:ale_echo_msg_format = '[%linter%] %code: %%s'
let g:ale_set_highlights = 0
let g:ale_lint_on_insert_leave = 1
let g:ale_c_clangd_options = '--query-driver=/usr/bin/*gcc --clang-tidy --completion-style=bundled --suggest-missing-includes'
let g:ale_c_parse_makefile = 1
let g:airline#extensions#ale#enabled = 1
" navigate between errors quickly
nnoremap <Leader>j <Plug>(ale_previous_wrap)
nnoremap <Leader>k <Plug>(ale_next_wrap)
nnoremap <Leader>d :ALEGoToDefinition<cr>
nnoremap <Leader>r :ALEFindReferences<cr>
nnoremap <Leader>s :ALESymbolSearch<space>
nnoremap <Leader><Leader> :ALEHover<cr>

" Put these lines at the very end of your vimrc file.
"
" packloadall
" Load all of the helptags, after plugins have been loaded.
" All messages and errors will be ignored.
silent! helptags ALL
