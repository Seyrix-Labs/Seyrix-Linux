#include <errno.h>
#include <fcntl.h>
#include <libinput.h>
#include <poll.h>
#include <stdio.h>
#include <unistd.h>

static int open_device(const char *path, int flags, void *data) {
	(void)data;
	int fd = open(path, flags);
	return fd < 0 ? -errno : fd;
}

static void close_device(int fd, void *data) {
	(void)data;
	close(fd);
}

int main(int argc, char **argv) {
	const struct libinput_interface interface = {open_device, close_device};
	if (argc != 2) return 1;
	struct libinput *input = libinput_path_create_context(&interface, NULL);
	if (!input || !libinput_path_add_device(input, argv[1])) return 1;
	struct pollfd fd = {libinput_get_fd(input), POLLIN, 0};
	puts("DEVICE_ADDED");
	fflush(stdout);
	for (;;) {
		if (libinput_dispatch(input) < 0) return 1;
		struct libinput_event *event;
		while ((event = libinput_get_event(input))) {
			if (libinput_event_get_type(event) == LIBINPUT_EVENT_KEYBOARD_KEY) {
				struct libinput_event_keyboard *key = libinput_event_get_keyboard_event(event);
				printf("LIBINPUT time_usec=%llu key=%u state=%u\n",
					(unsigned long long)libinput_event_keyboard_get_time_usec(key),
					libinput_event_keyboard_get_key(key),
					libinput_event_keyboard_get_key_state(key));
				fflush(stdout);
			}
			libinput_event_destroy(event);
		}
		if (poll(&fd, 1, -1) < 0 && errno != EINTR) return 1;
	}
}
