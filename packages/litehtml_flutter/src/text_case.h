// text-transform per il testo UTF-8.
#ifndef TEXT_CASE_H
#define TEXT_CASE_H

#include <string>

// `text` in maiuscolo (`upper`) o minuscolo; con `first_only` cambia solo la
// prima lettera (capitalize).
std::string map_case(const std::string &text, bool upper, bool first_only);

#endif
