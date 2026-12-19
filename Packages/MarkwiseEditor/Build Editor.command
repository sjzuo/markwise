#!/bin/bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$SCRIPT_DIR"
OUTPUT_DIR="$PACKAGE_DIR/Sources/MarkwiseEditor/Resources/editor-dist"
FAILURE_MESSAGE=""

print_error() {
  printf '\\n[MarkwiseEditor] 构建失败：%s\\n' "$1" >&2
  printf '按回车键关闭窗口……'
  read -r _ || true
}

on_exit() {
  status=$?
  if [ "$status" -ne 0 ]; then
    if [ -n "$FAILURE_MESSAGE" ]; then
      print_error "$FAILURE_MESSAGE"
    else
      print_error "请检查上方错误信息（退出码：${status}）"
    fi
  fi
}
trap on_exit EXIT

cd "$PACKAGE_DIR"

if ! command -v npm >/dev/null 2>&1; then
  FAILURE_MESSAGE="未找到 npm。请先安装 Node.js 22 或更高版本。"
  exit 1
fi

NODE_MAJOR="$(node -p 'Number(process.versions.node.split(".")[0])' 2>/dev/null || printf '0')"
if [ "$NODE_MAJOR" -lt 22 ]; then
  FAILURE_MESSAGE="当前 Node.js 版本过低（需要 22 或更高版本）。"
  exit 1
fi

printf '\\n[1/3] 安装 MarkwiseEditor H5 依赖……\\n'
npm ci --no-audit --no-fund

printf '\\n[2/3] 类型检查并构建 H5 生产资源……\\n'
npm run build

printf '\\n[3/3] 验证构建产物……\\n'
if [ ! -s "$OUTPUT_DIR/index.html" ]; then
  FAILURE_MESSAGE="未找到有效的构建入口：$OUTPUT_DIR/index.html"
  exit 1
fi

printf '\\n[MarkwiseEditor] 构建成功！\\n'
printf '资源目录：%s\\n\\n' "$OUTPUT_DIR"

if command -v open >/dev/null 2>&1; then
  open "$OUTPUT_DIR"
fi

trap - EXIT
