#include "text_case.h"

#include <litehtml.h>

namespace {

// Latin Extended-A: coppie maiuscola/minuscola, con la maiuscola pari o
// dispari. Fuori restano ı, İ (0x130-0x131), ĸ, ŉ e ſ.
bool paired_even(char32_t c) {
  return (c >= 0x100 && c <= 0x12F) || (c >= 0x132 && c <= 0x137) ||
         (c >= 0x14A && c <= 0x177);
}

bool paired_odd(char32_t c) {
  return (c >= 0x139 && c <= 0x148) || (c >= 0x179 && c <= 0x17E);
}

// ponytail: latino, greco e cirillico, una lettera per una (ß resta ß);
// tabelle Unicode complete se servono altre scritture con le maiuscole.
char32_t to_upper(char32_t c) {
  if ((c >= 'a' && c <= 'z') || (c >= 0xE0 && c <= 0xFE && c != 0xF7) ||
      (c >= 0x3B1 && c <= 0x3C9 && c != 0x3C2) || (c >= 0x430 && c <= 0x44F)) {
    return c - 32;
  }
  if (c >= 0x450 && c <= 0x45F) return c - 80;
  if (c == 0xFF) return 0x178;
  if (c == 0x3C2) return 0x3A3;
  if (c == 0x3AC) return 0x386;
  if (c >= 0x3AD && c <= 0x3AF) return c - 37;
  if (c == 0x3CC) return 0x38C;
  if (c == 0x3CD || c == 0x3CE) return c - 63;
  if (paired_odd(c)) return c % 2 == 0 ? c - 1 : c;
  if (paired_even(c)) return c % 2 == 1 ? c - 1 : c;
  return c;
}

char32_t to_lower(char32_t c) {
  if ((c >= 'A' && c <= 'Z') || (c >= 0xC0 && c <= 0xDE && c != 0xD7) ||
      (c >= 0x391 && c <= 0x3A9) || (c >= 0x410 && c <= 0x42F)) {
    return c + 32;
  }
  if (c >= 0x400 && c <= 0x40F) return c + 80;
  if (c == 0x178) return 0xFF;
  if (c == 0x386) return 0x3AC;
  if (c >= 0x388 && c <= 0x38A) return c + 37;
  if (c == 0x38C) return 0x3CC;
  if (c == 0x38E || c == 0x38F) return c + 63;
  if (paired_odd(c)) return c % 2 == 1 ? c + 1 : c;
  if (paired_even(c)) return c % 2 == 0 ? c + 1 : c;
  return c;
}

} // namespace

std::string map_case(const std::string &text, bool upper, bool first_only) {
  const litehtml::utf8_to_utf32 in(text);
  std::u32string out;
  for (const char32_t *p = in; *p; p++) {
    const char32_t c = *p;
    const bool map = !first_only || out.empty();
    out += !map ? c : upper ? to_upper(c) : to_lower(c);
  }
  return litehtml::utf32_to_utf8(out).c_str();
}
