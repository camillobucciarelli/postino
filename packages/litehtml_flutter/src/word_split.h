// Divisione di una parola nei punti dove può andare a capo.
#ifndef WORD_SPLIT_H
#define WORD_SPLIT_H

#include <cstddef>
#include <functional>
#include <string>

// Passa a `on_piece` i pezzi di `word`: dopo ogni trattino fra lettere e, se è
// più lunga di `max_length` byte, ogni pochi caratteri. `continues` è true se
// il pezzo prosegue la parola: lì si va a capo solo se intera non ci sta.
void split_word(
    const std::string &word, size_t max_length,
    const std::function<void(const std::string &, bool continues)> &on_piece);

#endif
