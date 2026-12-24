// document_container che inoltra misura e disegno alle callback Dart.
#include "litehtml_c.h"
#include "litehtml_export.h"
#include "text_case.h"
#include "word_split.h"

#include <litehtml.h>

#include <algorithm>
#include <cstdlib>
#include <map>
#include <set>
#include <string>
#include <vector>

using namespace litehtml;

namespace {

constexpr float kViewportHeight = 800;
// Lato del segnaposto di un <img> senza src né dimensioni.
constexpr float kPlaceholder = 24;

constexpr const char *kUserCss =
    // Un <img> senza dimensioni dichiarate non esce dalla colonna (1200 px in
    // 360): stretto alle proporzioni, come fanno i client di posta. Con width
    // o height negli attributi resta com'è (spaziatori, layout a pixel).
    "img:not([width]):not([height]) { max-width: 100%; }";

lh_rect to_rect(const position &p) { return {p.x, p.y, p.width, p.height}; }

uint32_t to_argb(const web_color &c) {
  return (uint32_t(c.alpha) << 24) | (uint32_t(c.red) << 16) |
         (uint32_t(c.green) << 8) | uint32_t(c.blue);
}

void to_radii(const border_radiuses &r, float out[8]) {
  out[0] = r.top_left_x;
  out[1] = r.top_left_y;
  out[2] = r.top_right_x;
  out[3] = r.top_right_y;
  out[4] = r.bottom_right_x;
  out[5] = r.bottom_right_y;
  out[6] = r.bottom_left_x;
  out[7] = r.bottom_left_y;
}

lh_border to_border(const border &b) {
  return {b.width, int32_t(b.style), to_argb(b.color)};
}

class container final : public document_container {
public:
  container(const lh_callbacks &cb, float width, float text_scale)
      : width(width), cb_(cb), text_scale_(text_scale) {}

  float width;

  uint_ptr create_font(const font_description &d, const document *,
                       font_metrics *fm) override {
    lh_font_metrics m{};
    auto id = cb_.create_font(d.family.c_str(), d.size, d.weight,
                              d.style == font_style_italic, d.decoration_line,
                              d.letter_spacing, &m);
    fm->font_size = d.size;
    fm->height = m.height;
    fm->ascent = m.ascent;
    fm->descent = m.descent;
    fm->x_height = m.x_height;
    fm->ch_width = m.ch_width;
    // Come il container cairo: gli spazi si disegnano solo se servono
    // (sottolineatura continua, corsivo).
    fm->draw_spaces = d.style == font_style_italic || d.decoration_line != 0;
    fm->sub_shift = d.size / 5;
    fm->super_shift = d.size / 3;
    return uint_ptr(id);
  }

  float text_scale() const override { return text_scale_; }

  bool word_continues() const override { return continues_; }

  // Oltre agli spazi si va a capo dopo un trattino fra lettere, come nei
  // browser, e dentro le parole lunghissime (URL): meglio un URL spezzato di
  // un'email intera rimpicciolita per farcelo stare.
  void split_text(const char *text,
                  const std::function<void(const char *)> &on_word,
                  const std::function<void(const char *)> &on_space) override {
    document_container::split_text(
        text,
        [&](const char *word) {
          split_word(word, long_word(), [&](const std::string &piece, bool continues) {
            continues_ = continues;
            on_word(piece.c_str());
          });
          continues_ = false;
        },
        on_space);
  }

  // ponytail: i font vivono nel documento Dart e muoiono con lui.
  void delete_font(uint_ptr) override {}

  pixel_t text_width(const char *text, uint_ptr font) override {
    return cb_.text_width(text, int64_t(font));
  }

  void draw_text(uint_ptr, const char *text, uint_ptr font, web_color color,
                 const position &pos) override {
    auto r = to_rect(pos);
    cb_.draw_text(text, int64_t(font), to_argb(color), &r);
  }

  pixel_t pt_to_px(float pt) const override { return pt * 96 / 72; }
  pixel_t get_default_font_size() const override { return 16; }
  // Come il default di Chrome.
  const char *get_default_font_name() const override {
    return "Times New Roman";
  }

  void draw_list_marker(uint_ptr, const list_marker &m) override {
    if (m.marker_type == list_style_type_none) return;
    auto r = to_rect(m.pos);
    float radii[8] = {};
    if (m.marker_type != list_style_type_square) {
      for (auto &v : radii) v = m.pos.width / 2;
    }
    cb_.fill_rect(&r, &r, radii, to_argb(m.color));
  }

  // litehtml la chiama per gli <img> (baseurl nullo: ci pensa collect_images)
  // e per gli sfondi CSS, a ogni calcolo degli stili.
  void load_image(const char *src, const char *baseurl, bool) override {
    if (baseurl == nullptr || *src == 0) return;
    backgrounds_.emplace(src, size(0, 0));
    request(src);
  }

  // Dimensione "intrinseca" di un <img> = attributi width/height se entrambi
  // numerici, come il rapporto d'aspetto che il browser ricava dagli attributi
  // prima del caricamento (serve con `height:auto`). Altrimenti 0x0; un <img>
  // senza src (bloccato, cid:) senza dimensioni è un segnaposto grigio di
  // kPlaceholder px, come l'icona del motore di ripiego.
  // ponytail: chiave = src; due <img> con lo stesso src e attributi diversi
  // prendono il primo.
  void collect_images(const element::ptr &el) {
    if (std::string(el->get_tagName()) == "img") {
      float w = std::atof(el->get_attr("width", "0"));
      float h = std::atof(el->get_attr("height", "0"));
      std::string src = el->get_attr("src", "");
      bool declared = w > 0 && h > 0;
      float fallback = src.empty() ? kPlaceholder : 0;
      auto added = img_sizes_.emplace(
          src, size(declared ? w : fallback, declared ? h : fallback));
      if (added.second && !src.empty()) request(src);
    }
    for (auto &child : el->children()) collect_images(child);
  }

  // baseurl nullo: un <img>; altrimenti uno sfondo (dimensioni naturali).
  void get_image_size(const char *src, const char *baseurl,
                      size &sz) override {
    const auto &sizes = baseurl == nullptr ? img_sizes_ : backgrounds_;
    auto it = sizes.find(src);
    sz = it == sizes.end() ? size(0, 0) : it->second;
  }

  // Dimensione naturale arrivata dal caricamento; true se cambia il layout.
  // Uno sfondo cambia solo il disegno.
  bool set_image_size(const std::string &src, float w, float h) {
    // Anche se per ora è solo un <img>: una media query può farne uno sfondo, e
    // non si richiede due volte.
    backgrounds_[src] = size(w, h);
    auto it = img_sizes_.find(src);
    if (it == img_sizes_.end()) return false;
    if (it->second.width == w && it->second.height == h) return false;
    it->second = size(w, h);
    return true;
  }

  void draw_image(uint_ptr, const background_layer &layer,
                  const std::string &url, const std::string &) override {
    auto bg = backgrounds_.find(url);
    // Lo sfondo CSS ripete o ha un'origine diversa dal bordo; quello di un
    // <img> (el_image::draw) no. Finché non è caricato resta il colore sotto.
    if (img_sizes_.count(url) == 0 &&
        (bg == backgrounds_.end() || bg->second.width <= 0)) {
      return;
    }
    auto l = to_layer(layer);
    cb_.draw_image(url.c_str(), &l);
  }

  void draw_solid_fill(uint_ptr, const background_layer &layer,
                       const web_color &color) override {
    fill(layer, color);
  }
  void draw_linear_gradient(
      uint_ptr, const background_layer &layer,
      const background_layer::linear_gradient &g) override {
    gradient(layer, g, {0, g.start.x, g.start.y, g.end.x, g.end.y});
  }
  void draw_radial_gradient(
      uint_ptr, const background_layer &layer,
      const background_layer::radial_gradient &g) override {
    gradient(layer, g,
             {1, g.position.x, g.position.y, g.radius.x, g.radius.y});
  }
  // ponytail: conico = primo colore; nelle email non se ne vedono.
  void draw_conic_gradient(uint_ptr, const background_layer &layer,
                           const background_layer::conic_gradient &g) override {
    if (!g.color_points.empty()) fill(layer, g.color_points.front().color);
  }

  void draw_borders(uint_ptr, const borders &b, const position &pos,
                    bool) override {
    lh_borders out{to_rect(pos), to_border(b.left), to_border(b.top),
                   to_border(b.right), to_border(b.bottom), {}};
    to_radii(b.radius, out.radii);
    cb_.draw_borders(&out);
  }

  void set_caption(const char *) override {}
  void set_base_url(const char *) override {}
  void link(const std::shared_ptr<document> &, const element::ptr &) override {}
  void on_anchor_click(const char *, const element::ptr &) override {}
  void on_mouse_event(const element::ptr &, mouse_event) override {}
  void set_cursor(const char *) override {}

  void transform_text(string &text, text_transform tt) override {
    if (tt == text_transform_uppercase) {
      text = map_case(text, true, false);
    } else if (tt == text_transform_lowercase) {
      text = map_case(text, false, false);
    } else if (tt == text_transform_capitalize) {
      text = map_case(text, true, true);
    }
  }

  // Niente rete (ADR 0007): <link> e @import ignorati.
  void import_css(string &, const string &, string &) override {}

  void set_clip(const position &pos, const border_radiuses &r) override {
    auto rect = to_rect(pos);
    float radii[8];
    to_radii(r, radii);
    cb_.set_clip(&rect, radii);
  }
  void del_clip() override { cb_.del_clip(); }

  void get_viewport(position &viewport) const override {
    viewport = {0, 0, width, kViewportHeight};
  }

  element::ptr create_element(const char *, const string_map &,
                              const std::shared_ptr<document> &) override {
    return nullptr;
  }

  void get_media_features(media_features &media) const override {
    media.type = media_type_screen;
    media.width = width;
    media.height = kViewportHeight;
    media.device_width = width;
    media.device_height = kViewportHeight;
    media.color = 8;
    media.monochrome = 0;
    media.color_index = 256;
    media.resolution = 96;
  }

  void get_language(string &language, string &culture) const override {
    language = "it";
    culture = "";
  }

private:
  void request(const std::string &src) {
    if (requested_.insert(src).second) cb_.load_image(src.c_str());
  }

  // Con il testo ingrandito anche una parola normale può superare la colonna: si
  // spezza prima, o la riduzione in scala annullerebbe l'ingrandimento.
  size_t long_word() const {
    if (text_scale_ <= 1) return kLongWord;
    return std::max<size_t>(size_t(kLongWord / (text_scale_ * text_scale_)), 8);
  }
  static constexpr size_t kLongWord = 32;

  static lh_layer to_layer(const background_layer &layer) {
    lh_layer l{to_rect(layer.origin_box), to_rect(layer.clip_box),
               to_rect(layer.border_box), {}, 0};
    to_radii(layer.border_radius, l.radii);
    if (layer.repeat == background_repeat_repeat ||
        layer.repeat == background_repeat_repeat_x) {
      l.repeat |= LH_REPEAT_X;
    }
    if (layer.repeat == background_repeat_repeat ||
        layer.repeat == background_repeat_repeat_y) {
      l.repeat |= LH_REPEAT_Y;
    }
    return l;
  }

  void gradient(const background_layer &layer,
                const background_layer::gradient_base &g, lh_gradient out) {
    std::vector<float> offsets;
    std::vector<uint32_t> colors;
    for (const auto &p : g.color_points) {
      offsets.push_back(p.offset);
      colors.push_back(to_argb(p.color));
    }
    if (offsets.empty()) return;
    out.count = int32_t(offsets.size());
    out.offsets = offsets.data();
    out.colors = colors.data();
    auto l = to_layer(layer);
    cb_.draw_gradient(&out, &l);
  }

  void fill(const background_layer &layer, const web_color &color) {
    auto r = to_rect(layer.border_box);
    auto clip = to_rect(layer.clip_box);
    float radii[8];
    to_radii(layer.border_radius, radii);
    cb_.fill_rect(&r, &clip, radii, to_argb(color));
  }

  lh_callbacks cb_;
  float text_scale_;
  bool continues_ = false;
  std::map<std::string, size> img_sizes_;
  std::map<std::string, size> backgrounds_;
  std::set<std::string> requested_;
};

} // namespace

struct lh_doc {
  container cont;
  document::ptr doc;
  // Dopo un'eccezione l'albero di render può essere a metà: non si usa più.
  bool failed = false;
};

lh_doc *lh_create(const char *html, size_t length, float width,
                  float text_scale, const lh_callbacks *cb, int32_t *status) {
  if (length > LH_MAX_HTML_BYTES) {
    *status = LH_TOO_LARGE;
    return nullptr;
  }
  auto *d = new lh_doc{container(*cb, width, text_scale), nullptr};
  try {
    d->doc = document::createFromString(
        estring(std::string(html, length), encoding::utf_8), &d->cont,
        master_css, kUserCss);
    if (d->doc) d->cont.collect_images(d->doc->root());
  } catch (const html_too_deep &) {
    delete d;
    *status = LH_TOO_DEEP;
    return nullptr;
  } catch (...) {
    d->doc = nullptr;
  }
  if (!d->doc) {
    delete d;
    *status = LH_FAILED;
    return nullptr;
  }
  *status = LH_OK;
  return d;
}

float lh_render(lh_doc *d, float width, float media_width,
                float image_width) {
  if (d->failed) return -1;
  try {
    if (d->cont.width != media_width) {
      d->cont.width = media_width;
      d->doc->media_changed();
    }
    d->doc->render(width, render_all, image_width);
    return d->doc->height();
  } catch (...) {
    d->failed = true;
    return -1;
  }
}

float lh_content_width(lh_doc *d) { return d->failed ? 0 : d->doc->width(); }

void lh_draw(lh_doc *d) {
  if (d->failed) return;
  position clip(0, 0, 1e7f, 1e7f);
  try {
    d->doc->draw(0, 0, 0, &clip);
  } catch (...) {
    d->failed = true;
  }
}

void lh_export(lh_doc *d, const lh_export_callbacks *cb) {
  if (d->failed) return;
  try {
    export_content(d->doc, *cb);
  } catch (...) {
    d->failed = true;
  }
}

void lh_destroy(lh_doc *d) { delete d; }

int32_t lh_set_image_size(lh_doc *d, const char *src, float width,
                          float height) {
  return d->cont.set_image_size(src, width, height) ? 1 : 0;
}
