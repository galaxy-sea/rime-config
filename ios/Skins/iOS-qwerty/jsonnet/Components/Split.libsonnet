// iPad 分体宽度覆盖；不改变全尺寸布局，空白键仅在分体态展开。
local get(o, k, d=null) = if std.type(o) == 'object' && std.objectHas(o, k) then o[k] else d;
local fraction(v) =
  if std.type(v) == 'object' then v.percentage
  else local parts = std.split(v, '/'); std.parseJson(parts[0]) / std.parseJson(parts[1]);
{
  apply(kb)::
    local rows = kb.keyboardLayout;
    local info = [
      local names = [cell.Cell for cell in row.HStack.subviews];
      local fixed = [fraction(kb[n].size.width) for n in names if get(get(kb[n], 'size'), 'width') != null];
      local flexible = [n for n in names if get(get(kb[n], 'size'), 'width') == null];
      local remaining = 1 - std.foldl(function(a, b) a + b, fixed, 0);
      {
        names: names,
        widths: { [n]: if std.member(flexible, n) then remaining / std.length(flexible)
                       else fraction(kb[n].size.width) for n in names },
        spaces: [n for n in names if get(kb[n], 'action') == 'space'],
        gap: 'iPadSplitGap' + std.toString(i),
      }
      for i in std.range(0, std.length(rows) - 1) for row in [rows[i]]
    ];
    local spaceRow = [r for r in info if std.length(r.spaces) > 0][0];
    local spaceName = spaceRow.spaces[0];
    kb + {
      keyboardLayout: [
        local cells = rows[i].HStack.subviews;
        local cut = if std.length(info[i].spaces) > 0
                    then [j + 1 for j in std.range(0, std.length(cells) - 1)
                          if info[i].names[j] == spaceName][0]
                    else std.floor(std.length(cells) / 2);
        rows[i] + { HStack: rows[i].HStack + {
          subviews: std.slice(cells, 0, cut, 1) + [{ Cell: info[i].gap }]
            + (if std.length(info[i].spaces) > 0 then [{ Cell: 'iPadSplitRightSpace' }] else [])
            + std.slice(cells, cut, std.length(cells), 1),
        } }
        for i in std.range(0, std.length(rows) - 1)
      ],
      iPadSplitBlank: { buttonStyleType: 'geometry', normalColor: '#00000000' },
      iPadSplitRightSpace: kb[spaceName] + {
        size: { width: 0 },
        split: { size: { width: { percentage: spaceRow.widths[spaceName] * 11 / 32 } } },
      },
    } + {
      [r.gap]: { size: { width: 0 }, split: { size: { width: '5/16' } }, backgroundStyle: 'iPadSplitBlank' }
      for r in info
    } + {
      [n]: kb[n] + {
        split: { size: { width: { percentage: r.widths[n] * 11 / 16 * (if n == spaceName then 0.5 else 1) } } },
        [if get(kb[n], 'action') == 'dismissKeyboard' then 'swipeUpAction']: { shortcut: '#toggleSplitState' },
      }
      for r in info for n in r.names
    },
}
