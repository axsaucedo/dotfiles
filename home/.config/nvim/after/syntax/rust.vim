" The name of a type where it is defined, and the type an impl block is for (lua/monokai_ph.lua).
" Rust has no Treesitter parser here, so these are Vim's own syntax groups.
syn match rustPhName "\%(r#\)\=\h\w*" contained display

" the runtime's keywords again, so that the word after them is ours
syn keyword rustStructure struct enum nextgroup=rustPhName skipwhite skipempty
syn keyword rustUnion union nextgroup=rustPhName skipwhite skipempty contained
syn keyword rustKeyword trait nextgroup=rustPhName skipwhite skipempty
syn keyword rustTypedef type nextgroup=rustPhName skipwhite skipempty

" impl<T> path::Trait<T> for path::Name<T> {   lights Name only: the last word of the header, outside any <...>
let s:atom = '->\|[^<>]'
let s:generics = '<\%(' . s:atom . '\|<\%(' . s:atom . '\|<\%(' . s:atom . '\)*>\)*>\)*>'
let s:impl = '\%(^\s*\%(unsafe\s\+\)\=impl\>\%(' . s:generics . '\|\%(\<where\>\)\@!\%(->\|[^<>{]\)\)*\)\@<='
      \ . '\<\h\w*\>'
      \ . '\ze\%(' . s:generics . '\)\=\s*\%({\|where\>\|//\|$\)'
execute 'syn match rustPhImplName display "' . s:impl . '"'
" A name Rust itself knows (Copy, Clone, String, Vec) is a syntax keyword, and a keyword wins over a match.
" So the same pattern is also laid over the window, which wins over both.
let b:ph_impl = s:impl
function! s:Lay() abort
  if exists('b:ph_impl') && !exists('w:ph_impl')
    let w:ph_impl = matchadd('rustPhImplName', b:ph_impl, 10)
  endif
endfunction
augroup ph_impl_name
  autocmd! * <buffer>
  autocmd BufWinEnter <buffer> call s:Lay()
augroup END
call s:Lay()
unlet s:atom s:generics s:impl

" under any other scheme a defined name looks as before, and an impl line is left alone
hi def link rustPhName rustIdentifier
