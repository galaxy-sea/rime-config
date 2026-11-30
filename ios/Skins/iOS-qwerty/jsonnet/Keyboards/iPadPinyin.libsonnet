// mini 6：横竖屏共用四行键位，左右中/En 由 main.jsonnet 替换 Shift 生成。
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
local rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
local names(s) = [c + 'Button' for c in std.stringChars(s)];
{
  new(isPortrait=false)::
    local orientation = if isPortrait then 'portrait' else 'landscape';
    local insets = metrics.keyInsets.iPad[orientation];
    local shift(name) = Button.system(name, Keys.shiftButton + width(1) {
      uppercasedStateForegroundStyle: Theme.shiftUppercasedForegroundName,
      capsLockedStateForegroundStyle: Theme.shiftCapsLockedForegroundName,
    });
    local punctuation(name, upper) = Button.alphabetic(name, Keys[name] + width(1) {
      swipeUpAction: Keys[upper].action,
      uppercasedStateAction: Keys[upper].action,
      layers: [
        { name: upper, params: Keys[upper] + { center: metrics.key.upperLabelCenter, fontSize: fonts.doubleLabel.iPad } },
        { name: name, params: Keys[name] + { center: metrics.key.lowerLabelCenter, fontSize: fonts.doubleLabel.iPad } },
      ],
    }, insets, hint={});
    Style.merge([
      Preedit.new(metrics.iPadSideInsets),
      Toolbar.new(metrics.iPadSideInsets, metrics.iPadSideInsets),
      Theme.shared(insets),
      {
        keyboardHeight: metrics.iPadCompactKeyboardHeight[orientation],
        keyboardStyle: { backgroundStyle: Theme.keyboardBackgroundName },
        keyboardLayout: [
          Layout.row(names(rows[0]) + ['backspaceButton']),
          Layout.row(['homeRowSpacer'] + names(rows[1]) + ['enterButton']),
          Layout.row(['leftshiftButton'] + names(rows[2]) + ['chineseCommaButton', 'chinesePeriodButton', 'rightshiftButton']),
          Layout.row(['otherKeyboardButton', 'numericButton', 'spaceButton', 'numericRightButton', 'dismissButton']),
        ],
        homeRowSpacer: { type: 'button', size: { width: '0.4/11' }, backgroundStyle: 'iPadBlankBackground' },
        iPadBlankBackground: { buttonStyleType: 'geometry', normalColor: '#00000000' },
      },
      Style.merge([Button.alphabetic(c + 'Button', Keys[c + 'Button'] + width(1), insets, hint={})
                   for row in rows for c in std.stringChars(row)]),
      Button.system('backspaceButton', Keys.backspaceButton + width(1)),
      Button.system('enterButton', Keys.enterButton + width(1.6) {
        backgroundStyle: Theme.enterBackgroundStyle,
        foregroundStyle: Theme.enterForegroundStyle,
      }),
      shift('leftshiftButton'), shift('rightshiftButton'),
      punctuation('chineseCommaButton', 'chineseExclamationMarkButton'),
      punctuation('chinesePeriodButton', 'questionMarkButton'),
      Button.system('otherKeyboardButton', Keys.otherKeyboardButton + width(1)),
      Button.system('numericButton', Keys.numericButton + width(1)),
      Button.alphabetic('spaceButton', Keys.spaceButton, insets, hint=null),
      Button.system('numericRightButton', Keys.numericButton + width(1.4)),
      Button.system('dismissButton', Keys.dismissButton + width(1.6)),
    ]),
}
