#!/usr/bin/env python3
"""
Validador estricto (15 compuertas, cero tolerancia a errores) para el lote de
804 tarjetas dinámicas JSON del Banco Oficial ESFM 2026 (`lienzo_ia` / `canvas_engine`).

Uso:
  python validate_lienzo_json.py salida/q2026_001.json
  python validate_lienzo_json.py salida/ --repo repositorio_con_opciones.json
  python validate_lienzo_json.py salida/ --repo repositorio_con_opciones.json --require-all-804 --emit-manifest manifest_2026.json

Solo usa librería estándar de Python 3.9+ (cero dependencias externas).
"""

from __future__ import annotations

import argparse
import copy
import hashlib
import json
import math
import re
import sys
from pathlib import Path
from typing import Any

SCRIPT_DIR = Path(__file__).resolve().parent
CATALOG_DEFAULT = SCRIPT_DIR / "catalogo_herramientas_exacto.json"
REPO_DEFAULT = SCRIPT_DIR / "repositorio_con_opciones.json"

FILENAME_RE = re.compile(r"^q2026_(00[1-9]|0[1-9]\d|[1-7]\d{2}|80[0-4])\.json$")
PREGUNTA_ID_RE = re.compile(r"^q2026_(00[1-9]|0[1-9]\d|[1-7]\d{2}|80[0-4])$")
LATEX_RE = re.compile(
    r"\\(?:frac|dfrac|times|cdot|div|pm|mp|leq|le|geq|ge|neq|ne|approx|equiv|infty|"
    r"Rightarrow|Leftarrow|rightarrow|leftarrow|implies|iff|sqrt|pi|theta|alpha|beta|"
    r"gamma|Delta|Sigma|Omega|text|mathrm|mathbf|textbf|left|right)\b|\$\$|\$[^$\n]{1,60}\$"
)
VOICE_FORBIDDEN_SYMBOLS_RE = re.compile(r"[⇒→←⇔√²³⁰¹⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉×÷±≤≥≠≈∞π°ΩΣΔ%]")
LEADING_STEP_RE = re.compile(r"^\s*(?:paso\s*\d+\s*[:.\-–)]|\d+\s*[.):\-–])\s+", re.I)

VALID_EMOTIONS = {"neutral", "curious", "explain", "emphatic", "celebratory"}
VALID_AUDIO_STATUS = {"script_ready", "synthesized"}
VALID_OPTION_LETTERS = {"A", "B", "C", "D"}
FORBIDDEN_COMBINE_KEYS = {"ch", "r", "result", "resultBadge", "top", "topBadge", "combine", "secondaryTool"}

FRAME_META_KEYS = {
    "id", "caption", "c", "text", "texto", "formula", "eq", "durationMs",
    "theme", "th", "style", "transition", "tr", "elements", "edit", "e",
    "reuse", "base", "tool", "g", "graph", "chart", "voice",
}


def load_catalog(catalog_path: Path) -> dict[str, Any]:
    if not catalog_path.exists():
        raise FileNotFoundError(
            f"No se encontró el catálogo exacto de herramientas: {catalog_path}"
        )
    return json.loads(catalog_path.read_text(encoding="utf-8"))


def load_repo_index(repo_path: Path | None) -> dict[int, dict[str, Any]]:
    if repo_path is None or not repo_path.exists():
        return {}
    data = json.loads(repo_path.read_text(encoding="utf-8"))
    preguntas = data.get("preguntas", [])
    return {int(p["id"]): p for p in preguntas if "id" in p}


def deep_merge(base: dict[str, Any], patch: dict[str, Any]) -> dict[str, Any]:
    out = copy.deepcopy(base)
    for k, v in patch.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = deep_merge(out[k], v)
        else:
            out[k] = copy.deepcopy(v)
    return out


def compute_weight_factor(json_bytes: int, frame_count: int) -> float:
    raw = 0.60 * (json_bytes / 2400.0) + 0.40 * (frame_count / 3.0)
    return round(max(0.50, min(1.45, raw)), 4)


def scan_strings_for_latex(obj: Any, path: str, errors: list[str]) -> None:
    if isinstance(obj, str):
        # Permite precios como "$50" o "$100" evitando falsos positivos
        cleaned = re.sub(r"\$\d+(?:[.,]\d+)?\b", "", obj)
        m = LATEX_RE.search(cleaned)
        if m:
            errors.append(
                f"[Gate 7 - Cero LaTeX] Se detectó LaTeX crudo '{m.group(0)}' en {path}. Usa Unicode limpio."
            )
    elif isinstance(obj, list):
        for i, item in enumerate(obj):
            scan_strings_for_latex(item, f"{path}[{i}]", errors)
    elif isinstance(obj, dict):
        for k, v in obj.items():
            scan_strings_for_latex(v, f"{path}.{k}", errors)


def validate_draw_shapes(
    shapes: Any,
    path: str,
    valid_draw_shapes: set[str],
    errors: list[str],
) -> None:
    if not isinstance(shapes, list) or len(shapes) == 0:
        errors.append(f"[Gate 6 - draw] {path} debe ser una lista no vacía de figuras.")
        return
    if len(shapes) > 10:
        errors.append(f"[Gate 8 - draw] {path} tiene {len(shapes)} figuras (máximo recomendado: 10).")
    for idx, s in enumerate(shapes):
        sp = f"{path}[{idx}]"
        if not isinstance(s, dict):
            errors.append(f"[Gate 6 - draw] {sp} debe ser un objeto.")
            continue
        kind = str(s.get("shape") or s.get("type") or s.get("primitive") or "").strip().lower()
        if kind not in valid_draw_shapes:
            errors.append(f"[Gate 6 - draw] {sp}.shape='{kind}' no es una primitiva válida.")
        for coord_key in ("x", "y", "w", "width", "h", "height", "x2", "y2"):
            if coord_key in s and s[coord_key] is not None:
                val = s[coord_key]
                if not isinstance(val, (int, float)) or not (0 <= val <= 100):
                    errors.append(
                        f"[Gate 8 - Coordenadas] {sp}.{coord_key}={val!r} fuera del rango normalizado [0, 100]."
                    )
        if "r" in s or "radius" in s:
            rv = s.get("r", s.get("radius"))
            if rv is not None and (not isinstance(rv, (int, float)) or not (3 <= rv <= 48)):
                errors.append(
                    f"[Gate 8 - Coordenadas] {sp}.r={rv!r} fuera del rango [3, 48]."
                )


def validate_character_shorthand(
    ch_val: Any,
    path: str,
    valid_actions: set[str],
    valid_genders: set[str],
    errors: list[str],
    warnings: list[str],
) -> None:
    items = ch_val if isinstance(ch_val, list) else [ch_val]
    if len(items) == 0 or len(items) > 2:
        errors.append(f"[Gate 8 - Personajes] {path} debe contener 1 o 2 personajes (tiene {len(items)}).")
        return
    max_say = 30 if len(items) == 1 else 20
    for idx, item in enumerate(items):
        if isinstance(item, str):
            parts = [p.strip() for p in item.split("|")]
            if not parts[0]:
                errors.append(f"[Gate 8 - Personajes] {path}[{idx}] no tiene nombre.")
            if len(parts) > 2 and parts[2] and parts[2].lower() not in valid_genders:
                errors.append(f"[Gate 8 - Personajes] {path}[{idx}] género inválido '{parts[2]}'.")
            if len(parts) > 3 and parts[3] and parts[3].lower() not in valid_actions:
                errors.append(f"[Gate 8 - Personajes] {path}[{idx}] acción inválida '{parts[3]}'.")
            if len(parts) > 5 and len(parts[5]) > max_say:
                errors.append(
                    f"[Gate 8 - Overflow] {path}[{idx}] diálogo '{parts[5]}' tiene {len(parts[5])} chars (máx {max_say})."
                )
        elif isinstance(item, dict):
            say = str(item.get("say") or "").strip()
            if len(say) > max_say:
                errors.append(
                    f"[Gate 8 - Overflow] {path}[{idx}].say tiene {len(say)} chars (máx {max_say})."
                )
        else:
            errors.append(f"[Gate 8 - Personajes] {path}[{idx}] debe ser string o dict.")


def validate_tool_specific_contract(
    tool: str,
    spec: dict[str, Any],
    fpath: str,
    valid_draw_shapes: set[str],
    errors: list[str],
    warnings: list[str],
) -> None:
    if tool == "flow":
        if "stages" in spec and "steps" not in spec and "items" not in spec:
            errors.append(
                f"[Gate 6 - flow] {fpath}: `tool: \"flow\"` lee `steps` o `items`, NO `stages` (produciría frame vacío)."
            )
            return
        steps = spec.get("steps") or spec.get("items")
        if not isinstance(steps, list) or not (2 <= len(steps) <= 6):
            errors.append(f"[Gate 6 - flow] {fpath}: requiere `steps` con 2 a 6 elementos.")

    elif tool in {"story_arc", "arco_narrativo", "freytag_arc"}:
        stages = spec.get("stages") or spec.get("events") or spec.get("items")
        if not isinstance(stages, list) or len(stages) != 4:
            errors.append(
                f"[Gate 6 - story_arc] {fpath}: `story_arc` requiere exactamente 4 elementos en `stages`."
            )

    elif tool in {"timeline", "linea_tiempo"}:
        events = spec.get("events") or spec.get("items")
        if not isinstance(events, list) or not (2 <= len(events) <= 6):
            errors.append(f"[Gate 6 - timeline] {fpath}: requiere `events` con 2 a 6 hitos.")

    elif tool == "grammar_cards":
        cards = spec.get("cards") or spec.get("items")
        if not isinstance(cards, list) or not (1 <= len(cards) <= 6):
            errors.append(f"[Gate 6 - grammar_cards] {fpath}: requiere `cards` con 1 a 6 tarjetas.")
        else:
            for ci, card in enumerate(cards):
                if isinstance(card, dict):
                    title = str(card.get("title") or card.get("label") or "").strip()
                    body = str(card.get("body") or card.get("text") or card.get("example") or "").strip()
                    if not title or not body:
                        errors.append(f"[Gate 6 - grammar_cards] {fpath}.cards[{ci}] requiere `title` y `body`.")
                    if len(title) > 26:
                        errors.append(f"[Gate 8 - Overflow] {fpath}.cards[{ci}].title ({len(title)} chars > 26).")
                    if len(body) > 72:
                        errors.append(f"[Gate 8 - Overflow] {fpath}.cards[{ci}].body ({len(body)} chars > 72).")

    elif tool in {"kpi_infographic", "kpi", "summary_cards"}:
        metrics = spec.get("metrics") or spec.get("items")
        if not isinstance(metrics, list) or not (1 <= len(metrics) <= 4):
            errors.append(f"[Gate 6 - kpi_infographic] {fpath}: requiere `metrics` con 1 a 4 elementos.")
        else:
            for mi, met in enumerate(metrics):
                if isinstance(met, dict):
                    val = str(met.get("value") or met.get("v") or "").strip()
                    lbl = str(met.get("label") or met.get("k") or "").strip()
                    if not val or not lbl:
                        errors.append(f"[Gate 6 - kpi_infographic] {fpath}.metrics[{mi}] requiere `value` y `label`.")
                    if len(val) > 14:
                        errors.append(f"[Gate 8 - Overflow] {fpath}.metrics[{mi}].value ({len(val)} chars > 14).")
                    if len(lbl) > 26:
                        errors.append(f"[Gate 8 - Overflow] {fpath}.metrics[{mi}].label ({len(lbl)} chars > 26).")

    elif tool in {"compare", "comparar"}:
        has_lr = spec.get("left") is not None and spec.get("right") is not None
        has_cards = isinstance(spec.get("cards"), list) and 2 <= len(spec["cards"]) <= 3
        if not has_lr and not has_cards:
            errors.append(f"[Gate 6 - compare] {fpath}: requiere `left` + `right` o `cards` (2 a 3).")

    elif tool in {"geometry", "geometria"}:
        shapes = spec.get("shapes") or spec.get("figures") or spec.get("draw")
        if not isinstance(shapes, list) or len(shapes) == 0:
            errors.append(f"[Gate 6 - geometry] {fpath}: requiere `shapes` no vacío.")

    elif tool in {"bar_chart", "bars", "barras"}:
        has_data = isinstance(spec.get("data"), dict) and len(spec["data"]) >= 2
        has_bars = isinstance(spec.get("bars"), list) and len(spec["bars"]) >= 2
        if not has_data and not has_bars:
            errors.append(f"[Gate 6 - bar_chart] {fpath}: requiere `data` o `bars` con al menos 2 barras.")

    elif tool in {"energy_bars", "energy", "energia"}:
        has_data = isinstance(spec.get("data"), dict) and len(spec["data"]) >= 2
        has_e = any(k in spec for k in ("ec", "ep", "em"))
        if not has_data and not has_e:
            errors.append(f"[Gate 6 - energy_bars] {fpath}: requiere `data` o `ec`/`ep`/`em`.")

    elif tool in {"number_line", "recta"}:
        mn, mx = spec.get("min"), spec.get("max")
        if not isinstance(mn, (int, float)) or not isinstance(mx, (int, float)) or mn >= mx:
            errors.append(f"[Gate 6 - number_line] {fpath}: requiere `min` < `max` numéricos.")
        if not spec.get("points") and not spec.get("range") and not spec.get("jumps"):
            errors.append(f"[Gate 6 - number_line] {fpath}: requiere `points`, `range` o `jumps`.")

    elif tool in {"equation_steps", "steps_math", "pasos", "despeje"}:
        steps = spec.get("steps")
        if not isinstance(steps, list) or not (1 <= len(steps) <= 5):
            errors.append(f"[Gate 6 - equation_steps] {fpath}: requiere `steps` con 1 a 5 ecuaciones.")

    elif tool in {"sequence_row", "secuencia"}:
        vals = spec.get("values")
        if not isinstance(vals, list) or not (2 <= len(vals) <= 7):
            errors.append(f"[Gate 6 - sequence_row] {fpath}: requiere `values` con 2 a 7 elementos.")
        elif "highlightIndex" in spec and spec["highlightIndex"] is not None:
            hi = spec["highlightIndex"]
            if not isinstance(hi, int) or not (0 <= hi < len(vals)):
                errors.append(
                    f"[Gate 6 - sequence_row] {fpath}: `highlightIndex` es 0-based y debe estar en [0, {len(vals)-1}] (recibido {hi})."
                )

    elif tool in {"row_people", "fila_personas", "lineup"}:
        cnt = spec.get("count")
        if not isinstance(cnt, int) or not (2 <= cnt <= 10):
            errors.append(f"[Gate 6 - row_people] {fpath}: requiere `count` entero en [2, 10].")
        elif "highlightIndex" in spec and spec["highlightIndex"] is not None:
            hi = spec["highlightIndex"]
            if not isinstance(hi, int) or not (1 <= hi <= cnt):
                errors.append(
                    f"[Gate 6 - row_people] {fpath}: `highlightIndex` es 1-based y debe estar en [1, {cnt}] (recibido {hi})."
                )

    elif tool in {"draw", "sketch", "dibujar", "dibujo", "shapes", "custom_draw"}:
        shapes = spec.get("shapes") or spec.get("draw") or spec.get("figures") or spec.get("items")
        validate_draw_shapes(shapes, f"{fpath}.shapes", valid_draw_shapes, errors)

    elif tool in {"ishikawa_fishbone", "ishikawa", "cause_effect"}:
        causes = spec.get("causes")
        if not spec.get("effect") or not isinstance(causes, list) or not (2 <= len(causes) <= 6):
            errors.append(f"[Gate 6 - ishikawa] {fpath}: requiere `effect` y `causes` (2 a 6).")

    elif tool in {"kanban_board", "kanban"}:
        cols = spec.get("columns")
        if not isinstance(cols, list) or not (1 <= len(cols) <= 4):
            errors.append(f"[Gate 6 - kanban] {fpath}: requiere `columns` (1 a 4).")


def validate_single_file(
    file_path: Path,
    catalog: dict[str, Any],
    repo_index: dict[int, dict[str, Any]],
) -> dict[str, Any]:
    errors: list[str] = []
    warnings: list[str] = []

    raw_bytes = file_path.read_bytes()
    try:
        raw_text = raw_bytes.decode("utf-8")
    except UnicodeDecodeError as exc:
        return {
            "file": file_path.name,
            "ok": False,
            "errors": [f"[Gate 1 - UTF-8] Archivo no es UTF-8 válido: {exc}"],
            "warnings": [],
            "manifestEntry": None,
        }

    # Gate 1: JSON RFC-8259 estricto
    def _reject_constants(c: str) -> None:
        raise ValueError(f"Constante no permitida en JSON estricto: {c}")

    if raw_text.lstrip().startswith("```"):
        errors.append("[Gate 1 - JSON] El archivo contiene fences Markdown ```.")

    try:
        data = json.loads(raw_text, parse_constant=_reject_constants)
    except Exception as exc:
        return {
            "file": file_path.name,
            "ok": False,
            "errors": [f"[Gate 1 - JSON] Error de sintaxis RFC-8259: {exc}"],
            "warnings": [],
            "manifestEntry": None,
        }

    if not isinstance(data, dict):
        return {
            "file": file_path.name,
            "ok": False,
            "errors": ["[Gate 1 - JSON] La raíz del archivo debe ser un objeto JSON {...}."],
            "warnings": [],
            "manifestEntry": None,
        }

    valid_tools = set(catalog["allValidTools"])
    valid_themes = set(catalog["themes"])
    valid_transitions = set(catalog["transitions"])
    valid_draw_shapes = set(catalog["drawShapes"])
    valid_actions = set(catalog["character"]["actions"])
    valid_genders = set(catalog["character"]["genders"])

    # Gate 2: Trazabilidad exacta (`meta`) y nombre de archivo
    fname_match = FILENAME_RE.match(file_path.name)
    if not fname_match:
        errors.append(
            f"[Gate 2 - Nombre] '{file_path.name}' debe seguir el formato q2026_001.json..q2026_804.json."
        )
    expected_pid = file_path.stem
    expected_repo_id = int(fname_match.group(1)) if fname_match else None

    meta = data.get("meta")
    if not isinstance(meta, dict):
        errors.append("[Gate 2 - meta] Falta el objeto obligatorio `meta` en la raíz.")
        meta = {}

    if meta.get("schemaVersion") != "2.0":
        errors.append(f"[Gate 2 - meta] `meta.schemaVersion` debe ser '2.0' (recibido {meta.get('schemaVersion')!r}).")

    pid = meta.get("preguntaId")
    if not isinstance(pid, str) or not PREGUNTA_ID_RE.match(pid):
        errors.append(f"[Gate 2 - meta] `meta.preguntaId` inválido: {pid!r}.")
    elif fname_match and pid != expected_pid:
        errors.append(f"[Gate 2 - meta] `meta.preguntaId` ('{pid}') no coincide con archivo ('{expected_pid}').")

    repo_id = meta.get("repoId")
    if not isinstance(repo_id, int) or not (1 <= repo_id <= 804):
        errors.append(f"[Gate 2 - meta] `meta.repoId` debe ser entero 1..804 (recibido {repo_id!r}).")
    elif expected_repo_id is not None and repo_id != expected_repo_id:
        errors.append(f"[Gate 2 - meta] `meta.repoId` ({repo_id}) no coincide con el archivo ({expected_repo_id}).")

    if meta.get("gestion") != 2026:
        errors.append(f"[Gate 2 - meta] `meta.gestion` debe ser 2026 (recibido {meta.get('gestion')!r}).")

    correct_letter = str(meta.get("respuestaCorrecta") or "").strip().upper()
    if correct_letter not in VALID_OPTION_LETTERS:
        errors.append(f"[Gate 2 - meta] `meta.respuestaCorrecta` debe ser A, B, C o D (recibido {correct_letter!r}).")

    repo_q = repo_index.get(repo_id) if isinstance(repo_id, int) else None
    if repo_q is not None:
        repo_ans = str(repo_q.get("respuesta_correcta") or "").strip().upper()
        if correct_letter != repo_ans:
            errors.append(
                f"[Gate 2 / 12 - Coherencia] `meta.respuestaCorrecta`='{correct_letter}' difiere del banco oficial ('{repo_ans}')."
            )
        repo_comp = str(repo_q.get("componente") or "").strip()
        if str(meta.get("componente") or "").strip() != repo_comp:
            errors.append(
                f"[Gate 2 - meta] `meta.componente`='{meta.get('componente')}' difiere del banco oficial ('{repo_comp}')."
            )
        if meta.get("idLectura") != repo_q.get("id_lectura"):
            errors.append(
                f"[Gate 2 - meta] `meta.idLectura`={meta.get('idLectura')!r} difiere del banco oficial ({repo_q.get('id_lectura')!r})."
            )

    # Gate 3: Dimensiones 1:1 exactas (400 x 400)
    if data.get("width") != 400 or data.get("height") != 400:
        errors.append(
            f"[Gate 3 - Dimensiones] `width` y `height` deben ser exactamente 400 y 400 (recibido {data.get('width')}x{data.get('height')})."
        )

    # Gate 10: Tema y transición raíz
    root_theme = str(data.get("th") or "").strip().lower()
    if root_theme not in valid_themes:
        errors.append(f"[Gate 10 - Tema] `th`='{root_theme}' no es un tema válido.")
    root_tr = str(data.get("tr") or "auto").strip().lower()
    if root_tr not in valid_transitions:
        errors.append(f"[Gate 10 - Transición] `tr`='{root_tr}' no es una transición válida.")

    # Gate 8: Textos raíz
    title = data.get("t")
    if not isinstance(title, str) or not (8 <= len(title.strip()) <= 55):
        errors.append(f"[Gate 8 - Título] `t` obligatorio de 8 a 55 chars (actual: {len(title.strip()) if isinstance(title, str) else 0}).")

    intro = data.get("i")
    if not isinstance(intro, str) or not (20 <= len(intro.strip()) <= 185):
        errors.append(f"[Gate 8 - Intro] `i` obligatorio de 20 a 185 chars (actual: {len(intro.strip()) if isinstance(intro, str) else 0}).")

    tip = data.get("tip")
    if not isinstance(tip, str) or not (25 <= len(tip.strip()) <= 175):
        errors.append(f"[Gate 8 - Tip] `tip` obligatorio de 25 a 175 chars (actual: {len(tip.strip()) if isinstance(tip, str) else 0}).")

    root_eq = data.get("eq")
    if root_eq is not None and (not isinstance(root_eq, str) or len(root_eq.strip()) > 84):
        errors.append(f"[Gate 8 - Fórmula raíz] `eq` excede 84 chars.")

    steps_root = data.get("s")
    if steps_root is not None:
        if not isinstance(steps_root, list) or not (2 <= len(steps_root) <= 5):
            errors.append("[Gate 8 - Pasos raíz] `s` debe tener entre 2 y 5 ítems.")
        else:
            for si, st in enumerate(steps_root):
                if not isinstance(st, str) or not st.strip():
                    errors.append(f"[Gate 8 - Pasos raíz] `s[{si}]` vacío.")
                else:
                    if len(st.strip()) > 125:
                        errors.append(f"[Gate 8 - Overflow] `s[{si}]` supera 125 chars ({len(st.strip())}).")
                    if LEADING_STEP_RE.match(st):
                        warnings.append(f"[Gate 8 - Estilo] `s[{si}]` incluye prefijo numérico redundante.")

    # Gate 4: Conteo de tarjetas según perfil
    frames = data.get("f")
    if not isinstance(frames, list) or len(frames) == 0:
        errors.append("[Gate 4 - Frames] `f` debe ser una lista no vacía de escenas.")
        frames = []

    is_reading = (
        str(meta.get("componente") or "").strip().upper() == "COMPRENSIÓN LECTORA"
        or meta.get("idLectura") is not None
    )
    card_profile = meta.get("cardProfile")
    if is_reading:
        if card_profile != "reading_extended":
            errors.append("[Gate 4 - Perfil] Pregunta de Comprensión Lectora requiere `meta.cardProfile = 'reading_extended'`.")
        if not (4 <= len(frames) <= 6):
            errors.append(
                f"[Gate 4 - Multi-tarjeta CL] Comprensión Lectora requiere 4 a 6 tarjetas en `f` (actual: {len(frames)})."
            )
    else:
        if card_profile != "standard":
            errors.append("[Gate 4 - Perfil] Pregunta directa requiere `meta.cardProfile = 'standard'`.")
        if not (1 <= len(frames) <= 4):
            errors.append(
                f"[Gate 4 - Tarjetas estándar] Pregunta directa requiere 1 a 3 tarjetas (máx 4); actual: {len(frames)}."
            )
        elif len(frames) == 1:
            warnings.append("[Gate 4 - Pedagogía] Solo 1 tarjeta; se recomienda 2 a 3 tarjetas para progresión visual.")

    if meta.get("totalFrames") != len(frames):
        errors.append(
            f"[Gate 4 - meta] `meta.totalFrames` ({meta.get('totalFrames')}) != `len(f)` ({len(frames)})."
        )

    # Gate 13 (raíz): audioTrack reservado
    audio_track = data.get("audioTrack")
    if not isinstance(audio_track, dict):
        errors.append("[Gate 13 - Audio] Falta objeto reservado `audioTrack` en la raíz.")
    else:
        if audio_track.get("trackId") != pid:
            errors.append(f"[Gate 13 - Audio] `audioTrack.trackId` debe ser '{pid}'.")
        if audio_track.get("fileName") != f"{pid}.mp3":
            errors.append(f"[Gate 13 - Audio] `audioTrack.fileName` debe ser '{pid}.mp3'.")
        if audio_track.get("language") != "es-BO":
            errors.append("[Gate 13 - Audio] `audioTrack.language` debe ser 'es-BO'.")
        if audio_track.get("status") not in VALID_AUDIO_STATUS:
            errors.append(f"[Gate 13 - Audio] `audioTrack.status` inválido: {audio_track.get('status')!r}.")
        if audio_track.get("syncMode") != "frame_cues":
            errors.append("[Gate 13 - Audio] `audioTrack.syncMode` debe ser 'frame_cues'.")
        est_total = audio_track.get("estimatedTotalDurationMs")
        if not isinstance(est_total, int) or est_total < 3000:
            errors.append("[Gate 13 - Audio] `audioTrack.estimatedTotalDurationMs` debe ser entero >= 3000.")

    # Validación detallada frame por frame (Gates 5, 6, 8, 9, 10, 11, 12, 13)
    seen_ids: set[str] = set()
    history_specs: dict[str, dict[str, Any]] = {}
    prev_spec: dict[str, Any] | None = None
    prev_signature: str | None = None

    for idx, fr in enumerate(frames):
        fpath = f"f[{idx}]"
        is_last = idx == len(frames) - 1
        if not isinstance(fr, dict):
            errors.append(f"[Gate 5] {fpath} debe ser un objeto JSON.")
            continue

        # ID único
        fid = str(fr.get("id") or "").strip()
        if not fid:
            errors.append(f"[Gate 5] {fpath}.id es obligatorio (ej. 'f{idx+1}').")
        elif fid in seen_ids:
            errors.append(f"[Gate 5] {fpath}.id='{fid}' está duplicado.")
        else:
            seen_ids.add(fid)

        # Prohibir colisión con alias 'narration'
        if isinstance(fr.get("narration"), dict):
            errors.append(
                f"[Gate 13 - Conflicto] {fpath} usa `narration` como objeto; usar estrictamente `voice` para no chocar con EasyJsonNormalizer."
            )

        # Caption, eq, durationMs, theme, transition, top, r
        cap = fr.get("c")
        if not isinstance(cap, str) or not (20 <= len(cap.strip()) <= 145):
            errors.append(
                f"[Gate 8 - Subtítulo] {fpath}.c obligatorio de 20 a 145 chars (actual: {len(cap.strip()) if isinstance(cap, str) else 0})."
            )

        feq = fr.get("eq")
        if feq is not None and (not isinstance(feq, str) or len(feq.strip()) > 46):
            errors.append(f"[Gate 8 - Overflow] {fpath}.eq excede 46 chars (maxLines: 1 en píldora).")

        dur = fr.get("durationMs")
        if not isinstance(dur, int) or not (2200 <= dur <= 7500):
            errors.append(f"[Gate 8 - Duración] {fpath}.durationMs debe ser entero en [2200, 7500] (recibido {dur!r}).")

        if "th" in fr and str(fr["th"]).strip().lower() not in valid_themes:
            errors.append(f"[Gate 10 - Tema] {fpath}.th='{fr['th']}' no es válido.")
        if "tr" in fr and str(fr["tr"]).strip().lower() not in valid_transitions:
            errors.append(f"[Gate 10 - Transición] {fpath}.tr='{fr['tr']}' no es válida.")

        top = fr.get("top") or fr.get("topBadge")
        if top is not None and len(str(top).strip()) > 30:
            errors.append(f"[Gate 8 - Overflow] {fpath}.top excede 30 chars ({len(str(top).strip())}).")

        # Gate 9: Regla estricta de `r` (solo en el último frame)
        res_badge = fr.get("r") or fr.get("result") or fr.get("resultBadge")
        if not res_badge and isinstance(fr.get("edit"), dict):
            res_badge = fr["edit"].get("r") or fr["edit"].get("result") or fr["edit"].get("resultBadge")
        if not is_last and res_badge is not None:
            errors.append(f"[Gate 9 - ResultBadge] {fpath} tiene `r` en una escena intermedia; `r` va SOLO en la última escena.")
        if is_last:
            if not res_badge or not isinstance(res_badge, str) or not res_badge.strip():
                errors.append(f"[Gate 9 - ResultBadge] La última escena ({fpath}) DEBE incluir `r` con la respuesta oficial.")
            else:
                if len(res_badge.strip()) > 36:
                    errors.append(f"[Gate 8 - Overflow] {fpath}.r excede 36 chars ({len(res_badge.strip())}).")
                if correct_letter and not re.search(rf"\b{correct_letter}\b", res_badge.upper()):
                    errors.append(
                        f"[Gate 9 / 12 - Clave oficial] {fpath}.r='{res_badge}' debe mencionar explícitamente la letra correcta '{correct_letter}'."
                    )

        # Personaje `ch`
        ch_val = fr.get("ch")
        if ch_val is None and isinstance(fr.get("edit"), dict):
            ch_val = fr["edit"].get("ch")
        if ch_val is not None:
            validate_character_shorthand(ch_val, f"{fpath}.ch", valid_actions, valid_genders, errors, warnings)

        # Gate 5 & 6: Resolución de `tool` / `edit` / `reuse` / `draw`
        explicit_tool = fr.get("tool")
        edit_patch = fr.get("edit")
        reuse_id = fr.get("reuse")
        active_spec: dict[str, Any] | None = None

        if explicit_tool is not None:
            tname = str(explicit_tool).strip().lower()
            if tname not in valid_tools:
                errors.append(f"[Gate 5 - Tool] {fpath}.tool='{explicit_tool}' NO existe en el motor lienzo_ia.")
            else:
                base_tpl = history_specs.get(str(reuse_id), {}) if reuse_id else {}
                payload = {"tool": tname}
                for k, v in fr.items():
                    if k not in FRAME_META_KEYS:
                        payload[k] = v
                active_spec = deep_merge(base_tpl, payload)
        elif reuse_id is not None:
            if str(reuse_id) not in history_specs:
                errors.append(f"[Gate 5 - Reuse] {fpath}.reuse='{reuse_id}' no corresponde a ninguna escena previa.")
            else:
                active_spec = copy.deepcopy(history_specs[str(reuse_id)])
                if isinstance(edit_patch, dict):
                    active_spec = deep_merge(active_spec, edit_patch)
        elif isinstance(edit_patch, dict) and len(edit_patch) > 0:
            if prev_spec is None:
                errors.append(f"[Gate 5 - Edit] {fpath} usa `edit` en la primera escena sin `tool` previo.")
            else:
                active_spec = deep_merge(prev_spec, edit_patch)
        elif isinstance(fr.get("draw"), list) and len(fr["draw"]) > 0:
            active_spec = {"tool": "draw", "shapes": fr["draw"]}
        else:
            errors.append(f"[Gate 5 - Escena vacía] {fpath} debe declarar `tool`, `edit`, `reuse` o `draw`.")

        if active_spec is not None:
            resolved_tool = str(active_spec.get("tool") or "").strip().lower()
            validate_tool_specific_contract(
                resolved_tool, active_spec, fpath, valid_draw_shapes, errors, warnings
            )

            # Validar overlay `draw` sobre otra herramienta
            if resolved_tool not in {"draw", "sketch", "dibujar", "dibujo", "shapes", "custom_draw"}:
                overlay = fr.get("draw") or fr.get("overlay")
                if overlay is not None:
                    validate_draw_shapes(overlay, f"{fpath}.draw", valid_draw_shapes, errors)

            # Validar `combine`
            combine = fr.get("combine")
            if combine is not None:
                if not isinstance(combine, dict):
                    errors.append(f"[Gate 6 - combine] {fpath}.combine debe ser un objeto.")
                else:
                    sec_tool = str(combine.get("tool") or ("draw" if "shapes" in combine else "")).strip().lower()
                    if sec_tool not in valid_tools:
                        errors.append(f"[Gate 6 - combine] {fpath}.combine.tool='{sec_tool}' inválido.")
                    bad_keys = FORBIDDEN_COMBINE_KEYS.intersection(combine.keys())
                    if bad_keys:
                        errors.append(f"[Gate 6 - combine] {fpath}.combine no debe incluir {sorted(bad_keys)}.")

            # Gate 11: Progresión visual real
            sig = json.dumps(active_spec, sort_keys=True, ensure_ascii=False)
            if prev_signature is not None and sig == prev_signature:
                errors.append(
                    f"[Gate 11 - Progresión] {fpath} repite visualmente el mismo gráfico exacto que la escena anterior sin cambios."
                )
            prev_signature = sig
            prev_spec = copy.deepcopy(active_spec)
            if fid:
                history_specs[fid] = copy.deepcopy(active_spec)

        # Gate 13 (frame): Bloque `voice`
        voice = fr.get("voice")
        if not isinstance(voice, dict):
            errors.append(f"[Gate 13 - Voz] {fpath} requiere objeto `voice` para futura narración .mp3.")
        else:
            script = voice.get("script")
            if not isinstance(script, str) or not script.strip():
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.script vacío.")
            else:
                words = [w for w in script.strip().split() if w]
                if not (8 <= len(words) <= 45):
                    errors.append(
                        f"[Gate 13 - Voz] {fpath}.voice.script tiene {len(words)} palabras (rango recomendado 8..45)."
                    )
                sym = VOICE_FORBIDDEN_SYMBOLS_RE.search(script)
                if sym:
                    errors.append(
                        f"[Gate 13 - Voz natural] {fpath}.voice.script contiene símbolo '{sym.group(0)}'; escribir en español hablado (ej. 'por ciento', 'al cuadrado')."
                    )
            vdur = voice.get("estimatedDurationMs")
            if not isinstance(vdur, int) or not (1500 <= vdur <= 15000):
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.estimatedDurationMs debe ser entero en [1500, 15000].")
            pause = voice.get("pauseAfterMs")
            if not isinstance(pause, int) or not (0 <= pause <= 1500):
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.pauseAfterMs debe ser entero en [0, 1500].")
            cs, ce = voice.get("cueStartMs"), voice.get("cueEndMs")
            if cs is not None and (not isinstance(cs, int) or cs < 0):
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.cueStartMs debe ser null o entero >= 0.")
            if ce is not None and (not isinstance(ce, int) or (isinstance(cs, int) and ce <= cs)):
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.cueEndMs debe ser null o entero > cueStartMs.")
            if voice.get("emotion") not in VALID_EMOTIONS:
                errors.append(f"[Gate 13 - Voz] {fpath}.voice.emotion='{voice.get('emotion')}' inválido.")

    # Gate 7: Escaneo global anti-LaTeX
    scan_strings_for_latex(data, "root", errors)

    # Gate 14: Peso UTF-8 (minificado equivalente al de Storage)
    compact_bytes = len(json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf-8"))
    if is_reading:
        if not (1600 <= compact_bytes <= 12000):
            errors.append(
                f"[Gate 14 - Peso] Lectura extensa pesa {compact_bytes} B minificado (rango permitido: 1600..12000 B)."
            )
    else:
        if not (550 <= compact_bytes <= 5500):
            errors.append(
                f"[Gate 14 - Peso] Dinámica estándar pesa {compact_bytes} B minificado (rango permitido: 550..5500 B)."
            )

    manifest_entry = None
    if not errors and pid:
        wf = compute_weight_factor(compact_bytes, len(frames))
        manifest_entry = {
            "preguntaId": pid,
            "repoId": repo_id,
            "componente": meta.get("componente"),
            "cardProfile": card_profile,
            "bytes": compact_bytes,
            "frames": len(frames),
            "estimatedTokens": math.ceil(compact_bytes / 4),
            "weightFactor": wf,
            "sha256": hashlib.sha256(
                json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
            ).hexdigest(),
            "hasAudio": (audio_track or {}).get("status") == "synthesized",
            "version": 1,
        }

    return {
        "file": file_path.name,
        "ok": len(errors) == 0,
        "errors": errors,
        "warnings": warnings,
        "manifestEntry": manifest_entry,
    }


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Validador estricto (15 compuertas) para tarjetas dinámicas JSON ESFM 2026."
    )
    parser.add_argument("target", help="Archivo .json individual o carpeta con archivos q2026_XXX.json")
    parser.add_argument("--repo", type=Path, default=REPO_DEFAULT, help="Ruta a repositorio_con_opciones.json")
    parser.add_argument("--catalog", type=Path, default=CATALOG_DEFAULT, help="Ruta a catalogo_herramientas_exacto.json")
    parser.add_argument("--require-all-804", action="store_true", help="Exige que existan los 804 archivos sin faltantes")
    parser.add_argument("--emit-manifest", type=Path, default=None, help="Genera manifest_2026.json si todo es válido")
    args = parser.parse_args()

    catalog = load_catalog(args.catalog)
    repo_index = load_repo_index(args.repo if args.repo.exists() else None)
    if not repo_index:
        print(f"[AVISO] No se encontró {args.repo}; se omitirá cruce contra claves oficiales del banco.")

    target = Path(args.target)
    if target.is_file():
        files = [target]
    elif target.is_dir():
        files = sorted(target.glob("*.json"))
    else:
        print(f"[ERROR] Ruta no encontrada: {target}")
        return 1

    if not files:
        print(f"[ERROR] No se encontraron archivos .json en: {target}")
        return 1

    passed = 0
    failed = 0
    manifest_items: dict[str, Any] = {}
    found_ids: set[str] = set()

    for fp in files:
        if fp.name in {"manifest_2026.json", "catalogo_herramientas_exacto.json", "repositorio_con_opciones.json"}:
            continue
        res = validate_single_file(fp, catalog, repo_index)
        if res["ok"]:
            passed += 1
            entry = res["manifestEntry"]
            if entry:
                found_ids.add(entry["preguntaId"])
                manifest_items[entry["preguntaId"]] = entry
            w_suffix = f" ({len(res['warnings'])} avisos)" if res["warnings"] else ""
            print(
                f"  [OK]   {res['file']} | {entry['frames']} tarjetas | {entry['bytes']} B | "
                f"weightFactor={entry['weightFactor']}x{w_suffix}"
            )
            for w in res["warnings"]:
                print(f"         AVISO: {w}")
        else:
            failed += 1
            print(f"  [FAIL] {res['file']} ({len(res['errors'])} errores)")
            for e in res["errors"]:
                print(f"         - {e}")

    missing_804: list[str] = []
    if args.require_all_804:
        expected_all = {f"q2026_{i:03d}" for i in range(1, 805)}
        missing_804 = sorted(expected_all - found_ids)
        if missing_804:
            failed += len(missing_804)
            preview = ", ".join(missing_804[:15])
            more = f" (+{len(missing_804) - 15} más)" if len(missing_804) > 15 else ""
            print(f"\n[FAIL - Gate 15] Faltan {len(missing_804)} archivos de los 804 requeridos: {preview}{more}")

    print(f"\nResumen: {passed} aprobados · {failed} con error(es).")

    if args.emit_manifest and failed == 0 and manifest_items:
        manifest = {
            "schemaVersion": "2.0",
            "gestion": 2026,
            "weightFormula": "clamp(0.60 * (bytes / 2400) + 0.40 * (frames / 3), 0.50, 1.45)",
            "totalFiles": len(manifest_items),
            "items": manifest_items,
        }
        args.emit_manifest.write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"Manifiesto generado en: {args.emit_manifest}")

    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
