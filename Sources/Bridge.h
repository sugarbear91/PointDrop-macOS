#include <zlib.h>
#include <string.h>
static inline unsigned int checksum(const unsigned char *p, unsigned int n) {
    return (unsigned int)crc32(0, p, n);
}
static inline int unpack(const unsigned char *p, unsigned int n, unsigned char *out, unsigned int size) {
    z_stream s = {0};
    s.next_in = (Bytef *)p; s.avail_in = n;
    s.next_out = out; s.avail_out = size;
    if (inflateInit2(&s, -MAX_WBITS) != Z_OK) return 0;
    int ok = inflate(&s, Z_FINISH) == Z_STREAM_END && s.total_out == size && s.total_in == n;
    inflateEnd(&s);
    return ok;
}
