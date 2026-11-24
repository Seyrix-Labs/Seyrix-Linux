#include "seyrix.h"

#include <stdio.h>

void seyrix_window_clear_scene_refs(struct seyrix_window *window);

int main(void) {
	struct seyrix_window window = {0};
	struct wlr_xdg_toplevel toplevel = {0};
	struct wlr_xdg_surface surface = {0};
	struct wlr_scene_tree surface_tree = {0};
	struct wlr_scene_tree window_tree = {0};
	struct seyrix_window other_window = {0};
	struct wlr_scene_tree unrelated_surface_tree = {0};

	window.xdg_toplevel = &toplevel;
	window.surface_tree = &surface_tree;
	window.scene_tree = &window_tree;
	toplevel.base = &surface;
	surface.data = &surface_tree;
	window_tree.node.data = &window;
	seyrix_window_clear_scene_refs(&window);
	if (surface.data != NULL || window_tree.node.data != NULL) {
		fputs("FAIL: owned scene references were not cleared\n", stderr);
		return 1;
	}

	surface.data = &unrelated_surface_tree;
	window_tree.node.data = &other_window;
	seyrix_window_clear_scene_refs(&window);
	if (surface.data != &unrelated_surface_tree ||
			window_tree.node.data != &other_window) {
		fputs("FAIL: cleanup cleared scene data owned by another object\n", stderr);
		return 1;
	}

	puts("PASS: window cleanup clears only its owned scene references");
	return 0;
}
