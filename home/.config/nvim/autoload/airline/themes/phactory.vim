" The status line as a band like the shell prompt and the agents' status lines: neon letters on the deep
" ground, and the mode as its bright piece. In a ph pane in Ghostty the shader lights exactly these two colours
" (colors/phactory.lua). The band turns through blue, pink and purple, so the other modes are none of those.
scriptencoding utf-8
let s:neon = '#b82cff'
let s:deep = '#370d4d'
let s:ink = '#0d0214'
let s:quiet = '#968eaf'
let s:deepest = [s:neon, s:deep, 129, 53]
let s:warn = [s:ink, '#ffb020', 16, 214, '']
let s:bad = [s:ink, '#ff4040', 16, 203, '']

function! s:mode(ground, cterm) abort
  let l:lit = [s:ink, a:ground, 16, a:cterm, 'bold']
  let l:map = {}
  for l:part in ['a', 'c', 'x', 'y']
    let l:map['airline_' . l:part] = s:deepest + ['']
  endfor
  " His airline_section_a is the branch and b the mode, as git comes first in the prompt.
  let l:map.airline_b = l:lit
  let l:map.airline_z = l:lit
  let l:map.airline_warning = s:warn
  let l:map.airline_error = s:bad
  let l:map.airline_term = s:deepest + ['']
  return l:map
endfunction

let g:airline#themes#phactory#palette = {'accents': {'red': ['#ffb020', '', 214, '', '']}}
let s:p = g:airline#themes#phactory#palette
let s:p.normal = s:mode(s:neon, 129)
let s:p.insert = s:mode('#e8dcff', 189)
let s:p.visual = s:mode('#6fe0ff', 81)
let s:p.replace = s:mode('#ff4040', 203)
let s:p.commandline = s:mode(s:neon, 129)
let s:p.terminal = s:p.insert

" Quiet, on a ground that is a colour: airline draws white arrows on none.
let s:rest = [s:quiet, '#0c0818', 103, 232, '']
let s:p.inactive = {}
for s:part in ['a', 'b', 'c', 'x', 'y', 'z', 'warning', 'error', 'term']
  let s:p.inactive['airline_' . s:part] = s:rest
endfor

" The tab line: only the buffer you are in is lit.
let s:p.tabline = {
      \ 'airline_tab': s:rest,
      \ 'airline_tabsel': s:deepest + ['bold'],
      \ 'airline_tabtype': s:rest,
      \ 'airline_tabfill': s:rest,
      \ 'airline_tabmod': ['#ffb020', s:deep, 214, 53, 'bold'],
      \ 'airline_tabmod_unsel': ['#ffb020', '#0c0818', 214, 232, ''],
      \ 'airline_tabhid': s:rest,
      \ 'airline_tablabel': s:rest,
      \ }
