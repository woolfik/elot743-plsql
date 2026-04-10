CREATE OR REPLACE PACKAGE BODY greek_transliteration AS

  -- ---------------------------------------------------------------------------
  -- Private types
  -- ---------------------------------------------------------------------------
  TYPE t_map IS TABLE OF VARCHAR2(20) INDEX BY VARCHAR2(10);

  -- ---------------------------------------------------------------------------
  -- Package-level state (initialized once on first call)
  -- ---------------------------------------------------------------------------
  g_chars       t_map;   -- Greek grapheme -> Latin transliteration (or special marker)
  g_greek_set   t_map;   -- Set of lowercase Greek letters
  g_caps_set    t_map;   -- Set of uppercase Greek letters
  g_vi_set      t_map;   -- Letters that trigger 'v' (vs 'f') in αυ/ευ/ηυ
  g_initialized BOOLEAN := FALSE;

  -- Special marker prefix stored in g_chars to distinguish rule types
  C_MARKER  CONSTANT VARCHAR2(1) := CHR(1);
  C_BI      CONSTANT VARCHAR2(5) := CHR(1) || 'bi';     -- μπ: context-sensitive b/mp
  C_FV_PFX  CONSTANT VARCHAR2(5) := CHR(1) || 'fv:';    -- αυ/ευ/ηυ: f/v depending on next char

  -- ---------------------------------------------------------------------------
  -- fix_case
  --   Mirrors the case of p_mirror onto p_text:
  --     - all-caps mirror  -> UPPER(text)
  --     - initial-cap only -> Titlecase(text)
  --     - lowercase        -> text unchanged
  -- ---------------------------------------------------------------------------
  PROCEDURE fix_case(
    p_text   IN  VARCHAR2,
    p_mirror IN  VARCHAR2,
    p_result OUT VARCHAR2
  ) IS
    v_c0 VARCHAR2(4);
    v_c1 VARCHAR2(4);
  BEGIN
    v_c0 := SUBSTR(p_mirror, 1, 1);
    IF g_caps_set.EXISTS(v_c0) THEN
      v_c1 := SUBSTR(p_mirror, 2, 1);
      IF LENGTH(p_mirror) = 1 OR g_caps_set.EXISTS(v_c1) THEN
        p_result := UPPER(p_text);
      ELSE
        p_result := UPPER(SUBSTR(p_text, 1, 1))
                    || CASE WHEN LENGTH(p_text) >= 2
                            THEN SUBSTR(p_text, 2, 1)
                            ELSE '' END;
      END IF;
    ELSE
      p_result := p_text;
    END IF;
  END fix_case;

  -- ---------------------------------------------------------------------------
  -- put_char  – registers a simple grapheme -> latin mapping
  -- put_bi    – registers μπ (context-sensitive b/mp)
  -- put_fivi  – registers αυ/ευ/ηυ (f/v depending on next character)
  -- ---------------------------------------------------------------------------
  PROCEDURE put_char(p_greek IN VARCHAR2, p_latin IN VARCHAR2) IS
  BEGIN
    g_chars(p_greek) := p_latin;
  END put_char;

  PROCEDURE put_bi(p_greek IN VARCHAR2) IS
  BEGIN
    g_chars(p_greek) := C_BI;
  END put_bi;

  PROCEDURE put_fivi(p_greek IN VARCHAR2, p_base_latin IN VARCHAR2) IS
  BEGIN
    -- Store marker + base Latin letter (a, e or i) so translate_greek can build av/af etc.
    g_chars(p_greek) := C_FV_PFX || p_base_latin;
  END put_fivi;

  -- ---------------------------------------------------------------------------
  -- init  – populates all lookup maps (called once, lazily)
  -- ---------------------------------------------------------------------------
  PROCEDURE init IS
    v_gr  VARCHAR2(200);
    v_eng VARCHAR2(200);
    v_ch_greek VARCHAR2(4);
    v_ch_latin VARCHAR2(4);
  BEGIN
    -- Digraphs – simple
    put_char('αι', 'ai');  put_char('αί', 'ai');
    put_char('οι', 'oi');  put_char('οί', 'oi');
    put_char('ου', 'ou');  put_char('ού', 'ou');
    put_char('ει', 'ei');  put_char('εί', 'ei');

    -- Digraphs – fivi (αυ/ευ/ηυ -> av/af, ev/ef, iv/if)
    put_fivi('αυ', 'a');  put_fivi('αύ', 'a');
    put_fivi('ευ', 'e');  put_fivi('εύ', 'e');
    put_fivi('ηυ', 'i');  put_fivi('ηύ', 'i');

    -- Digraphs – other
    put_char('ντ', 'nt');
    put_bi  ('μπ');
    put_char('τσ', 'ts');  put_char('τς', 'ts');
    put_char('τζ', 'tz');
    put_char('γγ', 'ng');  put_char('γκ', 'gk');
    put_char('γχ', 'nch'); put_char('γξ', 'nx');

    -- Single letters with multi-character Latin equivalents
    put_char('θ', 'th');
    put_char('χ', 'ch');
    put_char('ψ', 'ps');

    -- Single-letter mapping table (Greek -> Latin, lowercase)
    v_gr  := 'αάβγδεέζηήθιίϊΐκλμνξοόπρσςτυύϋΰφχψωώ';
    v_eng := 'aavgdeezii.iiiiklmnxooprsstyyyyf..oo';

    FOR i IN 1 .. LENGTH(v_gr) LOOP
      v_ch_greek := SUBSTR(v_gr, i, 1);
      v_ch_latin := SUBSTR(v_eng, i, 1);
      IF NOT g_chars.EXISTS(v_ch_greek) THEN
        put_char(v_ch_greek, v_ch_latin);
      END IF;
    END LOOP;

    -- Build greek_set (all lowercase Greek letters)
    FOR i IN 1 .. LENGTH(v_gr) LOOP
      g_greek_set(SUBSTR(v_gr, i, 1)) := '1';
    END LOOP;

    -- Build caps_set (all uppercase Greek letters)
    v_gr := 'ΑΆΒΓΔΕΈΖΗΉΘΙΊΪΚΛΜΝΞΟΌΠΡΣΤΥΎΫΦΧΨΩΏ';
    FOR i IN 1 .. LENGTH(v_gr) LOOP
      g_caps_set(SUBSTR(v_gr, i, 1)) := '1';
    END LOOP;

    -- Build vi_set (letters that trigger 'v' pronunciation for υ)
    v_gr := 'αβγδεζηλιmμνορω';
    FOR i IN 1 .. LENGTH(v_gr) LOOP
      g_vi_set(SUBSTR(v_gr, i, 1)) := '1';
    END LOOP;

    g_initialized := TRUE;
  END init;

  -- ---------------------------------------------------------------------------
  -- translate_greek  – main public function
  -- ---------------------------------------------------------------------------
  FUNCTION translate_greek(p_text IN VARCHAR2) RETURN VARCHAR2 IS
    v_len     PLS_INTEGER;
    v_result  VARCHAR2(32767) := '';
    v_pos     PLS_INTEGER     := 1;
    v_matched BOOLEAN;
    v_group   VARCHAR2(10);
    v_lower   VARCHAR2(10);
    v_mapping VARCHAR2(20);
    v_replace VARCHAR2(20);
    v_c1      VARCHAR2(10);
    v_c2      VARCHAR2(10);
    v_mirror  VARCHAR2(10);
  BEGIN
    IF p_text IS NULL OR LENGTH(p_text) = 0 THEN
      RETURN NULL;
    END IF;

    IF NOT g_initialized THEN
      init;
    END IF;

    v_len := LENGTH(p_text);

    WHILE v_pos <= v_len LOOP
      v_matched := FALSE;

      -- -------------------------------------------------------------------
      -- Try digraph first (2 characters)
      -- -------------------------------------------------------------------
      IF v_pos + 1 <= v_len THEN
        v_lower := LOWER(SUBSTR(p_text, v_pos, 2));
        IF g_chars.EXISTS(v_lower) THEN
          v_mapping := g_chars(v_lower);
          v_mirror  := SUBSTR(p_text, v_pos, 2);

          -- μπ: b between Greek letters, otherwise mp
          IF v_mapping = C_BI THEN
            v_c1 := CASE WHEN v_pos > 1
                         THEN LOWER(SUBSTR(p_text, v_pos - 1, 1))
                         ELSE '' END;
            v_c2 := CASE WHEN v_pos + 2 <= v_len
                         THEN LOWER(SUBSTR(p_text, v_pos + 2, 1))
                         ELSE '' END;
            IF g_greek_set.EXISTS(v_c1) AND g_greek_set.EXISTS(v_c2) THEN
              fix_case('mp', v_mirror, v_replace);
            ELSE
              fix_case('b', v_mirror, v_replace);
            END IF;

          -- αυ/ευ/ηυ: v if followed by voiced letter, otherwise f
          ELSIF SUBSTR(v_mapping, 1, 4) = C_FV_PFX THEN
            v_c1 := SUBSTR(v_mapping, 5);   -- base letter (a / e / i)
            v_c2 := CASE WHEN v_pos + 2 <= v_len
                         THEN LOWER(SUBSTR(p_text, v_pos + 2, 1))
                         ELSE '' END;
            v_c2 := CASE WHEN g_vi_set.EXISTS(v_c2) THEN 'v' ELSE 'f' END;
            fix_case(v_c1 || v_c2, v_mirror, v_replace);

          -- Simple digraph
          ELSE
            fix_case(v_mapping, v_mirror, v_replace);
          END IF;

          v_result  := v_result || v_replace;
          v_pos     := v_pos + 2;
          v_matched := TRUE;
        END IF;
      END IF;

      -- -------------------------------------------------------------------
      -- Fallback: single character
      -- -------------------------------------------------------------------
      IF NOT v_matched THEN
        v_lower := LOWER(SUBSTR(p_text, v_pos, 1));
        IF g_chars.EXISTS(v_lower) THEN
          v_mapping := g_chars(v_lower);
          -- mirror = current char + next char (used by fix_case for σ/ς etc.)
          v_mirror  := SUBSTR(p_text, v_pos, 1)
                       || CASE WHEN v_pos + 1 <= v_len
                               THEN SUBSTR(p_text, v_pos + 1, 1)
                               ELSE ' ' END;
          fix_case(v_mapping, v_mirror, v_replace);
          v_result := v_result || v_replace;
        ELSE
          -- Non-Greek character: pass through unchanged
          v_result := v_result || SUBSTR(p_text, v_pos, 1);
        END IF;
        v_pos := v_pos + 1;
      END IF;

    END LOOP;

    RETURN v_result;
  END translate_greek;

END greek_transliteration;
/
