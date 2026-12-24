#include "word_split.h"

#include <cctype>

namespace {

constexpr size_t kChunk = 6;

// Si spezza solo fra due caratteri ASCII: sequenze combinanti, emoji e
// scritture legate restano intere.
bool ascii(char c) { return (unsigned char)c < 0x80; }

// Un byte non ASCII è (parte di) una lettera.
bool letter(char c) {
  return (unsigned char)c >= 0x80 || std::isalpha((unsigned char)c);
}

} // namespace

void split_word(
    const std::string &word, size_t max_length,
    const std::function<void(const std::string &, bool continues)> &on_piece) {
  const bool huge = word.size() > max_length;
  size_t start = 0;
  bool continues = false;
  for (size_t i = 1; i < word.size(); i++) {
    const bool hyphen = word[i - 1] == '-' && i >= 2 && letter(word[i - 2]) &&
                        letter(word[i]);
    if (hyphen || (huge && i - start >= kChunk && ascii(word[i - 1]) &&
                   ascii(word[i]))) {
      on_piece(word.substr(start, i - start), continues);
      start = i;
      continues = !hyphen;
    }
  }
  on_piece(word.substr(start), continues);
}
