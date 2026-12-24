#ifndef LH_EL_TEXT_H
#define LH_EL_TEXT_H

#include "element.h"
#include "document.h"

namespace litehtml
{
	class el_text : public element
	{
	protected:
		string			m_text;
		string			m_transformed_text;
		size			m_size;
		bool			m_use_transformed;
		bool			m_draw_spaces;
		bool			m_continues_word = false; // PATCH postino
	public:
		el_text(const char* text, const document::ptr& doc);

		void				get_text(string& text) const override;
		void				compute_styles(bool recursive) override;
		bool				is_text() const override { return true; }
		// PATCH postino: vedi document_container::word_continues.
		void				continues_word(bool value) { m_continues_word = value; }
		bool				is_word_continuation() const override { return m_continues_word; }

		void draw(uint_ptr hdc, pixel_t x, pixel_t y, const position *clip, const std::shared_ptr<render_item> &ri) override;
		string				dump_get_name() override;
		std::vector<std::tuple<string, string>> dump_get_attrs() override;
	protected:
		void				get_content_size(size& sz, pixel_t max_width) override;
	};
}

#endif  // LH_EL_TEXT_H
