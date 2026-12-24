#include "el_body.h"
#include "document.h"

litehtml::el_body::el_body(const std::shared_ptr<litehtml::document>& doc) : litehtml::html_tag(doc)
{
}

bool litehtml::el_body::is_body()  const
{
	return true;
}

// PATCH postino: bgcolor, text e background di <body>.
void litehtml::el_body::parse_attributes()
{
	if(const char* str = get_attr("bgcolor"))
	{
		m_style.add_property(_background_color_, str, "", false, get_document()->container());
	}
	if(const char* str = get_attr("text"))
	{
		m_style.add_property(_color_, str, "", false, get_document()->container());
	}
	if(const char* str = get_attr("background"))
	{
		m_style.add_property(_background_image_, string("url('") + str + "')");
	}
	html_tag::parse_attributes();
}
