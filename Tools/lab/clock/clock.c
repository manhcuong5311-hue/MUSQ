// Lab only, never part of the app: the wall clock of one app on the simulator, moved by LAB_CLOCK_SHIFT seconds.
// Animations and timers keep the machine's own time. at.sh builds and loads it.
#include <CoreFoundation/CoreFoundation.h>
#include <stdlib.h>
#include <sys/time.h>
#include <time.h>

static time_t shift(void) {
    static time_t value = 0;
    static int known = 0;
    if (!known) {
        const char *text = getenv("LAB_CLOCK_SHIFT");
        value = text ? (time_t)atoll(text) : 0;
        known = 1;
    }
    return value;
}

static int lab_clock_gettime(clockid_t id, struct timespec *t) {
    int result = clock_gettime(id, t);
    if (result == 0 && id == CLOCK_REALTIME) t->tv_sec += shift();
    return result;
}

static int lab_gettimeofday(struct timeval *t, void *zone) {
    int result = gettimeofday(t, zone);
    if (result == 0 && t) t->tv_sec += shift();
    return result;
}

static time_t lab_time(time_t *out) {
    time_t now = time(NULL) + shift();
    if (out) *out = now;
    return now;
}

static CFAbsoluteTime lab_now(void) {
    struct timeval t;
    gettimeofday(&t, NULL);
    return (double)(t.tv_sec + shift()) - kCFAbsoluteTimeIntervalSince1970 + t.tv_usec / 1e6;
}

#define REPLACE(mine, theirs) \
    __attribute__((used, section("__DATA,__interpose"))) static const struct { const void *mine_, *theirs_; } swap_##theirs = \
        { (const void *)(unsigned long)&mine, (const void *)(unsigned long)&theirs };
REPLACE(lab_clock_gettime, clock_gettime)
REPLACE(lab_gettimeofday, gettimeofday)
REPLACE(lab_time, time)
REPLACE(lab_now, CFAbsoluteTimeGetCurrent)
