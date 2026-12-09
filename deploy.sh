#!/usr/bin/env bash
# 국어 한 걸음 → GitHub Pages 배포. 빈 공개 저장소 SY-T-web/korean-study 가 생긴 뒤에 실행한다.
set -u
REPO="SY-T-web/korean-study"
SITE="https://sy-t-web.github.io/korean-study/"
cd "$(dirname "$0")" || exit 1

echo "== 1. 저장소 확인 =="
if ! gh api "repos/$REPO" --jq '.full_name' 2>&1 | grep -q "$REPO"; then
  echo "FAIL: $REPO 가 없습니다. github.com/new 에서 공개 저장소 korean-study 를 먼저 만들어 주세요."
  exit 1
fi

echo "== 2. 최신 index.html 반영 =="
cp /workspace/apps/korean-study/index.html ./index.html 2>/dev/null || echo "NOTE: 앱 원본을 못 찾아 저장된 index.html 그대로 올립니다"
if ! git diff --quiet || ! git diff --cached --quiet; then
  git add -A && git commit -q -m "index.html 갱신 $(date '+%Y-%m-%d %H:%M')" && echo "새 버전 커밋"
fi
git remote remove origin 2>/dev/null
git remote add origin "https://github.com/$REPO.git"
git push -u origin main || { echo "FAIL: push 실패(권한/설치 범위 확인)"; exit 1; }

echo "== 3. GitHub Pages 켜기 =="
state=$(gh api "repos/$REPO/pages" --jq '.status' 2>/dev/null)
if [ -z "$state" ]; then
  gh api -X POST "repos/$REPO/pages" \
    -f "source[branch]=main" -f "source[path]=/" --jq '{status,html_url}' 2>&1 \
    || echo "NOTE: Pages API 실패 → 저장소 Settings → Pages 에서 Branch: main / (root) 를 직접 선택"
else
  echo "이미 설정됨: $state"
fi

echo "== 4. 라이브 확인 (최대 3분) =="
for i in $(seq 1 18); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$SITE")
  echo "  [$i] HTTP $code"
  [ "$code" = "200" ] && { echo "OK: $SITE"; break; }
  sleep 10
done
gh api "repos/$REPO/pages/builds/latest" --jq '{status,error:.error.message}' 2>/dev/null
