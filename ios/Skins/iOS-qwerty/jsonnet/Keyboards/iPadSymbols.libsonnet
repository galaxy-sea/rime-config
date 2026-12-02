// iPad 数字／符号页：横竖屏共用四行键位，与拼音页使用相同尺寸。
local Keys = import '../Constants/Keys.libsonnet';
local metrics = import '../Constants/Metrics.libsonnet';
local fonts = import '../Constants/Fonts.libsonnet';
local Button = import '../Components/Button.libsonnet';
local Layout = import '../Components/Layout.libsonnet';
local Style = import '../Components/Style.libsonnet';
local Theme = import '../Components/Theme.libsonnet';
local Toolbar = import '../Components/Toolbar.libsonnet';
local Preedit = import '../Components/Preedit.libsonnet';
local width(n) = { size: { width: std.toString(n) + '/11' } };
local numericRows = [
  ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
  ['@', '#', '¥', '/', '（', '）', '“', '”', '‘'],
  ['%', '-', '～', '…', '、', '；', '：', '，', '。'],
];
local symbolicRows = [
  ['^', '_', '｜', '\\', '<', '>', '{', '}', ',', '.'],
  ['&', '$', '€', '*', '【', '】', '「', '」', '•'],
  ['^.^', '—', '+', '=', '·', '《', '》', '！', '？'],
];
local name(r, c) = 'iPadSymbol' + std.toString(r) + '_' + std.toString(c);
local names(rows, r) = [name(r, c) for c in std.range(0, std.length(rows[r]) - 1)];
{
  new(isPortrait=false, isSymbolic=false)::
    local orientation = if isPortrait then 'portrait' else 'landscape';
    local insets = metrics.keyInsets.iPad[orientation];
    local rows = if isSymbolic then symbolicRows else numericRows;
    local toggle = if isSymbolic then Keys.numericButton else Keys.symbolicButton;
    local key(r, c) =
      local text = rows[r][c];
      local paired = !isSymbolic && r == 2 && c >= 7;
      local upper = if c == 7 then '！' else '？';
      // ^.^ 是可直接输入的表情文字，不绑定未经确认的客户端动作。
      local opts = { action: { symbol: text } } + width(1)
        + (if text == '^.^' then { fontSize: 16 } else {}) + (
        if paired then {
          swipeUpAction: { symbol: upper },
          layers: [
            { name: name(r, c) + 'Upper', params: {
              text: upper, center: metrics.key.upperLabelCenter, fontSize: fonts.doubleLabel.iPad,
            } },
            { name: name(r, c) + 'Lower', params: {
              text: text, center: metrics.key.lowerLabelCenter, fontSize: fonts.doubleLabel.iPad,
            } },
          ],
        } else {}
      );
      Button.alphabetic(name(r, c), opts, insets, hint={});
    Style.merge([
      Preedit.new(metrics.iPadSideInsets),
      Toolbar.new(metrics.iPadSideInsets, metrics.iPadSideInsets),
      Theme.shared(insets),
      {
        keyboardHeight: metrics.iPadCompactKeyboardHeight[orientation],
        keyboardStyle: { backgroundStyle: Theme.keyboardBackgroundName },
        keyboardLayout: [
          Layout.row(names(rows, 0) + ['backspaceButton']),
          Layout.row(['homeRowSpacer'] + names(rows, 1) + ['enterButton']),
          Layout.row(['pageButton'] + names(rows, 2) + ['pageRightButton']),
          Layout.row(['otherKeyboardButton', 'pinyinButton', 'spaceButton', 'pinyinRightButton', 'dismissButton']),
        ],
        homeRowSpacer: { type: 'button', size: { width: '0.4/11' }, backgroundStyle: 'iPadBlankBackground' },
        iPadBlankBackground: { buttonStyleType: 'geometry', normalColor: '#00000000' },
      },
      Style.merge([key(r, c) for r in std.range(0, 2) for c in std.range(0, std.length(rows[r]) - 1)]),
      Button.system('backspaceButton', Keys.backspaceButton + width(1)),
      Button.system('enterButton', Keys.enterButton + width(1.6) {
        backgroundStyle: Theme.enterBackgroundStyle,
        foregroundStyle: Theme.enterForegroundStyle,
      }),
      Button.system('pageButton', toggle + width(1)),
      Button.system('pageRightButton', toggle + width(1)),
      Button.system('otherKeyboardButton', Keys.otherKeyboardButton + width(1)),
      Button.system('pinyinButton', Keys.pinyinButton + width(1)),
      Button.alphabetic('spaceButton', Keys.spaceButton, insets, hint=null),
      Button.system('pinyinRightButton', Keys.pinyinButton + width(1.4)),
      Button.system('dismissButton', Keys.dismissButton + width(1.6)),
    ]),
}
