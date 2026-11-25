#include "../desktop/compositor/src/seyrix.h"

#include <stdio.h>

void *__wrap_calloc(size_t count, size_t size) {
	(void)count;
	(void)size;
	return NULL;
}

struct seyrix_window *seyrix_workspace_focus_candidate(
		struct seyrix_server *server, struct seyrix_window *exclude) {
	(void)server;
	(void)exclude;
	return NULL;
}

bool seyrix_workspace_window_is_visible(const struct seyrix_window *window) {
	(void)window;
	return false;
}

bool seyrix_wm_window_is_tiled(const struct seyrix_window *window) {
	(void)window;
	return false;
}

void seyrix_wm_set_layout_suspended(struct seyrix_window *window,
		bool suspended) {
	(void)window;
	(void)suspended;
}

void seyrix_focus_window(struct seyrix_server *server,
		struct seyrix_window *window) {
	(void)server;
	(void)window;
}

void seyrix_reset_cursor_mode(struct seyrix_server *server) {
	(void)server;
}

void seyrix_decoration_set_fullscreen(struct seyrix_window *window,
		bool value) {
	(void)window;
	(void)value;
}

int seyrix_decoration_titlebar_height(const struct seyrix_window *window) {
	(void)window;
	return 0;
}

void seyrix_layer_shell_output_work_area(struct seyrix_server *server,
		struct wlr_output *output, struct wlr_box *box) {
	(void)server;
	(void)output;
	(void)box;
}

void seyrix_popup_dismiss_window(struct seyrix_window *window) {
	(void)window;
}

void seyrix_shell_window_changed(struct seyrix_window *window) {
	(void)window;
}

int main(void) {
	struct seyrix_window window = {0};
	struct wlr_xdg_toplevel toplevel = {0};
	window.xdg_toplevel = &toplevel;
	wl_signal_init(&toplevel.events.request_maximize);
	wl_signal_init(&toplevel.events.request_fullscreen);
	wl_signal_init(&toplevel.events.request_minimize);

	if (seyrix_window_state_attach(&window) || window.window_state != NULL ||
			!wl_list_empty(&toplevel.events.request_maximize.listener_list) ||
			!wl_list_empty(&toplevel.events.request_fullscreen.listener_list) ||
			!wl_list_empty(&toplevel.events.request_minimize.listener_list)) {
		fputs("FAIL: allocation failure changed window state or listeners\n", stderr);
		return 1;
	}
	puts("PASS: window-state allocation failure leaves state and listeners untouched");
	return 0;
}
