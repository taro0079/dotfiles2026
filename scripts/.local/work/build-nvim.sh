#!/usr/bin/env bash
set -euxo pipefail -o posix
today=$(date +'%Y%m%d')
git clone https://github.com/neovim/neovim
cd neovim
git checkout stable
make CMAKE_BUILD_TYPE=RelWithDebInfo
sudo make install
