# greek-transliteration

Oracle PL/SQL package for transliterating Greek text to Latin characters, following the **ELOT-743** standard.

> Port of the Java implementation by [luboid](https://github.com/luboid/elot-743).

---

## Features

- Full ELOT-743 compliant transliteration
- Handles digraphs: `αι`, `οι`, `ου`, `ει`, `ντ`, `μπ`, `τσ`, `τζ`, `γγ`, `γκ`, `γχ`, `γξ`
- Context-sensitive rules:
  - **μπ** → `b` (between Greek letters) or `mp` (elsewhere)
  - **αυ/ευ/ηυ** → `av/ev/iv` (before voiced letters) or `af/ef/if` (elsewhere)
- Preserves case (lowercase, UPPERCASE, Titlecase)
- Passes through non-Greek characters unchanged (digits, punctuation, spaces)

---

## Requirements

- Oracle Database 11g or higher

---

## Installation

Run the files in this order:

```sql
-- 1. Package specification
@greek_transliteration.pks

-- 2. Package body
@greek_transliteration.pkb
```

Or in a single session:

```sql
@greek_transliteration.pks
@greek_transliteration.pkb
```

---

## Usage

```sql
-- Basic usage
SELECT greek_transliteration.translate_greek('Αθήνα') FROM dual;
-- Result: Athina

-- All caps
SELECT greek_transliteration.translate_greek('ΕΛΛΑΔΑ') FROM dual;
-- Result: ELLADA

-- Mixed sentence
SELECT greek_transliteration.translate_greek('Καλημέρα κόσμε!') FROM dual;
-- Result: Kalimera kosme!

-- NULL input returns NULL
SELECT greek_transliteration.translate_greek(NULL) FROM dual;
-- Result: (null)
```

---

## Transliteration Table

| Greek | Latin | Notes |
|-------|-------|-------|
| α, ά  | a     | |
| β     | v     | |
| γ     | g     | |
| δ     | d     | |
| ε, έ  | e     | |
| ζ     | z     | |
| η, ή  | i     | |
| θ     | th    | |
| ι, ί, ϊ, ΐ | i | |
| κ     | k     | |
| λ     | l     | |
| μ     | m     | |
| ν     | n     | |
| ξ     | x     | |
| ο, ό  | o     | |
| π     | p     | |
| ρ     | r     | |
| σ, ς  | s     | |
| τ     | t     | |
| υ, ύ, ϋ, ΰ | y | |
| φ     | f     | |
| χ     | ch    | |
| ψ     | ps    | |
| ω, ώ  | o     | |
| αι, αί | ai   | |
| οι, οί | oi   | |
| ου, ού | ou   | |
| ει, εί | ei   | |
| αυ, αύ | av/af | context-sensitive |
| ευ, εύ | ev/ef | context-sensitive |
| ηυ, ηύ | iv/if | context-sensitive |
| μπ    | b / mp | context-sensitive |
| ντ    | nt    | |
| τσ, τς | ts   | |
| τζ    | tz    | |
| γγ    | ng    | |
| γκ    | gk    | |
| γχ    | nch   | |
| γξ    | nx    | |

---

## Original Java Source

This package is a PL/SQL port of:  
[https://github.com/luboid/elot-743/blob/master/GreekChar.java](https://github.com/luboid/elot-743/blob/master/GreekChar.java)

---

## License

MIT
