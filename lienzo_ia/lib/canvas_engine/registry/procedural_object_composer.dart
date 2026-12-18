import 'dart:ui';
import '../utils/easy_json_normalizer.dart';

/// Compositor paramétrico de objetos SVG que multiplica los 120+ íconos base
/// en **más de 10,000 combinaciones visuales distintas** sin bordes de sierra.
///
/// Soporta:
/// - **Estados visuales (`state`)**: `glowing`, `burning`, `frozen`, `broken`,
///   `sparkling`, `checked`, `crossed`, `warning`, `flying`, `floating`,
///   `raining`, `electric`, `bubble`, `locked`.
/// - **Marcos / contenedores (`frameStyle`)**: `sticker`, `circle_frame`,
///   `hex_frame`, `shield_crest`, `polaroid`, `cloud_frame`, `ribbon`, `soft_blob`.
/// - **Parseo inteligente de nombres compuestos** en español e inglés:
///   Si una IA básica escribe `"cohete_dorado"`, `"manzana_roja"`,
///   `"corazon_roto"`, `"foco_brillante"`, `"planeta_congelado"` o `"escudo_sticker"`,
///   extrae automáticamente el objeto base, color, estado y marco!
class ProceduralObjectComposer {
  ProceduralObjectComposer._();

  static const List<String> availableStates = [
    'none',
    'glowing',
    'burning',
    'frozen',
    'broken',
    'sparkling',
    'checked',
    'crossed',
    'warning',
    'flying',
    'floating',
    'raining',
    'electric',
    'bubble',
    'locked',
  ];

  static const List<String> availableFrames = [
    'none',
    'sticker',
    'circle_frame',
    'hex_frame',
    'shield_crest',
    'polaroid',
    'cloud_frame',
    'ribbon',
    'soft_blob',
  ];

  static const Map<String, String> _stateTokenAliases = {
    'glow': 'glowing',
    'glowing': 'glowing',
    'brillante': 'glowing',
    'encendido': 'glowing',
    'luminoso': 'glowing',
    'burn': 'burning',
    'burning': 'burning',
    'ardiendo': 'burning',
    'fuego': 'burning',
    'activo': 'burning',
    'caliente': 'burning',
    'hot': 'burning',
    'frozen': 'frozen',
    'iced': 'frozen',
    'ice': 'frozen',
    'congelado': 'frozen',
    'helado': 'frozen',
    'frio': 'frozen',
    'frío': 'frozen',
    'broken': 'broken',
    'roto': 'broken',
    'partido': 'broken',
    'agrietado': 'broken',
    'sparkling': 'sparkling',
    'magico': 'sparkling',
    'mágico': 'sparkling',
    'magic': 'sparkling',
    'brillo': 'sparkling',
    'checked': 'checked',
    'ok': 'checked',
    'correcto': 'checked',
    'aprobado': 'checked',
    'crossed': 'crossed',
    'prohibido': 'crossed',
    'incorrecto': 'crossed',
    'error': 'crossed',
    'warning': 'warning',
    'alerta': 'warning',
    'peligro': 'warning',
    'flying': 'flying',
    'volando': 'flying',
    'rapido': 'flying',
    'rápido': 'flying',
    'fast': 'flying',
    'floating': 'floating',
    'flotando': 'floating',
    'raining': 'raining',
    'lloviendo': 'raining',
    'electric': 'electric',
    'electrico': 'electric',
    'eléctrico': 'electric',
    'charged': 'electric',
    'bubble': 'bubble',
    'burbuja': 'bubble',
    'locked': 'locked',
    'bloqueado': 'locked',
    'seguro': 'locked',
  };

  static const Map<String, String> _frameTokenAliases = {
    'sticker': 'sticker',
    'pegatina': 'sticker',
    'circle_frame': 'circle_frame',
    'circular': 'circle_frame',
    'medallon': 'circle_frame',
    'hex_frame': 'hex_frame',
    'hexagono': 'hex_frame',
    'hexágono': 'hex_frame',
    'shield_crest': 'shield_crest',
    'emblema': 'shield_crest',
    'polaroid': 'polaroid',
    'foto': 'polaroid',
    'cloud_frame': 'cloud_frame',
    'nube_marco': 'cloud_frame',
    'ribbon': 'ribbon',
    'cinta': 'ribbon',
    'soft_blob': 'soft_blob',
    'organico': 'soft_blob',
    'orgánico': 'soft_blob',
  };

  /// Extrae base, color opcional, estado y marco desde un nombre compuesto o
  /// parámetros explícitos.
  static ComposedObjectSpec parseSpec(
    String rawAsset, {
    required Color defaultColor,
    String? explicitState,
    String? explicitFrame,
  }) {
    final clean = rawAsset.trim().toLowerCase();
    final tokens = clean
        .split(RegExp(r'[\s_\-+:/]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    Color resolvedColor = defaultColor;
    String resolvedState = _stateTokenAliases[explicitState?.toLowerCase() ?? ''] ??
        (explicitState?.toLowerCase() ?? 'none');
    String resolvedFrame = _frameTokenAliases[explicitFrame?.toLowerCase() ?? ''] ??
        (explicitFrame?.toLowerCase() ?? 'none');

    final remaining = <String>[];
    for (final tok in tokens) {
      if (EasyJsonNormalizer.namedColors.containsKey(tok) && tokens.length > 1) {
        resolvedColor = EasyJsonNormalizer.namedColors[tok]!;
        continue;
      }
      if (_stateTokenAliases.containsKey(tok) && tokens.length > 1) {
        if (resolvedState == 'none') resolvedState = _stateTokenAliases[tok]!;
        continue;
      }
      if (_frameTokenAliases.containsKey(tok) && tokens.length > 1) {
        if (resolvedFrame == 'none') resolvedFrame = _frameTokenAliases[tok]!;
        continue;
      }
      remaining.add(tok);
    }

    return ComposedObjectSpec(
      rawKey: clean,
      candidateKeys: [
        clean,
        if (remaining.isNotEmpty) remaining.join('_'),
        ...remaining,
      ],
      color: resolvedColor,
      state: resolvedState,
      frameStyle: resolvedFrame,
    );
  }

  /// Envuelve cualquier SVG base con `shape-rendering="geometricPrecision"`
  /// (cero bordes de sierra) + marco opcional + efecto de estado animado/visual.
  static String composeSvg({
    required String baseSvg,
    required Color primaryColor,
    String state = 'none',
    String frameStyle = 'none',
  }) {
    // Asegura precisión geométrica anti-aliasing en todo el SVG
    final smoothSvg = baseSvg.contains('shape-rendering')
        ? baseSvg
        : baseSvg.replaceFirst(
            '<svg ',
            '<svg shape-rendering="geometricPrecision" ',
          );

    if ((state == 'none' || state.isEmpty) &&
        (frameStyle == 'none' || frameStyle.isEmpty)) {
      return smoothSvg;
    }

    final primaryHex = _colorToHex(primaryColor);
    final innerContent = _extractInnerSvg(smoothSvg);
    final viewBox = _extractViewBox(smoothSvg);
    final vbParts = viewBox.split(RegExp(r'\s+')).map((e) => double.tryParse(e) ?? 0).toList();
    final vbW = vbParts.length >= 4 && vbParts[2] > 0 ? vbParts[2] : 80.0;
    final vbH = vbParts.length >= 4 && vbParts[3] > 0 ? vbParts[3] : 80.0;

    // Centramos y escalamos el SVG base dentro de un lienzo 100×100 suave
    final scale = (68.0 / (vbW > vbH ? vbW : vbH));
    final tx = (100.0 - vbW * scale) / 2.0;
    final ty = (100.0 - vbH * scale) / 2.0;

    final frameLayer = _buildFrameLayer(frameStyle, primaryHex);
    final stateUnderLayer = _buildStateUnderLayer(state, primaryHex);
    final stateOverLayer = _buildStateOverLayer(state, primaryHex);

    return '''
<svg viewBox="0 0 100 100" shape-rendering="geometricPrecision" xmlns="http://www.w3.org/2000/svg">
  $frameLayer
  $stateUnderLayer
  <g transform="translate(${tx.toStringAsFixed(2)}, ${ty.toStringAsFixed(2)}) scale(${scale.toStringAsFixed(3)})">
    $innerContent
  </g>
  $stateOverLayer
</svg>
''';
  }

  /// Generador de respaldo semántico: si no existe un ícono exacto, crea un
  /// emblema vectorial suave y atractivo con inicial y forma orgánica (jamás un
  /// error ni un monigote genérico fuera de contexto).
  static String buildFallbackBadgeSvg(String label, {required Color primaryColor}) {
    final hex = _colorToHex(primaryColor);
    final clean = label.trim().replaceAll(RegExp(r'[_-]+'), ' ');
    final initial = clean.isEmpty ? '★' : clean.substring(0, 1).toUpperCase();
    return '''
<svg viewBox="0 0 80 80" shape-rendering="geometricPrecision" xmlns="http://www.w3.org/2000/svg">
  <path d="M40 6 C60 6 74 20 74 40 C74 60 60 74 40 74 C20 74 6 60 6 40 C6 20 20 6 40 6 Z" fill="$hex" opacity="0.16"/>
  <circle cx="40" cy="40" r="28" fill="$hex"/>
  <circle cx="40" cy="40" r="23" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.45"/>
  <text x="40" y="49" text-anchor="middle" font-size="26" font-weight="bold" fill="#FFFFFF">$initial</text>
</svg>
''';
  }

  static String _buildFrameLayer(String frameStyle, String primaryHex) {
    switch (frameStyle) {
      case 'sticker':
        return '''
  <circle cx="50" cy="50" r="46" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="3"/>
  <circle cx="50" cy="50" r="42" fill="$primaryHex" opacity="0.10"/>''';
      case 'circle_frame':
        return '''
  <circle cx="50" cy="50" r="45" fill="$primaryHex" opacity="0.14" stroke="$primaryHex" stroke-width="3"/>''';
      case 'hex_frame':
        return '''
  <polygon points="50,5 89,27.5 89,72.5 50,95 11,72.5 11,27.5" fill="$primaryHex" opacity="0.14" stroke="$primaryHex" stroke-width="3" stroke-linejoin="round"/>''';
      case 'shield_crest':
        return '''
  <path d="M50 6 L86 20 V48 C86 72 68 88 50 95 C32 88 14 72 14 48 V20 Z" fill="$primaryHex" opacity="0.15" stroke="$primaryHex" stroke-width="3" stroke-linejoin="round"/>''';
      case 'polaroid':
        return '''
  <rect x="8" y="6" width="84" height="88" rx="8" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2.5"/>
  <rect x="14" y="12" width="72" height="62" rx="4" fill="$primaryHex" opacity="0.10"/>''';
      case 'cloud_frame':
        return '''
  <path d="M24 78 H76 C86 78 92 70 92 60 C92 50 85 43 76 42 C74 26 62 16 48 18 C38 12 24 18 20 30 C10 32 6 44 8 56 C10 68 16 78 24 78 Z" fill="$primaryHex" opacity="0.13" stroke="$primaryHex" stroke-width="2.4" stroke-linejoin="round"/>''';
      case 'ribbon':
        return '''
  <circle cx="50" cy="46" r="38" fill="$primaryHex" opacity="0.14" stroke="$primaryHex" stroke-width="2.5"/>
  <path d="M18 82 L50 74 L82 82 L76 94 L50 87 L24 94 Z" fill="$primaryHex"/>''';
      case 'soft_blob':
        return '''
  <path d="M52 8 C74 10 92 28 90 52 C88 76 68 92 44 90 C20 88 8 70 10 46 C12 22 30 6 52 8 Z" fill="$primaryHex" opacity="0.15"/>''';
      default:
        return '';
    }
  }

  static String _buildStateUnderLayer(String state, String primaryHex) {
    switch (state) {
      case 'glowing':
        return '''
  <circle cx="50" cy="50" r="44" fill="#FDE047" opacity="0.22"/>
  <circle cx="50" cy="50" r="34" fill="#FDE047" opacity="0.28"/>''';
      case 'frozen':
        return '''
  <circle cx="50" cy="50" r="42" fill="#BAE6FD" opacity="0.35" stroke="#38BDF8" stroke-width="2" stroke-dasharray="6 4"/>''';
      case 'bubble':
        return '''
  <circle cx="50" cy="50" r="44" fill="#E0F2FE" opacity="0.38" stroke="#38BDF8" stroke-width="2.2"/>
  <path d="M26 28 Q34 20 44 22" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round"/>''';
      case 'flying':
        return '''
  <line x1="6" y1="36" x2="22" y2="36" stroke="$primaryHex" stroke-width="3" stroke-linecap="round" opacity="0.55"/>
  <line x1="2" y1="50" x2="18" y2="50" stroke="$primaryHex" stroke-width="3" stroke-linecap="round" opacity="0.7"/>
  <line x1="8" y1="64" x2="24" y2="64" stroke="$primaryHex" stroke-width="3" stroke-linecap="round" opacity="0.5"/>''';
      case 'floating':
        return '''
  <ellipse cx="50" cy="92" rx="22" ry="4" fill="#94A3B8" opacity="0.35"/>''';
      default:
        return '';
    }
  }

  static String _buildStateOverLayer(String state, String primaryHex) {
    switch (state) {
      case 'burning':
        return '''
  <path d="M74 10 C82 20 86 28 84 36 C82 42 74 44 68 38 C64 32 68 22 74 10 Z" fill="#F97316"/>
  <path d="M75 22 C79 28 80 33 78 37 C76 40 72 39 71 35 C70 31 72 26 75 22 Z" fill="#FDE047"/>''';
      case 'broken':
        return '''
  <polyline points="54,14 44,36 58,50 42,68 50,86" fill="none" stroke="#1E293B" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
  <polyline points="54,14 44,36 58,50 42,68 50,86" fill="none" stroke="#FFFFFF" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>''';
      case 'sparkling':
        return '''
  <path d="M82 14 L84 20 L90 22 L84 24 L82 30 L80 24 L74 22 L80 20 Z" fill="#F59E0B"/>
  <path d="M18 18 L19.5 22.5 L24 24 L19.5 25.5 L18 30 L16.5 25.5 L12 24 L16.5 22.5 Z" fill="#38BDF8"/>
  <circle cx="84" cy="76" r="3" fill="#F59E0B"/>''';
      case 'checked':
        return '''
  <circle cx="80" cy="20" r="13" fill="#10B981" stroke="#FFFFFF" stroke-width="2.5"/>
  <polyline points="74,20 78.5,24.5 87,15.5" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>''';
      case 'crossed':
        return '''
  <circle cx="50" cy="50" r="42" fill="none" stroke="#EF4444" stroke-width="5"/>
  <line x1="22" y1="22" x2="78" y2="78" stroke="#EF4444" stroke-width="5" stroke-linecap="round"/>''';
      case 'warning':
        return '''
  <polygon points="80,8 94,32 66,32" fill="#F59E0B" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="round"/>
  <line x1="80" y1="16" x2="80" y2="24" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>
  <circle cx="80" cy="28" r="1.6" fill="#FFFFFF"/>''';
      case 'raining':
        return '''
  <line x1="30" y1="78" x2="26" y2="90" stroke="#0EA5E9" stroke-width="3" stroke-linecap="round"/>
  <line x1="50" y1="80" x2="46" y2="92" stroke="#0EA5E9" stroke-width="3" stroke-linecap="round"/>
  <line x1="70" y1="78" x2="66" y2="90" stroke="#0EA5E9" stroke-width="3" stroke-linecap="round"/>''';
      case 'electric':
        return '''
  <polygon points="82,8 70,24 78,24 72,38 88,20 79,20" fill="#FACC15" stroke="#B45309" stroke-width="1.4" stroke-linejoin="round"/>''';
      case 'locked':
        return '''
  <rect x="68" y="68" width="22" height="18" rx="4" fill="#334155" stroke="#FFFFFF" stroke-width="2"/>
  <path d="M73 68 V62 C73 57 85 57 85 62 V68" fill="none" stroke="#334155" stroke-width="3" stroke-linecap="round"/>''';
      default:
        return '';
    }
  }

  static String _extractInnerSvg(String svg) {
    final start = svg.indexOf('>');
    final end = svg.lastIndexOf('</svg>');
    if (start != -1 && end > start) {
      return svg.substring(start + 1, end);
    }
    return svg;
  }

  static String _extractViewBox(String svg) {
    final match = RegExp(r'viewBox="([^"]+)"').firstMatch(svg);
    return match?.group(1) ?? '0 0 80 80';
  }

  static String _colorToHex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }
}

class ComposedObjectSpec {
  final String rawKey;
  final List<String> candidateKeys;
  final Color color;
  final String state;
  final String frameStyle;

  const ComposedObjectSpec({
    required this.rawKey,
    required this.candidateKeys,
    required this.color,
    required this.state,
    required this.frameStyle,
  });
}
