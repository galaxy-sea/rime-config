// 「极简」皮肤入口 —— 只负责声明「要出哪些文件」，具体内容全在 Keyboards/ 下。
//
// 编译：make compile（或在手机上长按皮肤选择「运行 main.jsonnet」）
local Style = import 'Components/Style.libsonnet';
local iPadNumeric = import 'Keyboards/iPadNumeric.libsonnet';
local iPadPinyin = import 'Keyboards/iPadPinyin.libsonnet';
local iPhoneNumeric = import 'Keyboards/iPhoneNumeric.libsonnet';
local iPhonePinyin = import 'Keyboards/iPhonePinyin.libsonnet';
local iPhoneSymbolic = import 'Keyboards/iPhoneSymbolic.libsonnet';

// ===== 产物矩阵：文件名 -> 键盘定义 =====
// 每份定义都会生成 light/ 与 dark/ 两个文件，两者的差别只在色值上，
// 由 Style.resolve 在最后一步一次性解开（见 Components/Style.libsonnet）。
local keyboards = {
  pinyinPortrait: iPhonePinyin.new(isPortrait=true),
  pinyinLandscape: iPhonePinyin.new(isPortrait=false),
  numericPortrait: iPhoneNumeric.new(isPortrait=true),
  numericLandscape: iPhoneNumeric.new(isPortrait=false),
  symbolicPortrait: iPhoneSymbolic.new(isPortrait=true),
  symbolicLandscape: iPhoneSymbolic.new(isPortrait=false),

  iPadPinyinPortrait: iPadPinyin.new(isPortrait=true),
  iPadPinyinLandscape: iPadPinyin.new(isPortrait=false),
  iPadNumericPortrait: iPadNumeric.new(isPortrait=true),
  iPadNumericLandscape: iPadNumeric.new(isPortrait=false),
  iPadSymbolicPortrait: iPadNumeric.new(isPortrait=true),
  iPadSymbolicLandscape: iPadNumeric.new(isPortrait=false),
};

// 哪种键盘、哪种设备与方向读哪个文件。
// 缺声明的场景键盘会显示为空白，不会回退，所以每种键盘的四个场景都要给全。
//
// iPad 上没有单独的符号页：iPad 的数字页一页就放下了 iPhone 上两页的内容，
// 所以 symbolic 在 iPad 上直接指回拼音页（按 `123` 走数字页，不存在第二页）。
local config = {
  schemaVersion: 2,
  name: 'iOS-QWERTY',
  author: 'ChangJin Wei (魏昌进)',
  pinyin: {
    phone: { portrait: 'pinyinPortrait', landscape: 'pinyinLandscape' },
    pad: {
      portrait: 'iPadPinyinPortrait',
      landscape: 'iPadPinyinLandscape',
      // iPad 浮动键盘的宽度接近 iPhone 竖屏，直接复用那一份
      floating: 'pinyinPortrait',
    },
  },
  numeric: {
    phone: { portrait: 'numericPortrait', landscape: 'numericLandscape' },
    pad: {
      portrait: 'iPadNumericPortrait',
      landscape: 'iPadNumericLandscape',
      floating: 'numericPortrait',
    },
  },
  symbolic: {
    phone: { portrait: 'symbolicPortrait', landscape: 'symbolicLandscape' },
    pad: {
      portrait: 'iPadSymbolicPortrait',
      landscape: 'iPadSymbolicLandscape',
      floating: 'symbolicPortrait',
    },
  },
};

// ===== 自定义增强（集中在末尾维护）=====
// 自定义增强：递归移除底边及投影颜色，覆盖普通、按下和状态块。
local shadowKeys = {
  normalLowerEdgeColor: true,
  highlightLowerEdgeColor: true,
  normalShadowColor: true,
  highlightShadowColor: true,
};
local withoutKeyShadow(value) =
  if std.type(value) == 'object' then {
    [key]: withoutKeyShadow(value[key])
    for key in std.objectFields(value)
    if !std.objectHas(shadowKeys, key)
  }
  else if std.type(value) == 'array' then std.map(withoutKeyShadow, value)
  else value;

// 安全终端文案仅为视觉提示，不执行加密或密钥协商。
local terminalColors = import 'Constants/Colors.libsonnet';
local terminalLabel(text, color, size, y=0.5, weight='regular') = {
  buttonStyleType: 'text', text: text, fontSize: size, fontWeight: weight,
  center: { x: 0.5, y: y }, normalColor: color, highlightColor: color,
};
local terminalIcon(symbol, color) = {
  buttonStyleType: 'systemImage',
  systemImageName: { ios: symbol, android:
    if symbol == 'link.icloud.fill' then 'link'
    else if symbol == 'key.icloud.fill' then 'vpn_key' else 'lock' },
  highlightSystemImageName: self.systemImageName,
  fontSize: 11, center: { x: 0.5, y: 0.5 },
  insets: { left: 0, right: 63, top: 0, bottom: 0 },
  normalColor: color, highlightColor: color,
};
local terminalText(text, color) = terminalLabel(text, color, 12) {
  insets: { left: 11, right: 0, top: 0, bottom: 0 },
};
local terminalPair(state) = ['terminal' + state + 'Icon', 'terminal' + state + 'Text'];
local withSecurityTerminal(kb) =
  local normal = terminalColors.standardButtonForegroundColor;
  local muted = { light: '#AEAEB2', dark: '#8E8E93' };
  kb + {
    // 复用现有留白节点，不改变工具栏按钮和 Split 入口。
    toolbarSpacer: kb.toolbarSpacer + { foregroundStyle: ['terminalTitle', 'terminalUnit'] },
    terminalTitle: terminalLabel('通信内容 · 严禁涉密',
      { light: '#242426', dark: '#E5E5E7' }, 15, 0.425, 'medium'),
    terminalUnit: terminalLabel('信安六局 · 浙瓯闽鹭',
      { light: '#8E8E93', dark: '#98989D' }, 10, 0.775),
    terminalGeneratingIcon: terminalIcon('link.icloud.fill', normal),
    terminalGeneratingText: terminalText('密钥协商中', normal),
    terminalEncryptingIcon: terminalIcon('key.icloud.fill', muted),
    terminalEncryptingText: terminalText('明文加密中', muted),
    terminalReadyIcon: terminalIcon('lock.icloud.fill', muted),
    terminalReadyText: terminalText('会话已加密', muted),
  } + {
    [key]: kb[key] + {
      foregroundStyle: terminalPair('Generating'),
      states: (if std.objectHas(kb[key], 'states') then kb[key].states else []) + [{
        // 输入框状态直接驱动文案，不依赖 RIME 初始化时机。
        when: { hasText: true },
        foregroundStyle: terminalPair('Ready'),
      }],
      // 输入中在 states 之后覆盖，只改图标、文字，继承原背景与动作。
      preediting: (if std.objectHas(kb[key], 'preediting') then kb[key].preediting else {}) + {
        foregroundStyle: terminalPair('Encrypting'),
      },
    }
    for key in std.objectFields(kb)
    if std.type(kb[key]) == 'object' && std.objectHas(kb[key], 'action') && kb[key].action == 'space'
  };

// 工具栏图标：保留官方按钮动作、尺寸和其他样式。
local withToolbarIcons(kb) = kb + {
  toolbarMenuButtonForegroundStyle: kb.toolbarMenuButtonForegroundStyle + {
    systemImageName: { ios: 'command', android: 'apps' },
    highlightSystemImageName: self.systemImageName,
  },
  toolbarDismissButtonForegroundStyle: kb.toolbarDismissButtonForegroundStyle + {
    systemImageName: { ios: 'keyboard.chevron.compact.down', android: 'keyboard_hide' },
    highlightSystemImageName: self.systemImageName,
  },
};

// 按键区统一背景；仅处理布局中的普通按键，回车完整保留。
local layoutCells(value) =
  if std.type(value) == 'array' then std.flattenArrays(std.map(layoutCells, value))
  else if std.type(value) == 'object' then
    if std.objectHas(value, 'Cell') then [value.Cell]
    else std.flattenArrays([layoutCells(value[k]) for k in std.objectFields(value)])
  else [];
local unifyKeyBackgrounds(kb) =
  local background = 'alphabeticButtonBackgroundStyle';
  local rewrite(value) =
    if std.type(value) == 'array' then std.map(rewrite, value)
    else if std.type(value) == 'object' then {
      [k]: if k == 'backgroundStyle' then background else rewrite(value[k])
      for k in std.objectFields(value)
    }
    else value;
  kb + {
    [name]: rewrite(kb[name]) + { backgroundStyle: background }
    for name in std.set(layoutCells(kb.keyboardLayout))
    if std.objectHas(kb, name) && std.type(kb[name]) == 'object'
    && std.objectHas(kb[name], 'action') && kb[name].action != 'enter'
    && (!std.objectHas(kb[name], 'type') || kb[name].type == 'button')
  };

// 中／en／EN 使用独立 RIME 模式；常驻状态放在最后覆盖。
local withEnglishMode(kb) =
  local colors = import 'Constants/Colors.libsonnet';
  local get(o, k, d=null) = if std.type(o) == 'object' && std.objectHas(o, k) then o[k] else d;
  kb + {
    modeChineseForeground: terminalLabel('中', colors.systemButtonForegroundColor, 17, 0.5, 'medium'),
    modeEnglishForeground: terminalLabel('en', { light: '#007AFF', dark: '#0A84FF' }, 17, 0.5, 'medium'),
    modeLockedForeground: terminalLabel('EN', { light: '#007AFF', dark: '#0A84FF' }, 17, 0.5, 'medium'),
  } + {
    [name]:
      local btn = kb[name];
      local action = get(btn, 'action');
      local letter = get(action, 'character');
      btn + (
        if action == 'shift' then {
          action: { rimeOption: 'programmer_english_tap' },
          foregroundStyle: 'modeChineseForeground',
          uppercased: null, capsLocked: null, preediting: null,
          states: [
            { when: { rimeOption: 'programmer_english', value: true }, foregroundStyle: 'modeEnglishForeground' },
            { when: { rimeOption: 'programmer_english_locked', value: true }, foregroundStyle: 'modeLockedForeground' },
          ],
        }
        else if std.type(letter) == 'string' && std.length(letter) == 1 && letter >= 'a' && letter <= 'z' then {
          uppercased: null, capsLocked: null,
          swipeUpAction: { character: std.asciiUpper(letter) },
        }
        else if get(action, 'keyboardType') == 'numeric' then {
          action: { combine: [{ rimeOption: 'programmer_english_exit' }, action] },
        }
        else {}
      )
    for name in std.set(layoutCells(kb.keyboardLayout))
    if std.objectHas(kb, name) && std.type(kb[name]) == 'object'
  };

// 下划编辑快捷键：常态展示小字，下划执行对应客户端指令。
local withEditingSwipes(kb) =
  local shortcuts = {
    aButton: { label: '全选', command: '#selectText' },
    zButton: { label: '撤销', command: '#undo' },
    xButton: { label: '剪切', command: '#cut' },
    cButton: { label: '复制', command: '#copy' },
    vButton: { label: '粘贴', command: '#paste' },
  };
  local array(value) = if std.type(value) == 'array' then value else [value];
  local keys = [name for name in std.set(layoutCells(kb.keyboardLayout)) if std.objectHas(shortcuts, name)];
  kb + {
    [name]: kb[name] + {
      foregroundStyle: array(kb[name].foregroundStyle) + [name + 'EditingBadge'],
      swipeDownAction: { shortcut: shortcuts[name].command },
    }
    for name in keys
  } + {
    [name + 'EditingBadge']: terminalLabel(shortcuts[name].label,
      { light: '#8E8E93', dark: '#98989D' }, 8, 0.82)
    for name in keys
  };

// 删除键手势：上划删除光标前，下划删除光标后；点击及连删保持原样。
local withDeleteSwipes(kb) =
  local array(value) = if std.type(value) == 'array' then value else [value];
  kb + {
    deleteBeforeBadge: terminalLabel('<|', { light: '#8E8E93', dark: '#98989D' }, 8, 0.18),
    deleteAfterBadge: terminalLabel('|>', { light: '#8E8E93', dark: '#98989D' }, 8, 0.82),
  } + {
    [name]: kb[name] + {
      foregroundStyle: array(kb[name].foregroundStyle) + ['deleteBeforeBadge', 'deleteAfterBadge'],
      swipeUpAction: { shortcut: '#deleteTextBeforeCursor' },
      swipeDownAction: { shortcut: '#deleteTextAfterCursor' },
    }
    for name in std.set(layoutCells(kb.keyboardLayout))
    if std.objectHas(kb, name) && std.type(kb[name]) == 'object'
    && std.objectHas(kb[name], 'action') && kb[name].action == 'backspace'
  };

// 回车增强：普通底色、蓝色功能态、灰色点击限制、上划换行及顶部提示。
local withReturnKey(kb) =
  local characters = ['\\', 'r', '\\', 'n'];
  local badge = ['returnSwipeBadge' + std.toString(i) for i in std.range(0, 3)];
  local add(value) = (if std.type(value) == 'array' then value else [value]) + badge;
  local decorate(value) =
    if std.type(value) == 'array' then std.map(decorate, value)
    else if std.type(value) == 'object' then {
      [key]: if key == 'foregroundStyle' then add(value[key]) else decorate(value[key])
      for key in std.objectFields(value)
    }
    else value;
  kb + {
    [badge[i]]: terminalLabel(characters[i], { light: '#8E8E93', dark: '#98989D' }, 8, 0.18) {
      center: { x: 0.44 + i * 0.04, y: 0.18 },
    }
    for i in std.range(0, 3)
  } + {
    [name]:
      local btn = kb[name];
      decorate(btn + {
        backgroundStyle: 'alphabeticButtonBackgroundStyle',
        states: [
          if std.objectHas(state, 'when') && std.objectHas(state.when, 'returnKeyEnabled')
             && state.when.returnKeyEnabled == false then state + {
            disabled: false,
            action: 'none',
            repeatAction: null,
            swipeUpAction: btn.swipeUpAction,
          } else state
          for state in (if std.objectHas(btn, 'states') then btn.states else [])
        ],
      })
    for name in std.set(layoutCells(kb.keyboardLayout))
    if std.objectHas(kb, name) && std.type(kb[name]) == 'object'
    && std.objectHas(kb[name], 'action') && kb[name].action == 'enter'
  };

// 仅取消横向候选栏首选词底色，保留按下高亮及展开面板样式。
local withPlainPreferredCandidate(kb) = kb + {
  horizontalCandidateStyle: kb.horizontalCandidateStyle + {
    preferredBackgroundColor: '#00000000',
  },
};

// 普通纵向候选栏，每行最大列数。
local expandedCandidateColumns = 6;
// 横向候选栏展开箭头，与按钮实际区域居中对齐。
local withCandidateArrow(kb) = kb + {
  expandButton: kb.expandButton + {
    size: kb.expandButton.size + { width: 44 },
    action: { shortcut: '#candidatesBarStateToggle' },
  },
  // 仅保留候选区域，移除底部翻页／收起／删除操作行。
  verticalCandidatesLayout: [
    { VStack: { subviews: [{ Cell: 'verticalCandidates' }] } },
    { VStack: {
      style: 'expandedCollapseColumn',
      subviews: [{ Cell: 'expandedCollapseButton' }, { Cell: 'expandedCollapseSpacer' }],
    } },
  ],
  expandedCollapseColumn: { size: { width: 44 } },
  expandedCollapseButton: {
    size: { height: kb.toolbarHeight },
    action: { shortcut: '#candidatesBarStateToggle' },
    foregroundStyle: 'expandedCollapseForeground',
  },
  expandedCollapseSpacer: {},
  expandedCollapseForeground: kb.expandButtonForegroundStyle + {
    systemImageName: 'chevron.up',
    highlightSystemImageName: 'chevron.up',
    fontSize: 18,
    fontWeight: 'medium',
    center: { x: 0.5, y: 0.5 },
  },
  verticalCandidates: kb.verticalCandidates + { maxColumns: expandedCandidateColumns },
  expandButtonForegroundStyle: kb.expandButtonForegroundStyle + {
    systemImageName: 'chevron.down',
    highlightSystemImageName: 'chevron.down',
    fontSize: 18,
    fontWeight: 'medium',
    center: { x: 0.5, y: 0.5 },
  },
};

// iPhone 仅替换符号内容，不改变官方布局、尺寸和分体配置。
local withPhoneSymbols(kb, name) =
  local replacements =
    if std.member(['numericPortrait', 'numericLandscape'], name) then {
      dollarButton: '¥',
    }
    else if std.member(['symbolicPortrait', 'symbolicLandscape'], name) then {
      graveButton: '$',
      periodButton: '^.^',
    }
    else {};
  kb + {
    [key]: kb[key] + { action: { symbol: replacements[key] } }
    for key in std.objectFields(replacements)
  } + {
    [key + suffix]: kb[key + suffix] + { text: replacements[key] }
    for key in std.objectFields(replacements)
    for suffix in ['ForegroundStyle', 'HintForegroundStyle']
    if std.objectHas(kb, key + suffix)
  };

// iPhone 符号主文字：统一居中，不按字形调整高度。
local withPhoneSymbolPlacement(kb, name) =
  if !std.member(['numericPortrait', 'numericLandscape', 'symbolicPortrait', 'symbolicLandscape'], name) then kb else
  local get(o, k, d=null) = if std.type(o) == 'object' && std.objectHas(o, k) then o[k] else d;
  kb + {
    [key + 'ForegroundStyle']:
      local foreground = kb[key + 'ForegroundStyle'];
      local text = get(foreground, 'text', '');
      foreground + {
        insets: get(kb[get(kb[key], 'backgroundStyle', 'alphabeticButtonBackgroundStyle')], 'insets', {}),
        center: { x: 0.5, y: 0.5 },
        [if text == '^.^' then 'fontSize']: 16,
      }
    for key in std.set(layoutCells(kb.keyboardLayout))
    if std.objectHas(kb, key + 'ForegroundStyle')
    && get(kb[key + 'ForegroundStyle'], 'buttonStyleType') == 'text'
    && std.type(get(kb[key], 'action')) == 'object'
    && (get(kb[key].action, 'character') != null || get(kb[key].action, 'symbol') != null)
  };

// iPhone 两页第三行各去掉一个字符键，剩余六键平分原有 70% 宽度。
local withSixSymbolKeys(kb, name) =
  local numeric = std.member(['numericPortrait', 'numericLandscape'], name);
  local symbolic = std.member(['symbolicPortrait', 'symbolicLandscape'], name);
  if !numeric && !symbolic then kb else
  local removed = if numeric then ['hashButton', 'hashSplitButton'] else ['rightSingleQuoteButton'];
  local remaining = if numeric then ['chinesePeriodButton', 'chineseCommaButton', 'ideographicCommaButton', 'questionMarkEnButton', 'exclamationMarkButton', 'periodButton']
    else ['ellipsisButton', 'commaButton', 'periodButton', 'questionMarkEnButton', 'exclamationMarkButton', 'leftSingleQuoteButton'];
  local clean(value) =
    if std.type(value) == 'array' then [clean(v) for v in value
      if !(std.type(v) == 'object' && std.objectHas(v, 'Cell') && std.member(removed, v.Cell))]
    else if std.type(value) == 'object' then { [k]: clean(value[k]) for k in std.objectFields(value) }
    else value;
  kb + { keyboardLayout: clean(kb.keyboardLayout) } + {
    [key]: kb[key] + { size: kb[key].size + { width: '7/60' } }
    for key in remaining
  };

// iPad mini 6 四行布局；仅在入口重组，公共组件保持官方版本。
local withMiniPad(kb, name) =
  if !std.startsWith(name, 'iPad') then kb else
  local pinyin = std.startsWith(name, 'iPadPinyin');
  local symbolic = std.startsWith(name, 'iPadSymbolic');
  local portrait = std.endsWith(name, 'Portrait');
  local get(o, k, d=null) = if std.type(o) == 'object' && std.objectHas(o, k) then o[k] else d;
  local clean(value) = if std.type(value) == 'object' then {
    [k]: clean(value[k]) for k in std.objectFields(value) if k != 'split' && k != 'bounds'
  } else if std.type(value) == 'array' then std.map(clean, value) else value;
  local base = clean(kb);
  local width(n) = { size: { width: std.toString(n) + '/11' } };
  local chars = if pinyin then [std.stringChars('qwertyuiop'), std.stringChars('asdfghjkl'), std.stringChars('zxcvbnm') + ['，', '。']]
    else if symbolic then [
      ['^', '_', '｜', '\\', '<', '>', '{', '}', ',', '.'],
      ['&', '$', '€', '*', '【', '】', '「', '」', '•'],
      ['^.^', '—', '+', '=', '·', '《', '》', '！', '？'],
    ] else [
      ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
      ['@', '#', '¥', '/', '（', '）', '“', '”', '‘'],
      ['%', '-', '～', '…', '、', '；', '：', '，', '。'],
    ];
  local key(r, c) = if pinyin && r < 2 then chars[r][c] + 'Button'
    else if pinyin && r == 2 && c < 7 then chars[r][c] + 'Button'
    else 'miniPadKey' + std.toString(r) + '_' + std.toString(c);
  local names(r) = [key(r, c) for c in std.range(0, std.length(chars[r]) - 1)];
  local row(keys) = { HStack: { subviews: [{ Cell: k } for k in keys] } };
  local toggle = if pinyin then 'numeric' else 'pinyin';
  local page = if symbolic then 'numeric' else 'symbolic';
  base + {
    keyboardHeight: if portrait then 256 else 344,
    keyboardLayout: [
      row(names(0) + ['backspaceButton']),
      row(['miniPadHomeSpacer'] + names(1) + ['enterButton']),
      row(['miniPadLeftButton'] + names(2) + ['miniPadRightButton']),
      row(['otherKeyboardButton', 'miniPadBottomLeft', 'spaceButton', 'miniPadBottomRight', 'dismissButton']),
    ],
    miniPadHomeSpacer: width(0.4) { backgroundStyle: 'miniPadBlank' },
    miniPadBlank: { buttonStyleType: 'geometry', normalColor: '#00000000' },
    backspaceButton: base.backspaceButton + width(1),
    enterButton: base.enterButton + width(1.6),
    otherKeyboardButton: base.otherKeyboardButton + width(1),
    dismissButton: base.dismissButton + width(1.6),
    spaceButton: { [k]: base.spaceButton[k] for k in std.objectFields(base.spaceButton) if k != 'size' },
    miniPadLeftButton: width(1) {
      action: if pinyin then 'shift' else { keyboardType: page },
      backgroundStyle: 'systemButtonBackgroundStyle', foregroundStyle: 'miniPadPageForeground',
    },
    miniPadRightButton: self.miniPadLeftButton,
    miniPadPageForeground: terminalLabel(if pinyin then '中' else if symbolic then '123' else '#+=', terminalColors.systemButtonForegroundColor, 16),
    miniPadBottomLeft: width(1) {
      action: { keyboardType: toggle },
      backgroundStyle: 'systemButtonBackgroundStyle', foregroundStyle: 'miniPadBottomForeground',
    },
    miniPadBottomRight: self.miniPadBottomLeft + width(1.4),
    miniPadBottomForeground: terminalLabel(if pinyin then '123' else '拼音', terminalColors.systemButtonForegroundColor, 16),
  } + {
    [key(r, c)]:
      local text = chars[r][c];
      local letter = pinyin && (r < 2 || c < 7);
      (if letter then base[key(r, c)] else {
        action: { symbol: text }, backgroundStyle: 'alphabeticButtonBackgroundStyle',
        foregroundStyle: key(r, c) + 'Foreground',
      }) + width(1) + (
        if !symbolic && r == 2 && c >= 7 then {
          swipeUpAction: { symbol: if c == 7 then '！' else '？' },
          foregroundStyle: [key(r, c) + 'Upper', key(r, c) + 'Lower'],
        } else {}
      )
    for r in std.range(0, 2) for c in std.range(0, std.length(chars[r]) - 1)
  } + {
    [key(r, c) + 'Foreground']: terminalLabel(chars[r][c], terminalColors.standardButtonForegroundColor,
      if chars[r][c] == '^.^' then 16 else 22.5)
    for r in std.range(0, 2) for c in std.range(0, std.length(chars[r]) - 1)
  } + {
    [key(2, c) + suffix]: terminalLabel(
      if suffix == 'Upper' then (if c == 7 then '！' else '？') else chars[2][c],
      terminalColors.standardButtonForegroundColor, 14, if suffix == 'Upper' then 0.3 else 0.65)
    for c in [7, 8] for suffix in ['Upper', 'Lower'] if !symbolic
  };

// 分体覆盖与四行宽度一致；普通态中缝和右半空格均为零宽。
local withMiniPadSplit(kb, name) =
  if !std.startsWith(name, 'iPad') then kb else
  local rows = kb.keyboardLayout;
  local fraction(width) = local parts = std.split(width, '/'); std.parseJson(parts[0]) / std.parseJson(parts[1]);
  local info = [
    local names = [v.Cell for v in rows[i].HStack.subviews];
    local fixed = std.foldl(function(sum, k) sum + (if std.objectHas(kb[k], 'size') then fraction(kb[k].size.width) else 0), names, 0);
    {
      names: names,
      widths: { [k]: if k == 'spaceButton' then 1 - fixed else fraction(kb[k].size.width) for k in names },
      gap: 'miniPadSplitGap' + std.toString(i),
    }
    for i in std.range(0, 3)
  ];
  kb + {
    keyboardLayout: [
      local names = info[i].names;
      local cut = if i == 3 then 3 else std.floor(std.length(names) / 2);
      { HStack: { subviews:
        [{ Cell: k } for k in names[:cut]] + [{ Cell: info[i].gap }]
        + (if i == 3 then [{ Cell: 'miniPadRightSpace' }] else [])
        + [{ Cell: k } for k in names[cut:]],
      } }
      for i in std.range(0, 3)
    ],
    miniPadRightSpace: kb.spaceButton + { size: { width: '0/1' }, split: { size: { width: { percentage: info[3].widths.spaceButton * 11 / 32 } } } },
  } + {
    [r.gap]: { size: { width: '0/1' }, backgroundStyle: 'miniPadBlank', split: { size: { width: '5/16' } } }
    for r in info
  } + {
    [k]: kb[k] + { split: { size: { width: { percentage: r.widths[k] * 11 / 16 * (if k == 'spaceButton' then 0.5 else 1) } } } }
    for r in info for k in r.names
  };

// ===== 最终输出 =====
{
  'config.yaml': std.manifestYamlDoc(config, indent_array_in_object=true, quote_keys=false),
}
+ {
  // JSON 是 YAML 的子集，这里用 std.toString 而不是 std.manifestYamlDoc：
  // 后者在这个体量下慢到影响手机上的实时编译，产物对引擎完全等价。
  [scheme + '/' + name + '.yaml']: std.toString(Style.prune(Style.resolve(withoutKeyShadow(withCandidateArrow(withPlainPreferredCandidate(withReturnKey(withDeleteSwipes(withEditingSwipes(withEnglishMode(unifyKeyBackgrounds(withToolbarIcons(withSecurityTerminal(withPhoneSymbolPlacement(withSixSymbolKeys(withPhoneSymbols(withMiniPadSplit(withMiniPad(keyboards[name], name), name), name), name), name))))))))))), scheme == 'dark')))
  for name in std.objectFields(keyboards)
  for scheme in ['light', 'dark']
}
