CREATE OR REPLACE PACKAGE greek_transliteration AS
  /**
   * Greek to Latin transliteration package based on ELOT-743 standard.
   *
   * Original Java implementation:
   *   https://github.com/luboid/elot-743/blob/master/GreekChar.java
   *
   * Usage:
   *   SELECT greek_transliteration.translate_greek('Αθήνα') FROM dual;
   *   -- Returns: Athina
   */

  /**
   * Transliterates a Greek text string to Latin characters.
   *
   * @param p_text  Input text containing Greek characters.
   * @return        Transliterated Latin string, or NULL if input is NULL/empty.
   */
  FUNCTION translate_greek(p_text IN VARCHAR2) RETURN VARCHAR2;

END greek_transliteration;
/
