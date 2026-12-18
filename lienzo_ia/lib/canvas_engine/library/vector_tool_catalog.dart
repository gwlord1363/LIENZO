/// Catálogo optimizado de **220+ herramientas vectoriales temáticas** listas
/// para cualquier asignatura o tipo de respuesta (Matemáticas, Estadística,
/// Física, Química, Biología, Geografía, Historia, Economía, Lenguaje, Música,
/// Lógica, Informática, Pedagogía y Productividad).
///
/// Cada entrada mapea una herramienta de 1 palabra (ej. `ohm_law`, `dna_helix`,
/// `supply_demand`, `normal_dist`, `bolivia_regions`, `ishikawa`, `sql_joins`)
/// a uno de los 30 motores paramétricos de [ExtendedVectorToolPainter] o a los
/// 25 motores de [StemToolPainter], con **valores por defecto inteligentes**
/// para que la IA ahorre 70-85% de tokens en sus respuestas JSON.
class VectorToolPreset {
  /// Tipo de elemento vectorial final (`chartKind`) en [ExtendedVectorToolPainter],
  /// [StemToolPainter], [ChartVectorPainter] o familia universal.
  final String engine;

  /// Color temático sugerido cuando la IA no especifica `color`.
  final String defaultColor;

  /// Parámetros por defecto específicos del dominio (se fusionan debajo de lo
  /// que envíe la IA para que cualquier campo del JSON sobrescriba al preset).
  final Map<String, dynamic> defaults;

  const VectorToolPreset(
    this.engine, {
    this.defaultColor = '#4F46E5',
    this.defaults = const {},
  });
}

class VectorToolCatalog {
  VectorToolCatalog._();

  /// Más de **220 herramientas vectoriales** con nombre semántico directo
  /// (en inglés y español) para cubrir prácticamente cualquier tema educativo.
  static const Map<String, VectorToolPreset> catalog = {
    // =========================================================================
    // A. MATEMÁTICAS, ÁLGEBRA, CÁLCULO Y GEOMETRÍA (55 herramientas)
    // =========================================================================
    'polar_plot': VectorToolPreset('polar_plot', defaultColor: '#8B5CF6'),
    'polar_rose': VectorToolPreset('polar_plot', defaultColor: '#EC4899', defaults: {'curve': 'rose', 'petals': 4}),
    'cardioid': VectorToolPreset('polar_plot', defaultColor: '#F43F5E', defaults: {'curve': 'cardioid', 'formula': 'r = 1 + cos(θ)'}),
    'archimedes_spiral': VectorToolPreset('polar_plot', defaultColor: '#0EA5E9', defaults: {'curve': 'spiral', 'formula': 'r = a·θ'}),
    'conic_ellipse': VectorToolPreset('polar_plot', defaultColor: '#6366F1', defaults: {'curve': 'ellipse', 'formula': 'x²/a² + y²/b² = 1'}),
    'conic_hyperbola': VectorToolPreset('polar_plot', defaultColor: '#EF4444', defaults: {'curve': 'rose', 'petals': 2, 'formula': 'x²/a² − y²/b² = 1'}),
    'fibonacci_spiral': VectorToolPreset('polar_plot', defaultColor: '#F59E0B', defaults: {'curve': 'spiral', 'formula': 'Espiral áurea φ ≈ 1.618'}),
    'vector_plane': VectorToolPreset('vector_plane', defaultColor: '#2563EB'),
    'vector_addition': VectorToolPreset('vector_plane', defaultColor: '#2563EB', defaults: {'resultant': true}),
    'vector_components': VectorToolPreset('vector_plane', defaultColor: '#0EA5E9', defaults: {'components': true, 'resultant': false, 'vectors': [{'dx': 4, 'dy': 3, 'label': 'V'}]}),
    'vector_parallelogram': VectorToolPreset('vector_plane', defaultColor: '#4F46E5', defaults: {'resultant': true}),
    'dot_product': VectorToolPreset('vector_plane', defaultColor: '#7C3AED', defaults: {'resultant': false, 'vectors': [{'dx': 4, 'dy': 1, 'label': 'u'}, {'dx': 2, 'dy': 3, 'label': 'v'}]}),
    'complex_plane': VectorToolPreset('vector_plane', defaultColor: '#9333EA', defaults: {'components': true, 'resultant': false, 'vectors': [{'dx': 3, 'dy': 4, 'label': 'z=3+4i'}]}),
    'set_operations': VectorToolPreset('set_operations', defaultColor: '#4F46E5'),
    'set_union': VectorToolPreset('set_operations', defaultColor: '#2563EB', defaults: {'op': 'union'}),
    'set_intersection': VectorToolPreset('set_operations', defaultColor: '#7C3AED', defaults: {'op': 'intersection'}),
    'set_difference': VectorToolPreset('set_operations', defaultColor: '#F59E0B', defaults: {'op': 'difference'}),
    'set_symmetric_diff': VectorToolPreset('set_operations', defaultColor: '#EC4899', defaults: {'op': 'symmetric'}),
    'set_complement': VectorToolPreset('set_operations', defaultColor: '#06B6D4', defaults: {'op': 'complement'}),
    'venn_3': VectorToolPreset('venn_three', defaultColor: '#3B82F6'),
    'venn_three': VectorToolPreset('venn_three', defaultColor: '#3B82F6'),
    'pythagoras_steps': VectorToolPreset('equation_steps', defaultColor: '#2563EB', defaults: {'steps': [{'eq': 'a² + b² = c²', 'op': 'Teorema'}, {'eq': '3² + 4² = c²', 'op': 'Sustituir'}, {'eq': 'c = √25 = 5', 'op': 'Raíz'}]}),
    'quadratic_formula': VectorToolPreset('equation_steps', defaultColor: '#7C3AED', defaults: {'steps': [{'eq': 'ax² + bx + c = 0', 'op': 'Forma'}, {'eq': 'Δ = b² − 4ac', 'op': 'Discriminante'}, {'eq': 'x = (−b ± √Δ) / 2a', 'op': 'Raíces'}]}),
    'linear_system': VectorToolPreset('equation_steps', defaultColor: '#0EA5E9', defaults: {'steps': [{'eq': 'x + y = 10', 'op': 'Ec. 1'}, {'eq': 'x − y = 2', 'op': 'Ec. 2'}, {'eq': '2x = 12 ⇒ x = 6, y = 4', 'op': 'Suma'}]}),
    'factoring_steps': VectorToolPreset('equation_steps', defaultColor: '#10B981', defaults: {'steps': [{'eq': 'x² + 5x + 6', 'op': 'Trinomio'}, {'eq': '(x + 2)(x + 3)', 'op': 'Factores'}]}),
    'rule_of_three': VectorToolPreset('aspa_table', defaultColor: '#2563EB', defaults: {'headers': ['Magnitud A', 'Magnitud B'], 'rows': ['Caso 1', 'Caso 2'], 'cells': [['a', 'b'], ['c', 'x']]}),
    'direct_proportion': VectorToolPreset('aspa_table', defaultColor: '#10B981', defaults: {'headers': ['Cantidad', 'Costo'], 'rows': ['Base', 'Incógnita'], 'cells': [['2', '10'], ['5', 'x = 25']]}),
    'inverse_proportion': VectorToolPreset('aspa_table', defaultColor: '#F59E0B', defaults: {'headers': ['Obreros', 'Días'], 'rows': ['Antes', 'Después'], 'cells': [['4', '12'], ['8', 'x = 6']]}),
    'percentage_bars': VectorToolPreset('fraction_bars', defaultColor: '#10B981', defaults: {'bars': [{'num': 10, 'den': 10, 'label': '100%'}, {'num': 7, 'den': 10, 'label': '70%'}, {'num': 3, 'den': 10, 'label': '30%'}]}),
    'ratio_bars': VectorToolPreset('fraction_bars', defaultColor: '#6366F1', defaults: {'bars': [{'num': 3, 'den': 5, 'label': '3:5'}, {'num': 2, 'den': 5, 'label': '2:5'}]}),
    'mixed_numbers': VectorToolPreset('fraction_bars', defaultColor: '#EC4899', defaults: {'bars': [{'num': 4, 'den': 4, 'label': '1 entero'}, {'num': 3, 'den': 4, 'label': '3/4'}]}),
    'equivalent_fractions': VectorToolPreset('fraction_bars', defaultColor: '#0EA5E9', defaults: {'bars': [{'num': 1, 'den': 2, 'label': '1/2'}, {'num': 2, 'den': 4, 'label': '2/4'}, {'num': 4, 'den': 8, 'label': '4/8'}]}),
    'determinant_2x2': VectorToolPreset('matrix_math', defaultColor: '#7C3AED', defaults: {'determinant': true, 'highlightDiagonal': true}),
    'determinant_3x3': VectorToolPreset('matrix_math', defaultColor: '#6366F1', defaults: {'determinant': true, 'rows': [[1, 2, 3], [0, 4, 5], [1, 0, 6]], 'highlightDiagonal': true}),
    'matrix_multiply': VectorToolPreset('matrix_math', defaultColor: '#2563EB', defaults: {'op': '×', 'rows': [[1, 2], [3, 4]], 'b': [[2, 0], [1, 2]]}),
    'matrix_transpose': VectorToolPreset('matrix_math', defaultColor: '#0EA5E9', defaults: {'name': 'A', 'nameB': 'Aᵀ', 'op': '→', 'rows': [[1, 2], [3, 4]], 'b': [[1, 3], [2, 4]]}),
    'prime_factor_tree': VectorToolPreset('binary_tree', defaultColor: '#10B981', defaults: {'values': ['24', '6', '4', '2', '3', '2', '2']}),
    'gcd_lcm_tree': VectorToolPreset('equation_steps', defaultColor: '#0EA5E9', defaults: {'steps': [{'eq': '12 = 2² × 3', 'op': 'Factores'}, {'eq': '18 = 2 × 3²', 'op': 'Factores'}, {'eq': 'MCD = 6 • MCM = 36', 'op': 'Resultado'}]}),
    'scientific_notation': VectorToolPreset('equation_steps', defaultColor: '#8B5CF6', defaults: {'steps': [{'eq': '450 000', 'op': 'Decimal'}, {'eq': '4.5 × 10⁵', 'op': 'Científica'}]}),
    'exponent_laws': VectorToolPreset('grammar_cards', defaultColor: '#4F46E5', defaults: {'cards': [{'title': 'Producto', 'body': 'aᵐ·aⁿ = aᵐ⁺ⁿ'}, {'title': 'Cociente', 'body': 'aᵐ/aⁿ = aᵐ⁻ⁿ'}, {'title': 'Potencia', 'body': '(aᵐ)ⁿ = aᵐ·ⁿ'}, {'title': 'Cero', 'body': 'a⁰ = 1'}]}),
    'logarithm_laws': VectorToolPreset('grammar_cards', defaultColor: '#7C3AED', defaults: {'cards': [{'title': 'Producto', 'body': 'log(ab)=log a+log b'}, {'title': 'Cociente', 'body': 'log(a/b)=log a−log b'}, {'title': 'Potencia', 'body': 'log(aⁿ)=n·log a'}, {'title': 'Base', 'body': 'logₐ(a)=1'}]}),
    'trig_identities': VectorToolPreset('unit_circle', defaultColor: '#EC4899', defaults: {'angle': 45}),
    'special_angles': VectorToolPreset('unit_circle', defaultColor: '#F59E0B', defaults: {'angle': 30}),
    'radian_circle': VectorToolPreset('unit_circle', defaultColor: '#0EA5E9', defaults: {'angle': 60}),
    'translation_grid': VectorToolPreset('coordinate_transform', defaultColor: '#2563EB', defaults: {'dx': 2.5, 'dy': 1.5}),
    'reflection_grid': VectorToolPreset('coordinate_transform', defaultColor: '#8B5CF6', defaults: {'dx': 3.0, 'dy': 0.0}),
    'rotation_grid': VectorToolPreset('coordinate_transform', defaultColor: '#EC4899', defaults: {'dx': 2.0, 'dy': 2.0}),
    'homothety_grid': VectorToolPreset('coordinate_transform', defaultColor: '#10B981', defaults: {'dx': 1.8, 'dy': 1.8}),
    'chess_grid': VectorToolPreset('coordinate_transform', defaultColor: '#334155', defaults: {'cols': 8, 'rows': 8, 'dx': 2, 'dy': 1}),
    'protractor_angle': VectorToolPreset('measurement_gauge', defaultColor: '#F59E0B', defaults: {'kind': 'protractor', 'value': 60, 'unit': '°'}),
    'acute_angle': VectorToolPreset('measurement_gauge', defaultColor: '#10B981', defaults: {'kind': 'protractor', 'value': 45, 'unit': '°'}),
    'obtuse_angle': VectorToolPreset('measurement_gauge', defaultColor: '#EF4444', defaults: {'kind': 'protractor', 'value': 135, 'unit': '°'}),
    'right_angle_gauge': VectorToolPreset('measurement_gauge', defaultColor: '#2563EB', defaults: {'kind': 'protractor', 'value': 90, 'unit': '°'}),
    'arithmetic_seq': VectorToolPreset('memory_array', defaultColor: '#2563EB', defaults: {'values': ['2', '5', '8', '11', '14'], 'pointer': 4, 'pointerLabel': '+3'}),
    'geometric_seq': VectorToolPreset('memory_array', defaultColor: '#8B5CF6', defaults: {'values': ['2', '6', '18', '54', '162'], 'pointer': 4, 'pointerLabel': '×3'}),

    // =========================================================================
    // B. ESTADÍSTICA, PROBABILIDAD Y COMBINATORIA (20 herramientas)
    // =========================================================================
    'gaussian_curve': VectorToolPreset('gaussian_curve', defaultColor: '#4F46E5'),
    'normal_dist': VectorToolPreset('gaussian_curve', defaultColor: '#4F46E5', defaults: {'mean': 0, 'sd': 1, 'z': 1}),
    'normal_distribution': VectorToolPreset('gaussian_curve', defaultColor: '#4F46E5', defaults: {'mean': 0, 'sd': 1, 'z': 1}),
    'campana_gauss': VectorToolPreset('gaussian_curve', defaultColor: '#4F46E5', defaults: {'mean': 0, 'sd': 1, 'z': 1}),
    'z_score': VectorToolPreset('gaussian_curve', defaultColor: '#2563EB', defaults: {'mean': 0, 'sd': 1, 'z': 2, 'areaLabel': '95.4% (±2σ)'}),
    'empirical_rule': VectorToolPreset('gaussian_curve', defaultColor: '#7C3AED', defaults: {'mean': 0, 'sd': 1, 'z': 1, 'areaLabel': '68% • 95% • 99.7%'}),
    'confidence_interval': VectorToolPreset('gaussian_curve', defaultColor: '#10B981', defaults: {'mean': 50, 'sd': 5, 'z': 2, 'areaLabel': 'IC 95%'}),
    'hypothesis_test': VectorToolPreset('gaussian_curve', defaultColor: '#EF4444', defaults: {'mean': 0, 'sd': 1, 'z': 2, 'areaLabel': 'α = 0.05'}),
    'dice_prob': VectorToolPreset('probability_visual', defaultColor: '#4F46E5', defaults: {'kind': 'dice', 'faces': [3, 5]}),
    'dice_probability': VectorToolPreset('probability_visual', defaultColor: '#4F46E5', defaults: {'kind': 'dice', 'faces': [4, 6]}),
    'urn_prob': VectorToolPreset('probability_visual', defaultColor: '#EC4899', defaults: {'kind': 'urn'}),
    'urn_balls': VectorToolPreset('probability_visual', defaultColor: '#EC4899', defaults: {'kind': 'urn'}),
    'coin_flips': VectorToolPreset('probability_tree', defaultColor: '#F59E0B', defaults: {'root': 'Moneda', 'branches': [{'label': 'Cara', 'prob': '1/2', 'children': [{'label': 'CC', 'prob': '1/4'}, {'label': 'CS', 'prob': '1/4'}]}, {'label': 'Sello', 'prob': '1/2', 'children': [{'label': 'SC', 'prob': '1/4'}, {'label': 'SS', 'prob': '1/4'}]}]}),
    'bayes_tree': VectorToolPreset('probability_tree', defaultColor: '#7C3AED', defaults: {'root': 'Población', 'branches': [{'label': 'A', 'prob': '0.3', 'children': [{'label': 'B|A', 'prob': '0.8'}]}, {'label': 'Aᶜ', 'prob': '0.7', 'children': [{'label': 'B|Aᶜ', 'prob': '0.1'}]}]}),
    'combinatorics_perm': VectorToolPreset('kpi_infographic', defaultColor: '#6366F1', defaults: {'metrics': [{'value': 'n!', 'label': 'Permutación'}, {'value': 'nPr', 'label': 'Importa orden'}, {'value': 'nCr', 'label': 'Sin orden'}]}),
    'central_tendency': VectorToolPreset('kpi_infographic', defaultColor: '#0EA5E9', defaults: {'metrics': [{'value': 'x̄', 'label': 'Media'}, {'value': 'Me', 'label': 'Mediana'}, {'value': 'Mo', 'label': 'Moda'}]}),
    'frequency_polygon': VectorToolPreset('histogram', defaultColor: '#2563EB', defaults: {'polygon': true}),
    'quartiles_plot': VectorToolPreset('box_plot', defaultColor: '#7C3AED'),
    'variance_spread': VectorToolPreset('box_plot', defaultColor: '#F59E0B'),
    'probability_visual': VectorToolPreset('probability_visual', defaultColor: '#4F46E5'),

    // =========================================================================
    // C. FÍSICA, MECÁNICA, ELECTRICIDAD, ÓPTICA Y ASTRONOMÍA (40 herramientas)
    // =========================================================================
    'ohm_law': VectorToolPreset('circuit_diagram', defaultColor: '#2563EB', defaults: {'mode': 'series', 'voltage': '12 V', 'resistors': ['R = 4 Ω'], 'current': 'I = V/R = 3 A'}),
    'series_circuit': VectorToolPreset('circuit_diagram', defaultColor: '#4F46E5', defaults: {'mode': 'series', 'voltage': '12 V', 'resistors': ['R₁=2Ω', 'R₂=4Ω'], 'current': 'Req = 6 Ω'}),
    'parallel_circuit': VectorToolPreset('circuit_diagram', defaultColor: '#10B981', defaults: {'mode': 'parallel', 'voltage': '12 V', 'resistors': ['R₁=6Ω', 'R₂=3Ω'], 'current': 'Req = 2 Ω'}),
    'kirchhoff_loop': VectorToolPreset('circuit_diagram', defaultColor: '#F59E0B', defaults: {'mode': 'series', 'voltage': 'ΣV = 0', 'resistors': ['V₁', 'V₂'], 'current': 'ΣI_in = ΣI_out'}),
    'electric_power': VectorToolPreset('circuit_diagram', defaultColor: '#EF4444', defaults: {'mode': 'series', 'voltage': '220 V', 'resistors': ['P = V·I'], 'current': 'I = 2 A'}),
    'joule_law': VectorToolPreset('circuit_diagram', defaultColor: '#EF4444', defaults: {'mode': 'series', 'voltage': 'Q = I²·R·t', 'resistors': ['R (Calor)'], 'current': 'I'}),
    'inclined_plane': VectorToolPreset('free_body', defaultColor: '#2563EB', defaults: {'mass': 'm', 'incline': 30}),
    'newton_first': VectorToolPreset('free_body', defaultColor: '#10B981', defaults: {'mass': 'ΣF = 0', 'incline': 0}),
    'newton_second': VectorToolPreset('free_body', defaultColor: '#EF4444', defaults: {'mass': 'F = m·a', 'incline': 0}),
    'newton_third': VectorToolPreset('vector_plane', defaultColor: '#F59E0B', defaults: {'resultant': false, 'vectors': [{'dx': 3, 'dy': 0, 'label': 'F₁₂', 'color': '#2563EB'}, {'dx': -3, 'dy': 0, 'label': '−F₂₁', 'color': '#EF4444'}]}),
    'friction_force': VectorToolPreset('free_body', defaultColor: '#D97706', defaults: {'mass': 'm', 'incline': 0, 'forces': [{'dir': 'up', 'label': 'N', 'color': '#10B981'}, {'dir': 'down', 'label': 'mg', 'color': '#EF4444'}, {'dir': 'right', 'label': 'F', 'color': '#2563EB'}, {'dir': 'left', 'label': 'f=μN', 'color': '#F59E0B'}]}),
    'pulley': VectorToolPreset('simple_machine', defaultColor: '#4F46E5', defaults: {'kind': 'pulley', 'load': 'P', 'effort': 'F'}),
    'pulley_fixed': VectorToolPreset('simple_machine', defaultColor: '#4F46E5', defaults: {'kind': 'pulley', 'load': 'P=mg', 'effort': 'F=P'}),
    'pulley_movable': VectorToolPreset('simple_machine', defaultColor: '#10B981', defaults: {'kind': 'pulley', 'load': 'P', 'effort': 'F=P/2'}),
    'lever': VectorToolPreset('simple_machine', defaultColor: '#F59E0B', defaults: {'kind': 'lever', 'load': 'R', 'effort': 'F'}),
    'lever_first': VectorToolPreset('simple_machine', defaultColor: '#F59E0B', defaults: {'kind': 'lever', 'fulcrumOffset': 0, 'load': 'R', 'effort': 'F'}),
    'lever_second': VectorToolPreset('simple_machine', defaultColor: '#0EA5E9', defaults: {'kind': 'lever', 'fulcrumOffset': -32, 'load': 'R', 'effort': 'F'}),
    'lever_third': VectorToolPreset('simple_machine', defaultColor: '#EC4899', defaults: {'kind': 'lever', 'fulcrumOffset': 32, 'load': 'R', 'effort': 'F'}),
    'simple_machine': VectorToolPreset('simple_machine', defaultColor: '#4F46E5'),
    'sound_wave': VectorToolPreset('wave_plot', defaultColor: '#06B6D4', defaults: {'amplitude': 0.34, 'cycles': 3, 'ampLabel': 'Volumen A', 'lambdaLabel': 'λ sonido'}),
    'light_wave': VectorToolPreset('wave_plot', defaultColor: '#8B5CF6', defaults: {'amplitude': 0.30, 'cycles': 4, 'ampLabel': 'E', 'lambdaLabel': 'λ luz'}),
    'doppler_effect': VectorToolPreset('wave_plot', defaultColor: '#EC4899', defaults: {'amplitude': 0.30, 'cycles': 4.5, 'ampLabel': 'f′ > f', 'lambdaLabel': 'λ comprimida'}),
    'harmonic_shm': VectorToolPreset('wave_plot', defaultColor: '#10B981', defaults: {'amplitude': 0.38, 'cycles': 2, 'ampLabel': 'A', 'lambdaLabel': 'Período T'}),
    'lens_converging': VectorToolPreset('optics_lens', defaultColor: '#0284C7', defaults: {'lens': 'converging'}),
    'lens_diverging': VectorToolPreset('optics_lens', defaultColor: '#7C3AED', defaults: {'lens': 'diverging'}),
    'refraction_snell': VectorToolPreset('optics_lens', defaultColor: '#0EA5E9', defaults: {'lens': 'converging', 'objectLabel': 'n₁·sinθ₁', 'imageLabel': 'n₂·sinθ₂'}),
    'free_fall': VectorToolPreset('projectile_motion', defaultColor: '#EF4444', defaults: {'v0': 'v₀=0', 'hMax': 'h=½gt²', 'range': 'g=9.8 m/s²'}),
    'horizontal_launch': VectorToolPreset('projectile_motion', defaultColor: '#2563EB', defaults: {'v0': 'vx cte', 'hMax': 'h', 'range': 'x = vx·t'}),
    'work_energy': VectorToolPreset('energy_bars', defaultColor: '#8B5CF6', defaults: {'ec': 45, 'ep': 55, 'em': 100, 'unit': 'J'}),
    'kinetic_potential': VectorToolPreset('energy_bars', defaultColor: '#10B981', defaults: {'ec': 60, 'ep': 40, 'em': 100, 'unit': 'J'}),
    'heat_transfer': VectorToolPreset('grammar_cards', defaultColor: '#EF4444', defaults: {'cards': [{'title': 'Conducción', 'body': 'Contacto sólido'}, {'title': 'Convección', 'body': 'Fluidos en movimiento'}, {'title': 'Radiación', 'body': 'Ondas sin medio'}]}),
    'thermometer': VectorToolPreset('measurement_gauge', defaultColor: '#EF4444', defaults: {'kind': 'thermometer', 'value': 37, 'min': 0, 'max': 100, 'unit': '°C'}),
    'temperature_scales': VectorToolPreset('measurement_gauge', defaultColor: '#F97316', defaults: {'kind': 'thermometer', 'value': 100, 'min': 0, 'max': 100, 'unit': '°C = 373K'}),
    'heating_curve': VectorToolPreset('phase_diagram', defaultColor: '#EF4444'),
    'phase_diagram': VectorToolPreset('phase_diagram', defaultColor: '#3B82F6'),
    'states_of_matter': VectorToolPreset('phase_diagram', defaultColor: '#0EA5E9', defaults: {'labels': ['Sólido', 'Fusión', 'Líquido', 'Vapor', 'Gas']}),
    'solar_system': VectorToolPreset('solar_orbit', defaultColor: '#F59E0B', defaults: {'center': 'Sol', 'bodies': ['Mercurio', 'Venus', 'Tierra', 'Marte', 'Júpiter']}),
    'solar_orbit': VectorToolPreset('solar_orbit', defaultColor: '#F59E0B'),
    'kepler_orbit': VectorToolPreset('solar_orbit', defaultColor: '#38BDF8', defaults: {'center': 'Sol', 'bodies': ['Perihelio', 'Afelio']}),
    'moon_phases': VectorToolPreset('solar_orbit', defaultColor: '#94A3B8', defaults: {'center': 'Tierra', 'bodies': ['Nueva', 'Creciente', 'Llena', 'Menguante']}),
    'eclipse_diagram': VectorToolPreset('solar_orbit', defaultColor: '#F97316', defaults: {'center': 'Sol', 'bodies': ['Luna', 'Tierra']}),

    // =========================================================================
    // D. QUÍMICA GENERAL, ORGÁNICA Y LABORATORIO (28 herramientas)
    // =========================================================================
    'periodic_tile': VectorToolPreset('periodic_tile', defaultColor: '#10B981'),
    'periodic_element': VectorToolPreset('periodic_tile', defaultColor: '#10B981'),
    'periodic_compare': VectorToolPreset('periodic_tile', defaultColor: '#2563EB', defaults: {'elements': [{'z': 11, 'symbol': 'Na', 'name': 'Sodio', 'group': 'Alcalino', 'color': '#F59E0B'}, {'z': 17, 'symbol': 'Cl', 'name': 'Cloro', 'group': 'Halógeno', 'color': '#10B981'}]}),
    'chemical_reaction': VectorToolPreset('chemical_reaction', defaultColor: '#2563EB'),
    'reaccion_quimica': VectorToolPreset('chemical_reaction', defaultColor: '#2563EB'),
    'combustion_reaction': VectorToolPreset('chemical_reaction', defaultColor: '#EF4444', defaults: {'reactants': ['CH₄', '2 O₂'], 'products': ['CO₂', '2 H₂O'], 'catalyst': 'Calor Δ'}),
    'neutralization_reaction': VectorToolPreset('chemical_reaction', defaultColor: '#10B981', defaults: {'reactants': ['HCl', 'NaOH'], 'products': ['NaCl', 'H₂O'], 'catalyst': 'Ácido+Base'}),
    'redox_reaction': VectorToolPreset('chemical_reaction', defaultColor: '#8B5CF6', defaults: {'reactants': ['Zn⁰', 'Cu²⁺'], 'products': ['Zn²⁺', 'Cu⁰'], 'catalyst': '2 e⁻'}),
    'stoichiometry_mole': VectorToolPreset('equation_steps', defaultColor: '#0EA5E9', defaults: {'steps': [{'eq': 'n = m / M', 'op': 'Moles'}, {'eq': 'Relación molar', 'op': 'Coeficientes'}, {'eq': 'm_prod = n · M', 'op': 'Masa final'}]}),
    'chemical_bond_ionic': VectorToolPreset('molecule_view', defaultColor: '#F59E0B', defaults: {'atoms': [{'id': 'na', 'symbol': 'Na⁺', 'x': 0.30, 'y': 0.5, 'color': '#8B5CF6'}, {'id': 'cl', 'symbol': 'Cl⁻', 'x': 0.70, 'y': 0.5, 'color': '#10B981'}], 'bonds': [{'from': 'na', 'to': 'cl', 'order': 1}]}),
    'chemical_bond_covalent': VectorToolPreset('molecule_view', defaultColor: '#2563EB', defaults: {'atoms': [{'id': 'o1', 'symbol': 'O', 'x': 0.30, 'y': 0.5, 'color': '#EF4444'}, {'id': 'o2', 'symbol': 'O', 'x': 0.70, 'y': 0.5, 'color': '#EF4444'}], 'bonds': [{'from': 'o1', 'to': 'o2', 'order': 2}]}),
    'triple_bond': VectorToolPreset('molecule_view', defaultColor: '#6366F1', defaults: {'atoms': [{'id': 'n1', 'symbol': 'N', 'x': 0.30, 'y': 0.5, 'color': '#2563EB'}, {'id': 'n2', 'symbol': 'N', 'x': 0.70, 'y': 0.5, 'color': '#2563EB'}], 'bonds': [{'from': 'n1', 'to': 'n2', 'order': 3}]}),
    'co2_molecule': VectorToolPreset('molecule_view', defaultColor: '#EF4444', defaults: {'atoms': [{'id': 'o1', 'symbol': 'O', 'x': 0.2, 'y': 0.5}, {'id': 'c', 'symbol': 'C', 'x': 0.5, 'y': 0.5}, {'id': 'o2', 'symbol': 'O', 'x': 0.8, 'y': 0.5}], 'bonds': [{'from': 'o1', 'to': 'c', 'order': 2}, {'from': 'c', 'to': 'o2', 'order': 2}]}),
    'methane_molecule': VectorToolPreset('molecule_view', defaultColor: '#334155', defaults: {'atoms': [{'id': 'c', 'symbol': 'C', 'x': 0.5, 'y': 0.5}, {'id': 'h1', 'symbol': 'H', 'x': 0.5, 'y': 0.16}, {'id': 'h2', 'symbol': 'H', 'x': 0.5, 'y': 0.84}, {'id': 'h3', 'symbol': 'H', 'x': 0.2, 'y': 0.5}, {'id': 'h4', 'symbol': 'H', 'x': 0.8, 'y': 0.5}], 'bonds': [{'from': 'c', 'to': 'h1', 'order': 1}, {'from': 'c', 'to': 'h2', 'order': 1}, {'from': 'c', 'to': 'h3', 'order': 1}, {'from': 'c', 'to': 'h4', 'order': 1}]}),
    'electron_config': VectorToolPreset('bohr_atom', defaultColor: '#06B6D4', defaults: {'symbol': 'O', 'shells': [2, 6], 'info': '1s² 2s² 2p⁴'}),
    'isotope_atom': VectorToolPreset('bohr_atom', defaultColor: '#7C3AED', defaults: {'symbol': '¹⁴C', 'shells': [2, 4], 'info': '6 p⁺ • 8 n⁰'}),
    'acid_base_ph': VectorToolPreset('ph_scale', defaultColor: '#22C55E', defaults: {'value': 7.0, 'substance': 'Agua pura'}),
    'acid_ph': VectorToolPreset('ph_scale', defaultColor: '#EF4444', defaults: {'value': 2.0, 'substance': 'Ácido fuerte'}),
    'base_ph': VectorToolPreset('ph_scale', defaultColor: '#7C3AED', defaults: {'value': 12.0, 'substance': 'Base fuerte'}),
    'solution_dilution': VectorToolPreset('lab_beaker', defaultColor: '#06B6D4', defaults: {'beakers': [{'label': 'Inicial', 'level': 0.4, 'color': '#2563EB', 'sub': 'C₁·V₁'}, {'label': 'Diluida', 'level': 0.82, 'color': '#38BDF8', 'sub': 'C₂·V₂'}]}),
    'molarity_lab': VectorToolPreset('lab_beaker', defaultColor: '#10B981', defaults: {'beakers': [{'label': 'Soluto + Solvente', 'level': 0.65, 'color': '#10B981', 'sub': 'M = n / L'}]}),
    'titration_lab': VectorToolPreset('lab_beaker', defaultColor: '#EC4899', defaults: {'beakers': [{'label': 'Ácido', 'level': 0.5, 'color': '#EF4444', 'sub': 'pH < 7'}, {'label': 'Equivalencia', 'level': 0.72, 'color': '#EC4899', 'sub': 'pH = 7'}]}),
    'gas_laws_boyle': VectorToolPreset('kpi_infographic', defaultColor: '#0EA5E9', defaults: {'metrics': [{'value': 'P₁V₁=P₂V₂', 'label': 'Boyle (T cte)'}, {'value': 'V₁/T₁=V₂/T₂', 'label': 'Charles (P cte)'}, {'value': 'PV=nRT', 'label': 'Gas Ideal'}]}),
    'functional_groups': VectorToolPreset('grammar_cards', defaultColor: '#8B5CF6', defaults: {'cards': [{'title': 'Alcohol', 'body': 'R−OH'}, {'title': 'Aldehído', 'body': 'R−CHO'}, {'title': 'Cetona', 'body': 'R−CO−R'}, {'title': 'Ácido', 'body': 'R−COOH'}]}),
    'organic_alkanes': VectorToolPreset('grammar_cards', defaultColor: '#10B981', defaults: {'cards': [{'title': 'Alcanos', 'body': 'C−C (CₙH₂ₙ₊₂)'}, {'title': 'Alquenos', 'body': 'C=C (CₙH₂ₙ)'}, {'title': 'Alquinos', 'body': 'C≡C (CₙH₂ₙ₋₂)'}]}),
    'electrolysis_cell': VectorToolPreset('chemical_reaction', defaultColor: '#06B6D4', defaults: {'reactants': ['2 H₂O'], 'products': ['2 H₂ (Cátodo)', 'O₂ (Ánodo)'], 'catalyst': 'Corriente e⁻'}),
    'galvanic_cell': VectorToolPreset('circuit_diagram', defaultColor: '#F59E0B', defaults: {'mode': 'series', 'voltage': 'E° = 1.1 V', 'resistors': ['Ánodo Zn', 'Cátodo Cu'], 'current': 'Flujo e⁻'}),
    'nuclear_decay': VectorToolPreset('equation_steps', defaultColor: '#EF4444', defaults: {'steps': [{'eq': 'N(t) = N₀·(1/2)^(t/T)', 'op': 'Semivida'}, {'eq': 't = T ⇒ 50%', 'op': '1 periodo'}, {'eq': 't = 2T ⇒ 25%', 'op': '2 periodos'}]}),

    // =========================================================================
    // E. BIOLOGÍA, ANATOMÍA, GENÉTICA Y ECOLOGÍA (25 herramientas)
    // =========================================================================
    'dna_helix': VectorToolPreset('dna_helix', defaultColor: '#2563EB'),
    'adn': VectorToolPreset('dna_helix', defaultColor: '#2563EB'),
    'dna_replication': VectorToolPreset('dna_helix', defaultColor: '#7C3AED', defaults: {'label': 'Replicación Semiconservativa'}),
    'rna_transcription': VectorToolPreset('dna_helix', defaultColor: '#EC4899', defaults: {'pairs': ['A-U', 'C-G', 'G-C', 'T-A', 'A-U'], 'label': 'Transcripción ADN → ARNm'}),
    'animal_cell': VectorToolPreset('cell_diagram', defaultColor: '#0284C7', defaults: {'kind': 'animal'}),
    'plant_cell': VectorToolPreset('cell_diagram', defaultColor: '#16A34A', defaults: {'kind': 'vegetal'}),
    'bacteria_cell': VectorToolPreset('cell_diagram', defaultColor: '#F59E0B', defaults: {'kind': 'animal'}),
    'mitosis_phases': VectorToolPreset('bio_system', defaultColor: '#8B5CF6', defaults: {'title': 'Mitosis Celular', 'nodes': ['Profase', 'Metafase', 'Anafase', 'Telofase']}),
    'meiosis_phases': VectorToolPreset('bio_system', defaultColor: '#EC4899', defaults: {'title': 'Meiosis (2n → 4n/2)', 'nodes': ['Meiosis I', 'Entrecruzamiento', 'Meiosis II', '4 Gametos (n)']}),
    'photosynthesis': VectorToolPreset('chemical_reaction', defaultColor: '#16A34A', defaults: {'reactants': ['6 CO₂', '6 H₂O'], 'products': ['C₆H₁₂O₆', '6 O₂'], 'catalyst': 'Luz Solar'}),
    'cellular_respiration': VectorToolPreset('chemical_reaction', defaultColor: '#EF4444', defaults: {'reactants': ['C₆H₁₂O₆', '6 O₂'], 'products': ['6 CO₂', '6 H₂O', 'ATP'], 'catalyst': 'Mitocondria'}),
    'heart_circulation': VectorToolPreset('bio_system', defaultColor: '#EF4444', defaults: {'title': 'Circulación Sanguínea', 'circular': true, 'nodes': ['Corazón', 'Pulmones (O₂)', 'Arterias', 'Tejidos', 'Venas (CO₂)']}),
    'lung_respiration': VectorToolPreset('bio_system', defaultColor: '#0EA5E9', defaults: {'title': 'Sistema Respiratorio', 'nodes': ['Fosas Nasales', 'Tráquea', 'Bronquios', 'Alvéolos (O₂)']}),
    'neuron_synapse': VectorToolPreset('bio_system', defaultColor: '#8B5CF6', defaults: {'title': 'Impulso Nervioso', 'nodes': ['Dendritas', 'Soma', 'Axón', 'Sinapsis']}),
    'digestive_tract': VectorToolPreset('bio_system', defaultColor: '#F59E0B', defaults: {'title': 'Sistema Digestivo', 'nodes': ['Boca', 'Esófago', 'Estómago', 'Intestino']}),
    'immune_response': VectorToolPreset('bio_system', defaultColor: '#10B981', defaults: {'title': 'Respuesta Inmune', 'nodes': ['Antígeno', 'Macrófago', 'Linfocitos', 'Anticuerpos']}),
    'mendel_punnett': VectorToolPreset('punnett_square', defaultColor: '#4F46E5', defaults: {'top': ['A', 'a'], 'left': ['A', 'a']}),
    'dihybrid_genetics': VectorToolPreset('kpi_infographic', defaultColor: '#10B981', defaults: {'metrics': [{'value': '9', 'label': 'Dom-Dom'}, {'value': '3', 'label': 'Dom-Rec'}, {'value': '3', 'label': 'Rec-Dom'}, {'value': '1', 'label': 'Rec-Rec'}]}),
    'pedigree_chart': VectorToolPreset('binary_tree', defaultColor: '#EC4899', defaults: {'values': ['Aa × Aa', 'AA', 'Aa', 'Aa', 'aa']}),
    'taxonomy_levels': VectorToolPreset('concentric_layers', defaultColor: '#16A34A', defaults: {'title': 'Taxonomía Biológica', 'layers': ['Reino', 'Filo', 'Clase', 'Orden', 'Especie']}),
    'food_chain': VectorToolPreset('bio_system', defaultColor: '#22C55E', defaults: {'title': 'Cadena Trófica', 'nodes': ['Productor', 'Herbívoro', 'Carnívoro', 'Descomponedor']}),
    'carbon_cycle': VectorToolPreset('bio_system', defaultColor: '#0EA5E9', defaults: {'title': 'Ciclo del Carbono', 'circular': true, 'nodes': ['CO₂ Aire', 'Plantas', 'Animales', 'Suelo/Comb.']}),
    'nitrogen_cycle': VectorToolPreset('bio_system', defaultColor: '#6366F1', defaults: {'title': 'Ciclo del Nitrógeno', 'circular': true, 'nodes': ['N₂ Aire', 'Fijación', 'Plantas', 'Bacterias']}),
    'water_cycle': VectorToolPreset('bio_system', defaultColor: '#0284C7', defaults: {'title': 'Ciclo del Agua', 'circular': true, 'nodes': ['Evaporación', 'Condensación', 'Precipitación', 'Escorrentía']}),
    'bio_system': VectorToolPreset('bio_system', defaultColor: '#10B981'),

    // =========================================================================
    // F. GEOGRAFÍA, GEOLOGÍA Y CIENCIAS DE LA TIERRA (16 herramientas)
    // =========================================================================
    'earth_layers': VectorToolPreset('concentric_layers', defaultColor: '#F97316', defaults: {'title': 'Capas de la Tierra', 'layers': ['Corteza', 'Manto', 'Núcleo Ext.', 'Núcleo Int.']}),
    'atmosphere_layers': VectorToolPreset('concentric_layers', defaultColor: '#0EA5E9', defaults: {'title': 'Atmósfera Terrestre', 'layers': ['Exosfera', 'Termosfera', 'Mesosfera', 'Estratosfera', 'Troposfera']}),
    'soil_horizons': VectorToolPreset('geo_compass_map', defaultColor: '#92400E', defaults: {'regions': ['Horizonte O (Humus)', 'Horizonte A (Tierra)', 'Horizonte B (Subsuelo)', 'Roca Madre']}),
    'bolivia_regions': VectorToolPreset('geo_compass_map', defaultColor: '#10B981', defaults: {'regions': ['Altiplano (>3600m • La Paz, Oruro, Potosí)', 'Valles (Cochabamba, Chuquisaca, Tarija)', 'Llanos (Santa Cruz, Beni, Pando)']}),
    'compass_rose': VectorToolPreset('geo_compass_map', defaultColor: '#EF4444'),
    'geo_compass_map': VectorToolPreset('geo_compass_map', defaultColor: '#0EA5E9'),
    'cardinal_points': VectorToolPreset('geo_compass_map', defaultColor: '#2563EB', defaults: {'bearing': 'Puntos Cardinales N-S-E-O'}),
    'rock_cycle': VectorToolPreset('bio_system', defaultColor: '#D97706', defaults: {'title': 'Ciclo de las Rocas', 'circular': true, 'nodes': ['Magma', 'Ígneas', 'Sedimentarias', 'Metamórficas']}),
    'plate_tectonics': VectorToolPreset('grammar_cards', defaultColor: '#EF4444', defaults: {'cards': [{'title': 'Convergente', 'body': 'Chocan → Montañas'}, {'title': 'Divergente', 'body': 'Se separan → Dorsales'}, {'title': 'Transformante', 'body': 'Rozan → Fallas'}]}),
    'greenhouse_effect': VectorToolPreset('bio_system', defaultColor: '#F59E0B', defaults: {'title': 'Efecto Invernadero', 'nodes': ['Luz Solar', 'Superficie', 'Calor IR', 'Gases CO₂']}),
    'lat_lon_grid': VectorToolPreset('coordinate_transform', defaultColor: '#0284C7', defaults: {'cols': 6, 'rows': 4, 'dx': 2, 'dy': 1}),
    'time_zones': VectorToolPreset('memory_array', defaultColor: '#4F46E5', defaults: {'values': ['UTC-5', 'UTC-4 (BO)', 'UTC-3', 'UTC 0', 'UTC+1'], 'pointer': 1, 'pointerLabel': 'Bolivia'}),
    'volcano_layers': VectorToolPreset('concentric_layers', defaultColor: '#DC2626', defaults: {'title': 'Estructura Volcánica', 'layers': ['Cráter', 'Chimenea', 'Cono', 'Cámara Magmática']}),
    'ocean_zones': VectorToolPreset('geo_compass_map', defaultColor: '#0284C7', defaults: {'regions': ['Zona Fótica (0-200m)', 'Zona Batial (200-4000m)', 'Zona Abisal (>4000m)']}),
    'climate_zones': VectorToolPreset('geo_compass_map', defaultColor: '#F59E0B', defaults: {'regions': ['Zona Polar', 'Zona Templada', 'Zona Tropical (Ecuador)']}),
    'concentric_layers': VectorToolPreset('concentric_layers', defaultColor: '#3B82F6'),

    // =========================================================================
    // G. ECONOMÍA, FINANZAS, HISTORIA Y CÍVICA (18 herramientas)
    // =========================================================================
    'supply_demand': VectorToolPreset('supply_demand', defaultColor: '#4F46E5'),
    'oferta_demanda': VectorToolPreset('supply_demand', defaultColor: '#4F46E5'),
    'market_equilibrium': VectorToolPreset('supply_demand', defaultColor: '#10B981', defaults: {'eq': 'Equilibrio (P*, Q*)'}),
    'price_elasticity': VectorToolPreset('supply_demand', defaultColor: '#F59E0B', defaults: {'eq': 'Elasticidad E = %ΔQ / %ΔP'}),
    'compound_interest': VectorToolPreset('equation_steps', defaultColor: '#10B981', defaults: {'steps': [{'eq': 'M = C·(1 + r)ᵗ', 'op': 'Fórmula'}, {'eq': 'Interés sobre interés', 'op': 'Crecimiento'}]}),
    'simple_interest': VectorToolPreset('equation_steps', defaultColor: '#2563EB', defaults: {'steps': [{'eq': 'I = C · r · t', 'op': 'Interés'}, {'eq': 'M = C + I', 'op': 'Monto total'}]}),
    'budget_50_30_20': VectorToolPreset('kpi_infographic', defaultColor: '#10B981', defaults: {'metrics': [{'value': '50%', 'label': 'Necesidades'}, {'value': '30%', 'label': 'Deseos'}, {'value': '20%', 'label': 'Ahorro'}]}),
    'circular_economy': VectorToolPreset('bio_system', defaultColor: '#16A34A', defaults: {'title': 'Economía Circular', 'circular': true, 'nodes': ['Diseñar', 'Producir', 'Usar', 'Reciclar']}),
    'gdp_formula': VectorToolPreset('kpi_infographic', defaultColor: '#2563EB', defaults: {'metrics': [{'value': 'C', 'label': 'Consumo'}, {'value': 'I', 'label': 'Inversión'}, {'value': 'G', 'label': 'Gasto'}, {'value': 'X−M', 'label': 'Export. Netas'}]}),
    'government_branches': VectorToolPreset('grammar_cards', defaultColor: '#4F46E5', defaults: {'cards': [{'title': 'Ejecutivo', 'body': 'Administra'}, {'title': 'Legislativo', 'body': 'Crea leyes'}, {'title': 'Judicial', 'body': 'Imparte justicia'}, {'title': 'Electoral', 'body': 'Democracia'}]}),
    'bolivia_history': VectorToolPreset('story_arc', defaultColor: '#EF4444', defaults: {'stages': ['1825 Indep.', '1879 Pacífico', '1952 Revol.', '2009 CPE']}),
    'historical_eras': VectorToolPreset('story_arc', defaultColor: '#D97706', defaults: {'stages': ['Prehistoria', 'Edad Antigua', 'Edad Media', 'Contemporánea']}),
    'rights_pyramid': VectorToolPreset('concentric_layers', defaultColor: '#6366F1', defaults: {'title': 'Jerarquía Normativa (Kelsen)', 'layers': ['Constitución', 'Leyes', 'Decretos', 'Reglamentos']}),
    'social_pyramid': VectorToolPreset('concentric_layers', defaultColor: '#8B5CF6', defaults: {'title': 'Estructura Social', 'layers': ['Élite', 'Clase Media', 'Trabajadores']}),
    'kpi_infographic': VectorToolPreset('kpi_infographic', defaultColor: '#4F46E5'),
    'kpi': VectorToolPreset('kpi_infographic', defaultColor: '#4F46E5'),
    'summary_cards': VectorToolPreset('kpi_infographic', defaultColor: '#2563EB'),
    'pros_cons': VectorToolPreset('grammar_cards', defaultColor: '#10B981', defaults: {'cards': [{'title': 'Ventajas (+)', 'body': 'Beneficios clave'}, {'title': 'Desventajas (−)', 'body': 'Riesgos o límites'}]}),

    // =========================================================================
    // H. LENGUAJE, LITERATURA, PEDAGOGÍA Y MÚSICA (18 herramientas)
    // =========================================================================
    'syntax_tree': VectorToolPreset('syntax_tree', defaultColor: '#2563EB'),
    'analisis_sintactico': VectorToolPreset('syntax_tree', defaultColor: '#2563EB'),
    'sentence_parts': VectorToolPreset('syntax_tree', defaultColor: '#4F46E5'),
    'story_arc': VectorToolPreset('story_arc', defaultColor: '#EC4899'),
    'arco_narrativo': VectorToolPreset('story_arc', defaultColor: '#EC4899'),
    'freytag_arc': VectorToolPreset('story_arc', defaultColor: '#8B5CF6'),
    'essay_structure': VectorToolPreset('bio_system', defaultColor: '#2563EB', defaults: {'title': 'Estructura del Ensayo', 'nodes': ['Introducción', 'Tesis', 'Argumentos', 'Conclusión']}),
    'argument_map': VectorToolPreset('binary_tree', defaultColor: '#4F46E5', defaults: {'values': ['Tesis', 'Arg. 1', 'Arg. 2', 'Dato A', 'Dato B']}),
    'verb_conjugation': VectorToolPreset('grammar_cards', defaultColor: '#0EA5E9', defaults: {'cards': [{'title': 'Pasado', 'body': 'Amé / Estudié'}, {'title': 'Presente', 'body': 'Amo / Estudio'}, {'title': 'Futuro', 'body': 'Amaré / Estudiaré'}]}),
    'grammar_cards': VectorToolPreset('grammar_cards', defaultColor: '#6366F1'),
    'syllable_stress': VectorToolPreset('grammar_cards', defaultColor: '#F59E0B', defaults: {'cards': [{'title': 'Agudas', 'body': 'Última sílaba'}, {'title': 'Graves', 'body': 'Penúltima'}, {'title': 'Esdrújulas', 'body': 'Antepenúltima'}]}),
    'literary_figures': VectorToolPreset('grammar_cards', defaultColor: '#EC4899', defaults: {'cards': [{'title': 'Metáfora', 'body': 'Identificación'}, {'title': 'Símil', 'body': 'Comparación "como"'}, {'title': 'Hipérbole', 'body': 'Exageración'}]}),
    'bloom_taxonomy': VectorToolPreset('concentric_layers', defaultColor: '#7C3AED', defaults: {'title': 'Taxonomía de Bloom', 'layers': ['Crear', 'Evaluar', 'Analizar', 'Aplicar', 'Comprender']}),
    'esfm_mescp': VectorToolPreset('bio_system', defaultColor: '#10B981', defaults: {'title': 'Momentos Metodológicos MESCP', 'circular': true, 'nodes': ['Práctica', 'Teoría', 'Valoración', 'Producción']}),
    'music_staff': VectorToolPreset('music_staff', defaultColor: '#8B5CF6'),
    'pentagrama': VectorToolPreset('music_staff', defaultColor: '#8B5CF6'),
    'music_scale': VectorToolPreset('music_staff', defaultColor: '#EC4899', defaults: {'notes': ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si']}),
    'music_chords': VectorToolPreset('music_staff', defaultColor: '#2563EB', defaults: {'notes': ['Do', 'Mi', 'Sol']}),

    // =========================================================================
    // I. LÓGICA, INFORMÁTICA, REDES, CRIPTO Y PRODUCTIVIDAD (30 herramientas)
    // =========================================================================
    'logic_gate': VectorToolPreset('logic_gate', defaultColor: '#4F46E5'),
    'logic_and': VectorToolPreset('logic_gate', defaultColor: '#2563EB', defaults: {'gate': 'AND', 'a': 1, 'b': 1}),
    'logic_or': VectorToolPreset('logic_gate', defaultColor: '#10B981', defaults: {'gate': 'OR', 'a': 1, 'b': 0}),
    'logic_not': VectorToolPreset('logic_gate', defaultColor: '#EF4444', defaults: {'gate': 'NOT', 'a': 1}),
    'logic_xor': VectorToolPreset('logic_gate', defaultColor: '#8B5CF6', defaults: {'gate': 'XOR', 'a': 1, 'b': 0}),
    'logic_nand': VectorToolPreset('logic_gate', defaultColor: '#F59E0B', defaults: {'gate': 'NAND', 'a': 1, 'b': 1}),
    'logic_nor': VectorToolPreset('logic_gate', defaultColor: '#EC4899', defaults: {'gate': 'NOR', 'a': 0, 'b': 0}),
    'truth_table': VectorToolPreset('truth_table', defaultColor: '#4F46E5'),
    'tabla_verdad': VectorToolPreset('truth_table', defaultColor: '#4F46E5'),
    'binary_converter': VectorToolPreset('memory_array', defaultColor: '#0EA5E9', defaults: {'values': ['1', '0', '1', '1', '0'], 'pointer': 0, 'pointerLabel': '2⁴=16'}),
    'graph_network': VectorToolPreset('graph_network', defaultColor: '#4F46E5'),
    'grafo': VectorToolPreset('graph_network', defaultColor: '#4F46E5'),
    'weighted_graph': VectorToolPreset('graph_network', defaultColor: '#2563EB', defaults: {'directed': false}),
    'directed_graph': VectorToolPreset('graph_network', defaultColor: '#7C3AED', defaults: {'directed': true}),
    'shortest_path': VectorToolPreset('graph_network', defaultColor: '#10B981', defaults: {'directed': true, 'nodes': ['Inicio', 'A', 'B', 'C', 'Meta']}),
    'network_topology': VectorToolPreset('graph_network', defaultColor: '#06B6D4', defaults: {'nodes': ['Router', 'PC 1', 'PC 2', 'Servidor', 'Móvil']}),
    'crypto_blockchain': VectorToolPreset('bio_system', defaultColor: '#F59E0B', defaults: {'title': 'Cadena de Bloques (Blockchain)', 'nodes': ['Bloque #1', 'Hash SHA', 'Bloque #2', 'Consenso']}),
    'binary_tree': VectorToolPreset('binary_tree', defaultColor: '#10B981'),
    'bst_tree': VectorToolPreset('binary_tree', defaultColor: '#2563EB', defaults: {'values': ['50', '30', '70', '20', '40', '60', '80']}),
    'heap_tree': VectorToolPreset('binary_tree', defaultColor: '#8B5CF6', defaults: {'values': ['90', '70', '80', '30', '50', '60', '20']}),
    'linked_list': VectorToolPreset('bio_system', defaultColor: '#0EA5E9', defaults: {'title': 'Lista Enlazada', 'nodes': ['Head → 10', '20 →', '30 →', 'NULL']}),
    'stack_lifo': VectorToolPreset('memory_array', defaultColor: '#EC4899', defaults: {'values': ['A', 'B', 'C', 'D'], 'pointer': 3, 'pointerLabel': 'TOP (LIFO)'}),
    'queue_fifo': VectorToolPreset('memory_array', defaultColor: '#10B981', defaults: {'values': ['1°', '2°', '3°', '4°'], 'pointer': 0, 'pointerLabel': 'FRONT (FIFO)'}),
    'hash_table': VectorToolPreset('grammar_cards', defaultColor: '#6366F1', defaults: {'cards': [{'title': 'h("Ana")=0', 'body': '95 pts'}, {'title': 'h("Luis")=1', 'body': '88 pts'}, {'title': 'h("Sol")=2', 'body': '92 pts'}]}),
    'osi_layers': VectorToolPreset('geo_compass_map', defaultColor: '#2563EB', defaults: {'regions': ['7. Aplicación / Presentación', '4. Transporte (TCP/UDP)', '3. Red (IP)', '1-2. Enlace y Física']}),
    'sql_joins': VectorToolPreset('set_operations', defaultColor: '#0EA5E9', defaults: {'op': 'intersection', 'a': 'Tabla A', 'b': 'Tabla B', 'label': 'INNER JOIN'}),
    'ishikawa_fishbone': VectorToolPreset('ishikawa_fishbone', defaultColor: '#EF4444'),
    'ishikawa': VectorToolPreset('ishikawa_fishbone', defaultColor: '#EF4444'),
    'cause_effect': VectorToolPreset('ishikawa_fishbone', defaultColor: '#F59E0B'),
    'kanban_board': VectorToolPreset('kanban_board', defaultColor: '#2563EB'),
    'kanban': VectorToolPreset('kanban_board', defaultColor: '#2563EB'),
    'eisenhower_matrix': VectorToolPreset('swot_matrix', defaultColor: '#4F46E5', defaults: {'q1': {'title': 'Urgente + Importante', 'items': ['Hacer ya']}, 'q2': {'title': 'Importante', 'items': ['Planificar']}, 'q3': {'title': 'Urgente', 'items': ['Delegar']}, 'q4': {'title': 'Ni U ni I', 'items': ['Eliminar']}}),
    'gantt_chart': VectorToolPreset('gantt_chart', defaultColor: '#10B981'),
    'gantt': VectorToolPreset('gantt_chart', defaultColor: '#10B981'),
    'agile_sprint': VectorToolPreset('kanban_board', defaultColor: '#7C3AED', defaults: {'columns': [{'title': 'Backlog', 'items': ['Historia 1', 'Historia 2']}, {'title': 'Sprint', 'items': ['Código', 'Pruebas']}, {'title': 'Done', 'items': ['Release']}]}),
    'study_pomodoro': VectorToolPreset('bio_system', defaultColor: '#EF4444', defaults: {'title': 'Método Pomodoro', 'circular': true, 'nodes': ['25 min Foco', '5 min Pausa', '4 Ciclos', '15 min Descanso']}),
    'cornell_notes': VectorToolPreset('swot_matrix', defaultColor: '#0EA5E9', defaults: {'q1': {'title': 'Palabras Clave', 'items': ['Ideas fuerza']}, 'q2': {'title': 'Notas de Clase', 'items': ['Desarrollo']}, 'q3': {'title': 'Dudas', 'items': ['Preguntas']}, 'q4': {'title': 'Resumen', 'items': ['Síntesis final']}}),

    // =========================================================================
    // J. REFUERZO ESPECIALIZADO POR MATERIA ESFM (bajo consumo de tokens)
    // =========================================================================
    // Matemática y Lógica
    'linear_equation': VectorToolPreset('equation_steps', defaultColor: '#2563EB', defaults: {'steps': [{'eq': 'ax + b = c', 'op': 'Plantear'}, {'eq': 'ax = c − b', 'op': 'Transponer'}, {'eq': 'x = (c − b)/a', 'op': 'Despejar'}]}),
    'inequality_line': VectorToolPreset('number_line', defaultColor: '#4F46E5', defaults: {'min': -5, 'max': 5, 'range': [1, 5], 'openStart': true}),
    'percentage_calc': VectorToolPreset('kpi_infographic', defaultColor: '#2563EB', defaults: {'metrics': [{'value': 'Parte', 'label': 'Numerador'}, {'value': 'Total', 'label': 'Base 100%'}, {'value': '× 100', 'label': 'Porcentaje %'}]}),
    'angles_types': VectorToolPreset('grammar_cards', defaultColor: '#2563EB', defaults: {'cards': [{'title': 'Agudo', 'body': '< 90°'}, {'title': 'Recto', 'body': '= 90°'}, {'title': 'Obtuso', 'body': '90° a 180°'}, {'title': 'Llano', 'body': '= 180°'}]}),
    'polygon_areas': VectorToolPreset('grammar_cards', defaultColor: '#4F46E5', defaults: {'cards': [{'title': 'Cuadrado', 'body': 'A = L²'}, {'title': 'Triángulo', 'body': 'A = (b·h)/2'}, {'title': 'Círculo', 'body': 'A = π·r²'}, {'title': 'Trapecio', 'body': 'A = (B+b)·h/2'}]}),
    // Física
    'mru_formula': VectorToolPreset('kpi_infographic', defaultColor: '#0284C7', defaults: {'metrics': [{'value': 'd = v·t', 'label': 'Distancia'}, {'value': 'v = d/t', 'label': 'Velocidad cte'}, {'value': 't = d/v', 'label': 'Tiempo'}]}),
    'mruv_equations': VectorToolPreset('equation_steps', defaultColor: '#0284C7', defaults: {'steps': [{'eq': 'v = v₀ + a·t', 'op': 'Velocidad'}, {'eq': 'd = v₀·t + ½a·t²', 'op': 'Distancia'}, {'eq': 'v² = v₀² + 2·a·d', 'op': 'Sin tiempo'}]}),
    'hooke_spring': VectorToolPreset('free_body', defaultColor: '#0EA5E9', defaults: {'mass': 'F = −k·x', 'incline': 0}),
    'archimedes_buoyancy': VectorToolPreset('free_body', defaultColor: '#0284C7', defaults: {'mass': 'E = ρ·g·V', 'incline': 0, 'forces': [{'dir': 'up', 'label': 'Empuje E', 'color': '#0EA5E9'}, {'dir': 'down', 'label': 'Peso mg', 'color': '#EF4444'}]}),
    'magnetic_field': VectorToolPreset('vector_plane', defaultColor: '#6366F1', defaults: {'resultant': false, 'vectors': [{'dx': 3.5, 'dy': 0, 'label': 'B (N→S)', 'color': '#2563EB'}, {'dx': 0, 'dy': 3, 'label': 'F = qvB', 'color': '#EF4444'}]}),
    // Química
    'mole_triangle': VectorToolPreset('kpi_infographic', defaultColor: '#059669', defaults: {'metrics': [{'value': 'n = m/M', 'label': 'Moles'}, {'value': 'N = n·Nₐ', 'label': 'Partículas'}, {'value': '22.4 L', 'label': 'Vol. molar CN'}]}),
    'periodic_groups': VectorToolPreset('grammar_cards', defaultColor: '#059669', defaults: {'cards': [{'title': 'Metales', 'body': 'Pierden e⁻ (cationes)'}, {'title': 'No Metales', 'body': 'Ganan e⁻ (aniones)'}, {'title': 'Gases Nobles', 'body': 'Octeto completo'}]}),
    'chemical_kinetics': VectorToolPreset('bio_system', defaultColor: '#0D9488', defaults: {'title': 'Factores de Velocidad', 'nodes': ['Temperatura', 'Concentración', 'Catalizador', 'Superficie']}),
    'atomic_models': VectorToolPreset('story_arc', defaultColor: '#059669', defaults: {'stages': ['Dalton', 'Thomson', 'Rutherford', 'Bohr', 'Cuántico']}),
    // Biología y Geografía
    'cell_compare': VectorToolPreset('grammar_cards', defaultColor: '#16A34A', defaults: {'cards': [{'title': 'Célula Animal', 'body': 'Sin pared • Lisosomas • Centriolos'}, {'title': 'Célula Vegetal', 'body': 'Pared celulosa • Cloroplastos • Gran vacuola'}]}),
    'ecosystem_pyramid': VectorToolPreset('concentric_layers', defaultColor: '#16A34A', defaults: {'title': 'Pirámide Ecológica', 'layers': ['Consumidor 3°', 'Consumidor 2°', 'Consumidor 1°', 'Productores']}),
    'bolivia_basins': VectorToolPreset('geo_compass_map', defaultColor: '#0EA5E9', defaults: {'regions': ['Cuenca del Amazonas (Norte/Oriente)', 'Cuenca del Plata (Sur)', 'Cuenca Cerrada del Altiplano (Titicaca-Poopó)']}),
    'human_systems': VectorToolPreset('grammar_cards', defaultColor: '#16A34A', defaults: {'cards': [{'title': 'Nervioso', 'body': 'Coordina respuestas'}, {'title': 'Circulatorio', 'body': 'Transporta O₂'}, {'title': 'Respiratorio', 'body': 'Intercambio gaseoso'}, {'title': 'Digestivo', 'body': 'Absorbe nutrientes'}]}),
    // Historia y Pedagogía ESFM
    'ley_070_bases': VectorToolPreset('grammar_cards', defaultColor: '#D97706', defaults: {'cards': [{'title': 'Descolonizadora', 'body': 'Identidad y saberes propios'}, {'title': 'Intracultural', 'body': 'Diversidad plurinacional'}, {'title': 'Productiva', 'body': 'Teoría ligada a la práctica'}, {'title': 'Comunitaria', 'body': 'Aprendizaje colectivo'}]}),
    'mescp_dimensions': VectorToolPreset('kpi_infographic', defaultColor: '#D97706', defaults: {'metrics': [{'value': 'SER', 'label': 'Valores'}, {'value': 'SABER', 'label': 'Conocimientos'}, {'value': 'HACER', 'label': 'Práctica'}, {'value': 'DECIDIR', 'label': 'Impacto social'}]}),
    'bolivia_civic': VectorToolPreset('grammar_cards', defaultColor: '#B45309', defaults: {'cards': [{'title': 'Ejecutivo', 'body': 'Presidencia y Ministerios'}, {'title': 'Legislativo', 'body': 'Asamblea Plurinacional'}, {'title': 'Judicial', 'body': 'Tribunales y Justicia'}, {'title': 'Electoral', 'body': 'OEP y Democracia'}]}),
    // Lenguaje y Literatura
    'text_types': VectorToolPreset('grammar_cards', defaultColor: '#7C3AED', defaults: {'cards': [{'title': 'Narrativo', 'body': 'Relata hechos y personajes'}, {'title': 'Argumentativo', 'body': 'Defiende una tesis'}, {'title': 'Expositivo', 'body': 'Informa con claridad'}, {'title': 'Descriptivo', 'body': 'Detalla rasgos'}]}),
    'communication_elements': VectorToolPreset('bio_system', defaultColor: '#7C3AED', defaults: {'title': 'Circuito de la Comunicación', 'nodes': ['Emisor', 'Mensaje + Código', 'Canal', 'Receptor']}),
    'word_classes': VectorToolPreset('grammar_cards', defaultColor: '#6D28D9', defaults: {'cards': [{'title': 'Sustantivo', 'body': 'Nombra seres/objetos'}, {'title': 'Verbo', 'body': 'Acción o estado'}, {'title': 'Adjetivo', 'body': 'Cualidad'}, {'title': 'Adverbio', 'body': 'Circunstancia'}]}),
    'reading_levels': VectorToolPreset('concentric_layers', defaultColor: '#7C3AED', defaults: {'title': 'Comprensión Lectora', 'layers': ['Crítico-Valorativo', 'Inferencial', 'Literal']}),
  };

  /// Total de herramientas nombradas en el catálogo extendido.
  static int get count => catalog.length;

  /// Busca una herramienta por nombre exacto o por normalización amigable
  /// (español/inglés, guiones o espacios).
  static VectorToolPreset? resolve(String? rawName) {
    if (rawName == null) return null;
    final key = rawName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\-]+'), '_')
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n');
    final direct = catalog[key];
    if (direct != null) return direct;

    // Sinónimos frecuentes en español -> herramienta exacta
    const spanishAliases = <String, String>{
      'ley_ohm': 'ohm_law',
      'ley_de_ohm': 'ohm_law',
      'ley_joule': 'joule_law',
      'ley_de_joule': 'joule_law',
      'efecto_joule': 'joule_law',
      'circuito_serie': 'series_circuit',
      'circuito_paralelo': 'parallel_circuit',
      'plano_inclinado': 'inclined_plane',
      'polea': 'pulley',
      'polea_fija': 'pulley_fixed',
      'polea_movil': 'pulley_movable',
      'palanca': 'lever',
      'sistema_solar': 'solar_system',
      'fases_luna': 'moon_phases',
      'eclipse': 'eclipse_diagram',
      'capas_tierra': 'earth_layers',
      'atmosfera': 'atmosphere_layers',
      'fotosintesis': 'photosynthesis',
      'respiracion_celular': 'cellular_respiration',
      'mitosis': 'mitosis_phases',
      'meiosis': 'meiosis_phases',
      'neurona': 'neuron_synapse',
      'sinapsis': 'neuron_synapse',
      'corazon': 'heart_circulation',
      'circulacion': 'heart_circulation',
      'cadena_trofica': 'food_chain',
      'ciclo_agua': 'water_cycle',
      'ciclo_carbono': 'carbon_cycle',
      'ciclo_nitrogeno': 'nitrogen_cycle',
      'tabla_periodica': 'periodic_tile',
      'elemento_quimico': 'periodic_tile',
      'enlace_ionico': 'chemical_bond_ionic',
      'enlace_covalente': 'chemical_bond_covalent',
      'estequiometria': 'stoichiometry_mole',
      'curva_calentamiento': 'heating_curve',
      'estados_materia': 'states_of_matter',
      'union_conjuntos': 'set_union',
      'interseccion_conjuntos': 'set_intersection',
      'diferencia_conjuntos': 'set_difference',
      'complemento_conjunto': 'set_complement',
      'suma_vectores': 'vector_addition',
      'vectores': 'vector_plane',
      'pitagoras': 'pythagoras_steps',
      'formula_general': 'quadratic_formula',
      'regla_de_tres': 'rule_of_three',
      'regla_tres': 'rule_of_three',
      'proporcion_directa': 'direct_proportion',
      'proporcion_inversa': 'inverse_proportion',
      'factores_primos': 'prime_factor_tree',
      'distribucion_normal': 'normal_dist',
      'dados': 'dice_prob',
      'urna': 'urn_prob',
      'monedas': 'coin_flips',
      'compuerta_logica': 'logic_gate',
      'compuerta_and': 'logic_and',
      'compuerta_or': 'logic_or',
      'compuerta_not': 'logic_not',
      'compuerta_xor': 'logic_xor',
      'arbol_binario': 'binary_tree',
      'lista_enlazada': 'linked_list',
      'pila': 'stack_lifo',
      'cola': 'queue_fifo',
      'blockchain': 'crypto_blockchain',
      'criptomonedas': 'crypto_blockchain',
      'causa_efecto': 'ishikawa_fishbone',
      'espina_pescado': 'ishikawa_fishbone',
      'cronograma': 'gantt_chart',
      'interes_compuesto': 'compound_interest',
      'interes_simple': 'simple_interest',
      'presupuesto': 'budget_50_30_20',
      'economia_circular': 'circular_economy',
      'regiones_bolivia': 'bolivia_regions',
      'historia_bolivia': 'bolivia_history',
      'brujula': 'compass_rose',
      'rosa_vientos': 'compass_rose',
      'transportador': 'protractor_angle',
      'termometro': 'thermometer',
      'conjugacion': 'verb_conjugation',
      'acentuacion': 'syllable_stress',
      'figuras_literarias': 'literary_figures',
      'ensayo': 'essay_structure',
      'mescp': 'esfm_mescp',
      'bloom': 'bloom_taxonomy',
      'pomodoro': 'study_pomodoro',
      'eisenhower': 'eisenhower_matrix',
      'pros_contras': 'pros_cons',
      // Nuevos alias en español por materia
      'ecuacion_lineal': 'linear_equation',
      'inecuacion': 'inequality_line',
      'porcentaje': 'percentage_calc',
      'tipos_angulos': 'angles_types',
      'areas_poligonos': 'polygon_areas',
      'mru': 'mru_formula',
      'mruv': 'mruv_equations',
      'ley_hooke': 'hooke_spring',
      'arquimedes': 'archimedes_buoyancy',
      'campo_magnetico': 'magnetic_field',
      'moles': 'mole_triangle',
      'grupos_periodicos': 'periodic_groups',
      'modelos_atomicos': 'atomic_models',
      'comparar_celulas': 'cell_compare',
      'piramide_ecologica': 'ecosystem_pyramid',
      'cuencas_bolivia': 'bolivia_basins',
      'sistemas_humanos': 'human_systems',
      'ley_070': 'ley_070_bases',
      'dimensiones_mescp': 'mescp_dimensions',
      'organos_estado': 'bolivia_civic',
      'tipos_texto': 'text_types',
      'comunicacion': 'communication_elements',
      'categorias_gramaticales': 'word_classes',
      'comprension_lectora': 'reading_levels',
    };
    final mapped = spanishAliases[key];
    return mapped != null ? catalog[mapped] : null;
  }

  static bool contains(String? rawName) => resolve(rawName) != null;
}
