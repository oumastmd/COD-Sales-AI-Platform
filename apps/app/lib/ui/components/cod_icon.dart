import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_tokens.dart';

/// The icons of the app: the design system's (design-system/assets/Icones, 24 px grid, 1.75 stroke) and the prototype's own.
enum CodIcons {
  ai('extra/ai'),
  alert('extra/alert'),
  alertCircle('alert-circle'),
  arrowLeft('arrow-left', directional: true),
  ban('ban'),
  banknote('banknote'),
  bell('extra/bell'),
  book('extra/book'),
  box('extra/box'),
  calendar('extra/cal'),
  calendarClock('calendar-clock'),
  catalog('catalog'),
  chart('extra/chart'),
  check('extra/check'),
  checkCircle('check-circle'),
  checkDouble('extra/dcheck'),
  chevronDown('chevron-down'),
  chevronLeft('extra/back', directional: true),
  chevronRight('extra/chev', directional: true),
  city('extra/pin'),
  clock('extra/clock'),
  close('close'),
  conversation('extra/chat'),
  copy('extra/copy'),
  cost('cost'),
  download('extra/download'),
  eye('eye'),
  filter('filter'),
  flask('extra/flask'),
  globe('extra/globe'),
  grip('grip'),
  hand('extra/hand'),
  home('extra/home'),
  hourglass('hourglass'),
  imageOff('image-off'),
  inbox('extra/inbox'),
  info('info'),
  jewel('jewel'),
  layers('layers'),
  link('link'),
  logout('extra/logout'),
  map('map'),
  megaphone('extra/ad'),
  menu('menu'),
  moon('extra/moon'),
  more('more'),
  order('order'),
  package('package'),
  packageCheck('package-check'),
  pause('extra/pause'),
  pencil('extra/edit'),
  phone('phone'),
  phoneMissed('extra/phone-off'),
  photo('extra/image'),
  play('extra/play'),
  plus('plus'),
  parcelReturn('return'),
  ring('extra/ring'),
  search('extra/search'),
  send('extra/send'),
  set('set'),
  shield('extra/shield'),
  sliders('extra/sliders'),
  star('extra/star'),
  tag('extra/tag'),
  trash('extra/trash'),
  truck('extra/truck'),
  undo('extra/undo'),
  user('extra/user'),
  video('extra/video'),
  voice('voice'),
  wifiOff('wifi-off'),
  xCircle('x-circle'),

  // From the prototype's own set (`IC` in Main.dc.html), same grid and stroke: either absent from the design system, or drawn
  // differently (the prototype wins), as for `ai`, `book`, `box`, `chart`, `checkDouble`, `conversation`, `megaphone`,
  // `phoneMissed`, `photo`, `sliders` and `tag` above (and every other glyph the prototype draws: the whole `IC` table is used).
  sun('extra/sun'),
  bag('extra/bag'),
  grid('extra/grid'),
  playCircle('extra/play-circle'),
  lock('extra/lock'),
  coin('extra/coin'),
  reset('extra/reset'),
  doc('extra/doc'),
  minus('extra/minus'),
  skip('extra/skip'),
  gift('extra/gift'),
  trend('extra/trend'),
  whatsapp('extra/wa');

  const CodIcons(this.file, {this.directional = false});

  final String file;

  /// Mirrored in right-to-left layouts (chevrons, arrows). The prototype flips a few other glyphs on some screens only
  /// (the send plane of a compose field): those sites ask for it with `mirror`.
  final bool directional;

  String get asset => 'assets/icons/$file.svg';
}

/// Draws a design-system icon in the current text colour (or [color]); the SVG files use a fixed ink.
class CodIcon extends StatelessWidget {
  const CodIcon(this.icon, {super.key, this.size = CodSize.iconMd, this.color, this.semanticLabel, this.mirror = false});

  final CodIcons icon;
  final double size;
  final Color? color;
  final String? semanticLabel;

  /// Mirrored in right-to-left layouts even when the glyph is not directional by itself (`class="dir"` in the prototype).
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? context.cod.text;
    Widget svg = SvgPicture.asset(
      icon.asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
    if ((icon.directional || mirror) && Directionality.of(context) == TextDirection.rtl) {
      svg = Transform.flip(flipX: true, child: svg);
    }
    return svg;
  }
}
