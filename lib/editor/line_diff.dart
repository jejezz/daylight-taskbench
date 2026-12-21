// 줄 단위 비교 (PLAN.md 단계 20): 커밋된 글(HEAD)과 편집 중인 글의 바뀐 덩어리. 변경 표시(gutter)가 쓴다.
// Myers 의 O(ND) 방법에 앞뒤 공통 줄을 먼저 걷어 내서, 몇 줄만 고친 큰 파일도 빠르다.

/// 바뀐 덩어리 하나. 줄 번호는 0부터.
/// - 더함: [oldCount] == 0 — 새 글의 [newStart]부터 [newCount]줄이 새로 생겼다.
/// - 지움: [newCount] == 0 — 옛 글의 [oldStart]부터 [oldCount]줄이 새 글의 [newStart] 앞에서 사라졌다.
/// - 고침: 둘 다 > 0.
class DiffHunk {
  const DiffHunk({
    required this.oldStart,
    required this.oldCount,
    required this.newStart,
    required this.newCount,
  });

  final int oldStart;
  final int oldCount;
  final int newStart;
  final int newCount;

  bool get isAdd => oldCount == 0;
  bool get isDelete => newCount == 0;
  bool get isModify => oldCount > 0 && newCount > 0;

  @override
  bool operator ==(Object other) =>
      other is DiffHunk &&
      other.oldStart == oldStart &&
      other.oldCount == oldCount &&
      other.newStart == newStart &&
      other.newCount == newCount;

  @override
  int get hashCode => Object.hash(oldStart, oldCount, newStart, newCount);

  @override
  String toString() => 'DiffHunk(-$oldStart,$oldCount +$newStart,$newCount)';
}

/// 줄 끝의 `\r`을 걷고 줄로 나눈다 (CRLF 파일과 LF 편집 글을 같게 본다).
List<String> splitLines(String text) => [
  for (final l in text.split('\n')) l.endsWith('\r') ? l.substring(0, l.length - 1) : l,
];

/// [a](옛 줄)에서 [b](새 줄)로 가는 바뀐 덩어리들 (앞에서부터). 비교가 너무 커지면(편집 거리 [maxEdits] 초과) null.
List<DiffHunk>? diffLines(List<String> a, List<String> b, {int maxEdits = 4000}) {
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var endA = a.length;
  var endB = b.length;
  while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
    endA--;
    endB--;
  }
  final n = endA - start;
  final m = endB - start;
  if (n == 0 && m == 0) return const [];
  if (n == 0) return [DiffHunk(oldStart: start, oldCount: 0, newStart: start, newCount: m)];
  if (m == 0) return [DiffHunk(oldStart: start, oldCount: n, newStart: start, newCount: 0)];

  // Myers: v[k] = k 대각선에서 가장 멀리 간 x. 단계마다 v 를 보관해 거꾸로 경로를 찾는다.
  final max = n + m;
  final limit = max < maxEdits ? max : maxEdits;
  final offset = limit + 1;
  var v = List<int>.filled(2 * limit + 3, 0);
  final trace = <List<int>>[];
  var found = -1;
  for (var d = 0; d <= limit; d++) {
    trace.add(List<int>.of(v));
    for (var k = -d; k <= d; k += 2) {
      int x;
      if (k == -d || (k != d && v[offset + k - 1] < v[offset + k + 1])) {
        x = v[offset + k + 1];
      } else {
        x = v[offset + k - 1] + 1;
      }
      var y = x - k;
      while (x < n && y < m && a[start + x] == b[start + y]) {
        x++;
        y++;
      }
      v[offset + k] = x;
      if (x >= n && y >= m) {
        found = d;
        break;
      }
    }
    if (found >= 0) break;
  }
  if (found < 0) return null;

  // 거꾸로 따라가며 지운 줄(옛)·더한 줄(새)을 표시한다.
  final removed = List<bool>.filled(n, false);
  final added = List<bool>.filled(m, false);
  var x = n;
  var y = m;
  for (var d = found; d > 0; d--) {
    final vd = trace[d];
    final k = x - y;
    final int prevK;
    if (k == -d || (k != d && vd[offset + k - 1] < vd[offset + k + 1])) {
      prevK = k + 1;
    } else {
      prevK = k - 1;
    }
    final prevX = vd[offset + prevK];
    final prevY = prevX - prevK;
    while (x > prevX && y > prevY) {
      x--;
      y--;
    }
    if (x == prevX) {
      added[--y] = true; // 아래로: 새 줄 하나
    } else {
      removed[--x] = true; // 오른쪽으로: 옛 줄 하나
    }
  }

  // 표시를 덩어리로 묶는다.
  final hunks = <DiffHunk>[];
  var i = 0;
  var j = 0;
  while (i < n || j < m) {
    if (i < n && j < m && !removed[i] && !added[j]) {
      i++;
      j++;
      continue;
    }
    final oi = i;
    final nj = j;
    while (i < n && removed[i]) {
      i++;
    }
    while (j < m && added[j]) {
      j++;
    }
    if (i == oi && j == nj) {
      // 한쪽 끝에 닿았다 — 남은 것은 모두 한쪽의 변화다.
      if (i < n) i++;
      if (j < m) j++;
      continue;
    }
    hunks.add(
      DiffHunk(oldStart: start + oi, oldCount: i - oi, newStart: start + nj, newCount: j - nj),
    );
  }
  return hunks;
}
