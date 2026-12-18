/// Utilidad para convertir comandos LaTeX comunes a símbolos Unicode limpios
/// antes de pintarlos en el lienzo, píldoras, tarjetas de fórmulas o subtítulos.
///
/// Garantiza que nunca aparezca código LaTeX crudo (`\Rightarrow`, `\frac`,
/// `\times`, `$...$`, etc.) en pantalla.
class MathTextSanitizer {
  MathTextSanitizer._();

  static const Map<String, String> _commandMap = {
    r'\Leftrightarrow': '⇔',
    r'\leftrightarrow': '↔',
    r'\Rightarrow': '⇒',
    r'\Leftarrow': '⇐',
    r'\rightarrow': '→',
    r'\leftarrow': '←',
    r'\implies': '⇒',
    r'\iff': '⇔',
    r'\to': '→',
    r'\times': '×',
    r'\cdot': '·',
    r'\div': '÷',
    r'\pm': '±',
    r'\mp': '∓',
    r'\leq': '≤',
    r'\le': '≤',
    r'\geq': '≥',
    r'\ge': '≥',
    r'\neq': '≠',
    r'\ne': '≠',
    r'\approx': '≈',
    r'\equiv': '≡',
    r'\propto': '∝',
    r'\infty': '∞',
    r'\degree': '°',
    r'\circ': '°',
    r'\angle': '∠',
    r'\triangle': 'Δ',
    r'\Delta': 'Δ',
    r'\delta': 'δ',
    r'\Sigma': 'Σ',
    r'\sum': 'Σ',
    r'\Omega': 'Ω',
    r'\omega': 'ω',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\theta': 'θ',
    r'\lambda': 'λ',
    r'\mu': 'μ',
    r'\pi': 'π',
    r'\phi': 'φ',
    r'\sqrt': '√',
    r'\therefore': '∴',
    r'\because': '∵',
    r'\in': '∈',
    r'\notin': '∉',
    r'\subset': '⊂',
    r'\cup': '∪',
    r'\cap': '∩',
    r'\emptyset': '∅',
    r'\%': '%',
  };

  static const Map<String, String> _superscripts = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '+': '⁺',
    '-': '⁻',
    'n': 'ⁿ',
    'i': 'ⁱ',
  };

  static const Map<String, String> _subscripts = {
    '0': '₀',
    '1': '₁',
    '2': '₂',
    '3': '₃',
    '4': '₄',
    '5': '₅',
    '6': '₆',
    '7': '₇',
    '8': '₈',
    '9': '₉',
    '+': '₊',
    '-': '₋',
    'n': 'ₙ',
    'x': 'ₓ',
    'i': 'ᵢ',
  };

  /// Convierte cualquier cadena que pueda contener comandos LaTeX a Unicode limpio.
  static String sanitize(String input) {
    if (input.isEmpty) return input;
    var s = input;

    // 1. Elimina delimitadores matemáticos LaTeX ($...$, $$...$$, \(...\), \[...\])
    s = s
        .replaceAll(r'$$', '')
        .replaceAll(r'\(', '')
        .replaceAll(r'\)', '')
        .replaceAll(r'\[', '')
        .replaceAll(r'\]', '');
    // Quita signos $ que rodean expresiones (sin dañar precios como "$50")
    s = s.replaceAllMapped(
      RegExp(r'\$([^$\n]+?)\$'),
      (m) => m.group(1) ?? '',
    );

    // 2. Desenvuelve \text{...}, \mathrm{...}, \mathbf{...}, \textbf{...}
    s = s.replaceAllMapped(
      RegExp(r'\\(?:text|mathrm|mathbf|textbf|mathit|operatorname)\{([^{}]*)\}'),
      (m) => m.group(1) ?? '',
    );

    // 3. Convierte fracciones simples \frac{a}{b} -> a/b o (a)/(b)
    for (int i = 0; i < 3; i++) {
      final before = s;
      s = s.replaceAllMapped(
        RegExp(r'\\d?frac\{([^{}]+)\}\{([^{}]+)\}'),
        (m) {
          final num = (m.group(1) ?? '').trim();
          final den = (m.group(2) ?? '').trim();
          final simpleNum = RegExp(r'^[a-zA-Z0-9π]+$').hasMatch(num);
          final simpleDen = RegExp(r'^[a-zA-Z0-9π]+$').hasMatch(den);
          final left = simpleNum ? num : '($num)';
          final right = simpleDen ? den : '($den)';
          return '$left/$right';
        },
      );
      if (s == before) break;
    }

    // 4. Convierte raíces \sqrt[3]{x} -> ∛x y \sqrt{x} -> √x o √(x)
    s = s.replaceAllMapped(
      RegExp(r'\\sqrt\[3\]\{([^{}]+)\}'),
      (m) {
        final inner = (m.group(1) ?? '').trim();
        final isSimple = RegExp(r'^[a-zA-Z0-9]+$').hasMatch(inner);
        return isSimple ? '∛$inner' : '∛($inner)';
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'\\sqrt\{([^{}]+)\}'),
      (m) {
        final inner = (m.group(1) ?? '').trim();
        final isSimple = RegExp(r'^[a-zA-Z0-9]+$').hasMatch(inner);
        return isSimple ? '√$inner' : '√($inner)';
      },
    );

    // 4b. Limpia funciones trigonométricas/logarítmicas LaTeX (\sin, \cos, \tan, \log, \ln, \lim)
    s = s.replaceAllMapped(
      RegExp(r'\\(sin|sen|cos|tan|cot|sec|csc|log|ln|lim)(?![a-zA-Z])'),
      (m) => m.group(1) ?? '',
    );

    // 5. Quita modificadores de tamaño \left, \right (sin afectar \leftarrow/\rightarrow)
    s = s
        .replaceAll(RegExp(r'\\left(?![a-zA-Z])'), '')
        .replaceAll(RegExp(r'\\right(?![a-zA-Z])'), '')
        .replaceAll(r'\,', ' ')
        .replaceAll(r'\;', ' ')
        .replaceAll(r'\!', '');

    // 6. Reemplaza comandos LaTeX por Unicode (ordenados por longitud descendente)
    final keys = _commandMap.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final cmd in keys) {
      if (s.contains(cmd)) {
        // Evita reemplazar prefijos parciales de otros comandos (ej. \le dentro de \left)
        final escaped = RegExp.escape(cmd);
        s = s.replaceAll(RegExp('$escaped(?![a-zA-Z])'), _commandMap[cmd]!);
      }
    }

    // 7. Convierte grados ^\circ o ^{°}
    s = s.replaceAll('^{°}', '°').replaceAll('^°', '°');

    // 8. Superíndices: ^{2}, ^{-1}, ^2, ^n
    s = s.replaceAllMapped(
      RegExp(r'\^\{([0-9+\-ni]+)\}'),
      (m) => _mapChars(m.group(1)!, _superscripts),
    );
    s = s.replaceAllMapped(
      RegExp(r'\^([0-9ni])(?![0-9a-zA-Z])'),
      (m) => _mapChars(m.group(1)!, _superscripts),
    );

    // 9. Subíndices: _{1}, _{n}, _1, _0, _n
    s = s.replaceAllMapped(
      RegExp(r'_\{([0-9+\-nxi]+)\}'),
      (m) => _mapChars(m.group(1)!, _subscripts),
    );
    s = s.replaceAllMapped(
      RegExp(r'(?<=[a-zA-Z])_([0-9nxi])(?![0-9a-zA-Z_])'),
      (m) => _mapChars(m.group(1)!, _subscripts),
    );

    // 10. Limpia llaves residuales simples y espacios dobles
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return s;
  }

  static String? sanitizeNullable(String? input) {
    if (input == null) return null;
    return sanitize(input);
  }

  static String _mapChars(String raw, Map<String, String> table) {
    final buf = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      buf.write(table[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Diccionario integral de pronunciación natural en español para la voz masculina de KAI:
  /// - Elimina Markdown crudo (`**`, `__`, `###`, backticks, emojis, URLs, marcas ✓/✗)
  ///   para que el motor de voz nunca lea símbolos ni se trabe.
  /// - Pronuncia siglas de corrido y sin deletrear (`ESFM` -> `esfem`, `KAI` -> `Kai`,
  ///   `MESCP`, `UA`, `CPE`, `MRU`, `MRUV`, `pH`, `IA`).
  /// - Verbaliza matemáticas, física, química, rangos de años, operadores (`=`, `+`, `-`,
  ///   `<`, `>`, `×`, `÷`, `·`, `/`), precios bolivianos y unidades del SI con fluidez.
  static String toNaturalSpanishSpeech(String input) {
    if (input.trim().isEmpty) return '';

    // 1. Limpieza de bloques de código, URLs, emojis, íconos y marcas Markdown crudas
    var s = input
        .replaceAll(
          RegExp(
            r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE00}-\u{FE0F}\u{200D}]',
            unicode: true,
          ),
          '',
        )
        .replaceAll(RegExp(r'[✓✔✗✘✅❌▪▸►◆◇★☆]'), '')
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*•]\s+', multiLine: true), '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('~~', '')
        .replaceAll(RegExp(r'[`«»“”"]'), '')
        .replaceAll(RegExp(r'(?<!\S)\*(?=\S)|(?<=\S)\*(?!\S)'), '');

    // Normalizar marca del tutor para pronunciación natural sin deletreo
    s = s
        .replaceAll(
          RegExp(r'\b(?:robo[\s\-_]?bot|robo[\s\-_]?nova|robobot)\b',
              caseSensitive: false),
          'Kai',
        )
        .replaceAll(RegExp(r'\bKAI\b'), 'Kai');

    // 2. Fracciones LaTeX antes de convertirlas a barra: \frac{a}{b} -> a sobre b
    for (int i = 0; i < 3; i++) {
      final before = s;
      s = s.replaceAllMapped(
        RegExp(r'\\d?frac\{([^{}]+)\}\{([^{}]+)\}'),
        (m) => ' ${(m.group(1) ?? '').trim()} sobre ${(m.group(2) ?? '').trim()} ',
      );
      if (s == before) break;
    }

    // 3. Exponentes y subíndices complejos en LaTeX antes de sanitizar a Unicode
    s = s.replaceAllMapped(
      RegExp(r'\^\{-1\}'),
      (_) => ' elevado a la menos uno ',
    );
    s = s.replaceAllMapped(
      RegExp(r'\^\{-([0-9]+)\}'),
      (m) => ' elevado a la menos ${m.group(1)} ',
    );
    s = s.replaceAllMapped(
      RegExp(r'\^\{([^{}]+)\}'),
      (m) => _verbalizeExponent((m.group(1) ?? '').trim()),
    );
    s = s.replaceAllMapped(
      RegExp(r'\^([0-9nxyNXY])(?![0-9a-zA-Z])'),
      (m) => _verbalizeExponent((m.group(1) ?? '').trim()),
    );
    s = s.replaceAllMapped(
      RegExp(r'(?<=[a-zA-Z0-9\)\]])_\{([^{}]+)\}'),
      (m) => _verbalizeSubscript((m.group(1) ?? '').trim()),
    );
    s = s.replaceAllMapped(
      RegExp(r'(?<=[a-zA-Z])_([0-9a-zA-Z])(?![0-9a-zA-Z_])'),
      (m) => _verbalizeSubscript((m.group(1) ?? '').trim()),
    );

    // 4. Sanitizar el resto de comandos LaTeX a Unicode limpio
    s = sanitize(s);

    // 5. Quitar encabezados técnicos de escena
    s = s.replaceFirst(RegExp(r'^(Escena\s*\d+\s*[:.-]\s*)'), '');

    // 6. Precios bolivianos y divisas (antes de abreviaturas generales)
    s = s.replaceAllMapped(
      RegExp(r'\bBs\.?\s*(\d+)[,.](\d{1,2})\b', caseSensitive: false),
      (m) {
        final entero = m.group(1)!;
        final cents = m.group(2)!.padRight(2, '0');
        final unidad = entero == '1' ? 'boliviano' : 'bolivianos';
        return '$entero $unidad con $cents centavos';
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'\b(\d+)[,.](\d{1,2})\s*Bs\.?(?!\w)', caseSensitive: false),
      (m) {
        final entero = m.group(1)!;
        final cents = m.group(2)!.padRight(2, '0');
        final unidad = entero == '1' ? 'boliviano' : 'bolivianos';
        return '$entero $unidad con $cents centavos';
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'\bBs\.?\s*(\d+)\b', caseSensitive: false),
      (m) {
        final n = m.group(1)!;
        return '$n ${n == '1' ? 'boliviano' : 'bolivianos'}';
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'\b(\d+)\s*Bs\.?(?!\w)', caseSensitive: false),
      (m) {
        final n = m.group(1)!;
        return '$n ${n == '1' ? 'boliviano' : 'bolivianos'}';
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'(?:\$us\.?|USD)\s*(\d+(?:[.,]\d+)?)', caseSensitive: false),
      (m) => '${m.group(1)} dólares',
    );
    s = s.replaceAllMapped(
      RegExp(r'\$(\d+(?:[.,]\d+)?)'),
      (m) => '${m.group(1)} dólares',
    );

    // 6b. Rangos de años y cifras (ej. "1900–1960", "1990-2020") antes de guiones/resta
    s = s.replaceAllMapped(
      RegExp(r'\b(1\d{3}|20\d{2})\s*[–—-]\s*(1\d{3}|20\d{2}|\d{2})\b'),
      (m) => '${m.group(1)} a ${m.group(2)}',
    );

    // 7. Unidades de Física y Química (más específicas primero)
    s = s
        .replaceAll('m/s²', ' metros por segundo al cuadrado')
        .replaceAll('m/s^2', ' metros por segundo al cuadrado')
        .replaceAll('m/s', ' metros por segundo')
        .replaceAll('km/h', ' kilómetros por hora')
        .replaceAll('kg/m³', ' kilogramos por metro cúbico')
        .replaceAll('g/cm³', ' gramos por centímetro cúbico')
        .replaceAll('km²', ' kilómetros cuadrados')
        .replaceAll('cm²', ' centímetros cuadrados')
        .replaceAll('mm²', ' milímetros cuadrados')
        .replaceAll('m²', ' metros cuadrados')
        .replaceAll('cm³', ' centímetros cúbicos')
        .replaceAll('m³', ' metros cúbicos')
        .replaceAll('°C', ' grados Celsius')
        .replaceAll('°F', ' grados Fahrenheit')
        .replaceAll('N·m', ' newtons por metro')
        .replaceAll('ΣFy', 'sumatoria de fuerzas en ye')
        .replaceAll('ΣFx', 'sumatoria de fuerzas en equis')
        .replaceAll('ΣF', 'sumatoria de fuerzas')
        .replaceAll('H₂O', 'hache dos o')
        .replaceAll('H2O', 'hache dos o')
        .replaceAll('CO₂', 'ce o dos')
        .replaceAll('CO2', 'ce o dos')
        .replaceAll('O₂', 'oxígeno')
        .replaceAll('N₂', 'nitrógeno')
        .replaceAll('H₂', 'hidrógeno')
        .replaceAll('CH₄', 'metano')
        .replaceAll('CH4', 'metano')
        .replaceAll('NH₃', 'amoníaco')
        .replaceAll('NH3', 'amoníaco')
        .replaceAll(RegExp(r'\bHCl\b'), 'ácido clorhídrico')
        .replaceAll(RegExp(r'\bNaOH\b'), 'hidróxido de sodio')
        .replaceAll('H₂SO₄', 'ácido sulfúrico')
        .replaceAll('H2SO4', 'ácido sulfúrico')
        .replaceAll('NaCl', 'cloruro de sodio');

    // Unidades detrás de números (evita alterar palabras normales)
    s = s
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*°(?![CF])'), (m) => '${m.group(1)} grados')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*kPa\b'), (m) => '${m.group(1)} kilopascales')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*Pa\b'), (m) => '${m.group(1)} pascales')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*MHz\b'), (m) => '${m.group(1)} megahercios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*kHz\b'), (m) => '${m.group(1)} kilohercios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*Hz\b'), (m) => '${m.group(1)} hercios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*kW\b'), (m) => '${m.group(1)} kilovatios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*W\b'), (m) => '${m.group(1)} vatios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*kV\b'), (m) => '${m.group(1)} kilovoltios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*V\b'), (m) => '${m.group(1)} voltios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*mA\b'), (m) => '${m.group(1)} miliamperios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*A\b'), (m) => '${m.group(1)} amperios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*Ω'), (m) => '${m.group(1)} ohmios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*J\b'), (m) => '${m.group(1)} julios')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*N\b'), (m) => '${m.group(1)} newtons')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*atm\b'), (m) => '${m.group(1)} atmósferas')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*kg\b', caseSensitive: false), (m) => '${m.group(1)} kilogramos')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*mg\b', caseSensitive: false), (m) => '${m.group(1)} miligramos')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*km\b', caseSensitive: false), (m) => '${m.group(1)} kilómetros')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*cm\b', caseSensitive: false), (m) => '${m.group(1)} centímetros')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*mm\b', caseSensitive: false), (m) => '${m.group(1)} milímetros')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*ml\b', caseSensitive: false), (m) => '${m.group(1)} mililitros')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*ha\b', caseSensitive: false), (m) => '${m.group(1)} hectáreas')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*pp\b', caseSensitive: false), (m) => '${m.group(1)} puntos porcentuales')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)M\b'), (m) => '${m.group(1)} millones')
        .replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s+M\b'), (m) => '${m.group(1)} molar');

    // 8. Fracciones comunes y manejo inteligente de '/' (sin afectar fechas dd/mm/aaaa)
    s = s
        .replaceAll(RegExp(r'\bESFM\s*/\s*UA\b', caseSensitive: false), 'esfem y Unidad Académica')
        .replaceAll(RegExp(r'\bc/u\b', caseSensitive: false), 'cada uno')
        .replaceAll(RegExp(r'\bs/n\b', caseSensitive: false), 'sin número')
        .replaceAll(RegExp(r'(?<!\d)1/2(?!\d)'), 'un medio')
        .replaceAll(RegExp(r'(?<!\d)1/3(?!\d)'), 'un tercio')
        .replaceAll(RegExp(r'(?<!\d)2/3(?!\d)'), 'dos tercios')
        .replaceAll(RegExp(r'(?<!\d)1/4(?!\d)'), 'un cuarto')
        .replaceAll(RegExp(r'(?<!\d)3/4(?!\d)'), 'tres cuartos');
    // Divisiones matemáticas con barra (ej. "12 / 4", "V / R", "3/5") preservando fechas (06/08/1825)
    s = s.replaceAllMapped(
      RegExp(r'(?<!\d/)(\d+(?:[.,]\d+)?|[A-Za-z][₀-₉]?)\s*/\s*(\d+(?:[.,]\d+)?|[A-Za-z][₀-₉]?)(?!/\d)'),
      (m) {
        final left = m.group(1)!;
        final right = m.group(2)!;
        // Evitar convertir pares cortos de palabras como "y/o"
        if (left.toLowerCase() == 'y' && right.toLowerCase() == 'o') {
          return 'y o';
        }
        return '$left sobre $right';
      },
    );
    // Pares de palabras con barra ("sí/no", "Física/Química", "básico/profundo") -> " o "
    s = s.replaceAllMapped(
      RegExp(r'([A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{2,})\s*/\s*([A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{2,})'),
      (m) => '${m.group(1)} o ${m.group(2)}',
    );

    // 9. Superíndices y subíndices Unicode -> lenguaje natural
    s = s
        .replaceAll('⁻¹', ' elevado a la menos uno')
        .replaceAll('⁻²', ' elevado a la menos dos')
        .replaceAll('⁻³', ' elevado a la menos tres')
        .replaceAll('²', ' al cuadrado')
        .replaceAll('³', ' al cubo')
        .replaceAll('⁴', ' a la cuarta')
        .replaceAll('⁵', ' a la quinta')
        .replaceAll('⁶', ' a la sexta')
        .replaceAll('⁷', ' a la séptima')
        .replaceAll('⁸', ' a la octava')
        .replaceAll('⁹', ' a la novena')
        .replaceAll('ⁿ', ' elevado a la ene')
        .replaceAll('ⁱ', ' elevado a la i')
        .replaceAll('₀', ' sub cero')
        .replaceAll('₁', ' sub uno')
        .replaceAll('₂', ' sub dos')
        .replaceAll('₃', ' sub tres')
        .replaceAll('₄', ' sub cuatro')
        .replaceAll('₅', ' sub cinco')
        .replaceAll('₆', ' sub seis')
        .replaceAll('₇', ' sub siete')
        .replaceAll('₈', ' sub ocho')
        .replaceAll('₉', ' sub nueve')
        .replaceAll('ₙ', ' sub ene')
        .replaceAll('ₓ', ' sub equis')
        .replaceAll('ᵢ', ' sub i');

    // 10. Raíces y funciones trigonométricas/logarítmicas (consumiendo el paréntesis de cierre)
    s = s
        .replaceAllMapped(
          RegExp(r'∛\(([^()]+)\)'),
          (m) => ' raíz cúbica de ${m.group(1)} ',
        )
        .replaceAllMapped(
          RegExp(r'√\(([^()]+)\)'),
          (m) => ' raíz cuadrada de ${m.group(1)} ',
        )
        .replaceAll('∛', ' raíz cúbica de ')
        .replaceAll('√', ' raíz cuadrada de ')
        .replaceAllMapped(
          RegExp(r'\b(?:sen|sin)\s*\(([^()]+)\)', caseSensitive: false),
          (m) => 'seno de ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\bcos\s*\(([^()]+)\)', caseSensitive: false),
          (m) => 'coseno de ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\btan\s*\(([^()]+)\)', caseSensitive: false),
          (m) => 'tangente de ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\bln\s*\(([^()]+)\)', caseSensitive: false),
          (m) => 'logaritmo natural de ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\blog\s*\(([^()]+)\)', caseSensitive: false),
          (m) => 'logaritmo de ${m.group(1)}',
        );

    // 10b. Operadores matemáticos, letras griegas y símbolos (sin trabar la lectura)
    // Punto medio '·': solo es "por" entre variables/números matemáticos (ej. C₁·V₁, I · R, 2·3);
    // entre palabras (ej. "KAI · Física", "Plan · Diario") funciona como pausa natural (", ").
    s = s.replaceAllMapped(
      RegExp(
        r'(?<=(?:^|[\s(])(?:\d+|[A-Za-z][₀-₉²³]?)|[₀-₉²³\)])\s*·\s*(?=(?:\d+|[A-Za-z][₀-₉²³]?)(?:$|[\s),.:;?!])|\()',
      ),
      (_) => ' por ',
    );
    s = s
        .replaceAll('·', ', ')
        .replaceAll('<=>', ', si y solo si ')
        .replaceAll('⇔', ', si y solo si ')
        .replaceAll('=>', ', por lo tanto ')
        .replaceAll('⇒', ', por lo tanto ')
        .replaceAll('->', ' hacia ')
        .replaceAll('→', ' hacia ')
        .replaceAll('<=', ' menor o igual que ')
        .replaceAll('>=', ' mayor o igual que ')
        .replaceAll('!=', ' distinto de ')
        .replaceAll('×', ' por ')
        .replaceAll('÷', ' dividido entre ')
        .replaceAll('±', ' más o menos ')
        .replaceAll('≈', ' aproximadamente igual a ')
        .replaceAllMapped(RegExp(r'~\s*(\d)'), (m) => 'aproximadamente ${m.group(1)}')
        .replaceAll('~', ' aproximadamente ')
        .replaceAll('≤', ' menor o igual que ')
        .replaceAll('≥', ' mayor o igual que ')
        .replaceAll('≠', ' distinto de ')
        .replaceAll('<', ' menor que ')
        .replaceAll('>', ' mayor que ')
        .replaceAll('=', ' igual a ')
        .replaceAllMapped(
          RegExp(r'(?<=[0-9a-zA-Z\)])\s*\*\s*(?=[0-9a-zA-Z\(])'),
          (_) => ' por ',
        )
        .replaceAllMapped(
          RegExp(r'(?<=[0-9a-zA-Z%\)])\s*\+\s*(?=[0-9a-zA-Z\(])'),
          (_) => ' más ',
        )
        .replaceAllMapped(
          RegExp(r'(?<=^|[\s(,;:])\+(?=\d)'),
          (_) => 'más ',
        )
        .replaceAll('−', ' menos ')
        .replaceAllMapped(
          RegExp(r'(?<=[0-9a-zA-Z%\)])\s+-\s+(?=[0-9a-zA-Z\(])'),
          (_) => ' menos ',
        )
        .replaceAllMapped(
          RegExp(r'(?<=^|[\s(,;:])-(?=\d)'),
          (_) => 'menos ',
        )
        .replaceAll('∞', ' infinito ')
        .replaceAll('π', ' pi ')
        .replaceAll('θ', ' teta ')
        .replaceAll('α', ' alfa ')
        .replaceAll('β', ' beta ')
        .replaceAll('γ', ' gamma ')
        .replaceAll('Δ', ' delta ')
        .replaceAll('λ', ' lambda ')
        .replaceAll('μ', ' mu ')
        .replaceAll('ω', ' omega ')
        .replaceAll('Ω', ' ohmios ')
        .replaceAll('Σ', ' la sumatoria de ')
        .replaceAll('%', ' por ciento')
        .replaceAll('&', ' y ')
        .replaceAllMapped(RegExp(r'#(\d+)'), (m) => 'número ${m.group(1)}')
        .replaceAll('|', ', ')
        .replaceAll('•', ', ')
        .replaceAll('—', ', ')
        .replaceAll('–', ', ')
        .replaceAll(RegExp(r'[\[\]{}]'), ' ');

    // 11. Abreviaciones académicas, bolivianas (ESFM -> "esfem" de corrido sin deletrear) y generales
    s = s
        .replaceAll(RegExp(r'\bESFMs\b', caseSensitive: false), 'esfems')
        .replaceAll(RegExp(r'\bESFM\b', caseSensitive: false), 'esfem')
        .replaceAll(RegExp(r'\bU\.A\.|\bUA\b'), 'Unidad Académica')
        .replaceAll(RegExp(r'\bMESCP\b'), 'Modelo Educativo Sociocomunitario Productivo')
        .replaceAll(RegExp(r'\bCPE\b'), 'Constitución Política del Estado')
        .replaceAll(RegExp(r'\bPSP\b'), 'Proyecto Socioproductivo')
        .replaceAll(RegExp(r'\bPDC\b'), 'Plan de Desarrollo Curricular')
        .replaceAll(RegExp(r'\bSEP\b'), 'Sistema Educativo Plurinacional')
        .replaceAll(RegExp(r'\bMINEDU\b'), 'Ministerio de Educación')
        .replaceAll(RegExp(r'\bMRUV\b'), 'movimiento rectilíneo uniformemente variado')
        .replaceAll(RegExp(r'\bMRU\b'), 'movimiento rectilíneo uniforme')
        .replaceAll(RegExp(r'\bpH\b'), 'pe hache')
        .replaceAll(RegExp(r'\bIA\b'), 'inteligencia artificial')
        .replaceAllMapped(
          RegExp(r'\b(en\s+el|sistema|unidades)\s+SI\b'),
          (m) => '${m.group(1)} Sistema Internacional',
        )
        .replaceAll('1.er', 'primer')
        .replaceAll('1er', 'primer')
        .replaceAll('1.°', 'primero')
        .replaceAll('2.°', 'segundo')
        .replaceAll('3.er', 'tercer')
        .replaceAll('3.°', 'tercero')
        .replaceAll('5.°', 'quinto')
        .replaceAll('N.º', 'número')
        .replaceAll('N°', 'número')
        .replaceAll(RegExp(r'\bNo\.(?=\s*\d)'), 'número')
        .replaceAll(RegExp(r'\bArts\.(?!\w)', caseSensitive: false), 'artículos')
        .replaceAll(RegExp(r'\bArt\.(?!\w)', caseSensitive: false), 'artículo')
        .replaceAll(RegExp(r'\binc\.(?!\w)', caseSensitive: false), 'inciso')
        .replaceAll(RegExp(r'\bpágs\.(?!\w)|\bpags\.(?!\w)', caseSensitive: false), 'páginas')
        .replaceAll(RegExp(r'\bpág\.(?!\w)|\bpag\.(?!\w)', caseSensitive: false), 'página')
        .replaceAll(RegExp(r'\bcap\.(?!\w)', caseSensitive: false), 'capítulo')
        .replaceAll(RegExp(r'\bp\.\s*ej\.(?!\w)|\bej\.(?!\w)', caseSensitive: false), 'por ejemplo')
        .replaceAll(RegExp(r'\betc\.(?!\w)', caseSensitive: false), 'etcétera')
        .replaceAll(RegExp(r'\bvs\.?(?!\w)', caseSensitive: false), 'versus')
        .replaceAll(RegExp(r'\baprox\.(?!\w)', caseSensitive: false), 'aproximadamente')
        .replaceAll(RegExp(r'\bmáx\.(?!\w)|\bmax\.(?!\w)', caseSensitive: false), 'máximo')
        .replaceAll(RegExp(r'\bmín\.(?!\w)|\bmin\.(?!\w)', caseSensitive: false), 'mínimo')
        .replaceAll(RegExp(r'\bpreg\.(?!\w)', caseSensitive: false), 'preguntas')
        .replaceAll(RegExp(r'\bmin\b', caseSensitive: false), 'minutos')
        .replaceAll(RegExp(r'\bseg\.(?!\w)', caseSensitive: false), 'segundos')
        .replaceAll(RegExp(r'\bhrs\.(?!\w)|\bhs\.(?!\w)', caseSensitive: false), 'horas')
        .replaceAll(RegExp(r'\bPte\.(?!\w)'), 'Presidente')
        .replaceAll(RegExp(r'\bDra\.(?!\w)'), 'Doctora')
        .replaceAll(RegExp(r'\bDr\.(?!\w)'), 'Doctor')
        .replaceAll(RegExp(r'\bLic\.(?!\w)'), 'Licenciado')
        .replaceAll(RegExp(r'\bProf\.(?!\w)'), 'Profesor')
        .replaceAll(RegExp(r'\bIng\.(?!\w)'), 'Ingeniero')
        .replaceAll(RegExp(r'\bSra\.(?!\w)'), 'Señora')
        .replaceAll(RegExp(r'\bSr\.(?!\w)'), 'Señor')
        .replaceAll(RegExp(r'\bUds\.(?!\w)'), 'ustedes')
        .replaceAll(RegExp(r'\bUd\.(?!\w)'), 'usted')
        .replaceAll(RegExp(r'\ba\.C\.(?!\w)'), 'antes de Cristo')
        .replaceAll(RegExp(r'\bd\.C\.(?!\w)'), 'después de Cristo')
        .replaceAll(RegExp(r'\bBs\.?(?!\w)'), 'bolivianos');

    // 12. Puntuación y espacios limpios para respiración natural de inicio a fin
    s = s
        .replaceAllMapped(
          RegExp(r'([.!?;:,])\s*\n+'),
          (m) => '${m.group(1)!} ',
        )
        .replaceAll(RegExp(r'\n+'), '. ')
        .replaceAll(RegExp(r',\s*,+'), ', ')
        .replaceAll(RegExp(r'\.\s*\.+'), '. ')
        .replaceAllMapped(
          RegExp(r'([!?])\s*\.+'),
          (m) => '${m.group(1)!} ',
        )
        .replaceAll(RegExp(r':\s*\.+'), ': ')
        .replaceAllMapped(
          RegExp(r'\s+([.,;:!?])'),
          (m) => m.group(1)!,
        )
        .replaceAll(RegExp(r'^[.,;:\s]+'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    return s;
  }

  /// Divide una respuesta preparada en bloques naturales por oración/cláusula
  /// para que el motor TTS lea de inicio a fin sin trabarse ni cortarse.
  static List<String> splitIntoNaturalSpeechChunks(
    String cleanText, {
    int maxChunkChars = 220,
  }) {
    final trimmed = cleanText.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.length <= maxChunkChars) return [trimmed];

    final sentences = trimmed
        .split(RegExp(r'(?<=[.!?;:])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final chunks = <String>[];
    final current = StringBuffer();

    for (final sentence in sentences) {
      if (sentence.length > maxChunkChars) {
        if (current.isNotEmpty) {
          chunks.add(current.toString().trim());
          current.clear();
        }
        // Intentar dividir por comas primero antes de cortar por palabras
        final clauses = sentence
            .split(RegExp(r'(?<=,)\s+'))
            .map((c) => c.trim())
            .where((c) => c.isNotEmpty);
        final sub = StringBuffer();
        for (final clause in clauses) {
          if (clause.length > maxChunkChars) {
            if (sub.isNotEmpty) {
              chunks.add(sub.toString().trim());
              sub.clear();
            }
            final words = clause.split(RegExp(r'\s+'));
            final wordBuf = StringBuffer();
            for (final w in words) {
              if (wordBuf.length + w.length + 1 > maxChunkChars &&
                  wordBuf.isNotEmpty) {
                chunks.add(wordBuf.toString().trim());
                wordBuf.clear();
              }
              if (wordBuf.isNotEmpty) wordBuf.write(' ');
              wordBuf.write(w);
            }
            if (wordBuf.isNotEmpty) chunks.add(wordBuf.toString().trim());
            continue;
          }
          if (sub.isNotEmpty && sub.length + clause.length + 1 > maxChunkChars) {
            chunks.add(sub.toString().trim());
            sub.clear();
          }
          if (sub.isNotEmpty) sub.write(' ');
          sub.write(clause);
        }
        if (sub.isNotEmpty) chunks.add(sub.toString().trim());
        continue;
      }

      if (current.isNotEmpty &&
          current.length + sentence.length + 1 > maxChunkChars) {
        chunks.add(current.toString().trim());
        current.clear();
      }
      if (current.isNotEmpty) current.write(' ');
      current.write(sentence);
    }

    if (current.isNotEmpty) {
      chunks.add(current.toString().trim());
    }
    return chunks;
  }

  static String _verbalizeExponent(String exp) {
    switch (exp.toLowerCase()) {
      case '2':
        return ' al cuadrado ';
      case '3':
        return ' al cubo ';
      case '4':
        return ' a la cuarta ';
      case '5':
        return ' a la quinta ';
      case '6':
        return ' a la sexta ';
      case '7':
        return ' a la séptima ';
      case '8':
        return ' a la octava ';
      case '9':
        return ' a la novena ';
      case 'n':
        return ' elevado a la ene ';
      case 'x':
        return ' elevado a la equis ';
      case 'y':
        return ' elevado a la ye ';
      default:
        return ' elevado a $exp ';
    }
  }

  static String _verbalizeSubscript(String sub) {
    switch (sub.toLowerCase()) {
      case '0':
        return ' sub cero ';
      case '1':
        return ' sub uno ';
      case '2':
        return ' sub dos ';
      case '3':
        return ' sub tres ';
      case '4':
        return ' sub cuatro ';
      case '5':
        return ' sub cinco ';
      case 'n':
        return ' sub ene ';
      case 'x':
        return ' sub equis ';
      case 'y':
        return ' sub ye ';
      case 'i':
        return ' sub i ';
      case 'f':
        return ' sub efe ';
      default:
        return ' sub $sub ';
    }
  }
}
