/// Desenhos dos personagens, em um pedaço pequeno de SVG, numa caixa de
/// 120×160 com o pé em (60, 141). Quem lê é FigurePainter.
///
/// As cores com @ dependem de quem joga: @c é a cor do jogador, @l a mais
/// clara e @d a mais escura; @G, @W, @S, @Y e @M são degradês (cor do
/// jogador, branco, pele, amarelo e metal).
library;

/// Cada desenho: um personagem, outra pose dele ou algo que ele usa.
enum Figure {
  frog(_frog),
  frogOpen(_frogOpen),
  frogPuffed(_frogPuffed),
  dragon(_dragon),
  dragonFire(_dragonFire),
  wizard(_wizard),
  astronaut(_astronaut),
  rocket(_rocket, pedestal: false),
  ninja(_ninja),
  alien(_alien),
  saucer(_saucer, pedestal: false),
  robot(_robot),
  octopus(_octopus),
  cannon(_cannon, pedestal: false);

  const Figure(this.svg, {this.pedestal = true});

  final String svg;

  /// Fica em cima do pedestal da cor do jogador.
  final bool pedestal;

  /// Está no ar ou cuida da própria sombra.
  bool get floats => !pedestal;
}

const figurePedestal = '''
<path d="M24 137v6a36 11 0 0 0 72 0v-6z" fill="@d"/>
<ellipse cx="60" cy="137" rx="36" ry="11" fill="@G"/>
<ellipse cx="60" cy="137" rx="29" ry="7.5" fill="@d" opacity="0.35"/>
''';

const _frog = '''
<path d="M26 132Q4 130 12 112Q18 100 34 108ZM94 132Q116 130 108 112Q102 100 86 108Z" fill="@c"/>
<ellipse cx="60" cy="112" rx="34" ry="28" fill="@G"/>
<ellipse cx="60" cy="120" rx="23" ry="19" fill="#FFF6D8"/>
<path d="M34 118q-4 12-10 18M86 118q4 12 10 18" stroke="@c" stroke-width="9" stroke-linecap="round"/>
<path d="M14 138q8-6 20 0M86 138q8-6 20 0" stroke="@d" stroke-width="5" stroke-linecap="round" fill="none"/>
<circle cx="34" cy="44" r="18" fill="@G"/>
<circle cx="86" cy="44" r="18" fill="@G"/>
<path d="M60 46C22 46 8 66 12 82Q18 106 60 106T108 82C112 66 98 46 60 46Z" fill="@G"/>
<circle cx="34" cy="42" r="12.5" fill="#fff"/>
<circle cx="86" cy="42" r="12.5" fill="#fff"/>
<circle cx="37" cy="44" r="7.5" fill="#231B33"/>
<circle cx="83" cy="44" r="7.5" fill="#231B33"/>
<circle cx="34" cy="40.5" r="2.8" fill="#fff"/>
<circle cx="80" cy="40.5" r="2.8" fill="#fff"/>
<path d="M16 74Q60 66 104 74Q104 102 60 102T16 74Z" fill="#4A1230"/>
<path d="M42 96Q50 82 62 84Q80 84 78 98Q80 112 90 118Q98 122 96 128Q86 134 76 122Q68 112 62 101Q50 102 42 96Z" fill="#FF6F86"/>
<path d="M62 90q8 6 10 18" stroke="#D94A66" stroke-width="2.4" fill="none" stroke-linecap="round"/>
<circle cx="53" cy="58" r="1.9" fill="@d"/>
<circle cx="67" cy="58" r="1.9" fill="@d"/>
<g fill="@d" opacity="0.35">
<circle cx="20" cy="64" r="3.5"/>
<circle cx="101" cy="64" r="3"/>
<circle cx="60" cy="50" r="2.5"/>
</g>
''';

const _frogOpen = '''
<path d="M26 132Q4 130 12 112Q18 100 34 108ZM94 132Q116 130 108 112Q102 100 86 108Z" fill="@c"/>
<ellipse cx="60" cy="112" rx="34" ry="28" fill="@G"/>
<ellipse cx="60" cy="120" rx="23" ry="19" fill="#FFF6D8"/>
<path d="M34 118q-4 12-10 18M86 118q4 12 10 18" stroke="@c" stroke-width="9" stroke-linecap="round"/>
<path d="M14 138q8-6 20 0M86 138q8-6 20 0" stroke="@d" stroke-width="5" stroke-linecap="round" fill="none"/>
<circle cx="34" cy="44" r="18" fill="@G"/>
<circle cx="86" cy="44" r="18" fill="@G"/>
<path d="M60 46C22 46 8 66 12 82Q18 106 60 106T108 82C112 66 98 46 60 46Z" fill="@G"/>
<circle cx="34" cy="42" r="12.5" fill="#fff"/>
<circle cx="86" cy="42" r="12.5" fill="#fff"/>
<circle cx="37" cy="44" r="7.5" fill="#231B33"/>
<circle cx="83" cy="44" r="7.5" fill="#231B33"/>
<circle cx="34" cy="40.5" r="2.8" fill="#fff"/>
<circle cx="80" cy="40.5" r="2.8" fill="#fff"/>
<path d="M16 74Q60 66 104 74Q104 102 60 102T16 74Z" fill="#4A1230"/>
<path d="M36 96Q60 82 84 96Q74 102 60 102T36 96Z" fill="#FF6F86"/>
<circle cx="53" cy="58" r="1.9" fill="@d"/>
<circle cx="67" cy="58" r="1.9" fill="@d"/>
<g fill="@d" opacity="0.35">
<circle cx="20" cy="64" r="3.5"/>
<circle cx="101" cy="64" r="3"/>
<circle cx="60" cy="50" r="2.5"/>
</g>
''';

const _frogPuffed = '''
<path d="M26 132Q4 130 12 112Q18 100 34 108ZM94 132Q116 130 108 112Q102 100 86 108Z" fill="@c"/>
<ellipse cx="60" cy="112" rx="34" ry="28" fill="@G"/>
<ellipse cx="60" cy="120" rx="23" ry="19" fill="#FFF6D8"/>
<path d="M34 118q-4 12-10 18M86 118q4 12 10 18" stroke="@c" stroke-width="9" stroke-linecap="round"/>
<path d="M14 138q8-6 20 0M86 138q8-6 20 0" stroke="@d" stroke-width="5" stroke-linecap="round" fill="none"/>
<circle cx="34" cy="44" r="18" fill="@G"/>
<circle cx="86" cy="44" r="18" fill="@G"/>
<path d="M60 46C22 46 8 66 12 82Q18 106 60 106T108 82C112 66 98 46 60 46Z" fill="@G"/>
<circle cx="34" cy="42" r="12.5" fill="#fff"/>
<circle cx="86" cy="42" r="12.5" fill="#fff"/>
<circle cx="37" cy="44" r="7.5" fill="#231B33"/>
<circle cx="83" cy="44" r="7.5" fill="#231B33"/>
<circle cx="34" cy="40.5" r="2.8" fill="#fff"/>
<circle cx="80" cy="40.5" r="2.8" fill="#fff"/>
<ellipse cx="14" cy="86" rx="13" ry="15" fill="@G"/>
<ellipse cx="106" cy="86" rx="13" ry="15" fill="@G"/>
<path d="M18 82Q60 98 102 82" stroke="@d" stroke-width="4" fill="none" stroke-linecap="round"/>
<circle cx="53" cy="58" r="1.9" fill="@d"/>
<circle cx="67" cy="58" r="1.9" fill="@d"/>
<g fill="@d" opacity="0.35">
<circle cx="20" cy="64" r="3.5"/>
<circle cx="101" cy="64" r="3"/>
<circle cx="60" cy="50" r="2.5"/>
</g>
''';

const _dragon = '''
<path d="M34 92Q12 70 12 96q7-2 9 5q7-3 13 3zM86 92q22-22 22 4q-7-2-9 5q-7-3-13 3z" fill="@l" stroke="@d" stroke-width="2" stroke-linejoin="round"/>
<ellipse cx="60" cy="108" rx="29" ry="24" fill="@G"/>
<ellipse cx="60" cy="112" rx="18" ry="18" fill="#FFF3D6"/>
<path d="M27 104l8 9l8-10l8 10l9-10l9 10l8-10l8 10l8-9q5 34-33 35q-38-1-33-35z" fill="#FFF8E8" stroke="#D9C8A4" stroke-width="2" stroke-linejoin="round"/>
<g fill="@c" opacity="0.55">
<circle cx="44" cy="126" r="4"/>
<circle cx="74" cy="124" r="5"/>
<circle cx="60" cy="133" r="3"/>
</g>
<path d="M38 34q-10-4-12-16q12 2 19 10zM82 34q10-4 12-16q-12 2-19 10z" fill="#FFE3A3" stroke="@d" stroke-width="1.6" stroke-linejoin="round"/>
<path d="M50 24q2-9 10-14q8 5 10 14z" fill="@d"/>
<path d="M60 18C28 18 18 42 20 60C22 82 40 92 60 92S98 82 100 60C102 42 92 18 60 18Z" fill="@G"/>
<ellipse cx="60" cy="77" rx="19" ry="11" fill="@l"/>
<circle cx="54" cy="73" r="1.9" fill="@d"/>
<circle cx="66" cy="73" r="1.9" fill="@d"/>
<path d="M52 80q8 6 16 0" fill="none" stroke="#231B33" stroke-width="2.4" stroke-linecap="round"/>
<g>
<ellipse cx="39" cy="57" rx="10.5" ry="13" fill="#231B33"/>
<ellipse cx="81" cy="57" rx="10.5" ry="13" fill="#231B33"/>
<circle cx="36" cy="51" r="4.5" fill="#fff"/>
<circle cx="78" cy="51" r="4.5" fill="#fff"/>
<circle cx="43" cy="63" r="2.3" fill="#fff" opacity="0.85"/>
<circle cx="85" cy="63" r="2.3" fill="#fff" opacity="0.85"/>
</g>
<ellipse cx="28" cy="74" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<ellipse cx="92" cy="74" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<path d="M36 28q10-6 22-6" stroke="#fff" stroke-width="4" opacity="0.45" fill="none" stroke-linecap="round"/>
''';

const _dragonFire = '''
<path d="M34 92Q12 70 12 96q7-2 9 5q7-3 13 3zM86 92q22-22 22 4q-7-2-9 5q-7-3-13 3z" fill="@l" stroke="@d" stroke-width="2" stroke-linejoin="round"/>
<ellipse cx="60" cy="108" rx="29" ry="24" fill="@G"/>
<ellipse cx="60" cy="112" rx="18" ry="18" fill="#FFF3D6"/>
<path d="M27 104l8 9l8-10l8 10l9-10l9 10l8-10l8 10l8-9q5 34-33 35q-38-1-33-35z" fill="#FFF8E8" stroke="#D9C8A4" stroke-width="2" stroke-linejoin="round"/>
<g fill="@c" opacity="0.55">
<circle cx="44" cy="126" r="4"/>
<circle cx="74" cy="124" r="5"/>
<circle cx="60" cy="133" r="3"/>
</g>
<path d="M38 34q-10-4-12-16q12 2 19 10zM82 34q10-4 12-16q-12 2-19 10z" fill="#FFE3A3" stroke="@d" stroke-width="1.6" stroke-linejoin="round"/>
<path d="M50 24q2-9 10-14q8 5 10 14z" fill="@d"/>
<path d="M60 18C28 18 18 42 20 60C22 82 40 92 60 92S98 82 100 60C102 42 92 18 60 18Z" fill="@G"/>
<ellipse cx="60" cy="77" rx="19" ry="11" fill="@l"/>
<circle cx="54" cy="73" r="1.9" fill="@d"/>
<circle cx="66" cy="73" r="1.9" fill="@d"/>
<ellipse cx="60" cy="82" rx="8" ry="7" fill="#4A1230"/>
<ellipse cx="60" cy="85" rx="5" ry="3" fill="#FF8A2B"/>
<g>
<ellipse cx="39" cy="57" rx="10.5" ry="13" fill="#231B33"/>
<ellipse cx="81" cy="57" rx="10.5" ry="13" fill="#231B33"/>
<circle cx="36" cy="51" r="4.5" fill="#fff"/>
<circle cx="78" cy="51" r="4.5" fill="#fff"/>
<circle cx="43" cy="63" r="2.3" fill="#fff" opacity="0.85"/>
<circle cx="85" cy="63" r="2.3" fill="#fff" opacity="0.85"/>
</g>
<ellipse cx="28" cy="74" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<ellipse cx="92" cy="74" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<path d="M36 28q10-6 22-6" stroke="#fff" stroke-width="4" opacity="0.45" fill="none" stroke-linecap="round"/>
''';

const _wizard = '''
<path d="M97 58q4 40 1 80" stroke="#7A4B27" stroke-width="5" fill="none" stroke-linecap="round"/>
<circle cx="97" cy="50" r="15" fill="#8DF3FF" opacity="0.45" filter="blur"/>
<circle cx="97" cy="50" r="9" fill="#7BE7FF"/>
<circle cx="94" cy="47" r="3" fill="#fff"/>
<path d="M60 78C38 80 30 112 27 135q33 12 66 0C90 112 82 80 60 78Z" fill="@G"/>
<path d="M27 135q33 12 66 0l-1-7q-32 11-64 0z" fill="#FFD35C"/>
<path d="M78 90q14 4 19 14l-6 9q-10-2-16-8z" fill="@G" stroke="@d" stroke-width="1"/>
<circle cx="96" cy="107" r="6" fill="@S"/>
<circle cx="60" cy="70" r="22" fill="@S"/>
<path d="M38 74q2 38 22 46q20-8 22-46q-8 8-14 5q-8-5-16 0q-6 3-14-5Z" fill="@W"/>
<path d="M52 88q2 14 7 22M67 88q0 10-4 18" stroke="#C3CADC" stroke-width="2" fill="none" stroke-linecap="round"/>
<ellipse cx="51" cy="69" rx="4" ry="5" fill="#231B33"/>
<circle cx="49.8" cy="67.2" r="1.52" fill="#fff"/>
<ellipse cx="69" cy="69" rx="4" ry="5" fill="#231B33"/>
<circle cx="67.8" cy="67.2" r="1.52" fill="#fff"/>
<ellipse cx="60" cy="76" rx="5" ry="4" fill="#EFA982"/>
<path d="M33 54C46 36 46 20 70 6c10-3 18 4 15 11c-3-4-8-3-10 1c-3 8 6 24 12 36Z" fill="@G"/>
<ellipse cx="60" cy="55" rx="37" ry="8.5" fill="@d"/>
<path d="M34 52q26 10 53 0l-4-8q-22 8-45 0z" fill="#FFD35C"/>
<ellipse cx="60" cy="54" rx="36" ry="7" fill="none" stroke="@l" stroke-width="2" opacity="0.7"/>
<path fill="#FFE27A" d="M62 23L64.1 28.1L69.6 28.5L65.4 32.1L66.7 37.5L62 34.6L57.3 37.5L58.6 32.1L54.4 28.5L59.9 28.1Z"/>
''';

const _astronaut = '''
<rect x="28" y="78" width="64" height="44" rx="12" fill="@G"/>
<ellipse cx="47" cy="131" rx="13" ry="8" fill="@c"/>
<ellipse cx="73" cy="131" rx="13" ry="8" fill="@c"/>
<path d="M37 90q23-14 46 0l3 32q-26 12-52 0z" fill="@W"/>
<path d="M38 90q-13 6-13 22" stroke="#DDE2EE" stroke-width="12" stroke-linecap="round" fill="none"/>
<path d="M82 90q14-2 16-18" stroke="#DDE2EE" stroke-width="12" stroke-linecap="round" fill="none"/>
<circle cx="25" cy="115" r="7.5" fill="@c"/>
<circle cx="98" cy="68" r="7.5" fill="@c"/>
<rect x="47" y="100" width="26" height="14" rx="4" fill="#5A6580"/>
<circle cx="54" cy="107" r="3" fill="#FF6A6A"/>
<circle cx="62" cy="107" r="3" fill="#FFD35C"/>
<path d="M34 120q26 12 52 0" stroke="@c" stroke-width="4" fill="none"/>
<circle cx="60" cy="56" r="35" fill="@W"/>
<path d="M27 50a34 34 0 0 1 66 0" stroke="@c" stroke-width="5" fill="none"/>
<rect x="33" y="38" width="54" height="42" rx="20" fill="#1B2550"/>
<rect x="33" y="38" width="54" height="42" rx="20" fill="none" stroke="@c" stroke-width="4"/>
<ellipse cx="51" cy="60" rx="4.5" ry="6" fill="#8DF3FF"/>
<ellipse cx="69" cy="60" rx="4.5" ry="6" fill="#8DF3FF"/>
<path d="M54 70q6 5 12 0" stroke="#8DF3FF" stroke-width="2.4" fill="none" stroke-linecap="round"/>
<path d="M42 48q8-6 18-5" stroke="#fff" stroke-width="4" opacity="0.65" fill="none" stroke-linecap="round"/>
''';

const _rocket = '''
<path d="M36 104L16 134L40 128ZM84 104L104 134L80 128Z" fill="@d"/>
<path d="M60 4C34 28 32 80 38 130H82C88 80 86 28 60 4Z" fill="@W"/>
<path d="M60 4C48 15 41 32 37.5 50H82.5C79 32 72 15 60 4Z" fill="@G"/>
<path d="M36 114h48l-2 16H38z" fill="@G"/>
<circle cx="60" cy="76" r="17" fill="@c"/>
<circle cx="60" cy="76" r="12" fill="#1B2550"/>
<path d="M52 72q4-7 11-6" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round"/>
<path d="M46 130h28l-4 9H50z" fill="#5A6580"/>
''';

const _ninja = '''
<path d="M84 122q24-2 18-28q-2-8 4-10" stroke="#3A3650" stroke-width="8" fill="none" stroke-linecap="round"/>
<path d="M92 74L26 132" stroke="#5A6580" stroke-width="0"/>
<path d="M86 88l18-26" stroke="#2A2438" stroke-width="6" stroke-linecap="round"/>
<path d="M82 87l12 9" stroke="#FFC83D" stroke-width="5" stroke-linecap="round"/>
<path d="M60 78C38 80 33 112 33 134q27 10 54 0C87 112 82 80 60 78Z" fill="#3A3650"/>
<path d="M34 112q26 10 52 0l1 10q-27 10-54 0z" fill="@G"/>
<path d="M44 118l-9 16l9 1l6-15z" fill="@c"/>
<path d="M50 82l10 14l10-14" stroke="@l" stroke-width="4" fill="none"/>
<path d="M27 44L25 12L49 26ZM93 44L95 12L71 26Z" fill="#3A3650"/>
<path d="M31 34L30 20L42 28ZM89 34L90 20L78 28Z" fill="#FF9DAA"/>
<ellipse cx="60" cy="54" rx="37" ry="32" fill="#4A4563"/>
<path d="M26 48q34-10 68 0q3 12-3 20q-31 8-62 0q-6-8-3-20Z" fill="#FFE3C4"/>
<path d="M25 47Q26 34 34 30Q60 20 86 30Q94 34 95 47Q60 36 25 47Z" fill="@G"/>
<path d="M93 40l16-6l-4 10l8 6l-18-1z" fill="@c"/>
<path fill="#FFE27A" d="M60 28L61.6 31.8L65.7 32.1L62.6 34.8L63.5 38.9L60 36.7L56.5 38.9L57.4 34.8L54.3 32.1L58.4 31.8Z"/>
<ellipse cx="46" cy="57" rx="6" ry="7.5" fill="#231B33"/>
<circle cx="44.2" cy="54.3" r="2.28" fill="#fff"/>
<ellipse cx="74" cy="57" rx="6" ry="7.5" fill="#231B33"/>
<circle cx="72.2" cy="54.3" r="2.28" fill="#fff"/>
<path d="M38 48l14 4M82 48l-14 4" stroke="#231B33" stroke-width="3" stroke-linecap="round"/>
<path d="M57 63h6l-3 3.5z" fill="#FF7A8E"/>
''';

const _alien = '''
<path d="M42 108L30 137q30 9 60 0L78 108Z" fill="#B9FFE5" opacity="0.6"/>
<path d="M48 34Q40 22 34 18M72 34Q80 22 86 18" stroke="@d" stroke-width="4" fill="none" stroke-linecap="round"/>
<circle cx="33" cy="17" r="6" fill="@Y"/>
<circle cx="87" cy="17" r="6" fill="@Y"/>
<path d="M60 28C36 28 30 48 38 64Q46 84 60 84T82 64C90 48 84 28 60 28Z" fill="@G"/>
<ellipse cx="48" cy="54" rx="8" ry="11" fill="#231B33" transform="rotate(-18 48 54)"/>
<ellipse cx="72" cy="54" rx="8" ry="11" fill="#231B33" transform="rotate(18 72 54)"/>
<circle cx="46" cy="49" r="3" fill="#fff"/>
<circle cx="70" cy="49" r="3" fill="#fff"/>
<path d="M55 70q5 5.5 10 0" fill="none" stroke="#231B33" stroke-width="2.4" stroke-linecap="round"/>
<path d="M24 88C22 44 38 24 60 24S98 44 96 88Z" fill="#CFF4FF" opacity="0.28" stroke="#fff" stroke-width="2.5"/>
<path d="M33 72q-1-22 12-35" stroke="#fff" stroke-width="5" opacity="0.8" fill="none" stroke-linecap="round"/>
<path d="M34 102q26 20 52 0z" fill="#5A6580"/>
<ellipse cx="60" cy="93" rx="54" ry="17" fill="@M"/>
<ellipse cx="60" cy="88" rx="42" ry="11" fill="@G"/>
<path d="M22 86q38 16 76 0" stroke="@l" stroke-width="2" fill="none"/>
<g fill="#FFE27A">
<circle cx="17" cy="96" r="4"/>
<circle cx="37" cy="104" r="4"/>
<circle cx="60" cy="106.5" r="4"/>
<circle cx="83" cy="104" r="4"/>
<circle cx="103" cy="96" r="4"/>
</g>
''';

const _saucer = '''
<path d="M48 34Q40 22 34 18M72 34Q80 22 86 18" stroke="@d" stroke-width="4" fill="none" stroke-linecap="round"/>
<circle cx="33" cy="17" r="6" fill="@Y"/>
<circle cx="87" cy="17" r="6" fill="@Y"/>
<path d="M60 28C36 28 30 48 38 64Q46 84 60 84T82 64C90 48 84 28 60 28Z" fill="@G"/>
<ellipse cx="48" cy="54" rx="8" ry="11" fill="#231B33" transform="rotate(-18 48 54)"/>
<ellipse cx="72" cy="54" rx="8" ry="11" fill="#231B33" transform="rotate(18 72 54)"/>
<circle cx="46" cy="49" r="3" fill="#fff"/>
<circle cx="70" cy="49" r="3" fill="#fff"/>
<path d="M55 70q5 5.5 10 0" fill="none" stroke="#231B33" stroke-width="2.4" stroke-linecap="round"/>
<path d="M24 88C22 44 38 24 60 24S98 44 96 88Z" fill="#CFF4FF" opacity="0.28" stroke="#fff" stroke-width="2.5"/>
<path d="M33 72q-1-22 12-35" stroke="#fff" stroke-width="5" opacity="0.8" fill="none" stroke-linecap="round"/>
<path d="M34 102q26 20 52 0z" fill="#5A6580"/>
<ellipse cx="60" cy="93" rx="54" ry="17" fill="@M"/>
<ellipse cx="60" cy="88" rx="42" ry="11" fill="@G"/>
<path d="M22 86q38 16 76 0" stroke="@l" stroke-width="2" fill="none"/>
<g fill="#FFE27A">
<circle cx="17" cy="96" r="4"/>
<circle cx="37" cy="104" r="4"/>
<circle cx="60" cy="106.5" r="4"/>
<circle cx="83" cy="104" r="4"/>
<circle cx="103" cy="96" r="4"/>
</g>
''';

const _robot = '''
<path d="M60 26V12" stroke="#6F7A92" stroke-width="4"/>
<circle cx="60" cy="11" r="7" fill="@Y"/>
<rect x="42" y="118" width="13" height="18" rx="4" fill="@M"/>
<rect x="65" y="118" width="13" height="18" rx="4" fill="@M"/>
<path d="M32 96q-12 6-10 20M88 96q12 6 10 20" stroke="#8791A8" stroke-width="7" fill="none" stroke-linecap="round"/>
<path d="M15 114a7 7 0 1 0 14 0M91 114a7 7 0 1 0 14 0" stroke="#5A6580" stroke-width="5" fill="none"/>
<rect x="33" y="82" width="54" height="42" rx="12" fill="@G"/>
<rect x="44" y="93" width="32" height="20" rx="5" fill="#F5F7FC"/>
<path d="M48 103h6l3-6l5 12l3-6h7" stroke="@c" stroke-width="2.5" fill="none" stroke-linejoin="round"/>
<rect x="16" y="46" width="12" height="20" rx="5" fill="@M"/>
<rect x="92" y="46" width="12" height="20" rx="5" fill="@M"/>
<rect x="23" y="26" width="74" height="55" rx="17" fill="@G"/>
<rect x="31" y="35" width="58" height="37" rx="12" fill="#152038"/>
<rect x="42" y="45" width="9" height="13" rx="4.5" fill="#7CFFCB"/>
<rect x="69" y="45" width="9" height="13" rx="4.5" fill="#7CFFCB"/>
<path d="M52 62q8 6 16 0" stroke="#7CFFCB" stroke-width="3" fill="none" stroke-linecap="round"/>
<ellipse cx="36" cy="31" rx="9" ry="2.6" fill="#fff" opacity="0.5" transform="rotate(-6 36 31)"/>
''';

const _octopus = '''
<path d="M34 104Q12 108 14 126q2 10 12 6M86 104q22 4 20 22q-2 10-12 6" stroke="@c" stroke-width="12" fill="none" stroke-linecap="round"/>
<path d="M44 110q-4 18-12 24M60 112v24M76 110q4 18 12 24" stroke="@c" stroke-width="14" fill="none" stroke-linecap="round"/>
<g fill="@l">
<circle cx="16" cy="122" r="2.5"/>
<circle cx="104" cy="122" r="2.5"/>
<circle cx="60" cy="124" r="3"/>
<circle cx="60" cy="134" r="2.5"/>
<circle cx="37" cy="128" r="2.5"/>
<circle cx="83" cy="128" r="2.5"/>
</g>
<path d="M60 26C28 26 20 54 24 76C26 96 38 116 60 116S94 96 96 76C100 54 92 26 60 26Z" fill="@G"/>
<circle cx="76" cy="76" r="12" fill="#fff" stroke="@d" stroke-width="1.5"/>
<ellipse cx="75" cy="77" rx="6" ry="7.5" fill="#231B33"/>
<circle cx="73.2" cy="74.3" r="2.28" fill="#fff"/>
<circle cx="44" cy="76" r="12" fill="#231B33"/>
<path d="M24 58L97 66" stroke="#231B33" stroke-width="3"/>
<ellipse cx="33" cy="93" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<ellipse cx="87" cy="93" rx="4.5" ry="2.8" fill="#FF6F7D" opacity="0.55"/>
<path d="M50 96q10 11 20 0" fill="none" stroke="#231B33" stroke-width="3" stroke-linecap="round"/>
<path d="M14 48Q22 40 30 40Q36 12 60 12T90 40Q98 40 106 48Q60 66 14 48Z" fill="#2A2438"/>
<path d="M14 48Q60 66 106 48" stroke="#FFC83D" stroke-width="3.5" fill="none"/>
<circle cx="60" cy="32" r="8" fill="#fff"/>
<circle cx="57" cy="31" r="2.2" fill="#231B33"/>
<circle cx="63" cy="31" r="2.2" fill="#231B33"/>
<rect x="56" y="37" width="8" height="5" rx="1.5" fill="#fff"/>
<path d="M46 43l28-5M46 38l28 5" stroke="#fff" stroke-width="2.6" stroke-linecap="round" opacity="0.9"/>
''';

const _cannon = '''
<g transform="rotate(-34 60 112)">
<path d="M38 122L42 48H78L82 122Q60 142 38 122Z" fill="@M"/>
<path d="M38 122L42 48H78L82 122Q60 142 38 122Z" fill="#231B33" opacity="0.72"/>
<rect x="37" y="42" width="46" height="13" rx="6" fill="#FFC83D"/>
<rect x="38" y="92" width="44" height="7" rx="3" fill="#FFC83D"/>
<path d="M48 60l-2 28" stroke="#fff" stroke-width="5" opacity="0.35" stroke-linecap="round"/>
</g>
<circle cx="62" cy="128" r="19" fill="#7A4B27"/>
<circle cx="62" cy="128" r="13" fill="#A86B3B"/>
<path d="M62 112v32M46 128h32M51 117l22 22M73 117l-22 22" stroke="#7A4B27" stroke-width="4"/>
<circle cx="62" cy="128" r="5" fill="#FFC83D"/>
''';
