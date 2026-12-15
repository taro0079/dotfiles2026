#!/usr/bin/env bash
set -euxo pipefail -o posix

# git clone https://github.com/vim/vim.git
cd vim
./configure \
    --with-features=huge \
    --enable-gui=gtk3 \
    --enable-python3interp \
    --enable-luainterp \
    --enable-tclinterp \
    --enable-rubyinterp \
    --with-luajit \
    --enable-fail-if-missing \
make
sudo make install

