#include "seyrix.h"

#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>

void seyrix_window_test_handle_new_toplevel(struct seyrix_server *server,
	struct wlr_xdg_toplevel *xdg_toplevel);

enum failure_point {
	FAIL_NONE,
	FAIL_WINDOW_ALLOC,
	FAIL_WORKSPACE_ATTACH,
	FAIL_SCENE_TREE,
	FAIL_SURFACE_TREE,
	FAIL_WINDOW_STATE,
};

static enum failure_point failure;
static unsigned int close_count;
static unsigned int scene_destroy_count;
static unsigned int workspace_attach_count;
static unsigned int workspace_forget_count;
static unsigned int window_free_count;
static void *window_allocation;
static unsigned int calloc_count;
static struct seyrix_workspace test_workspace;
static struct wlr_scene_tree test_scene_tree;
static struct wlr_scene_tree test_surface_tree;

void *__wrap_calloc(size_t count, size_t size) {
	calloc_count++;
	if ((failure == FAIL_WINDOW_ALLOC && calloc_count == 1) ||
			(failure == FAIL_WINDOW_STATE && calloc_count == 2)) {
		return NULL;
	}
	window_allocation = malloc(count * size);
	return window_allocation;
}

void __real_free(void *pointer);

void __wrap_free(void *pointer) {
	if (pointer != NULL && pointer == window_allocation) {
		window_free_count++;
		window_allocation = NULL;
	}
	__real_free(pointer);
}

struct wlr_scene_tree *seyrix_workspace_attach_window(
		struct seyrix_server *server, struct seyrix_window *window) {
	(void)server;
	workspace_attach_count++;
	if (failure == FAIL_WORKSPACE_ATTACH) {
		return NULL;
	}
	window->workspace = &test_workspace;
	wl_list_init(&window->workspace_link);
	wl_list_insert(&test_workspace.windows, &window->workspace_link);
	window->parent_change.notify = NULL;
	wl_signal_add(&window->xdg_toplevel->events.set_parent,
		&window->parent_change);
	return &test_scene_tree;
}

void seyrix_workspace_forget_window(struct seyrix_window *window) {
	workspace_forget_count++;
	if (window->parent_change.link.prev != NULL &&
			window->parent_change.link.next != NULL) {
		wl_list_remove(&window->parent_change.link);
		wl_list_init(&window->parent_change.link);
	}
	if (window->workspace != NULL) {
		wl_list_remove(&window->workspace_link);
		wl_list_init(&window->workspace_link);
		window->workspace = NULL;
	}
}

struct wlr_scene_tree *seyrix_wm_scene_parent(struct seyrix_window *window) {
	(void)window;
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

void seyrix_wm_set_layout_suspended(struct seyrix_window *window, bool suspended) {
	(void)window;
	(void)suspended;
}

void seyrix_wm_capture_floating(struct seyrix_window *window) {
	(void)window;
}


void seyrix_workspace_record_focus(struct seyrix_server *server,
		struct seyrix_window *window) {
	(void)server;
	(void)window;
}

void seyrix_decoration_set_fullscreen(struct seyrix_window *window, bool value) {
	(void)window;
	(void)value;
}

void seyrix_decoration_set_focused(struct seyrix_window *window, bool value) {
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

struct wlr_scene_tree *wlr_scene_tree_create(struct wlr_scene_tree *parent) {
	(void)parent;
	return failure == FAIL_SCENE_TREE ? NULL : &test_scene_tree;
}

struct wlr_scene_tree *wlr_scene_xdg_surface_create(
		struct wlr_scene_tree *parent, struct wlr_xdg_surface *xdg_surface) {
	(void)parent;
	(void)xdg_surface;
	return failure == FAIL_SURFACE_TREE ? NULL : &test_surface_tree;
}

void wlr_scene_node_destroy(struct wlr_scene_node *node) {
	(void)node;
	scene_destroy_count++;
}

void wlr_xdg_toplevel_send_close(struct wlr_xdg_toplevel *toplevel) {
	(void)toplevel;
	close_count++;
}

static void reset_fixture(struct seyrix_server *server,
		struct wlr_xdg_toplevel *toplevel, struct wlr_xdg_surface *surface,
		struct wlr_surface *wlr_surface) {
	*server = (struct seyrix_server){0};
	*surface = (struct wlr_xdg_surface){0};
	*surface = (struct wlr_xdg_surface){.surface = wlr_surface};
	*toplevel = (struct wlr_xdg_toplevel){.base = surface};
	server->active_workspace_index = 0;
	server->next_window_id = 1;
	wl_list_init(&test_workspace.windows);
	test_scene_tree = (struct wlr_scene_tree){0};
	test_surface_tree = (struct wlr_scene_tree){0};
	wl_signal_init(&toplevel->events.set_parent);
	wl_signal_init(&toplevel->events.destroy);
	wl_signal_init(&toplevel->events.request_move);
	wl_signal_init(&toplevel->events.request_resize);
	wl_signal_init(&toplevel->events.request_maximize);
	wl_signal_init(&toplevel->events.request_fullscreen);
	wl_signal_init(&toplevel->events.request_minimize);
	wl_signal_init(&wlr_surface->events.map);
	wl_signal_init(&wlr_surface->events.unmap);
	wl_signal_init(&wlr_surface->events.commit);
	close_count = 0;
	scene_destroy_count = 0;
	workspace_attach_count = 0;
	workspace_forget_count = 0;
	window_free_count = 0;
	window_allocation = NULL;
	calloc_count = 0;
}

static size_t descriptor_count(void) {
	DIR *directory = opendir("/proc/self/fd");
	if (directory == NULL) {
		return SIZE_MAX;
	}
	size_t count = 0;
	while (readdir(directory) != NULL) {
		count++;
	}
	closedir(directory);
	return count;
}

static bool listeners_empty(const struct wlr_xdg_toplevel *toplevel,
		const struct wlr_xdg_surface *surface) {
	return wl_list_empty(&toplevel->events.set_parent.listener_list) &&
		wl_list_empty(&toplevel->events.destroy.listener_list) &&
		wl_list_empty(&toplevel->events.request_move.listener_list) &&
		wl_list_empty(&toplevel->events.request_resize.listener_list) &&
		wl_list_empty(&toplevel->events.request_maximize.listener_list) &&
		wl_list_empty(&toplevel->events.request_fullscreen.listener_list) &&
		wl_list_empty(&toplevel->events.request_minimize.listener_list) &&
		wl_list_empty(&surface->surface->events.map.listener_list) &&
		wl_list_empty(&surface->surface->events.unmap.listener_list) &&
		wl_list_empty(&surface->surface->events.commit.listener_list);
}

static bool run_failure(enum failure_point point, bool expect_workspace) {
	struct seyrix_server server = {0};
	struct wlr_xdg_surface surface = {0};
	struct wlr_surface wlr_surface = {0};
	struct wlr_xdg_toplevel toplevel = {0};
	reset_fixture(&server, &toplevel, &surface, &wlr_surface);
	failure = point;
	size_t descriptors_before = descriptor_count();
	seyrix_window_test_handle_new_toplevel(&server, &toplevel);
	size_t descriptors_after = descriptor_count();
	bool workspace_empty = wl_list_empty(&test_workspace.windows);
	bool listener_integrity = listeners_empty(&toplevel, &surface);
	bool scene_refs_empty = surface.data == NULL && test_scene_tree.node.data == NULL;
	bool result = close_count == 1 && listener_integrity && workspace_empty &&
		workspace_forget_count == (expect_workspace ? 1U : 0U) &&
		workspace_attach_count == (point == FAIL_WINDOW_ALLOC ? 0U : 1U) &&
		descriptors_before != SIZE_MAX && descriptors_before == descriptors_after &&
		window_free_count == (point == FAIL_WINDOW_ALLOC ? 0U : 1U) &&
		window_allocation == NULL;
	if (point == FAIL_WINDOW_STATE) {
		result = result && scene_destroy_count == 1 && scene_refs_empty;
	}
	if (point == FAIL_SURFACE_TREE) {
		result = result && scene_destroy_count == 1 && scene_refs_empty;
	}
	if (point == FAIL_SCENE_TREE || point == FAIL_WORKSPACE_ATTACH ||
			point == FAIL_WINDOW_ALLOC) {
		result = result && scene_destroy_count == 0 && scene_refs_empty;
	}
	return result;
}

int main(void) {
	const enum failure_point cases[] = {
		FAIL_WINDOW_ALLOC, FAIL_WORKSPACE_ATTACH, FAIL_SCENE_TREE,
		FAIL_SURFACE_TREE, FAIL_WINDOW_STATE,
	};
	for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
		if (!run_failure(cases[i], cases[i] >= FAIL_SCENE_TREE)) {
			fprintf(stderr, "FAIL: toplevel cleanup invariant for failure point %d\n",
				cases[i]);
			return 1;
		}
	}
	failure = FAIL_NONE;
	puts("PASS: toplevel allocation and scene failure paths clean workspace, listeners, and scene references");
	return 0;
}
