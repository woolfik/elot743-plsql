-- =============================================================================
-- greek_transliteration – test script
-- Run after installing both .pks and .pkb
-- =============================================================================

SET SERVEROUTPUT ON
SET FEEDBACK OFF

DECLARE
  PROCEDURE assert_eq(p_label VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    IF p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN
      DBMS_OUTPUT.PUT_LINE('  PASS  ' || p_label);
    ELSE
      DBMS_OUTPUT.PUT_LINE('  FAIL  ' || p_label
        || ' | expected: [' || p_expected || '] got: [' || p_actual || ']');
    END IF;
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE('=== greek_transliteration tests ===');

  -- NULL / empty
  assert_eq('NULL input',  NULL, greek_transliteration.translate_greek(NULL));
  assert_eq('Empty input', NULL, greek_transliteration.translate_greek(''));

  -- Basic words
  assert_eq('Athina',    'Athina',    greek_transliteration.translate_greek('Αθήνα'));
  assert_eq('ELLADA',    'ELLADA',    greek_transliteration.translate_greek('ΕΛΛΑΔΑ'));
  assert_eq('Kalimera',  'Kalimera',  greek_transliteration.translate_greek('Καλημέρα'));

  -- Digraphs
  assert_eq('ai',  'ai',  greek_transliteration.translate_greek('αι'));
  assert_eq('oi',  'oi',  greek_transliteration.translate_greek('οι'));
  assert_eq('ou',  'ou',  greek_transliteration.translate_greek('ου'));
  assert_eq('ei',  'ei',  greek_transliteration.translate_greek('ει'));
  assert_eq('nt',  'nt',  greek_transliteration.translate_greek('ντ'));
  assert_eq('ts',  'ts',  greek_transliteration.translate_greek('τσ'));
  assert_eq('tz',  'tz',  greek_transliteration.translate_greek('τζ'));
  assert_eq('ng',  'ng',  greek_transliteration.translate_greek('γγ'));
  assert_eq('gk',  'gk',  greek_transliteration.translate_greek('γκ'));
  assert_eq('nch', 'nch', greek_transliteration.translate_greek('γχ'));
  assert_eq('nx',  'nx',  greek_transliteration.translate_greek('γξ'));

  -- μπ context-sensitive (b between Greek letters, mp otherwise)
  assert_eq('mp at start',   'mpala',  greek_transliteration.translate_greek('μπάλα'));
  assert_eq('b in middle',   'ambelos',greek_transliteration.translate_greek('αμπελος'));

  -- αυ/ευ fivi
  assert_eq('af (before k)', 'afto',   greek_transliteration.translate_greek('αυτό'));
  assert_eq('av (before o)', 'avgo',   greek_transliteration.translate_greek('αυγό'));

  -- Multi-char Latin: θ χ ψ
  assert_eq('th', 'th', greek_transliteration.translate_greek('θ'));
  assert_eq('ch', 'ch', greek_transliteration.translate_greek('χ'));
  assert_eq('ps', 'ps', greek_transliteration.translate_greek('ψ'));

  -- Non-Greek passthrough
  assert_eq('digits/punct', 'Hello 123!', greek_transliteration.translate_greek('Hello 123!'));

  DBMS_OUTPUT.PUT_LINE('=== done ===');
END;
/
