#define _GNU_SOURCE
#define _POSIX_C_SOURCE 200809L

#include "../desktop/compositor/src/settings-control.c"

#include <dirent.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>

enum failure_point {
	FAIL_NONE,
	FAIL_SOCKET,
	FAIL_BIND,
	FAIL_FCHMODAT,
	FAIL_LISTEN,
	FAIL_EVENT_SOURCE,
};

static enum failure_point failure;
static unsigned int socket_calls;

int __real_socket(int domain, int type, int protocol);
int __real_bind(int fd, const struct sockaddr *address, socklen_t address_size);
int __real_fchmodat(int dirfd, const char *path, mode_t mode, int flags);
int __real_listen(int fd, int backlog);
struct wl_event_source *__real_wl_event_loop_add_fd(
	struct wl_event_loop *loop, int fd, uint32_t mask,
	wl_event_loop_fd_func_t function, void *data);

int __wrap_socket(int domain, int type, int protocol) {
	socket_calls++;
	if (failure == FAIL_SOCKET && socket_calls == 1) {
		errno = EMFILE;
		return -1;
	}
	return __real_socket(domain, type, protocol);
}

int __wrap_bind(int fd, const struct sockaddr *address, socklen_t address_size) {
	if (failure == FAIL_BIND) {
		errno = EADDRINUSE;
		return -1;
	}
	return __real_bind(fd, address, address_size);
}

int __wrap_fchmodat(int dirfd, const char *path, mode_t mode, int flags) {
	if (failure == FAIL_FCHMODAT) {
		errno = EACCES;
		return -1;
	}
	return __real_fchmodat(dirfd, path, mode, flags);
}

int __wrap_listen(int fd, int backlog) {
	if (failure == FAIL_LISTEN) {
		errno = EOPNOTSUPP;
		return -1;
	}
	return __real_listen(fd, backlog);
}

struct wl_event_source *__wrap_wl_event_loop_add_fd(
	struct wl_event_loop *loop, int fd, uint32_t mask,
	wl_event_loop_fd_func_t function, void *data) {
	if (failure == FAIL_EVENT_SOURCE) return NULL;
	return __real_wl_event_loop_add_fd(loop, fd, mask, function, data);
}

static size_t descriptor_count(void) {
	DIR *directory = opendir("/proc/self/fd");
	if (directory == NULL) return SIZE_MAX;
	size_t count = 0;
	while (readdir(directory) != NULL) count++;
	closedir(directory);
	return count;
}

static bool test_failure(struct wl_display *display, const char *socket_path,
		enum failure_point point, size_t expected_descriptors) {
	struct seyrix_server server = {.display = display};
	socket_calls = 0;
	failure = point;
	bool initialized = seyrix_settings_control_init(&server);
	failure = FAIL_NONE;
	struct stat status;
	bool socket_exists = lstat(socket_path, &status) == 0;
	if (initialized || server.settings_control != NULL || socket_exists ||
			descriptor_count() != expected_descriptors) {
		fprintf(stderr, "FAIL: Settings control failure %d leaked state\n", point);
		return false;
	}
	return true;
}

int main(void) {
	wlr_log_init(WLR_ERROR, NULL);
	char runtime_template[] = "/tmp/seyrix-settings-init.XXXXXX";
	char *runtime_dir = mkdtemp(runtime_template);
	if (runtime_dir == NULL || chmod(runtime_dir, 0700) != 0 ||
			setenv("XDG_RUNTIME_DIR", runtime_dir, 1) != 0) {
		perror("prepare runtime directory");
		return 1;
	}
	char socket_path[sizeof(((struct sockaddr_un *)0)->sun_path)];
	if (snprintf(socket_path, sizeof(socket_path), "%s/seyrix/settings-v1.sock",
			runtime_dir) >= (int)sizeof(socket_path)) {
		fputs("FAIL: runtime socket path too long\n", stderr);
		return 1;
	}
	struct wl_display *display = wl_display_create();
	if (display == NULL) {
		fputs("FAIL: could not create test Wayland display\n", stderr);
		return 1;
	}
	size_t descriptors = descriptor_count();
	if (descriptors == SIZE_MAX) return 1;
	const enum failure_point failures[] = {
		FAIL_SOCKET,
		FAIL_BIND,
		FAIL_FCHMODAT,
		FAIL_LISTEN,
		FAIL_EVENT_SOURCE,
	};
	for (size_t i = 0; i < sizeof(failures) / sizeof(failures[0]); i++) {
		if (!test_failure(display, socket_path, failures[i], descriptors)) return 1;
		char private_dir[sizeof(socket_path)];
		if (snprintf(private_dir, sizeof(private_dir), "%s/seyrix", runtime_dir) >=
				(int)sizeof(private_dir) || rmdir(private_dir) != 0) {
			perror("remove private runtime directory");
			return 1;
		}
	}
	struct seyrix_server server = {.display = display};
	if (!seyrix_settings_control_init(&server) || server.settings_control == NULL) {
		fputs("FAIL: Settings control did not recover after injected failures\n", stderr);
		return 1;
	}
	seyrix_settings_control_finish(&server);
	if (server.settings_control != NULL || lstat(socket_path, &(struct stat){0}) == 0 ||
			descriptor_count() != descriptors) {
		fputs("FAIL: normal Settings control shutdown leaked state\n", stderr);
		return 1;
	}
	char private_dir[sizeof(socket_path)];
	if (snprintf(private_dir, sizeof(private_dir), "%s/seyrix", runtime_dir) >=
			(int)sizeof(private_dir) || rmdir(private_dir) != 0) {
		perror("remove private runtime directory");
		return 1;
	}
	wl_display_destroy(display);
	if (rmdir(runtime_dir) != 0) {
		perror("remove runtime directory");
		return 1;
	}
	puts("PASS: Settings socket, bind, permission, listen, and event-source failures clean up");
	return 0;
}
