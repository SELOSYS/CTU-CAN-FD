import sys

MARK_START = "<system-out>"
MARK_END = "</system-out>"

LINES_AFTER_START = 100
LINES_BEFORE_END = 100

if __name__ == "__main__":

    log_path = sys.argv[1]
    res_path = sys.argv[2]
    print(f"Triming logs from file: {log_path} into file: {res_path}")

    lines = []
    with open(log_path, 'r') as f:
        lines = f.readlines()

    res = open(res_path, 'w')

    pre_cnt = 0
    inside = False
    index_start = 0
    total_trimmed = 0

    for i, line in enumerate(lines):
        # MARK_END can be at the same line as MARK_START
        if MARK_END in line and inside:
            inside = False
            n_trimmed = i - index_start - LINES_AFTER_START - LINES_BEFORE_END
            if n_trimmed > 0:
                total_trimmed += n_trimmed
                res.write(f"\n ... Skipped {n_trimmed} lines ... \n\n")
                for post_line in lines[i-LINES_BEFORE_END:i]:
                    res.write(post_line)
            else:
                for post_line in lines[index_start+1+LINES_AFTER_START:i]:
                    res.write(post_line)

        if (not inside):
            res.write(line)
        else:
            if (pre_cnt > 0):
                pre_cnt -= 1
                res.write(line)

        if MARK_START in line and MARK_END not in line:
            inside = True
            pre_cnt = LINES_AFTER_START
            index_start = i

    print(f"Trimmed total {total_trimmed} lines from the log")
    res.close()

