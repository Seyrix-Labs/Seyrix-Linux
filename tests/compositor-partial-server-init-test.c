#define main seyrix_compositor_program_main
#include "../desktop/compositor/src/main.c"
#undef main

#include <dirent.h>
#include <errno.h>
#include <signal.h>

static bool fail_display_create;
static unsigned int backend_create_count;
static unsigned int cleanup_count;
static unsigned int settings_control_finish_count;

bool seyrix_settings_control_init(struct seyrix_server *server) {
	(void)server;
	return false;
}

void seyrix_settings_control_finish(struct seyrix_server *server) {
	(void)server;
	settings_control_finish_count++;
}

struct wl_display *__real_wl_display_create(void);

struct wl_display *__wrap_wl_display_create(void) {
	if (fail_display_create) {
		return NULL;
	}
	return __real_wl_display_create();
}

struct wlr_backend *wlr_backend_autocreate(struct wl_event_loop *loop,
		struct wlr_session **session_ptr) {
	(void)loop;
	(void)session_ptr;
	backend_create_count++;
	return NULL;
}

#define SERVER_STUB(name) \
	void seyrix_##name##_finish(struct seyrix_server *server) { \
		(void)server; \
		cleanup_count++; \
	}

SERVER_STUB(window)
SERVER_STUB(popup)
SERVER_STUB(decoration)
SERVER_STUB(layer_shell)
SERVER_STUB(output)
SERVER_STUB(input)
SERVER_STUB(shell)
SERVER_STUB(workspaces)
SERVER_STUB(wm)

#define SERVER_INIT_STUB(name) \
	bool seyrix_##name##_init(struct seyrix_server *server) { \
		(void)server; \
		return false; \
	}

SERVER_INIT_STUB(wm)
SERVER_INIT_STUB(workspaces)
SERVER_INIT_STUB(output)
SERVER_INIT_STUB(window)
SERVER_INIT_STUB(popup)
SERVER_INIT_STUB(decoration)
SERVER_INIT_STUB(layer_shell)
SERVER_INIT_STUB(input)
SERVER_INIT_STUB(shell)

bool seyrix_shell_start(struct seyrix_server *server) {
	(void)server;
	return false;
}

void seyrix_shell_child_exited(struct seyrix_server *server, pid_t pid) {
	(void)server;
	(void)pid;
}

static size_t descriptor_count(void) {
	DIR *directory = opendir("/proc/self/fd");
	if (directory == NULL) return SIZE_MAX;
	size_t count = 0;
	while (readdir(directory) != NULL) count++;
	closedir(directory);
	return count;
}

int main(void) {
	wlr_log_init(WLR_ERROR, NULL);
	char runtime_template[] = "/tmp/seyrix-partial-init.XXXXXX";
	char *runtime_directory = mkdtemp(runtime_template);
	if (runtime_directory == NULL || chmod(runtime_directory, 0700) != 0 ||
			setenv("XDG_RUNTIME_DIR", runtime_directory, 1) != 0) {
		perror("prepare XDG_RUNTIME_DIR");
		return 1;
	}

	size_t descriptors_before = descriptor_count();
	struct seyrix_server server = {0};
	fail_display_create = true;
	if (seyrix_server_init(&server) || server.display != NULL ||
			server.session_process_group <= 0 || wl_list_empty(&server.children)) {
		fputs("FAIL: display allocation failure published partial server state\n", stderr);
		return 1;
	}
	pid_t display_failure_anchor = server.session_process_group;
	seyrix_server_finish(&server);
	if (server.display != NULL || server.session_process_group != 0 ||
			!wl_list_empty(&server.children) || cleanup_count != 9 ||
			kill(display_failure_anchor, 0) == 0 || errno != ESRCH) {
		fputs("FAIL: display failure cleanup did not remain safe\n", stderr);
		return 1;
	}

	server = (struct seyrix_server){0};
	fail_display_create = false;
	cleanup_count = 0;
	backend_create_count = 0;
	if (seyrix_server_init(&server) || server.display == NULL ||
			backend_create_count != 1 || server.session_process_group <= 0 ||
			wl_list_empty(&server.children)) {
		fputs("FAIL: backend failure did not stop partial initialization\n", stderr);
		return 1;
	}
	pid_t backend_failure_anchor = server.session_process_group;
	seyrix_server_finish(&server);
	size_t descriptors_after = descriptor_count();
	if (server.display != NULL || server.backend != NULL ||
			server.session_process_group != 0 || !wl_list_empty(&server.children) ||
			kill(backend_failure_anchor, 0) == 0 || errno != ESRCH ||
			settings_control_finish_count != 2 || cleanup_count != 9 ||
			descriptors_before == SIZE_MAX || descriptors_before != descriptors_after) {
		fputs("FAIL: partial server teardown leaked state or descriptors\n", stderr);
		return 1;
	}
	if (rmdir(runtime_directory) != 0) {
		perror("remove XDG_RUNTIME_DIR fixture");
		return 1;
	}
	puts("PASS: display and backend initialization failures unwind all partial server state");
	return 0;
}
