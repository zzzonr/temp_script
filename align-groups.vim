function! AlignNonEmptyGroups(...) range abort
  let l:start_lnum = a:firstline
  let l:end_lnum   = a:lastline
  let l:opt_front  = ''
  let l:opt_back   = ''

  let l:tokens = []
  if a:0 == 1 && type(a:1) == type('')
    let l:tokens = split(a:1, '\s\+')
  else
    let l:tokens = copy(a:000)
  endif

  let l:i = 0
  while l:i < len(l:tokens)
    let l:arg = l:tokens[l:i]
    if l:arg ==# '$' || l:arg ==# 'eof'
      let l:start_lnum = line('.')
      let l:end_lnum   = line('$')
    elseif l:arg ==# 'f' && l:i + 1 < len(l:tokens)
      let l:i += 1
      let l:opt_front = l:tokens[l:i]
    elseif len(l:arg) > 1 && l:arg[0] ==# 'f'
      let l:opt_front = strpart(l:arg, 1)
    elseif l:arg ==# 'b' && l:i + 1 < len(l:tokens)
      let l:i += 1
      let l:opt_back = l:tokens[l:i]
    elseif len(l:arg) > 1 && l:arg[0] ==# 'b'
      let l:opt_back = strpart(l:arg, 1)
    endif
    let l:i += 1
  endwhile

  let l:grp_pat          = '\[[^\[\]]*\]\S*\|\S\+'
  let l:auto_chars       = [',', '.', '\']
  let l:lines_groups     = []
  let l:auto_front       = ''
  let l:auto_back        = ''
  let l:front_standalone = 0
  let l:back_standalone  = 0

  for l:lnum in range(l:start_lnum, l:end_lnum)
    let l:line   = getline(l:lnum)
    let l:groups = []
    let l:pos    = 0

    while 1
      let l:s_byte = match(l:line, l:grp_pat, l:pos)
      if l:s_byte == -1
        break
      endif
      let l:e_byte = matchend(l:line, l:grp_pat, l:pos)
      let l:text   = strpart(l:line, l:s_byte, l:e_byte - l:s_byte)
      let l:prefix = l:s_byte > 0 ? strpart(l:line, 0, l:s_byte) : ''
      let l:col    = strdisplaywidth(l:prefix)
      let l:width  = strdisplaywidth(l:text)

      call add(l:groups, {'text': l:text, 'col': l:col, 'width': l:width})
      let l:pos = l:e_byte
    endwhile

    if !empty(l:groups)
      let l:first_ch = matchstr(l:groups[0].text, '^.')
      let l:last_ch  = matchstr(l:groups[-1].text, '.$')

      if l:auto_front ==# '' && index(l:auto_chars, l:first_ch) >= 0
        let l:auto_front = l:first_ch
        let l:front_standalone = (l:groups[0].text ==# l:first_ch) ? 1 : 0
      endif
      if l:auto_back ==# '' && index(l:auto_chars, l:last_ch) >= 0
        let l:auto_back = l:last_ch
        let l:back_standalone = (l:groups[-1].text ==# l:last_ch) ? 1 : 0
      endif
    endif

    call add(l:lines_groups, l:groups)
  endfor

  let l:front_char = (l:opt_front !=# '') ? l:opt_front : l:auto_front
  let l:back_char  = (l:opt_back  !=# '') ? l:opt_back  : l:auto_back
  if l:opt_front !=# ''
    let l:front_standalone = 0
  endif
  if l:opt_back !=# ''
    let l:back_standalone = 0
  endif

  let l:tail_sym_col = -1
  for l:groups in l:lines_groups
    if empty(l:groups)
      continue
    endif

    if l:front_char !=# ''
      if l:groups[0].text ==# l:front_char && len(l:groups) > 1
        call remove(l:groups, 0)
      elseif stridx(l:groups[0].text, l:front_char) == 0 && len(l:groups[0].text) > len(l:front_char)
        let l:groups[0].text  = strpart(l:groups[0].text, len(l:front_char))
        let l:groups[0].width = strdisplaywidth(l:groups[0].text)
      endif
    endif

    if l:back_char !=# ''
      let l:blen = len(l:back_char)
      let l:lt   = l:groups[-1].text
      if l:lt ==# l:back_char && len(l:groups) > 1
        let l:tail_sym_col = max([l:tail_sym_col, l:groups[-1].col])
        call remove(l:groups, -1)
      elseif len(l:lt) > l:blen && strpart(l:lt, len(l:lt) - l:blen) ==# l:back_char
        let l:groups[-1].text  = strpart(l:lt, 0, len(l:lt) - l:blen)
        let l:groups[-1].width = strdisplaywidth(l:groups[-1].text)
      endif
    endif
  endfor

  let l:max_mid_cnt = 0
  let l:has_last    = 0
  for l:groups in l:lines_groups
    let l:n = len(l:groups)
    if l:n >= 2
      let l:has_last = 1
      let l:max_mid_cnt = max([l:max_mid_cnt, l:n - 2])
    endif
  endfor

  let l:bw_pat  = '^\[\s*\([^:\[\]]\{-}\)\s*:\s*\([^:\[\]]\{-}\)\s*\]$'
  let l:bw_stat = {}

  for l:groups in l:lines_groups
    let l:n = len(l:groups)
    if l:n == 0
      continue
    endif
    for l:idx in range(l:n)
      let l:m = matchlist(l:groups[l:idx].text, l:bw_pat)
      if !empty(l:m) && l:m[1] !=# '' && l:m[2] !=# ''
        let l:key = (l:idx == 0) ? 'first'
              \ : (l:idx == l:n - 1) ? 'last'
              \ : ('mid_' . (l:max_mid_cnt - (l:n - 2) + (l:idx - 1)))
        let l:lw = strdisplaywidth(l:m[1])
        let l:rw = strdisplaywidth(l:m[2])
        if !has_key(l:bw_stat, l:key)
          let l:bw_stat[l:key] = {'lw': l:lw, 'rw': l:rw}
        else
          let l:bw_stat[l:key].lw = max([l:bw_stat[l:key].lw, l:lw])
          let l:bw_stat[l:key].rw = max([l:bw_stat[l:key].rw, l:rw])
        endif
      endif
    endfor
  endfor

  for l:groups in l:lines_groups
    let l:n = len(l:groups)
    if l:n == 0
      continue
    endif
    for l:idx in range(l:n)
      let l:m = matchlist(l:groups[l:idx].text, l:bw_pat)
      if !empty(l:m) && l:m[1] !=# '' && l:m[2] !=# ''
        let l:key = (l:idx == 0) ? 'first'
              \ : (l:idx == l:n - 1) ? 'last'
              \ : ('mid_' . (l:max_mid_cnt - (l:n - 2) + (l:idx - 1)))
        let l:st   = l:bw_stat[l:key]
        let l:lpad = repeat(' ', l:st.lw - strdisplaywidth(l:m[1]))
        let l:rpad = repeat(' ', l:st.rw - strdisplaywidth(l:m[2]))
        let l:groups[l:idx].text  = '[' . l:lpad . l:m[1] . ':' . l:rpad . l:m[2] . ']'
        let l:groups[l:idx].width = strdisplaywidth(l:groups[l:idx].text)
      endif
    endfor
  endfor

  let l:first_col   = 0
  let l:first_width = 0
  let l:last_col    = 0
  let l:last_width  = 0
  let l:mid_cols    = repeat([0], l:max_mid_cnt)
  let l:mid_widths  = repeat([0], l:max_mid_cnt)

  for l:groups in l:lines_groups
    let l:n = len(l:groups)
    if l:n == 0
      continue
    endif

    let l:first_col   = max([l:first_col,   l:groups[0].col])
    let l:first_width = max([l:first_width, l:groups[0].width])

    if l:n >= 2
      let l:last_col   = max([l:last_col,   l:groups[-1].col])
      let l:last_width = max([l:last_width, l:groups[-1].width])
    endif

    if l:n > 2
      let l:k = l:n - 2
      let l:slot_offset = l:max_mid_cnt - l:k
      for l:t in range(l:k)
        let l:s = l:slot_offset + l:t
        let l:g = l:groups[l:t + 1]
        let l:mid_cols[l:s]   = max([l:mid_cols[l:s],   l:g.col])
        let l:mid_widths[l:s] = max([l:mid_widths[l:s], l:g.width])
      endfor
    endif
  endfor

  let l:front_extra = 0
  if l:front_char !=# ''
    let l:front_extra = strdisplaywidth(l:front_char) + (l:front_standalone ? 1 : 0)
  endif

  let l:target_first = l:first_col
  let l:cur_min      = l:target_first + l:front_extra + l:first_width + 1

  let l:target_mids = []
  for l:s in range(l:max_mid_cnt)
    let l:tcol = max([l:mid_cols[l:s], l:cur_min])
    call add(l:target_mids, l:tcol)
    let l:cur_min = l:tcol + l:mid_widths[l:s] + 1
  endfor

  let l:target_last = l:has_last ? max([l:last_col, l:cur_min]) : l:target_first

  if l:has_last
    let l:back_base = l:target_last + l:last_width
  else
    let l:back_base = l:target_first + l:front_extra + l:first_width
  endif
  if l:back_standalone
    let l:target_back = max([l:tail_sym_col, l:back_base + 1])
  else
    let l:target_back = l:back_base
  endif

  for l:offset in range(len(l:lines_groups))
    let l:lnum   = l:start_lnum + l:offset
    let l:groups = l:lines_groups[l:offset]
    let l:n      = len(l:groups)

    if l:n == 0
      call setline(l:lnum, '')
      continue
    endif

    let l:out     = repeat(' ', l:target_first)
    let l:cur_col = l:target_first

    if l:front_char !=# ''
      let l:prefix_str = l:front_standalone ? (l:front_char . ' ') : l:front_char
      let l:out     .= l:prefix_str
      let l:cur_col += strdisplaywidth(l:prefix_str)
    endif
    let l:out     .= l:groups[0].text
    let l:cur_col += l:groups[0].width

    if l:n > 2
      let l:k = l:n - 2
      let l:slot_offset = l:max_mid_cnt - l:k
      for l:t in range(l:k)
        let l:s   = l:slot_offset + l:t
        let l:g   = l:groups[l:t + 1]
        let l:pad = max([1, l:target_mids[l:s] - l:cur_col])
        let l:out     .= repeat(' ', l:pad) . l:g.text
        let l:cur_col += l:pad + l:g.width
      endfor
    endif

    if l:n >= 2
      let l:pad = max([1, l:target_last - l:cur_col])
      let l:out     .= repeat(' ', l:pad) . l:groups[-1].text
      let l:cur_col += l:pad + l:groups[-1].width
    endif

    if l:back_char !=# ''
      let l:pad = max([0, l:target_back - l:cur_col])
      let l:out .= repeat(' ', l:pad) . l:back_char
    endif

    call setline(l:lnum, l:out)
  endfor
endfunction

command! -range -nargs=* AlignGroups <line1>,<line2>call AlignNonEmptyGroups(<q-args>)
