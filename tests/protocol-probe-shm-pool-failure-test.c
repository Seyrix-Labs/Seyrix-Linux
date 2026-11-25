#define _GNU_SOURCE

#include <dirent.h>
#include <stdio.h>
#include <string.h>

#define main seyrix_protocol_probe_program_main
#include "../desktop/protocol-probe/src/probe.c"
#undef main

enum failure_point {
	FAIL_NONE,
	FAIL_MKSTEMP,
	FAIL_FTRUNCATE,
	FAIL_MMAP,
	FAIL_POOL_CREATE,
};

static enum failure_point failure;

int __real_mkstemp(char *template);
int __real_ftruncate(int fd, off_t length);
void *__real_mmap(void *address, size_t length, int protection, int flags,
		int fd, off_t offset);

int __wrap_mkstemp(char *template) {
	return failure == FAIL_MKSTEMP ? (errno = EMFILE, -1) : __real_mkstemp(template);
}

int __wrap_ftruncate(int fd, off_t length) {
	return failure == FAIL_FTRUNCATE ? (errno = EIO, -1) :
		__real_ftruncate(fd, length);
}

void *__wrap_mmap(void *address, size_t length, int protection, int flags,
		int fd, off_t offset) {
	if (failure == FAIL_MMAP) {
		errno = ENOMEM;
		return MAP_FAILED;
	}
	return __real_mmap(address, length, protection, flags, fd, offset);
}

static struct wl_shm_pool *fail_pool_create(struct wl_shm *shm, int32_t fd,
		int32_t size) {
	(void)shm;
	(void)fd;
	(void)size;
	return NULL;
}

static int open_fd_count(void) {
	DIR *directory = opendir("/proc/self/fd");
	if (directory == NULL) return -1;
	int count = 0;
	struct dirent *entry;
	while ((entry = readdir(directory)) != NULL) {
		if (entry->d_name[0] >= '0' && entry->d_name[0] <= '9') count++;
	}
	closedir(directory);
	return count;
}

static bool has_probe_mapping(void) {
	FILE *maps = fopen("/proc/self/maps", "r");
	if (maps == NULL) return true;
	char line[512];
	bool found = false;
	while (fgets(line, sizeof(line), maps) != NULL) {
		if (strstr(line, "seyrix-probe-") != NULL) {
			found = true;
			break;
		}
	}
	fclose(maps);
	return found;
}

static bool check_failure(enum failure_point point) {
	struct probe probe = {0};
	probe.shm = (struct wl_shm *)1;
	probe.create_shm_pool = fail_pool_create;
	wl_list_init(&probe.buffers);
	struct probe_surface surface = {
		.probe = &probe,
		.kind = SURFACE_TOPLEVEL,
	};
	int descriptors_before = open_fd_count();
	failure = point;
	bool attached = attach_buffer(&surface, 4, 4);
	failure = FAIL_NONE;
	if (descriptors_before < 0 || attached || !wl_list_empty(&probe.buffers) ||
			surface.width != 0 || surface.height != 0 ||
			open_fd_count() != descriptors_before || has_probe_mapping()) {
		fprintf(stderr, "FAIL: injected shared-memory failure %d left state behind\n",
			point);
		return false;
	}
	return true;
}

int main(void) {
	const enum failure_point failures[] = {
		FAIL_MKSTEMP,
		FAIL_FTRUNCATE,
		FAIL_MMAP,
		FAIL_POOL_CREATE,
	};
	for (size_t i = 0; i < sizeof(failures) / sizeof(failures[0]); i++) {
		if (!check_failure(failures[i])) return 1;
	}
	puts("PASS: mkstemp, ftruncate, mmap, and pool failures clean up");
	return 0;
}
