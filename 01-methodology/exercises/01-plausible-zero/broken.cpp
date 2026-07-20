// A retry scheduler. It prints the delay before each attempt.
//
// Expected: delays grow, so a failing server gets progressively more room.
// Observed: run it and see.

#include <cstdio>
#include <vector>

struct RetryPolicy {
    int max_attempts;
    int base_delay_ms;
    int max_delay_ms;
};

// Reads operator settings. Anything the operator did not set keeps its default.
static void apply_operator_settings(RetryPolicy& p) {
    p.max_attempts = 5;
    p.max_delay_ms = 30000;
}

static std::vector<int> build_schedule(const RetryPolicy& p) {
    std::vector<int> delays;
    int delay = p.base_delay_ms;
    for (int attempt = 0; attempt < p.max_attempts; attempt++) {
        delays.push_back(delay);
        delay *= 2;
        if (delay > p.max_delay_ms) {
            delay = p.max_delay_ms;
        }
    }
    return delays;
}

int main() {
    RetryPolicy policy;
    apply_operator_settings(policy);

    const std::vector<int> schedule = build_schedule(policy);

    printf("retry schedule (%zu attempts):\n", schedule.size());
    for (size_t i = 0; i < schedule.size(); i++) {
        printf("  attempt %zu: wait %d ms\n", i + 1, schedule[i]);
    }
    return 0;
}
