#!/usr/bin/env -S -- bash

printf -v MANPAGER -- '%q ' nvim +Man! --
export -- MANPAGER
