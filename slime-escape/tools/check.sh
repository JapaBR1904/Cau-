#!/usr/bin/env bash
# Verificação completa: formatação, tipos, build e testes. Rode antes de cada commit.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build

TYPES=build/globalTypes.d.luau
if [ ! -s "$TYPES" ]; then
	curl -fsSL -o "$TYPES" https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi

echo "== formatação"; stylua --check src tests tools
echo "== sourcemap";  rojo sourcemap default.project.json -o build/sourcemap.json
echo "== tipos";      luau-lsp analyze --definitions=@roblox="$TYPES" --sourcemap=build/sourcemap.json src
echo "== build";      rojo build default.project.json -o build/SlimeEscape.rbxl
echo "== testes (3 suítes em paralelo)"
pids=()
for suite in unit server bots; do
	lune run tests/run "$suite" > "build/test-$suite.log" 2>&1 &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
cat build/test-unit.log build/test-server.log build/test-bots.log
[ "$failed" -eq 0 ] || { echo "FALHOU"; exit 1; }
echo "OK"
