function! s:block_markers(open, close) abort
  execute 'syntax match coleBlockOpen +' . a:open . '+ contained conceal cchar=┌'
  execute 'syntax match coleBlockClose +' . a:close . '+ contained conceal cchar=└'
endfunction

function! cole#native() abort
  if !exists('b:current_syntax') && !empty(&l:filetype)
    execute 'runtime! syntax/' . &l:filetype . '.vim'
  endif
endfunction

function! cole#shebang(multiline = 0) abort
  let start = a:multiline ? '^' : '\%1l^'
  execute 'syntax match coleShebangHash +' . start . '#\ze!+ conceal cchar=‼ nextgroup=coleShebangBang'
  syntax match coleShebangBang '!' contained conceal cchar= 
endfunction

function! cole#import(word = 'import', glyph = '↓') abort
  execute 'syntax match coleImport /^\s*\zs\<' . a:word . '\>/ conceal cchar=' . a:glyph
endfunction

function! cole#line(prefix, whole_line = 1) abort
  let start = '\%(^\s*\)\@<=' . a:prefix
  let flags = a:whole_line ? ' contained' : ''
  if a:whole_line
    execute 'syntax match coleLineComment +' . start . '.*+ contains=coleLineEdge,coleLineResponse,@Spell'
    highlight default link coleLineComment Comment
  endif
  execute 'syntax match coleLineEdge +' . start . '+' . flags . ' conceal cchar=│'
  execute 'syntax match coleLineResponse +' . start . '\s*|+' . flags . ' conceal cchar=┇'
endfunction

function! cole#block(group, open, close, ...) abort
  call cole#native()
  let group = empty(a:group) ? get(b:, 'current_syntax', &l:filetype) . 'Comment' : a:group
  call s:block_markers(a:open, a:close)
  execute 'syntax match coleBlockInlineClose +\%(' . a:open . '.\{-}\)\@<=' . a:close . '+ contained conceal cchar=┘'
  let children = ['coleBlockOpen', 'coleBlockClose', 'coleBlockInlineClose', '@Spell']
  let flags = ''
  for item in a:000
    if item ==# 'contained'
      let flags = ' contained'
    else
      call add(children, item ==# 'nested' ? group : item)
    endif
  endfor

  execute 'syntax region ' . group . flags . ' start=+' . a:open . '+ end=+' . a:close . '+ keepend extend contains=' . join(children, ',')
endfunction

function! cole#slash_star(group = '', ...) abort
  syntax match coleBlockEdge '^\s*\zs\*/\@!' contained conceal cchar=│

  call call('cole#block', [a:group, '/\*', '\*/', 'coleBlockEdge'] + a:000)
endfunction

function! cole#brackets(group, prefix) abort
  call s:block_markers(a:prefix . '\[=*\[', '\]=*\]')

  execute 'syntax region ' . a:group . ' start=+' . a:prefix . '\[\z(=*\)\[+ end=+\ze\]\z1\]+ keepend contains=coleBlockOpen,@Spell nextgroup=coleBlockClose'
endfunction
