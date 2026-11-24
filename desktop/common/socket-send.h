#ifndef SEYRIX_SOCKET_SEND_H
#define SEYRIX_SOCKET_SEND_H

#include <errno.h>
#include <stdbool.h>
#include <sys/types.h>

static inline bool seyrix_socket_send_would_block(ssize_t sent, int error) {
	return sent < 0 && (error == EAGAIN || error == EWOULDBLOCK);
}

#endif
