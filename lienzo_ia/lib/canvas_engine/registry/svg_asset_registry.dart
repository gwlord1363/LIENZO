import 'dart:ui';
import 'procedural_object_composer.dart';

/// Catálogo integrado de **125+ ilustraciones SVG base** estilo flat/vectorial
/// suave (`shape-rendering="geometricPrecision"`) combinado con
/// [ProceduralObjectComposer] para formar **más de 10,000 objetos distintos**
/// (estados, marcos, colores y nombres compuestos en español/inglés).
class SvgAssetRegistry {
  /// Número real de combinaciones base × estados × marcos disponibles.
  static int get totalComposableCombinations =>
      availableAssets.length *
      ProceduralObjectComposer.availableStates.length *
      ProceduralObjectComposer.availableFrames.length;

  static const List<String> availableAssets = [
    // Personas, lugares y entorno
    'person',
    'student',
    'house',
    'school',
    'hospital',
    'castle',
    'pyramid',
    'bridge',
    'factory',
    'lighthouse',
    'tent',
    'city',
    'tower',
    'tree',
    'flower',
    'cactus',
    'leaf',
    'mushroom',
    'sun',
    'moon',
    'cloud',
    'rainbow',
    'rain',
    'snow',
    'lightning',
    'mountain',
    'volcano',
    'island',
    'ocean',
    'globe',
    'map',
    // Animales y biología
    'cat',
    'dog',
    'bird',
    'fish',
    'butterfly',
    'bee',
    'owl',
    'whale',
    'dinosaur',
    'cell',
    'bacteria',
    'lungs',
    'eye',
    'seed',
    // Comida y vida cotidiana
    'apple',
    'banana',
    'pizza',
    'bread',
    'coffee',
    'water_drop',
    'cake',
    'carrot',
    'egg',
    // Aula, pedagogía, lenguaje y psicología
    'book',
    'chalkboard',
    'pencil',
    'lightbulb',
    'brain',
    'puzzle',
    'heart',
    'target',
    'trophy',
    'medal',
    'star',
    'laptop',
    'phone',
    'tablet',
    'camera',
    'microphone',
    'headphones',
    'wifi',
    'satellite',
    'telescope',
    'clock',
    'hourglass',
    'calendar',
    'envelope',
    'key',
    'lock',
    'shield',
    'sword',
    'crown',
    'diamond',
    'gift',
    'backpack',
    'umbrella',
    'lantern',
    'hammer',
    'wrench',
    'scissors',
    'paintbrush',
    'guitar',
    'piano',
    'drum',
    'bell',
    'megaphone',
    'money',
    'bank',
    'shopping_cart',
    // Historia y cívica
    'flag',
    'scroll',
    'scales',
    // Matemática, física y química
    'ruler',
    'compass',
    'calculator',
    'prism',
    'chart',
    'cube',
    'sphere',
    'cylinder',
    'cone',
    'dice',
    'flask',
    'beaker',
    'test_tube',
    'molecule',
    'microscope',
    'dna',
    'thermometer',
    'atom',
    'magnet',
    'battery',
    'resistor',
    'fire',
    'gear',
    'weight',
    'pulley',
    'spring',
    'pendulum',
    'lens',
    'wave',
    'box',
    // Transporte y espacio
    'car',
    'bus',
    'train',
    'bike',
    'motorcycle',
    'truck',
    'ship',
    'submarine',
    'helicopter',
    'plane',
    'rocket',
    'ufo',
    'planet',
    'saturn',
    'comet',
    'ball',
    'robot',
  ];

  static const Map<String, String> _aliases = {
    'auto': 'car',
    'vehiculo': 'car',
    'vehículo': 'car',
    'autobus': 'bus',
    'autobús': 'bus',
    'tren': 'train',
    'bici': 'bike',
    'bicicleta': 'bike',
    'avion': 'plane',
    'avión': 'plane',
    'cohete': 'rocket',
    'pelota': 'ball',
    'balon': 'ball',
    'balón': 'ball',
    'libro': 'book',
    'cuaderno': 'book',
    'escuela': 'school',
    'colegio': 'school',
    'casa': 'house',
    'arbol': 'tree',
    'árbol': 'tree',
    'sol': 'sun',
    'nube': 'cloud',
    'montana': 'mountain',
    'montaña': 'mountain',
    'mundo': 'globe',
    'planeta': 'globe',
    'mapa': 'map',
    'bandera': 'flag',
    'ley': 'scroll',
    'pergamino': 'scroll',
    'justicia': 'scales',
    'balanza': 'scales',
    'pizarra': 'chalkboard',
    'lapiz': 'pencil',
    'lápiz': 'pencil',
    'foco': 'lightbulb',
    'idea': 'lightbulb',
    'cerebro': 'brain',
    'rompecabezas': 'puzzle',
    'corazon': 'heart',
    'corazón': 'heart',
    'meta': 'target',
    'trofeo': 'trophy',
    'medalla': 'medal',
    'estrella': 'star',
    'reloj': 'clock',
    'dinero': 'money',
    'moneda': 'money',
    'regla': 'ruler',
    'compas': 'compass',
    'compás': 'compass',
    'calculadora': 'calculator',
    'prisma': 'prism',
    'grafico': 'chart',
    'gráfico': 'chart',
    'matraz': 'flask',
    'quimica': 'flask',
    'química': 'flask',
    'molecula': 'molecule',
    'molécula': 'molecule',
    'microscopio': 'microscope',
    'adn': 'dna',
    'termometro': 'thermometer',
    'termómetro': 'thermometer',
    'atomo': 'atom',
    'átomo': 'atom',
    'iman': 'magnet',
    'imán': 'magnet',
    'bateria': 'battery',
    'batería': 'battery',
    'fuego': 'fire',
    'engranaje': 'gear',
    'pesa': 'weight',
    'polea': 'pulley',
    'caja': 'box',
    // Nuevos alias español/inglés
    'hospital': 'hospital',
    'clinica': 'hospital',
    'castillo': 'castle',
    'piramide': 'pyramid',
    'pirámide': 'pyramid',
    'puente': 'bridge',
    'fabrica': 'factory',
    'fábrica': 'factory',
    'industria': 'factory',
    'faro': 'lighthouse',
    'carpa': 'tent',
    'campamento': 'tent',
    'ciudad': 'city',
    'edificio': 'city',
    'torre': 'tower',
    'flor': 'flower',
    'planta': 'flower',
    'cactus': 'cactus',
    'hoja': 'leaf',
    'hongo': 'mushroom',
    'seta': 'mushroom',
    'luna': 'moon',
    'arcoiris': 'rainbow',
    'arcoíris': 'rainbow',
    'lluvia': 'rain',
    'nieve': 'snow',
    'hielo': 'snow',
    'rayo': 'lightning',
    'relampago': 'lightning',
    'trueno': 'lightning',
    'volcan': 'volcano',
    'volcán': 'volcano',
    'isla': 'island',
    'mar': 'ocean',
    'oceano': 'ocean',
    'océano': 'ocean',
    'agua': 'water_drop',
    'gota': 'water_drop',
    'gato': 'cat',
    'perro': 'dog',
    'pajaro': 'bird',
    'pájaro': 'bird',
    'ave': 'bird',
    'pez': 'fish',
    'mariposa': 'butterfly',
    'abeja': 'bee',
    'buho': 'owl',
    'búho': 'owl',
    'ballena': 'whale',
    'dinosaurio': 'dinosaur',
    'celula': 'cell',
    'célula': 'cell',
    'bacteria': 'bacteria',
    'virus': 'bacteria',
    'pulmones': 'lungs',
    'ojo': 'eye',
    'vista': 'eye',
    'semilla': 'seed',
    'manzana': 'apple',
    'platano': 'banana',
    'plátano': 'banana',
    'banana': 'banana',
    'pizza': 'pizza',
    'pan': 'bread',
    'cafe': 'coffee',
    'café': 'coffee',
    'taza': 'coffee',
    'pastel': 'cake',
    'torta': 'cake',
    'zanahoria': 'carrot',
    'huevo': 'egg',
    'telefono': 'phone',
    'teléfono': 'phone',
    'celular': 'phone',
    'movil': 'phone',
    'tablet': 'tablet',
    'camara': 'camera',
    'cámara': 'camera',
    'microfono': 'microphone',
    'micrófono': 'microphone',
    'audifonos': 'headphones',
    'audífonos': 'headphones',
    'internet': 'wifi',
    'red': 'wifi',
    'satelite': 'satellite',
    'satélite': 'satellite',
    'telescopio': 'telescope',
    'reloj_arena': 'hourglass',
    'tiempo': 'hourglass',
    'calendario': 'calendar',
    'fecha': 'calendar',
    'carta': 'envelope',
    'correo': 'envelope',
    'sobre': 'envelope',
    'llave': 'key',
    'candado': 'lock',
    'seguridad': 'lock',
    'escudo': 'shield',
    'espada': 'sword',
    'corona': 'crown',
    'diamante': 'diamond',
    'joya': 'diamond',
    'regalo': 'gift',
    'mochila': 'backpack',
    'paraguas': 'umbrella',
    'linterna': 'lantern',
    'martillo': 'hammer',
    'herramienta': 'wrench',
    'tijeras': 'scissors',
    'pincel': 'paintbrush',
    'pintura': 'paintbrush',
    'guitarra': 'guitar',
    'piano': 'piano',
    'tambor': 'drum',
    'campana': 'bell',
    'megafono': 'megaphone',
    'megáfono': 'megaphone',
    'banco': 'bank',
    'carrito': 'shopping_cart',
    'compras': 'shopping_cart',
    'cubo': 'cube',
    'esfera': 'sphere',
    'cilindro': 'cylinder',
    'cono': 'cone',
    'dado': 'dice',
    'vaso': 'beaker',
    'tubo': 'test_tube',
    'resorte': 'spring',
    'pendulo': 'pendulum',
    'péndulo': 'pendulum',
    'lente': 'lens',
    'lupa': 'lens',
    'onda': 'wave',
    'moto': 'motorcycle',
    'motocicleta': 'motorcycle',
    'camion': 'truck',
    'camión': 'truck',
    'barco': 'ship',
    'velero': 'ship',
    'submarino': 'submarine',
    'helicoptero': 'helicopter',
    'helicóptero': 'helicopter',
    'ovni': 'ufo',
    'saturno': 'saturn',
    'cometa': 'comet',
  };

  static String? getSvgString(
    String? assetName, {
    required Color primaryColor,
    String? state,
    String? frameStyle,
  }) {
    if (assetName == null || assetName.trim().isEmpty) return null;
    final spec = ProceduralObjectComposer.parseSpec(
      assetName,
      defaultColor: primaryColor,
      explicitState: state,
      explicitFrame: frameStyle,
    );

    String? template;
    for (final candidate in spec.candidateKeys) {
      final resolvedKey = _aliases[candidate] ?? candidate;
      if (_templates.containsKey(resolvedKey)) {
        template = _templates[resolvedKey];
        break;
      }
    }

    final primaryHex = _colorToHex(spec.color);
    final baseSvg = template != null
        ? template.replaceAll('{{PRIMARY}}', primaryHex)
        : ProceduralObjectComposer.buildFallbackBadgeSvg(
            assetName,
            primaryColor: spec.color,
          );

    return ProceduralObjectComposer.composeSvg(
      baseSvg: baseSvg,
      primaryColor: spec.color,
      state: spec.state,
      frameStyle: spec.frameStyle,
    );
  }

  static String _colorToHex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  static const Map<String, String> _templates = {
    'person': '''
<svg viewBox="0 0 64 96" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="32" cy="91" rx="18" ry="4" fill="#CBD5E1"/>
  <rect x="21" y="60" width="9" height="28" rx="4.5" fill="#1E293B"/>
  <rect x="34" y="60" width="9" height="28" rx="4.5" fill="#1E293B"/>
  <rect x="17" y="34" width="30" height="31" rx="10" fill="{{PRIMARY}}"/>
  <rect x="9" y="37" width="8" height="22" rx="4" fill="{{PRIMARY}}" opacity="0.85"/>
  <rect x="47" y="37" width="8" height="22" rx="4" fill="{{PRIMARY}}" opacity="0.85"/>
  <circle cx="32" cy="20" r="12" fill="#FDBA74"/>
  <path d="M20 18 C20 9, 44 9, 44 18 C40 14, 24 14, 20 18 Z" fill="#1E293B"/>
  <circle cx="28" cy="21" r="1.5" fill="#1E293B"/>
  <circle cx="36" cy="21" r="1.5" fill="#1E293B"/>
  <path d="M28 26 Q32 29 36 26" stroke="#1E293B" stroke-width="1.6" fill="none" stroke-linecap="round"/>
</svg>
''',
    'student': '''
<svg viewBox="0 0 64 96" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="32" cy="91" rx="18" ry="4" fill="#CBD5E1"/>
  <rect x="21" y="60" width="9" height="28" rx="4.5" fill="#334155"/>
  <rect x="34" y="60" width="9" height="28" rx="4.5" fill="#334155"/>
  <rect x="17" y="35" width="30" height="30" rx="10" fill="{{PRIMARY}}"/>
  <rect x="40" y="42" width="14" height="17" rx="2" fill="#FEF08A" stroke="#CA8A04" stroke-width="1.5"/>
  <circle cx="32" cy="21" r="11.5" fill="#FDBA74"/>
  <polygon points="32,4 50,12 32,19 14,12" fill="#1E293B"/>
  <rect x="23" y="13" width="18" height="4" fill="#1E293B"/>
  <line x1="48" y1="12" x2="48" y2="22" stroke="#F59E0B" stroke-width="2"/>
  <circle cx="28" cy="22" r="1.4" fill="#1E293B"/>
  <circle cx="36" cy="22" r="1.4" fill="#1E293B"/>
  <path d="M28 27 Q32 30 36 27" stroke="#1E293B" stroke-width="1.6" fill="none" stroke-linecap="round"/>
</svg>
''',
    'house': '''
<svg viewBox="0 0 100 90" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="50" cy="84" rx="42" ry="4" fill="#CBD5E1"/>
  <rect x="18" y="40" width="64" height="42" rx="4" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2"/>
  <polygon points="10,44 50,12 90,44" fill="{{PRIMARY}}"/>
  <rect x="42" y="56" width="16" height="26" rx="2" fill="{{PRIMARY}}" opacity="0.9"/>
  <rect x="24" y="50" width="12" height="12" rx="2" fill="#DBEAFE"/>
  <rect x="64" y="50" width="12" height="12" rx="2" fill="#DBEAFE"/>
  <circle cx="50" cy="30" r="5" fill="#FFFFFF" opacity="0.85"/>
</svg>
''',
    'school': '''
<svg viewBox="0 0 120 90" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="60" cy="85" rx="52" ry="4" fill="#CBD5E1"/>
  <rect x="14" y="38" width="92" height="45" rx="4" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2"/>
  <polygon points="8,40 60,12 112,40" fill="{{PRIMARY}}"/>
  <rect x="50" y="56" width="20" height="27" rx="2" fill="#1E293B"/>
  <rect x="22" y="48" width="18" height="14" rx="2" fill="#BFDBFE"/>
  <rect x="80" y="48" width="18" height="14" rx="2" fill="#BFDBFE"/>
  <circle cx="60" cy="29" r="6" fill="#FEF08A"/>
  <line x1="60" y1="2" x2="60" y2="14" stroke="#475569" stroke-width="2"/>
  <polygon points="60,3 74,7 60,11" fill="#F59E0B"/>
</svg>
''',
    'tree': '''
<svg viewBox="0 0 64 90" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="32" cy="85" rx="18" ry="3.5" fill="#CBD5E1"/>
  <rect x="27" y="54" width="10" height="30" rx="3" fill="#78350F"/>
  <circle cx="32" cy="38" r="22" fill="{{PRIMARY}}"/>
  <circle cx="20" cy="44" r="14" fill="{{PRIMARY}}" opacity="0.85"/>
  <circle cx="44" cy="44" r="14" fill="{{PRIMARY}}" opacity="0.9"/>
</svg>
''',
    'sun': '''
<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
  <circle cx="32" cy="32" r="15" fill="{{PRIMARY}}"/>
  <g stroke="{{PRIMARY}}" stroke-width="3.5" stroke-linecap="round">
    <line x1="32" y1="5" x2="32" y2="12"/>
    <line x1="32" y1="52" x2="32" y2="59"/>
    <line x1="5" y1="32" x2="12" y2="32"/>
    <line x1="52" y1="32" x2="59" y2="32"/>
    <line x1="13" y1="13" x2="18" y2="18"/>
    <line x1="46" y1="46" x2="51" y2="51"/>
    <line x1="51" y1="13" x2="46" y2="18"/>
    <line x1="18" y1="46" x2="13" y2="51"/>
  </g>
</svg>
''',
    'cloud': '''
<svg viewBox="0 0 90 50" xmlns="http://www.w3.org/2000/svg">
  <path d="M22 40 H70 C78 40 83 34 83 27 C83 20 77 15 70 15 C68 7 60 3 51 5 C45 1 34 3 30 11 C20 11 12 18 12 27 C12 34 16 40 22 40 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'book': '''
<svg viewBox="0 0 80 64" xmlns="http://www.w3.org/2000/svg">
  <path d="M8 14 C22 10 34 12 40 18 C46 12 58 10 72 14 V54 C58 50 46 52 40 58 C34 52 22 50 8 54 Z" fill="{{PRIMARY}}"/>
  <path d="M12 17 C24 14 34 16 39 21 V53 C34 48 24 46 12 49 Z" fill="#FFFFFF"/>
  <path d="M68 17 C56 14 46 16 41 21 V53 C46 48 56 46 68 49 Z" fill="#F8FAFC"/>
  <line x1="18" y1="26" x2="34" y2="28" stroke="#94A3B8" stroke-width="2" stroke-linecap="round"/>
  <line x1="18" y1="34" x2="34" y2="36" stroke="#94A3B8" stroke-width="2" stroke-linecap="round"/>
  <line x1="46" y1="28" x2="62" y2="26" stroke="#94A3B8" stroke-width="2" stroke-linecap="round"/>
  <line x1="46" y1="36" x2="62" y2="34" stroke="#94A3B8" stroke-width="2" stroke-linecap="round"/>
</svg>
''',
    'box': '''
<svg viewBox="0 0 80 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="14" width="60" height="56" rx="8" fill="{{PRIMARY}}"/>
  <rect x="16" y="20" width="48" height="44" rx="4" fill="#FFFFFF" opacity="0.22"/>
  <line x1="10" y1="32" x2="70" y2="32" stroke="#FFFFFF" stroke-width="2.5" opacity="0.5"/>
</svg>
''',
    'car': '''
<svg viewBox="0 0 110 60" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="26" width="90" height="20" rx="8" fill="{{PRIMARY}}"/>
  <path d="M26 26 L38 10 H72 L86 26 Z" fill="{{PRIMARY}}" opacity="0.85"/>
  <polygon points="39,14 54,14 54,24 31,24" fill="#E0F2FE"/>
  <polygon points="58,14 70,14 80,24 58,24" fill="#E0F2FE"/>
  <circle cx="30" cy="48" r="9" fill="#1E293B"/>
  <circle cx="30" cy="48" r="4" fill="#CBD5E1"/>
  <circle cx="80" cy="48" r="9" fill="#1E293B"/>
  <circle cx="80" cy="48" r="4" fill="#CBD5E1"/>
</svg>
''',
    'lightbulb': '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <circle cx="32" cy="30" r="20" fill="{{PRIMARY}}"/>
  <rect x="23" y="48" width="18" height="12" rx="3" fill="#64748B"/>
  <rect x="25" y="62" width="14" height="5" rx="2.5" fill="#475569"/>
  <path d="M24 26 Q32 16 40 26" stroke="#FFFFFF" stroke-width="2.5" fill="none" stroke-linecap="round"/>
</svg>
''',
    'trophy': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M18 12 H54 V32 C54 44 45 52 36 52 C27 52 18 44 18 32 Z" fill="{{PRIMARY}}"/>
  <path d="M18 18 H10 C10 30 14 36 20 36" fill="none" stroke="{{PRIMARY}}" stroke-width="4"/>
  <path d="M54 18 H62 C62 30 58 36 52 36" fill="none" stroke="{{PRIMARY}}" stroke-width="4"/>
  <rect x="31" y="52" width="10" height="14" fill="#B45309"/>
  <rect x="20" y="66" width="32" height="8" rx="3" fill="#1E293B"/>
</svg>
''',
    'star': '''
<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
  <polygon points="32,6 39,23 58,24 43,36 48,54 32,44 16,54 21,36 6,24 25,23" fill="{{PRIMARY}}"/>
</svg>
''',
    'robot': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <line x1="36" y1="6" x2="36" y2="18" stroke="#64748B" stroke-width="3"/>
  <circle cx="36" cy="6" r="4" fill="#F59E0B"/>
  <rect x="14" y="18" width="44" height="34" rx="12" fill="{{PRIMARY}}"/>
  <rect x="21" y="25" width="30" height="18" rx="6" fill="#0F172A"/>
  <circle cx="29" cy="34" r="3" fill="#38BDF8"/>
  <circle cx="43" cy="34" r="3" fill="#38BDF8"/>
  <rect x="22" y="55" width="28" height="18" rx="6" fill="#CBD5E1"/>
</svg>
''',
    'battery': '''
<svg viewBox="0 0 90 54" xmlns="http://www.w3.org/2000/svg">
  <rect x="6" y="8" width="72" height="38" rx="8" fill="#FFFFFF" stroke="#1E293B" stroke-width="3"/>
  <rect x="78" y="18" width="8" height="18" rx="3" fill="#1E293B"/>
  <rect x="12" y="14" width="44" height="26" rx="4" fill="{{PRIMARY}}"/>
  <text x="64" y="32" font-size="16" font-weight="bold" fill="#1E293B">+</text>
</svg>
''',
    'resistor': '''
<svg viewBox="0 0 110 46" xmlns="http://www.w3.org/2000/svg">
  <line x1="4" y1="23" x2="22" y2="23" stroke="#1E293B" stroke-width="3.5" stroke-linecap="round"/>
  <polyline points="22,23 30,8 42,38 54,8 66,38 78,8 88,23" fill="none" stroke="{{PRIMARY}}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>
  <line x1="88" y1="23" x2="106" y2="23" stroke="#1E293B" stroke-width="3.5" stroke-linecap="round"/>
</svg>
''',
    'fire': '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M32 6 C46 22 54 34 54 48 C54 62 44 74 32 74 C20 74 10 62 10 48 C10 36 18 26 24 18 C24 26 28 28 32 6 Z" fill="{{PRIMARY}}"/>
  <path d="M32 30 C40 40 44 48 44 56 C44 64 38 70 32 70 C26 70 20 64 20 56 C20 48 25 40 32 30 Z" fill="#FDE047"/>
</svg>
''',
    'atom': '''
<svg viewBox="0 0 80 80" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="40" cy="40" rx="32" ry="13" fill="none" stroke="{{PRIMARY}}" stroke-width="2.5" transform="rotate(30 40 40)"/>
  <ellipse cx="40" cy="40" rx="32" ry="13" fill="none" stroke="{{PRIMARY}}" stroke-width="2.5" transform="rotate(-30 40 40)"/>
  <ellipse cx="40" cy="40" rx="32" ry="13" fill="none" stroke="{{PRIMARY}}" stroke-width="2.5" transform="rotate(90 40 40)"/>
  <circle cx="40" cy="40" r="7" fill="#EF4444"/>
</svg>
''',
    'magnet': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M18 14 V38 C18 50 26 58 36 58 C46 58 54 50 54 38 V14" fill="none" stroke="{{PRIMARY}}" stroke-width="14" stroke-linecap="butt"/>
  <rect x="11" y="10" width="14" height="10" fill="#CBD5E1"/>
  <rect x="47" y="10" width="14" height="10" fill="#CBD5E1"/>
</svg>
''',
    'globe': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <circle cx="36" cy="36" r="28" fill="{{PRIMARY}}" opacity="0.2" stroke="{{PRIMARY}}" stroke-width="3"/>
  <ellipse cx="36" cy="36" rx="14" ry="28" fill="none" stroke="{{PRIMARY}}" stroke-width="2.2"/>
  <line x1="8" y1="36" x2="64" y2="36" stroke="{{PRIMARY}}" stroke-width="2.2"/>
  <line x1="14" y1="22" x2="58" y2="22" stroke="{{PRIMARY}}" stroke-width="1.8"/>
  <line x1="14" y1="50" x2="58" y2="50" stroke="{{PRIMARY}}" stroke-width="1.8"/>
</svg>
''',
    'brain': '''
<svg viewBox="0 0 80 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M38 14 C24 10 12 20 14 34 C10 46 20 58 34 54 C36 58 38 58 38 52 Z" fill="{{PRIMARY}}" opacity="0.88"/>
  <path d="M42 14 C56 10 68 20 66 34 C70 46 60 58 46 54 C44 58 42 58 42 52 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'gear': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <circle cx="36" cy="36" r="18" fill="none" stroke="{{PRIMARY}}" stroke-width="10" stroke-dasharray="10 6"/>
  <circle cx="36" cy="36" r="10" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.5"/>
</svg>
''',
    'laptop': '''
<svg viewBox="0 0 92 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="10" width="64" height="38" rx="5" fill="#1E293B"/>
  <rect x="19" y="15" width="54" height="28" rx="2" fill="{{PRIMARY}}" opacity="0.85"/>
  <path d="M6 50 H86 L80 57 H12 Z" fill="#64748B"/>
</svg>
''',
    'clock': '''
<svg viewBox="0 0 68 68" xmlns="http://www.w3.org/2000/svg">
  <circle cx="34" cy="34" r="26" fill="#FFFFFF" stroke="{{PRIMARY}}" stroke-width="4"/>
  <line x1="34" y1="34" x2="34" y2="18" stroke="#1E293B" stroke-width="3.2" stroke-linecap="round"/>
  <line x1="34" y1="34" x2="46" y2="34" stroke="{{PRIMARY}}" stroke-width="3" stroke-linecap="round"/>
  <circle cx="34" cy="34" r="3" fill="#1E293B"/>
</svg>
''',
    'flask': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="26" y="8" width="20" height="6" rx="3" fill="#475569"/>
  <path d="M29 14 V32 L12 62 C10 66 13 72 18 72 H54 C59 72 62 66 60 62 L43 32 V14 Z" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.6" stroke-linejoin="round"/>
  <path d="M18 52 H54 L59 62 C61 65 58 69 54 69 H18 C14 69 11 65 13 62 Z" fill="{{PRIMARY}}" opacity="0.88"/>
  <circle cx="30" cy="60" r="3" fill="#FFFFFF" opacity="0.8"/>
  <circle cx="42" cy="57" r="2.2" fill="#FFFFFF" opacity="0.8"/>
</svg>
''',
    'molecule': '''
<svg viewBox="0 0 80 72" xmlns="http://www.w3.org/2000/svg">
  <line x1="40" y1="32" x2="18" y2="52" stroke="#475569" stroke-width="4" stroke-linecap="round"/>
  <line x1="40" y1="32" x2="62" y2="52" stroke="#475569" stroke-width="4" stroke-linecap="round"/>
  <line x1="40" y1="32" x2="40" y2="12" stroke="#475569" stroke-width="4" stroke-linecap="round"/>
  <circle cx="40" cy="32" r="12" fill="{{PRIMARY}}"/>
  <circle cx="18" cy="52" r="8" fill="#38BDF8"/>
  <circle cx="62" cy="52" r="8" fill="#38BDF8"/>
  <circle cx="40" cy="12" r="7" fill="#F59E0B"/>
</svg>
''',
    'microscope': '''
<svg viewBox="0 0 72 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="70" width="44" height="8" rx="4" fill="#1E293B"/>
  <path d="M46 28 C58 34 58 58 44 68" fill="none" stroke="{{PRIMARY}}" stroke-width="6" stroke-linecap="round"/>
  <rect x="28" y="12" width="12" height="32" rx="4" transform="rotate(-22 34 28)" fill="{{PRIMARY}}"/>
  <rect x="18" y="54" width="28" height="5" rx="2" fill="#475569"/>
  <circle cx="48" cy="36" r="5" fill="#F59E0B"/>
</svg>
''',
    'dna': '''
<svg viewBox="0 0 64 84" xmlns="http://www.w3.org/2000/svg">
  <path d="M18 8 C46 20 46 34 18 44 C46 54 46 68 18 76" fill="none" stroke="{{PRIMARY}}" stroke-width="4" stroke-linecap="round"/>
  <path d="M46 8 C18 20 18 34 46 44 C18 54 18 68 46 76" fill="none" stroke="#10B981" stroke-width="4" stroke-linecap="round"/>
  <line x1="22" y1="16" x2="42" y2="16" stroke="#64748B" stroke-width="2.5"/>
  <line x1="22" y1="34" x2="42" y2="34" stroke="#64748B" stroke-width="2.5"/>
  <line x1="22" y1="52" x2="42" y2="52" stroke="#64748B" stroke-width="2.5"/>
  <line x1="22" y1="68" x2="42" y2="68" stroke="#64748B" stroke-width="2.5"/>
</svg>
''',
    'thermometer': '''
<svg viewBox="0 0 56 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="21" y="8" width="14" height="52" rx="7" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.8"/>
  <circle cx="28" cy="64" r="12" fill="{{PRIMARY}}" stroke="#1E293B" stroke-width="2.5"/>
  <rect x="25" y="26" width="6" height="32" rx="3" fill="{{PRIMARY}}"/>
  <line x1="38" y1="20" x2="44" y2="20" stroke="#475569" stroke-width="2"/>
  <line x1="38" y1="32" x2="44" y2="32" stroke="#475569" stroke-width="2"/>
  <line x1="38" y1="44" x2="44" y2="44" stroke="#475569" stroke-width="2"/>
</svg>
''',
    'ruler': '''
<svg viewBox="0 0 100 42" xmlns="http://www.w3.org/2000/svg">
  <rect x="6" y="10" width="88" height="22" rx="4" fill="{{PRIMARY}}"/>
  <line x1="20" y1="10" x2="20" y2="20" stroke="#FFFFFF" stroke-width="2.2"/>
  <line x1="34" y1="10" x2="34" y2="17" stroke="#FFFFFF" stroke-width="2.2"/>
  <line x1="48" y1="10" x2="48" y2="22" stroke="#FFFFFF" stroke-width="2.2"/>
  <line x1="62" y1="10" x2="62" y2="17" stroke="#FFFFFF" stroke-width="2.2"/>
  <line x1="76" y1="10" x2="76" y2="20" stroke="#FFFFFF" stroke-width="2.2"/>
</svg>
''',
    'compass': '''
<svg viewBox="0 0 72 84" xmlns="http://www.w3.org/2000/svg">
  <circle cx="36" cy="18" r="7" fill="{{PRIMARY}}"/>
  <line x1="36" y1="8" x2="36" y2="12" stroke="#1E293B" stroke-width="3.5" stroke-linecap="round"/>
  <line x1="33" y1="24" x2="18" y2="74" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
  <line x1="39" y1="24" x2="54" y2="74" stroke="{{PRIMARY}}" stroke-width="4" stroke-linecap="round"/>
  <path d="M22 52 Q36 60 50 52" fill="none" stroke="#64748B" stroke-width="2.5"/>
</svg>
''',
    'calculator': '''
<svg viewBox="0 0 68 82" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="6" width="48" height="70" rx="8" fill="#1E293B"/>
  <rect x="16" y="13" width="36" height="16" rx="3" fill="#DBEAFE"/>
  <rect x="16" y="36" width="10" height="10" rx="2" fill="#FFFFFF"/>
  <rect x="29" y="36" width="10" height="10" rx="2" fill="#FFFFFF"/>
  <rect x="42" y="36" width="10" height="10" rx="2" fill="{{PRIMARY}}"/>
  <rect x="16" y="50" width="10" height="10" rx="2" fill="#FFFFFF"/>
  <rect x="29" y="50" width="10" height="10" rx="2" fill="#FFFFFF"/>
  <rect x="42" y="50" width="10" height="20" rx="2" fill="#10B981"/>
  <rect x="16" y="62" width="23" height="8" rx="2" fill="#CBD5E1"/>
</svg>
''',
    'prism': '''
<svg viewBox="0 0 80 72" xmlns="http://www.w3.org/2000/svg">
  <polygon points="40,8 12,62 68,62" fill="{{PRIMARY}}" opacity="0.22" stroke="{{PRIMARY}}" stroke-width="3" stroke-linejoin="round"/>
  <line x1="40" y1="8" x2="46" y2="62" stroke="{{PRIMARY}}" stroke-width="2" stroke-dasharray="4 3"/>
</svg>
''',
    'chart': '''
<svg viewBox="0 0 84 72" xmlns="http://www.w3.org/2000/svg">
  <line x1="10" y1="62" x2="76" y2="62" stroke="#334155" stroke-width="3" stroke-linecap="round"/>
  <line x1="10" y1="12" x2="10" y2="62" stroke="#334155" stroke-width="3" stroke-linecap="round"/>
  <rect x="18" y="38" width="12" height="24" rx="3" fill="{{PRIMARY}}" opacity="0.7"/>
  <rect x="36" y="24" width="12" height="38" rx="3" fill="{{PRIMARY}}"/>
  <rect x="54" y="14" width="12" height="48" rx="3" fill="#10B981"/>
</svg>
''',
    'bus': '''
<svg viewBox="0 0 120 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="12" width="104" height="36" rx="8" fill="{{PRIMARY}}"/>
  <rect x="16" y="18" width="20" height="14" rx="3" fill="#E0F2FE"/>
  <rect x="42" y="18" width="20" height="14" rx="3" fill="#E0F2FE"/>
  <rect x="68" y="18" width="20" height="14" rx="3" fill="#E0F2FE"/>
  <rect x="94" y="18" width="12" height="18" rx="2" fill="#FEF08A"/>
  <circle cx="30" cy="50" r="9" fill="#1E293B"/>
  <circle cx="30" cy="50" r="4" fill="#CBD5E1"/>
  <circle cx="90" cy="50" r="9" fill="#1E293B"/>
  <circle cx="90" cy="50" r="4" fill="#CBD5E1"/>
</svg>
''',
    'train': '''
<svg viewBox="0 0 120 66" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="14" width="84" height="34" rx="8" fill="{{PRIMARY}}"/>
  <path d="M94 20 H106 C112 20 114 34 114 48 H94 Z" fill="{{PRIMARY}}" opacity="0.88"/>
  <rect x="18" y="20" width="18" height="14" rx="3" fill="#E0F2FE"/>
  <rect x="42" y="20" width="18" height="14" rx="3" fill="#E0F2FE"/>
  <rect x="66" y="20" width="18" height="14" rx="3" fill="#E0F2FE"/>
  <circle cx="28" cy="52" r="8" fill="#1E293B"/>
  <circle cx="60" cy="52" r="8" fill="#1E293B"/>
  <circle cx="92" cy="52" r="8" fill="#1E293B"/>
</svg>
''',
    'bike': '''
<svg viewBox="0 0 104 64" xmlns="http://www.w3.org/2000/svg">
  <circle cx="24" cy="44" r="14" fill="none" stroke="#1E293B" stroke-width="4"/>
  <circle cx="80" cy="44" r="14" fill="none" stroke="#1E293B" stroke-width="4"/>
  <polyline points="24,44 46,24 70,24 80,44" fill="none" stroke="{{PRIMARY}}" stroke-width="4" stroke-linejoin="round"/>
  <line x1="46" y1="24" x2="54" y2="44" stroke="{{PRIMARY}}" stroke-width="4"/>
  <line x1="24" y1="44" x2="54" y2="44" stroke="{{PRIMARY}}" stroke-width="4"/>
  <line x1="68" y1="16" x2="78" y2="16" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'plane': '''
<svg viewBox="0 0 104 64" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 34 L36 28 L56 10 L66 10 L54 28 L86 26 C94 26 98 30 98 34 C98 38 94 42 86 42 L54 40 L66 56 L56 56 L36 40 L10 36 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'rocket': '''
<svg viewBox="0 0 68 88" xmlns="http://www.w3.org/2000/svg">
  <path d="M34 6 C46 18 50 36 50 56 H18 C18 36 22 18 34 6 Z" fill="{{PRIMARY}}"/>
  <circle cx="34" cy="34" r="7" fill="#E0F2FE" stroke="#1E293B" stroke-width="2"/>
  <polygon points="18,46 8,62 18,58" fill="#EF4444"/>
  <polygon points="50,46 60,62 50,58" fill="#EF4444"/>
  <path d="M26 58 L34 80 L42 58 Z" fill="#F59E0B"/>
</svg>
''',
    'ball': '''
<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
  <circle cx="32" cy="32" r="24" fill="{{PRIMARY}}"/>
  <path d="M12 24 Q32 34 52 24" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="0.8"/>
  <path d="M12 40 Q32 30 52 40" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="0.8"/>
</svg>
''',
    'weight': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M26 24 C26 14 46 14 46 24" fill="none" stroke="#1E293B" stroke-width="5" stroke-linecap="round"/>
  <polygon points="18,24 54,24 62,64 10,64" fill="{{PRIMARY}}" stroke="#1E293B" stroke-width="2.5" stroke-linejoin="round"/>
</svg>
''',
    'pulley': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="20" y="6" width="32" height="8" rx="3" fill="#475569"/>
  <line x1="36" y1="14" x2="36" y2="34" stroke="#475569" stroke-width="4"/>
  <circle cx="36" cy="36" r="16" fill="{{PRIMARY}}" stroke="#1E293B" stroke-width="3"/>
  <circle cx="36" cy="36" r="5" fill="#FFFFFF"/>
  <line x1="20" y1="36" x2="20" y2="74" stroke="#64748B" stroke-width="3"/>
  <line x1="52" y1="36" x2="52" y2="74" stroke="#64748B" stroke-width="3"/>
</svg>
''',
    'flag': '''
<svg viewBox="0 0 72 84" xmlns="http://www.w3.org/2000/svg">
  <line x1="16" y1="10" x2="16" y2="78" stroke="#334155" stroke-width="4.5" stroke-linecap="round"/>
  <path d="M18 14 C30 10 44 20 58 14 V44 C44 50 30 40 18 44 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'mountain': '''
<svg viewBox="0 0 110 72" xmlns="http://www.w3.org/2000/svg">
  <polygon points="8,64 46,14 84,64" fill="{{PRIMARY}}"/>
  <polygon points="46,14 34,30 46,26 58,30" fill="#FFFFFF"/>
  <polygon points="52,64 78,26 104,64" fill="{{PRIMARY}}" opacity="0.78"/>
</svg>
''',
    'map': '''
<svg viewBox="0 0 88 68" xmlns="http://www.w3.org/2000/svg">
  <polygon points="8,14 32,8 32,56 8,62" fill="{{PRIMARY}}" opacity="0.85"/>
  <polygon points="32,8 56,14 56,62 32,56" fill="{{PRIMARY}}" opacity="0.6"/>
  <polygon points="56,14 80,8 80,56 56,62" fill="{{PRIMARY}}"/>
  <circle cx="44" cy="32" r="5" fill="#EF4444" stroke="#FFFFFF" stroke-width="2"/>
</svg>
''',
    'scroll': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="16" y="14" width="40" height="52" rx="4" fill="#FEF3C7" stroke="{{PRIMARY}}" stroke-width="3"/>
  <rect x="10" y="10" width="52" height="10" rx="5" fill="{{PRIMARY}}"/>
  <rect x="10" y="60" width="52" height="10" rx="5" fill="{{PRIMARY}}"/>
  <line x1="24" y1="30" x2="48" y2="30" stroke="#92400E" stroke-width="2.5" stroke-linecap="round"/>
  <line x1="24" y1="40" x2="48" y2="40" stroke="#92400E" stroke-width="2.5" stroke-linecap="round"/>
  <line x1="24" y1="50" x2="40" y2="50" stroke="#92400E" stroke-width="2.5" stroke-linecap="round"/>
</svg>
''',
    'scales': '''
<svg viewBox="0 0 88 76" xmlns="http://www.w3.org/2000/svg">
  <line x1="44" y1="12" x2="44" y2="66" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
  <rect x="26" y="64" width="36" height="6" rx="3" fill="#1E293B"/>
  <line x1="16" y1="22" x2="72" y2="22" stroke="{{PRIMARY}}" stroke-width="4" stroke-linecap="round"/>
  <path d="M16 22 L8 42 H24 Z" fill="none" stroke="#475569" stroke-width="2"/>
  <path d="M6 42 Q16 52 26 42 Z" fill="{{PRIMARY}}"/>
  <path d="M72 22 L64 42 H80 Z" fill="none" stroke="#475569" stroke-width="2"/>
  <path d="M62 42 Q72 52 82 42 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'chalkboard': '''
<svg viewBox="0 0 96 72" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="10" width="80" height="50" rx="6" fill="#065F46" stroke="#92400E" stroke-width="5"/>
  <line x1="20" y1="26" x2="54" y2="26" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"/>
  <line x1="20" y1="38" x2="68" y2="38" stroke="#A7F3D0" stroke-width="2.5" stroke-linecap="round"/>
  <rect x="64" y="52" width="14" height="4" rx="2" fill="#FEF08A"/>
</svg>
''',
    'pencil': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <g transform="rotate(-45 38 38)">
    <rect x="14" y="30" width="44" height="16" rx="2" fill="{{PRIMARY}}"/>
    <polygon points="58,30 70,38 58,46" fill="#FDBA74"/>
    <polygon points="65,35 70,38 65,41" fill="#1E293B"/>
    <rect x="8" y="30" width="8" height="16" rx="2" fill="#F43F5E"/>
  </g>
</svg>
''',
    'medal': '''
<svg viewBox="0 0 68 82" xmlns="http://www.w3.org/2000/svg">
  <polygon points="20,8 34,34 48,8" fill="#EF4444"/>
  <circle cx="34" cy="52" r="20" fill="{{PRIMARY}}" stroke="#B45309" stroke-width="3"/>
  <polygon points="34,40 37,48 45,48 39,53 41,61 34,56 27,61 29,53 23,48 31,48" fill="#FFFFFF"/>
</svg>
''',
    'heart': '''
<svg viewBox="0 0 72 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M36 60 C12 44 8 28 14 18 C20 8 32 10 36 20 C40 10 52 8 58 18 C64 28 60 44 36 60 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'puzzle': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 20 H30 C30 12 42 12 42 20 H56 V34 C64 34 64 46 56 46 V60 H16 V46 C24 46 24 34 16 34 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'target': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <circle cx="36" cy="36" r="28" fill="{{PRIMARY}}"/>
  <circle cx="36" cy="36" r="19" fill="#FFFFFF"/>
  <circle cx="36" cy="36" r="10" fill="{{PRIMARY}}"/>
  <circle cx="36" cy="36" r="4" fill="#FFFFFF"/>
</svg>
''',
    'money': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <circle cx="36" cy="36" r="26" fill="{{PRIMARY}}" stroke="#B45309" stroke-width="3.5"/>
  <circle cx="36" cy="36" r="20" fill="none" stroke="#FEF08A" stroke-width="2" stroke-dasharray="4 3"/>
  <text x="36" y="44" text-anchor="middle" font-size="24" font-weight="bold" fill="#FFFFFF">Bs</text>
</svg>
''',
    // === LUGARES Y EDIFICIOS ===
    'hospital': '''
<svg viewBox="0 0 96 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="18" width="68" height="58" rx="6" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2.5"/>
  <rect x="34" y="8" width="28" height="16" rx="4" fill="{{PRIMARY}}"/>
  <rect x="45" y="11" width="6" height="10" rx="1.5" fill="#FFFFFF"/>
  <rect x="43" y="13" width="10" height="6" rx="1.5" fill="#FFFFFF"/>
  <rect x="22" y="32" width="14" height="12" rx="2.5" fill="#DBEAFE"/>
  <rect x="60" y="32" width="14" height="12" rx="2.5" fill="#DBEAFE"/>
  <rect x="40" y="48" width="16" height="28" rx="3" fill="{{PRIMARY}}" opacity="0.88"/>
</svg>
''',
    'castle': '''
<svg viewBox="0 0 96 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="12" y="30" width="20" height="46" rx="3" fill="{{PRIMARY}}" opacity="0.88"/>
  <rect x="64" y="30" width="20" height="46" rx="3" fill="{{PRIMARY}}" opacity="0.88"/>
  <rect x="28" y="38" width="40" height="38" rx="2" fill="{{PRIMARY}}"/>
  <polygon points="10,30 22,12 34,30" fill="#EF4444"/>
  <polygon points="62,30 74,12 86,30" fill="#EF4444"/>
  <path d="M40 76 V58 C40 52 56 52 56 58 V76 Z" fill="#1E293B"/>
</svg>
''',
    'pyramid': '''
<svg viewBox="0 0 100 76" xmlns="http://www.w3.org/2000/svg">
  <polygon points="50,10 10,68 90,68" fill="{{PRIMARY}}"/>
  <polygon points="50,10 66,68 90,68" fill="#000000" opacity="0.16"/>
  <line x1="26" y1="46" x2="74" y2="46" stroke="#FFFFFF" stroke-width="1.8" opacity="0.45"/>
  <line x1="36" y1="30" x2="64" y2="30" stroke="#FFFFFF" stroke-width="1.8" opacity="0.45"/>
</svg>
''',
    'bridge': '''
<svg viewBox="0 0 110 68" xmlns="http://www.w3.org/2000/svg">
  <line x1="6" y1="42" x2="104" y2="42" stroke="#1E293B" stroke-width="5" stroke-linecap="round"/>
  <line x1="28" y1="12" x2="28" y2="58" stroke="{{PRIMARY}}" stroke-width="5" stroke-linecap="round"/>
  <line x1="82" y1="12" x2="82" y2="58" stroke="{{PRIMARY}}" stroke-width="5" stroke-linecap="round"/>
  <path d="M8 42 Q28 16 55 40 Q82 16 102 42" fill="none" stroke="{{PRIMARY}}" stroke-width="3" stroke-linecap="round"/>
  <path d="M6 58 Q25 53 44 58 Q66 63 86 58 Q96 55 104 58" fill="none" stroke="#38BDF8" stroke-width="3" stroke-linecap="round"/>
</svg>
''',
    'factory': '''
<svg viewBox="0 0 96 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="66" y="14" width="14" height="32" rx="2" fill="#475569"/>
  <circle cx="74" cy="8" r="5" fill="#CBD5E1"/>
  <circle cx="84" cy="6" r="6" fill="#CBD5E1" opacity="0.8"/>
  <path d="M12 72 V34 L34 46 V34 L56 46 V34 H84 V72 Z" fill="{{PRIMARY}}"/>
  <rect x="20" y="54" width="12" height="10" rx="2" fill="#FEF08A"/>
  <rect x="40" y="54" width="12" height="10" rx="2" fill="#FEF08A"/>
  <rect x="60" y="54" width="12" height="10" rx="2" fill="#FEF08A"/>
</svg>
''',
    'lighthouse': '''
<svg viewBox="0 0 72 90" xmlns="http://www.w3.org/2000/svg">
  <polygon points="24,80 30,26 42,26 48,80" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.4"/>
  <polygon points="27,54 45,54 46,66 26,66" fill="{{PRIMARY}}"/>
  <polygon points="29,34 43,34 44,44 28,44" fill="{{PRIMARY}}"/>
  <rect x="28" y="16" width="16" height="11" rx="2" fill="#FEF08A" stroke="#1E293B" stroke-width="2"/>
  <polygon points="24,16 36,6 48,16" fill="{{PRIMARY}}"/>
</svg>
''',
    'tent': '''
<svg viewBox="0 0 96 72" xmlns="http://www.w3.org/2000/svg">
  <polygon points="48,12 10,64 86,64" fill="{{PRIMARY}}"/>
  <polygon points="48,34 34,64 62,64" fill="#1E293B"/>
  <line x1="48" y1="6" x2="48" y2="14" stroke="#475569" stroke-width="2.5"/>
</svg>
''',
    'city': '''
<svg viewBox="0 0 104 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="32" width="24" height="42" rx="3" fill="{{PRIMARY}}" opacity="0.78"/>
  <rect x="38" y="14" width="28" height="60" rx="3" fill="{{PRIMARY}}"/>
  <rect x="70" y="26" width="24" height="48" rx="3" fill="{{PRIMARY}}" opacity="0.88"/>
  <rect x="44" y="22" width="6" height="6" rx="1" fill="#FEF08A"/>
  <rect x="54" y="22" width="6" height="6" rx="1" fill="#FEF08A"/>
  <rect x="44" y="34" width="6" height="6" rx="1" fill="#FEF08A"/>
  <rect x="54" y="34" width="6" height="6" rx="1" fill="#FEF08A"/>
  <rect x="16" y="40" width="5" height="6" rx="1" fill="#E0F2FE"/>
  <rect x="76" y="36" width="6" height="6" rx="1" fill="#E0F2FE"/>
</svg>
''',
    'tower': '''
<svg viewBox="0 0 68 90" xmlns="http://www.w3.org/2000/svg">
  <polygon points="22,82 30,20 38,20 46,82" fill="{{PRIMARY}}"/>
  <polygon points="34,6 26,22 42,22" fill="#EF4444"/>
  <rect x="20" y="54" width="28" height="6" rx="2" fill="#1E293B" opacity="0.25"/>
</svg>
''',
    // === NATURALEZA Y CLIMA ===
    'flower': '''
<svg viewBox="0 0 72 84" xmlns="http://www.w3.org/2000/svg">
  <line x1="36" y1="42" x2="36" y2="78" stroke="#10B981" stroke-width="4.5" stroke-linecap="round"/>
  <path d="M36 62 C22 60 18 50 24 46 C30 44 35 54 36 62 Z" fill="#10B981"/>
  <circle cx="36" cy="20" r="10" fill="{{PRIMARY}}"/>
  <circle cx="48" cy="28" r="10" fill="{{PRIMARY}}"/>
  <circle cx="44" cy="40" r="10" fill="{{PRIMARY}}"/>
  <circle cx="28" cy="40" r="10" fill="{{PRIMARY}}"/>
  <circle cx="24" cy="28" r="10" fill="{{PRIMARY}}"/>
  <circle cx="36" cy="30" r="9" fill="#FACC15"/>
</svg>
''',
    'cactus': '''
<svg viewBox="0 0 72 86" xmlns="http://www.w3.org/2000/svg">
  <rect x="28" y="14" width="16" height="64" rx="8" fill="{{PRIMARY}}"/>
  <path d="M28 46 H18 C14 46 14 34 14 28" fill="none" stroke="{{PRIMARY}}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M44 40 H54 C58 40 58 28 58 22" fill="none" stroke="{{PRIMARY}}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
    'leaf': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 56 C16 24 38 12 60 12 C60 36 46 58 16 56 Z" fill="{{PRIMARY}}"/>
  <path d="M14 58 C28 44 42 32 54 18" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round" opacity="0.75"/>
</svg>
''',
    'mushroom': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <rect x="28" y="40" width="20" height="28" rx="8" fill="#FEF3C7" stroke="#D97706" stroke-width="2"/>
  <path d="M10 44 C10 20 22 10 38 10 C54 10 66 20 66 44 Z" fill="{{PRIMARY}}"/>
  <circle cx="28" cy="26" r="5" fill="#FFFFFF" opacity="0.9"/>
  <circle cx="48" cy="24" r="4" fill="#FFFFFF" opacity="0.9"/>
  <circle cx="40" cy="35" r="3.5" fill="#FFFFFF" opacity="0.9"/>
</svg>
''',
    'moon': '''
<svg viewBox="0 0 68 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M44 12 C28 14 18 28 22 44 C26 56 40 62 54 56 C40 56 32 46 32 34 C32 23 37 16 44 12 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'rainbow': '''
<svg viewBox="0 0 100 60" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 52 A38 38 0 0 1 88 52" fill="none" stroke="#EF4444" stroke-width="6" stroke-linecap="round"/>
  <path d="M19 52 A31 31 0 0 1 81 52" fill="none" stroke="#F59E0B" stroke-width="6" stroke-linecap="round"/>
  <path d="M26 52 A24 24 0 0 1 74 52" fill="none" stroke="#10B981" stroke-width="6" stroke-linecap="round"/>
  <path d="M33 52 A17 17 0 0 1 67 52" fill="none" stroke="#3B82F6" stroke-width="6" stroke-linecap="round"/>
</svg>
''',
    'rain': '''
<svg viewBox="0 0 90 74" xmlns="http://www.w3.org/2000/svg">
  <path d="M22 40 H70 C78 40 83 34 83 27 C83 20 77 15 70 15 C68 7 60 3 51 5 C45 1 34 3 30 11 C20 11 12 18 12 27 C12 34 16 40 22 40 Z" fill="{{PRIMARY}}"/>
  <line x1="28" y1="48" x2="22" y2="64" stroke="#0EA5E9" stroke-width="4" stroke-linecap="round"/>
  <line x1="46" y1="48" x2="40" y2="66" stroke="#0EA5E9" stroke-width="4" stroke-linecap="round"/>
  <line x1="64" y1="48" x2="58" y2="64" stroke="#0EA5E9" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'snow': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <g stroke="{{PRIMARY}}" stroke-width="4" stroke-linecap="round">
    <line x1="36" y1="10" x2="36" y2="62"/>
    <line x1="10" y1="36" x2="62" y2="36"/>
    <line x1="17" y1="17" x2="55" y2="55"/>
    <line x1="55" y1="17" x2="17" y2="55"/>
  </g>
  <circle cx="36" cy="36" r="7" fill="#FFFFFF" stroke="{{PRIMARY}}" stroke-width="3"/>
</svg>
''',
    'lightning': '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <polygon points="38,6 14,44 32,44 24,74 52,34 34,34" fill="{{PRIMARY}}" stroke="#B45309" stroke-width="2" stroke-linejoin="round"/>
</svg>
''',
    'volcano': '''
<svg viewBox="0 0 100 80" xmlns="http://www.w3.org/2000/svg">
  <polygon points="10,72 38,26 62,26 90,72" fill="#78350F"/>
  <path d="M38 26 Q50 36 62 26 L56 44 Q50 36 44 46 Z" fill="#EF4444"/>
  <path d="M44 22 C44 10 56 10 56 22" fill="#F97316"/>
  <circle cx="44" cy="12" r="5" fill="#94A3B8" opacity="0.8"/>
  <circle cx="58" cy="10" r="6" fill="#CBD5E1" opacity="0.8"/>
</svg>
''',
    'island': '''
<svg viewBox="0 0 104 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 58 Q52 38 90 58 Z" fill="#FDE68A"/>
  <path d="M48 48 Q46 30 52 18" fill="none" stroke="#92400E" stroke-width="5" stroke-linecap="round"/>
  <path d="M52 18 C36 14 28 22 26 28 C38 24 46 22 52 18 Z" fill="{{PRIMARY}}"/>
  <path d="M52 18 C66 12 76 20 78 28 C66 24 58 22 52 18 Z" fill="{{PRIMARY}}"/>
  <path d="M6 62 Q30 56 54 62 Q78 68 98 62" fill="none" stroke="#0EA5E9" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'ocean': '''
<svg viewBox="0 0 104 60" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 26 Q22 14 38 26 T70 26 T98 26 V54 H6 Z" fill="{{PRIMARY}}" opacity="0.85"/>
  <path d="M6 38 Q22 26 38 38 T70 38 T98 38" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>
</svg>
''',
    // === ANIMALES Y BIOLOGÍA ===
    'cat': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <polygon points="18,32 22,10 36,24" fill="{{PRIMARY}}"/>
  <polygon points="58,32 54,10 40,24" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="42" r="22" fill="{{PRIMARY}}"/>
  <circle cx="30" cy="39" r="3" fill="#0F172A"/>
  <circle cx="46" cy="39" r="3" fill="#0F172A"/>
  <polygon points="35,45 41,45 38,49" fill="#FDA4AF"/>
  <path d="M32 52 Q38 56 44 52" fill="none" stroke="#0F172A" stroke-width="2" stroke-linecap="round"/>
</svg>
''',
    'dog': '''
<svg viewBox="0 0 80 76" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="18" cy="38" rx="9" ry="18" fill="{{PRIMARY}}" opacity="0.8"/>
  <ellipse cx="62" cy="38" rx="9" ry="18" fill="{{PRIMARY}}" opacity="0.8"/>
  <circle cx="40" cy="40" r="22" fill="{{PRIMARY}}"/>
  <ellipse cx="40" cy="48" rx="12" ry="9" fill="#FEF3C7"/>
  <circle cx="32" cy="35" r="3" fill="#0F172A"/>
  <circle cx="48" cy="35" r="3" fill="#0F172A"/>
  <ellipse cx="40" cy="44" rx="4.5" ry="3" fill="#0F172A"/>
</svg>
''',
    'bird': '''
<svg viewBox="0 0 84 68" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="42" cy="40" rx="22" ry="16" fill="{{PRIMARY}}"/>
  <circle cx="58" cy="28" r="12" fill="{{PRIMARY}}"/>
  <polygon points="69,26 80,30 69,34" fill="#F59E0B"/>
  <circle cx="61" cy="26" r="2.2" fill="#0F172A"/>
  <path d="M26 38 C36 28 48 34 46 44 C38 48 28 46 26 38 Z" fill="#FFFFFF" opacity="0.35"/>
</svg>
''',
    'fish': '''
<svg viewBox="0 0 92 60" xmlns="http://www.w3.org/2000/svg">
  <polygon points="24,30 6,14 6,46" fill="{{PRIMARY}}" opacity="0.82"/>
  <ellipse cx="52" cy="30" rx="30" ry="18" fill="{{PRIMARY}}"/>
  <circle cx="68" cy="26" r="3.2" fill="#FFFFFF"/>
  <circle cx="69" cy="26" r="1.6" fill="#0F172A"/>
  <path d="M44 18 Q50 30 44 42" fill="none" stroke="#FFFFFF" stroke-width="2.5" opacity="0.5"/>
</svg>
''',
    'butterfly': '''
<svg viewBox="0 0 88 72" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="26" cy="28" rx="18" ry="14" fill="{{PRIMARY}}"/>
  <ellipse cx="62" cy="28" rx="18" ry="14" fill="{{PRIMARY}}"/>
  <ellipse cx="28" cy="48" rx="13" ry="11" fill="{{PRIMARY}}" opacity="0.8"/>
  <ellipse cx="60" cy="48" rx="13" ry="11" fill="{{PRIMARY}}" opacity="0.8"/>
  <rect x="41" y="18" width="6" height="38" rx="3" fill="#1E293B"/>
</svg>
''',
    'bee': '''
<svg viewBox="0 0 84 68" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="34" cy="20" rx="12" ry="10" fill="#E0F2FE" stroke="#38BDF8" stroke-width="2"/>
  <ellipse cx="50" cy="20" rx="12" ry="10" fill="#E0F2FE" stroke="#38BDF8" stroke-width="2"/>
  <ellipse cx="42" cy="40" rx="24" ry="16" fill="#FACC15" stroke="#1E293B" stroke-width="2.2"/>
  <rect x="30" y="25" width="7" height="30" fill="#1E293B"/>
  <rect x="44" y="25" width="7" height="30" fill="#1E293B"/>
  <circle cx="58" cy="37" r="2.5" fill="#1E293B"/>
</svg>
''',
    'owl': '''
<svg viewBox="0 0 72 82" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="36" cy="46" rx="24" ry="28" fill="{{PRIMARY}}"/>
  <circle cx="26" cy="34" r="10" fill="#FFFFFF"/>
  <circle cx="46" cy="34" r="10" fill="#FFFFFF"/>
  <circle cx="26" cy="34" r="4.5" fill="#0F172A"/>
  <circle cx="46" cy="34" r="4.5" fill="#0F172A"/>
  <polygon points="32,42 40,42 36,49" fill="#F59E0B"/>
</svg>
''',
    'whale': '''
<svg viewBox="0 0 104 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 44 C16 24 40 16 66 20 C84 22 92 34 92 46 C92 56 78 58 54 58 H26 C18 58 16 52 16 44 Z" fill="{{PRIMARY}}"/>
  <path d="M18 46 L4 34 L10 50 L4 56 Z" fill="{{PRIMARY}}"/>
  <circle cx="76" cy="38" r="2.8" fill="#FFFFFF"/>
  <path d="M56 18 Q54 8 46 8" fill="none" stroke="#38BDF8" stroke-width="3" stroke-linecap="round"/>
  <path d="M58 18 Q60 8 68 8" fill="none" stroke="#38BDF8" stroke-width="3" stroke-linecap="round"/>
</svg>
''',
    'dinosaur': '''
<svg viewBox="0 0 96 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 64 C24 58 30 48 34 38 C38 26 48 16 62 16 C72 16 78 22 78 30 C78 36 72 40 62 40 H54 C54 52 58 60 64 70 H52 L48 58 H36 L34 70 H22 Z" fill="{{PRIMARY}}"/>
  <circle cx="68" cy="24" r="2.5" fill="#FFFFFF"/>
</svg>
''',
    'cell': '''
<svg viewBox="0 0 84 84" xmlns="http://www.w3.org/2000/svg">
  <path d="M42 8 C66 8 76 24 74 44 C72 66 58 76 38 74 C16 72 8 56 10 38 C12 18 22 8 42 8 Z" fill="{{PRIMARY}}" opacity="0.24" stroke="{{PRIMARY}}" stroke-width="4"/>
  <circle cx="42" cy="42" r="14" fill="{{PRIMARY}}"/>
  <circle cx="24" cy="30" r="4" fill="#10B981"/>
  <ellipse cx="58" cy="54" rx="7" ry="4" fill="#F59E0B" transform="rotate(-30 58 54)"/>
</svg>
''',
    'bacteria': '''
<svg viewBox="0 0 84 84" xmlns="http://www.w3.org/2000/svg">
  <circle cx="42" cy="42" r="22" fill="{{PRIMARY}}"/>
  <g stroke="{{PRIMARY}}" stroke-width="4" stroke-linecap="round">
    <line x1="42" y1="8" x2="42" y2="18"/><line x1="42" y1="66" x2="42" y2="76"/>
    <line x1="8" y1="42" x2="18" y2="42"/><line x1="66" y1="42" x2="76" y2="42"/>
    <line x1="18" y1="18" x2="25" y2="25"/><line x1="59" y1="59" x2="66" y2="66"/>
    <line x1="66" y1="18" x2="59" y2="25"/><line x1="25" y1="59" x2="18" y2="66"/>
  </g>
  <circle cx="35" cy="38" r="4" fill="#FFFFFF" opacity="0.7"/>
  <circle cx="48" cy="48" r="3" fill="#FFFFFF" opacity="0.7"/>
</svg>
''',
    'lungs': '''
<svg viewBox="0 0 88 76" xmlns="http://www.w3.org/2000/svg">
  <line x1="44" y1="10" x2="44" y2="34" stroke="#64748B" stroke-width="5" stroke-linecap="round"/>
  <path d="M40 24 C22 24 12 40 14 58 C16 66 28 68 38 62 V24 Z" fill="{{PRIMARY}}"/>
  <path d="M48 24 C66 24 76 40 74 58 C72 66 60 68 50 62 V24 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'eye': '''
<svg viewBox="0 0 92 58" xmlns="http://www.w3.org/2000/svg">
  <path d="M8 29 Q46 4 84 29 Q46 54 8 29 Z" fill="#FFFFFF" stroke="#1E293B" stroke-width="3.2"/>
  <circle cx="46" cy="29" r="13" fill="{{PRIMARY}}"/>
  <circle cx="46" cy="29" r="6" fill="#0F172A"/>
  <circle cx="50" cy="25" r="2.5" fill="#FFFFFF"/>
</svg>
''',
    'seed': '''
<svg viewBox="0 0 72 78" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 64 H58" stroke="#92400E" stroke-width="5" stroke-linecap="round"/>
  <path d="M36 62 V32" stroke="#10B981" stroke-width="4" stroke-linecap="round"/>
  <path d="M36 38 C22 36 16 24 22 18 C30 18 36 28 36 38 Z" fill="{{PRIMARY}}"/>
  <path d="M36 32 C50 30 56 18 50 12 C42 12 36 22 36 32 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    // === COMIDA Y COTIDIANO ===
    'apple': '''
<svg viewBox="0 0 72 78" xmlns="http://www.w3.org/2000/svg">
  <path d="M36 22 C20 18 12 32 14 48 C16 64 26 70 36 66 C46 70 56 64 58 48 C60 32 52 18 36 22 Z" fill="{{PRIMARY}}"/>
  <path d="M36 22 Q38 12 44 10" fill="none" stroke="#78350F" stroke-width="3.2" stroke-linecap="round"/>
  <path d="M38 18 C46 10 54 14 50 22 C46 24 40 22 38 18 Z" fill="#10B981"/>
</svg>
''',
    'banana': '''
<svg viewBox="0 0 80 72" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 48 C28 56 54 48 64 16 C70 28 62 56 36 62 C22 64 14 56 14 48 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'pizza': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <polygon points="38,10 10,64 66,64" fill="#FDE047" stroke="#D97706" stroke-width="2.5" stroke-linejoin="round"/>
  <path d="M10 64 Q38 72 66 64" fill="none" stroke="#D97706" stroke-width="7" stroke-linecap="round"/>
  <circle cx="38" cy="36" r="5" fill="{{PRIMARY}}"/>
  <circle cx="28" cy="52" r="5" fill="{{PRIMARY}}"/>
  <circle cx="48" cy="50" r="5" fill="{{PRIMARY}}"/>
</svg>
''',
    'bread': '''
<svg viewBox="0 0 88 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="20" width="68" height="34" rx="16" fill="{{PRIMARY}}"/>
  <line x1="28" y1="22" x2="34" y2="34" stroke="#FEF3C7" stroke-width="3" stroke-linecap="round"/>
  <line x1="44" y1="22" x2="50" y2="34" stroke="#FEF3C7" stroke-width="3" stroke-linecap="round"/>
  <line x1="60" y1="22" x2="66" y2="34" stroke="#FEF3C7" stroke-width="3" stroke-linecap="round"/>
</svg>
''',
    'coffee': '''
<svg viewBox="0 0 80 76" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 26 H56 V50 C56 62 46 68 36 68 C26 68 16 62 16 50 Z" fill="{{PRIMARY}}"/>
  <path d="M56 32 H64 C68 32 68 48 64 48 H56" fill="none" stroke="{{PRIMARY}}" stroke-width="4.5"/>
  <path d="M28 18 Q30 10 26 8" fill="none" stroke="#94A3B8" stroke-width="2.6" stroke-linecap="round"/>
  <path d="M42 18 Q44 10 40 8" fill="none" stroke="#94A3B8" stroke-width="2.6" stroke-linecap="round"/>
</svg>
''',
    'water_drop': '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M32 8 C48 30 56 42 56 54 C56 66 45 74 32 74 C19 74 8 66 8 54 C8 42 16 30 32 8 Z" fill="{{PRIMARY}}"/>
  <path d="M22 48 C22 56 26 62 32 64" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.65"/>
</svg>
''',
    'cake': '''
<svg viewBox="0 0 80 78" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="34" width="52" height="36" rx="6" fill="{{PRIMARY}}"/>
  <path d="M14 44 Q24 52 34 44 T54 44 T66 44" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>
  <rect x="37" y="18" width="6" height="16" rx="2" fill="#FDE047"/>
  <path d="M40 8 C44 13 44 18 40 18 C36 18 36 13 40 8 Z" fill="#F97316"/>
</svg>
''',
    'carrot': '''
<svg viewBox="0 0 68 82" xmlns="http://www.w3.org/2000/svg">
  <path d="M24 24 C20 12 28 8 34 18 C40 8 48 12 44 24 Z" fill="#10B981"/>
  <path d="M20 26 Q34 20 48 26 L36 74 Q34 78 32 74 Z" fill="{{PRIMARY}}"/>
</svg>
''',
    'egg': '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M32 10 C48 10 56 36 56 52 C56 66 46 72 32 72 C18 72 8 66 8 52 C8 36 16 10 32 10 Z" fill="#FEF3C7" stroke="{{PRIMARY}}" stroke-width="3"/>
</svg>
''',
    // === TECNOLOGÍA, HERRAMIENTAS Y OBJETOS ===
    'phone': '''
<svg viewBox="0 0 58 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="6" width="38" height="72" rx="8" fill="#1E293B"/>
  <rect x="15" y="14" width="28" height="50" rx="3" fill="{{PRIMARY}}"/>
  <circle cx="29" cy="71" r="3" fill="#94A3B8"/>
</svg>
''',
    'tablet': '''
<svg viewBox="0 0 76 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="6" width="56" height="72" rx="8" fill="#1E293B"/>
  <rect x="16" y="14" width="44" height="52" rx="3" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="72" r="2.8" fill="#94A3B8"/>
</svg>
''',
    'camera': '''
<svg viewBox="0 0 88 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M28 16 L34 8 H54 L60 16 Z" fill="{{PRIMARY}}"/>
  <rect x="10" y="16" width="68" height="44" rx="8" fill="{{PRIMARY}}"/>
  <circle cx="44" cy="38" r="14" fill="#1E293B" stroke="#FFFFFF" stroke-width="3"/>
  <circle cx="44" cy="38" r="6" fill="#38BDF8"/>
</svg>
''',
    'microphone': '''
<svg viewBox="0 0 64 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="20" y="10" width="24" height="36" rx="12" fill="{{PRIMARY}}"/>
  <path d="M12 36 C12 52 52 52 52 36" fill="none" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
  <line x1="32" y1="50" x2="32" y2="72" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
  <line x1="20" y1="72" x2="44" y2="72" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'headphones': '''
<svg viewBox="0 0 84 74" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 44 V36 C16 20 28 10 42 10 C56 10 68 20 68 36 V44" fill="none" stroke="#1E293B" stroke-width="5" stroke-linecap="round"/>
  <rect x="8" y="38" width="14" height="24" rx="6" fill="{{PRIMARY}}"/>
  <rect x="62" y="38" width="14" height="24" rx="6" fill="{{PRIMARY}}"/>
</svg>
''',
    'wifi': '''
<svg viewBox="0 0 84 68" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 26 Q42 2 74 26" fill="none" stroke="{{PRIMARY}}" stroke-width="5.5" stroke-linecap="round"/>
  <path d="M22 38 Q42 22 62 38" fill="none" stroke="{{PRIMARY}}" stroke-width="5.5" stroke-linecap="round"/>
  <path d="M33 50 Q42 42 51 50" fill="none" stroke="{{PRIMARY}}" stroke-width="5.5" stroke-linecap="round"/>
  <circle cx="42" cy="59" r="5" fill="{{PRIMARY}}"/>
</svg>
''',
    'satellite': '''
<svg viewBox="0 0 92 72" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="24" width="24" height="20" rx="3" fill="#38BDF8" stroke="#1E293B" stroke-width="2"/>
  <rect x="60" y="24" width="24" height="20" rx="3" fill="#38BDF8" stroke="#1E293B" stroke-width="2"/>
  <rect x="34" y="18" width="24" height="32" rx="6" fill="{{PRIMARY}}"/>
  <line x1="46" y1="50" x2="46" y2="64" stroke="#1E293B" stroke-width="3"/>
  <circle cx="46" cy="64" r="4" fill="#F59E0B"/>
</svg>
''',
    'telescope': '''
<svg viewBox="0 0 92 78" xmlns="http://www.w3.org/2000/svg">
  <line x1="46" y1="42" x2="28" y2="72" stroke="#475569" stroke-width="4" stroke-linecap="round"/>
  <line x1="46" y1="42" x2="64" y2="72" stroke="#475569" stroke-width="4" stroke-linecap="round"/>
  <g transform="rotate(-24 46 34)">
    <rect x="14" y="26" width="64" height="16" rx="4" fill="{{PRIMARY}}"/>
    <rect x="74" y="23" width="10" height="22" rx="3" fill="#1E293B"/>
  </g>
</svg>
''',
    'hourglass': '''
<svg viewBox="0 0 68 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="8" width="40" height="6" rx="3" fill="#1E293B"/>
  <rect x="14" y="70" width="40" height="6" rx="3" fill="#1E293B"/>
  <path d="M20 14 H48 L34 42 L48 70 H20 L34 42 Z" fill="{{PRIMARY}}" opacity="0.25" stroke="{{PRIMARY}}" stroke-width="3" stroke-linejoin="round"/>
  <polygon points="24,68 44,68 34,50" fill="{{PRIMARY}}"/>
</svg>
''',
    'calendar': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="14" width="56" height="54" rx="8" fill="#FFFFFF" stroke="#CBD5E1" stroke-width="2.5"/>
  <rect x="10" y="14" width="56" height="18" rx="8" fill="{{PRIMARY}}"/>
  <circle cx="26" cy="44" r="4" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="44" r="4" fill="#94A3B8"/>
  <circle cx="50" cy="44" r="4" fill="#94A3B8"/>
  <circle cx="26" cy="56" r="4" fill="#94A3B8"/>
  <circle cx="38" cy="56" r="4" fill="#10B981"/>
</svg>
''',
    'envelope': '''
<svg viewBox="0 0 88 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="10" width="72" height="46" rx="6" fill="{{PRIMARY}}"/>
  <polyline points="10,12 44,38 78,12" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linejoin="round"/>
</svg>
''',
    'key': '''
<svg viewBox="0 0 88 52" xmlns="http://www.w3.org/2000/svg">
  <circle cx="24" cy="26" r="14" fill="none" stroke="{{PRIMARY}}" stroke-width="6"/>
  <line x1="38" y1="26" x2="80" y2="26" stroke="{{PRIMARY}}" stroke-width="6" stroke-linecap="round"/>
  <line x1="64" y1="26" x2="64" y2="38" stroke="{{PRIMARY}}" stroke-width="5" stroke-linecap="round"/>
  <line x1="76" y1="26" x2="76" y2="36" stroke="{{PRIMARY}}" stroke-width="5" stroke-linecap="round"/>
</svg>
''',
    'lock': '''
<svg viewBox="0 0 68 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M20 34 V24 C20 14 48 14 48 24 V34" fill="none" stroke="#475569" stroke-width="6" stroke-linecap="round"/>
  <rect x="12" y="34" width="44" height="38" rx="8" fill="{{PRIMARY}}"/>
  <circle cx="34" cy="51" r="5" fill="#FFFFFF"/>
</svg>
''',
    'shield': '''
<svg viewBox="0 0 72 82" xmlns="http://www.w3.org/2000/svg">
  <path d="M36 6 L64 18 V42 C64 60 50 72 36 78 C22 72 8 60 8 42 V18 Z" fill="{{PRIMARY}}"/>
  <path d="M36 14 L56 22 V42 C56 55 46 64 36 69 V14 Z" fill="#FFFFFF" opacity="0.22"/>
</svg>
''',
    'sword': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <g transform="rotate(45 38 38)">
    <polygon points="38,6 44,16 44,50 32,50 32,16" fill="#CBD5E1" stroke="#475569" stroke-width="2"/>
    <rect x="24" y="48" width="28" height="6" rx="3" fill="{{PRIMARY}}"/>
    <rect x="35" y="54" width="6" height="14" rx="2" fill="#78350F"/>
  </g>
</svg>
''',
    'crown': '''
<svg viewBox="0 0 88 64" xmlns="http://www.w3.org/2000/svg">
  <polygon points="10,54 14,18 32,36 44,12 56,36 74,18 78,54" fill="{{PRIMARY}}" stroke="#B45309" stroke-width="2.5" stroke-linejoin="round"/>
  <circle cx="44" cy="44" r="4" fill="#EF4444"/>
</svg>
''',
    'diamond': '''
<svg viewBox="0 0 80 72" xmlns="http://www.w3.org/2000/svg">
  <polygon points="22,12 58,12 74,30 40,66 6,30" fill="{{PRIMARY}}"/>
  <polygon points="22,12 58,12 40,30" fill="#FFFFFF" opacity="0.35"/>
</svg>
''',
    'gift': '''
<svg viewBox="0 0 76 78" xmlns="http://www.w3.org/2000/svg">
  <rect x="12" y="30" width="52" height="40" rx="6" fill="{{PRIMARY}}"/>
  <rect x="8" y="22" width="60" height="12" rx="4" fill="{{PRIMARY}}" opacity="0.85"/>
  <rect x="34" y="22" width="8" height="48" fill="#FEF08A"/>
  <circle cx="30" cy="16" r="7" fill="none" stroke="#FEF08A" stroke-width="4"/>
  <circle cx="46" cy="16" r="7" fill="none" stroke="#FEF08A" stroke-width="4"/>
</svg>
''',
    'backpack': '''
<svg viewBox="0 0 74 82" xmlns="http://www.w3.org/2000/svg">
  <path d="M26 20 C26 10 48 10 48 20" fill="none" stroke="#1E293B" stroke-width="4"/>
  <rect x="14" y="20" width="46" height="54" rx="14" fill="{{PRIMARY}}"/>
  <rect x="22" y="44" width="30" height="20" rx="6" fill="#FFFFFF" opacity="0.28"/>
</svg>
''',
    'umbrella': '''
<svg viewBox="0 0 84 82" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 42 C10 20 26 10 42 10 C58 10 74 20 74 42 Z" fill="{{PRIMARY}}"/>
  <path d="M42 42 V68 C42 74 52 74 52 68" fill="none" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'lantern': '''
<svg viewBox="0 0 64 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="20" y="14" width="24" height="8" rx="3" fill="#1E293B"/>
  <rect x="16" y="22" width="32" height="42" rx="8" fill="#FEF08A" stroke="{{PRIMARY}}" stroke-width="4"/>
  <rect x="20" y="64" width="24" height="8" rx="3" fill="#1E293B"/>
  <circle cx="32" cy="43" r="8" fill="#F59E0B"/>
</svg>
''',
    'hammer': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <g transform="rotate(-45 38 38)">
    <rect x="34" y="26" width="8" height="44" rx="3" fill="#92400E"/>
    <rect x="16" y="14" width="44" height="16" rx="4" fill="{{PRIMARY}}"/>
  </g>
</svg>
''',
    'wrench': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <g transform="rotate(-45 38 38)">
    <rect x="33" y="24" width="10" height="44" rx="5" fill="{{PRIMARY}}"/>
    <path d="M24 12 C24 26 52 26 52 12 L44 12 V20 H32 V12 Z" fill="{{PRIMARY}}"/>
  </g>
</svg>
''',
    'scissors': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <line x1="24" y1="54" x2="62" y2="16" stroke="#64748B" stroke-width="5" stroke-linecap="round"/>
  <line x1="52" y1="54" x2="14" y2="16" stroke="#64748B" stroke-width="5" stroke-linecap="round"/>
  <circle cx="20" cy="58" r="9" fill="none" stroke="{{PRIMARY}}" stroke-width="4.5"/>
  <circle cx="56" cy="58" r="9" fill="none" stroke="{{PRIMARY}}" stroke-width="4.5"/>
</svg>
''',
    'paintbrush': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <g transform="rotate(45 38 38)">
    <rect x="34" y="26" width="8" height="42" rx="4" fill="#92400E"/>
    <path d="M30 26 C30 14 38 8 38 8 C38 8 46 14 46 26 Z" fill="{{PRIMARY}}"/>
  </g>
</svg>
''',
    'guitar': '''
<svg viewBox="0 0 76 86" xmlns="http://www.w3.org/2000/svg">
  <rect x="34" y="6" width="8" height="34" rx="3" fill="#78350F"/>
  <circle cx="38" cy="58" r="20" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="44" r="13" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="54" r="6" fill="#1E293B"/>
</svg>
''',
    'piano': '''
<svg viewBox="0 0 92 64" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="10" width="76" height="44" rx="6" fill="#FFFFFF" stroke="#1E293B" stroke-width="3"/>
  <rect x="20" y="10" width="8" height="26" rx="2" fill="#1E293B"/>
  <rect x="36" y="10" width="8" height="26" rx="2" fill="#1E293B"/>
  <rect x="56" y="10" width="8" height="26" rx="2" fill="#1E293B"/>
  <rect x="70" y="10" width="8" height="26" rx="2" fill="#1E293B"/>
</svg>
''',
    'drum': '''
<svg viewBox="0 0 84 72" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="24" width="56" height="36" rx="6" fill="{{PRIMARY}}"/>
  <ellipse cx="42" cy="24" rx="28" ry="10" fill="#FEF3C7" stroke="#1E293B" stroke-width="2.5"/>
  <polyline points="18,30 30,54 42,30 54,54 66,30" fill="none" stroke="#FFFFFF" stroke-width="2.5"/>
</svg>
''',
    'bell': '''
<svg viewBox="0 0 72 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 56 C16 32 22 16 36 16 C50 16 56 32 56 56 L62 62 H10 Z" fill="{{PRIMARY}}"/>
  <circle cx="36" cy="68" r="6" fill="#B45309"/>
</svg>
''',
    'megaphone': '''
<svg viewBox="0 0 92 68" xmlns="http://www.w3.org/2000/svg">
  <polygon points="14,28 74,10 74,56 14,38" fill="{{PRIMARY}}" stroke="#1E293B" stroke-width="2" stroke-linejoin="round"/>
  <rect x="22" y="40" width="10" height="20" rx="4" fill="#1E293B"/>
</svg>
''',
    'bank': '''
<svg viewBox="0 0 96 80" xmlns="http://www.w3.org/2000/svg">
  <polygon points="8,30 48,10 88,30" fill="{{PRIMARY}}"/>
  <rect x="14" y="32" width="10" height="32" fill="#CBD5E1"/>
  <rect x="34" y="32" width="10" height="32" fill="#CBD5E1"/>
  <rect x="52" y="32" width="10" height="32" fill="#CBD5E1"/>
  <rect x="72" y="32" width="10" height="32" fill="#CBD5E1"/>
  <rect x="8" y="64" width="80" height="8" rx="3" fill="{{PRIMARY}}"/>
</svg>
''',
    'shopping_cart': '''
<svg viewBox="0 0 92 74" xmlns="http://www.w3.org/2000/svg">
  <polyline points="8,14 20,14 30,50 76,50 84,22 24,22" fill="none" stroke="{{PRIMARY}}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="36" cy="62" r="6" fill="#1E293B"/>
  <circle cx="70" cy="62" r="6" fill="#1E293B"/>
</svg>
''',
    // === 3D, CIENCIA Y FÍSICA ===
    'cube': '''
<svg viewBox="0 0 80 80" xmlns="http://www.w3.org/2000/svg">
  <polygon points="40,10 70,26 40,42 10,26" fill="{{PRIMARY}}" opacity="0.72"/>
  <polygon points="10,26 40,42 40,72 10,56" fill="{{PRIMARY}}"/>
  <polygon points="70,26 40,42 40,72 70,56" fill="{{PRIMARY}}" opacity="0.52"/>
</svg>
''',
    'sphere': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <circle cx="38" cy="38" r="28" fill="{{PRIMARY}}"/>
  <ellipse cx="28" cy="26" rx="10" ry="6" fill="#FFFFFF" opacity="0.45" transform="rotate(-30 28 26)"/>
</svg>
''',
    'cylinder': '''
<svg viewBox="0 0 76 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="14" y="20" width="48" height="46" fill="{{PRIMARY}}" opacity="0.85"/>
  <ellipse cx="38" cy="66" rx="24" ry="9" fill="{{PRIMARY}}"/>
  <ellipse cx="38" cy="20" rx="24" ry="9" fill="#FFFFFF" opacity="0.35" stroke="{{PRIMARY}}" stroke-width="2.5"/>
</svg>
''',
    'cone': '''
<svg viewBox="0 0 76 84" xmlns="http://www.w3.org/2000/svg">
  <polygon points="38,10 12,66 64,66" fill="{{PRIMARY}}"/>
  <ellipse cx="38" cy="66" rx="26" ry="8" fill="{{PRIMARY}}" opacity="0.7"/>
</svg>
''',
    'dice': '''
<svg viewBox="0 0 72 72" xmlns="http://www.w3.org/2000/svg">
  <rect x="10" y="10" width="52" height="52" rx="12" fill="{{PRIMARY}}"/>
  <circle cx="25" cy="25" r="4.5" fill="#FFFFFF"/>
  <circle cx="47" cy="25" r="4.5" fill="#FFFFFF"/>
  <circle cx="36" cy="36" r="4.5" fill="#FFFFFF"/>
  <circle cx="25" cy="47" r="4.5" fill="#FFFFFF"/>
  <circle cx="47" cy="47" r="4.5" fill="#FFFFFF"/>
</svg>
''',
    'beaker': '''
<svg viewBox="0 0 76 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 14 H60 V64 C60 70 55 74 48 74 H28 C21 74 16 70 16 64 Z" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.8"/>
  <rect x="19" y="42" width="38" height="29" rx="4" fill="{{PRIMARY}}" opacity="0.85"/>
  <line x1="22" y1="28" x2="32" y2="28" stroke="#64748B" stroke-width="2"/>
  <line x1="22" y1="40" x2="36" y2="40" stroke="#64748B" stroke-width="2"/>
</svg>
''',
    'test_tube': '''
<svg viewBox="0 0 54 84" xmlns="http://www.w3.org/2000/svg">
  <rect x="16" y="10" width="22" height="62" rx="11" fill="#FFFFFF" stroke="#1E293B" stroke-width="2.8"/>
  <rect x="19" y="38" width="16" height="31" rx="8" fill="{{PRIMARY}}"/>
  <line x1="12" y1="10" x2="42" y2="10" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'spring': '''
<svg viewBox="0 0 60 88" xmlns="http://www.w3.org/2000/svg">
  <polyline points="30,8 30,18 14,26 46,36 14,46 46,56 14,66 30,72 30,82" fill="none" stroke="{{PRIMARY}}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
    'pendulum': '''
<svg viewBox="0 0 76 84" xmlns="http://www.w3.org/2000/svg">
  <line x1="14" y1="12" x2="62" y2="12" stroke="#1E293B" stroke-width="5" stroke-linecap="round"/>
  <line x1="38" y1="12" x2="54" y2="62" stroke="#475569" stroke-width="3"/>
  <circle cx="54" cy="64" r="12" fill="{{PRIMARY}}"/>
</svg>
''',
    'lens': '''
<svg viewBox="0 0 76 76" xmlns="http://www.w3.org/2000/svg">
  <circle cx="32" cy="32" r="20" fill="#E0F2FE" stroke="{{PRIMARY}}" stroke-width="5"/>
  <line x1="47" y1="47" x2="66" y2="66" stroke="#1E293B" stroke-width="7" stroke-linecap="round"/>
</svg>
''',
    'wave': '''
<svg viewBox="0 0 104 58" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 29 Q18 6 30 29 T54 29 T78 29 T98 29" fill="none" stroke="{{PRIMARY}}" stroke-width="5" stroke-linecap="round"/>
</svg>
''',
    // === TRANSPORTE Y ESPACIO ===
    'motorcycle': '''
<svg viewBox="0 0 108 62" xmlns="http://www.w3.org/2000/svg">
  <circle cx="24" cy="44" r="13" fill="#1E293B"/>
  <circle cx="24" cy="44" r="6" fill="#CBD5E1"/>
  <circle cx="84" cy="44" r="13" fill="#1E293B"/>
  <circle cx="84" cy="44" r="6" fill="#CBD5E1"/>
  <path d="M24 44 L44 26 H70 L84 44" fill="none" stroke="{{PRIMARY}}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
    'truck': '''
<svg viewBox="0 0 116 66" xmlns="http://www.w3.org/2000/svg">
  <rect x="8" y="14" width="68" height="36" rx="5" fill="{{PRIMARY}}"/>
  <path d="M76 24 H98 L108 36 V50 H76 Z" fill="{{PRIMARY}}" opacity="0.82"/>
  <rect x="82" y="28" width="16" height="10" rx="2" fill="#E0F2FE"/>
  <circle cx="28" cy="52" r="9" fill="#1E293B"/>
  <circle cx="88" cy="52" r="9" fill="#1E293B"/>
</svg>
''',
    'ship': '''
<svg viewBox="0 0 104 78" xmlns="http://www.w3.org/2000/svg">
  <line x1="50" y1="10" x2="50" y2="48" stroke="#475569" stroke-width="4"/>
  <polygon points="50,12 82,44 50,44" fill="{{PRIMARY}}"/>
  <polygon points="48,18 24,44 48,44" fill="{{PRIMARY}}" opacity="0.72"/>
  <polygon points="12,48 92,48 78,66 26,66" fill="#1E293B"/>
</svg>
''',
    'submarine': '''
<svg viewBox="0 0 108 66" xmlns="http://www.w3.org/2000/svg">
  <rect x="44" y="14" width="16" height="16" rx="4" fill="{{PRIMARY}}"/>
  <ellipse cx="54" cy="42" rx="40" ry="16" fill="{{PRIMARY}}"/>
  <circle cx="38" cy="42" r="5" fill="#E0F2FE"/>
  <circle cx="54" cy="42" r="5" fill="#E0F2FE"/>
  <circle cx="70" cy="42" r="5" fill="#E0F2FE"/>
</svg>
''',
    'helicopter': '''
<svg viewBox="0 0 108 68" xmlns="http://www.w3.org/2000/svg">
  <line x1="18" y1="12" x2="86" y2="12" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
  <line x1="52" y1="12" x2="52" y2="24" stroke="#1E293B" stroke-width="4"/>
  <ellipse cx="56" cy="36" rx="26" ry="15" fill="{{PRIMARY}}"/>
  <line x1="30" y1="36" x2="8" y2="32" stroke="{{PRIMARY}}" stroke-width="6" stroke-linecap="round"/>
  <line x1="38" y1="56" x2="76" y2="56" stroke="#1E293B" stroke-width="4" stroke-linecap="round"/>
</svg>
''',
    'ufo': '''
<svg viewBox="0 0 104 64" xmlns="http://www.w3.org/2000/svg">
  <path d="M32 30 C32 14 72 14 72 30 Z" fill="#38BDF8" opacity="0.8"/>
  <ellipse cx="52" cy="34" rx="42" ry="13" fill="{{PRIMARY}}"/>
  <circle cx="30" cy="36" r="4" fill="#FEF08A"/>
  <circle cx="52" cy="38" r="4" fill="#FEF08A"/>
  <circle cx="74" cy="36" r="4" fill="#FEF08A"/>
</svg>
''',
    'planet': '''
<svg viewBox="0 0 84 84" xmlns="http://www.w3.org/2000/svg">
  <circle cx="42" cy="42" r="26" fill="{{PRIMARY}}"/>
  <circle cx="32" cy="34" r="6" fill="#FFFFFF" opacity="0.28"/>
  <circle cx="52" cy="50" r="8" fill="#000000" opacity="0.12"/>
</svg>
''',
    'saturn': '''
<svg viewBox="0 0 104 72" xmlns="http://www.w3.org/2000/svg">
  <circle cx="52" cy="36" r="20" fill="{{PRIMARY}}"/>
  <ellipse cx="52" cy="36" rx="44" ry="11" fill="none" stroke="#F59E0B" stroke-width="5" transform="rotate(-18 52 36)"/>
</svg>
''',
    'comet': '''
<svg viewBox="0 0 96 64" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 14 Q36 22 66 36 Q38 42 18 48 Z" fill="#FDE047" opacity="0.65"/>
  <circle cx="72" cy="38" r="14" fill="{{PRIMARY}}"/>
</svg>
''',
  };
}
