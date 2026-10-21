import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/cod_tokens.dart';

/// The 73 icons of design-system/assets/Icones (24 px grid, 1.75 stroke), plus the few the prototype draws itself.
enum CodIcons {
  ai('ai'),
  alert('alert'),
  alertCircle('alert-circle'),
  arrowLeft('arrow-left', directional: true),
  ban('ban'),
  banknote('banknote'),
  bell('bell'),
  book('book'),
  boxOpen('box-open'),
  calendar('calendar'),
  calendarClock('calendar-clock'),
  catalog('catalog'),
  chart('chart'),
  check('check'),
  checkCircle('check-circle'),
  checkDouble('check-double'),
  chevronDown('chevron-down'),
  chevronLeft('chevron-left', directional: true),
  chevronRight('chevron-right', directional: true),
  city('city'),
  clock('clock'),
  close('close'),
  conversation('conversation'),
  copy('copy'),
  cost('cost'),
  download('download'),
  eye('eye'),
  filter('filter'),
  flask('flask'),
  globe('globe'),
  grip('grip'),
  hand('hand'),
  home('home'),
  hourglass('hourglass'),
  imageOff('image-off'),
  inbox('inbox'),
  info('info'),
  jewel('jewel'),
  layers('layers'),
  link('link'),
  logout('logout'),
  map('map'),
  megaphone('megaphone'),
  menu('menu'),
  moon('moon'),
  more('more'),
  order('order'),
  package('package'),
  packageCheck('package-check'),
  pause('pause'),
  pencil('pencil'),
  phone('phone'),
  phoneMissed('phone-missed'),
  photo('photo'),
  play('play'),
  plus('plus'),
  parcelReturn('return', directional: true),
  ring('ring'),
  search('search'),
  send('send', directional: true),
  set('set'),
  shield('shield'),
  sliders('sliders'),
  star('star'),
  tagOffer('tag-offer'),
  trash('trash'),
  truck('truck'),
  undo('undo', directional: true),
  user('user'),
  video('video'),
  voice('voice'),
  wifiOff('wifi-off'),
  xCircle('x-circle'),

  // Not in the design system: drawn from the prototype (`IC` in Main.dc.html), same grid and stroke.
  sun('extra/sun'),
  bag('extra/bag'),
  grid('extra/grid'),
  playCircle('extra/play-circle'),
  lock('extra/lock'),
  coin('extra/coin'),
  reset('extra/reset'),
  doc('extra/doc'),
  minus('extra/minus');

  const CodIcons(this.file, {this.directional = false});

  final String file;

  /// Mirrored in right-to-left layouts (chevrons, arrows, send, return, undo).
  final bool directional;

  String get asset => 'assets/icons/$file.svg';
}

/// Draws a design-system icon in the current text colour (or [color]); the SVG files use a fixed ink.
class CodIcon extends StatelessWidget {
  const CodIcon(this.icon, {super.key, this.size = CodSize.iconMd, this.color, this.semanticLabel});

  final CodIcons icon;
  final double size;
  final Color? color;
  final String? semanticLabel;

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
    if (icon.directional && Directionality.of(context) == TextDirection.rtl) {
      svg = Transform.flip(flipX: true, child: svg);
    }
    return svg;
  }
}
