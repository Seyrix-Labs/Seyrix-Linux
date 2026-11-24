#include "seyrix.h"

#include <stdio.h>

static int failures;

static void check(bool condition, const char *message) {
	if (!condition) {
		fprintf(stderr, "FAIL: %s\n", message);
		failures++;
	}
}

void seyrix_popup_dismiss_window(struct seyrix_window *window) {
	(void)window;
}

void seyrix_reset_cursor_mode(struct seyrix_server *server) {
	(void)server;
}

void seyrix_wm_detach_window(struct seyrix_window *window) {
	(void)window;
}

void seyrix_wm_relayout_workspace(struct seyrix_workspace *workspace) {
	(void)workspace;
}

void seyrix_wm_attach_window(struct seyrix_window *window,
		struct seyrix_workspace *workspace) {
	window->workspace = workspace;
}

void seyrix_focus_window(struct seyrix_server *server,
		struct seyrix_window *window) {
	(void)server;
	(void)window;
}

void seyrix_focus_next_window(struct seyrix_server *server,
		struct seyrix_window *exclude) {
	(void)server;
	(void)exclude;
}

void seyrix_shell_update_active_workspace(struct seyrix_server *server) {
	(void)server;
}

int main(void) {
	struct seyrix_server server = {0};
	struct wlr_scene_tree workspace_trees[SEYRIX_WORKSPACE_COUNT] = {0};
	struct seyrix_window parent = {0};
	struct seyrix_window child = {0};
	struct wlr_scene_tree parent_scene = {0};
	struct wlr_xdg_surface parent_surface = {0};
	struct wlr_xdg_surface child_surface = {0};
	struct wlr_xdg_toplevel parent_toplevel = {.base = &parent_surface};
	struct wlr_xdg_toplevel child_toplevel = {.base = &child_surface};

	server.active_workspace_index = 0;
	for (size_t i = 0; i < SEYRIX_WORKSPACE_COUNT; i++) {
		server.workspaces[i].server = &server;
		server.workspaces[i].scene_tree = &workspace_trees[i];
		wl_list_init(&server.workspaces[i].windows);
	}
	wl_signal_init(&child_toplevel.events.set_parent);
	parent.server = &server;
	parent.workspace = &server.workspaces[1];
	parent.xdg_toplevel = &parent_toplevel;
	parent_scene.node.data = &parent;
	parent_surface.data = &parent_scene;

	child.server = &server;
	child.xdg_toplevel = &child_toplevel;
	check(seyrix_workspace_attach_window(&server, &child) ==
		&workspace_trees[0],
		"a new parentless toplevel initially uses the active workspace");
	check(child.workspace == &server.workspaces[0],
		"the child starts in workspace 1 before its parent request");

	child_toplevel.parent = &parent_toplevel;
	wl_signal_emit_mutable(&child_toplevel.events.set_parent, NULL);
	check(child.workspace == parent.workspace,
		"a child follows its parent when set_parent arrives after creation");

	seyrix_workspace_forget_window(&child);
	if (failures == 0) {
		puts("PASS: transient toplevel follows a late parent assignment");
		return 0;
	}
	return 1;
}
