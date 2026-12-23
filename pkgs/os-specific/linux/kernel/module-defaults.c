// SPDX-License-Identifier: GPL-2.0-only
#include "lkc.h"

/*
 * allmodconfig enables booleans and changes choices too. Request modules
 * only for user-configurable tristates, including those whose dependencies
 * will become visible when other modules are enabled.
 */
int main(int argc, char **argv)
{
	struct menu *menu;
	bool prefer_builtin = getenv("PREFER_BUILTIN") != NULL;

	if (argc != 2)
		return 1;
	conf_parse(argv[1]);
	if (conf_read(NULL))
		return 1;

	menu_for_each_entry(menu) {
		struct symbol *sym = menu->sym;

		if (!sym || !sym->name || !menu->prompt || sym_get_type(sym) != S_TRISTATE)
			continue;
		if (prefer_builtin && sym_get_tristate_value(sym) == yes)
			continue;
		printf("CONFIG_%s=m\n", sym->name);
	}
	return 0;
}
